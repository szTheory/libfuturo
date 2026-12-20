// SPDX-License-Identifier: Apache-2.0
// Mono output ring for libfuturo-player.mjs. No shared memory: the worker is the
// sole sender and posts copies of ~4 ms audio chunks on this node's port.

// The target is the sound's delay behind the picture, apart from the device's
// own. 24 ms is the smallest target the producer sweep and the Phase 18 gate both
// kept clean with sub-frame chunks; the 50 ms ring existed to absorb frame-sized
// pushes. 4800 is target plus four console frames (1152 + 3200), matching LAT-02.
export const RING_CAPACITY = 4800; // 100 ms at 48 kHz: target plus 4.5 console frames
export const RING_TARGET = 1152; // 24 ms at 48 kHz
// The most the read speed moves to hold the target; too little to hear.
export const RING_RATE_ADJUST = 0.005;

export class AudioRing {
  constructor(capacity = RING_CAPACITY, target = RING_TARGET) {
    this.data = new Float32Array(capacity);
    this.target = target;
    this.underruns = 0;
    this.drops = 0;
    this.received = 0;
    this.flush();
  }

  flush() {
    this.read = 0;
    this.fraction = 0; // read position between samples
    this.fill = 0;
    this.primed = false;
  }

  push(samples) {
    const capacity = this.data.length;
    this.received += samples.length;
    for (let index = 0; index < samples.length; index += 1) {
      if (this.fill === capacity) {
        this.read = (this.read + 1) % capacity;
        this.fill -= 1;
        this.drops += 1;
      }
      this.data[(this.read + this.fill) % capacity] = samples[index] / 32768;
      this.fill += 1;
    }
  }

  pull(output) {
    if (!this.primed && this.fill >= this.target) this.primed = true;
    const capacity = this.data.length;
    // Read a little faster above the target and a little slower below it.
    const step = 1 + RING_RATE_ADJUST
      * Math.max(-1, Math.min(1, (this.fill - this.target) / this.target));
    for (let index = 0; index < output.length; index += 1) {
      if (!this.primed || this.fill === 0) {
        if (this.primed) {
          this.underruns += 1;
          this.primed = false;
          this.fraction = 0;
        }
        output[index] = 0;
        continue;
      }
      const here = this.data[this.read];
      const after = this.fill > 1 ? this.data[(this.read + 1) % capacity] : here;
      output[index] = here + (after - here) * this.fraction;
      this.fraction += step;
      while (this.fraction >= 1 && this.fill > 0) {
        this.fraction -= 1;
        this.read = (this.read + 1) % capacity;
        this.fill -= 1;
      }
    }
  }

  report() {
    return {
      fill: this.fill,
      underruns: this.underruns,
      drops: this.drops,
      received: this.received,
    };
  }
}

if (typeof registerProcessor === "function") {
  registerProcessor("libfuturo-audio", class extends AudioWorkletProcessor {
    constructor(options) {
      super();
      // processorOptions carries data only. A MessagePort here would throw
      // DataCloneError; the worker receives the node port through attachAudio.
      const processorOptions = options?.processorOptions ?? {};
      const capacity = Number.isInteger(processorOptions.capacity)
        ? processorOptions.capacity : RING_CAPACITY;
      const target = Number.isInteger(processorOptions.target)
        ? processorOptions.target : RING_TARGET;
      this.ring = new AudioRing(capacity, target);
      this.reportQuanta = Number.isInteger(processorOptions.reportQuanta)
        ? processorOptions.reportQuanta : 24;
      this.quanta = 0;
      this.port.onmessage = ({ data }) => {
        if (!data || typeof data !== "object") return;
        // The worker asks for one final snapshot; it is sampled before the last
        // chunks drain, so the counters cover the whole measured window.
        if (data.flush === true) {
          this.ring.flush();
          this.port.postMessage({
            ...this.ring.report(), currentFrame, sampleRate, at: Date.now(), flush: true,
          });
          return;
        }
        // A push carries { seq, sentAt, samples }. Echo one chunk in sixteen
        // before copying so the delivery tail covers the message hop only.
        if (Number.isInteger(data.seq) && Number.isFinite(data.sentAt)
            && ArrayBuffer.isView(data.samples)) {
          if (data.seq % 16 === 0) {
            this.port.postMessage({ seq: data.seq, sentAt: data.sentAt, seenAt: Date.now() });
          }
          this.ring.push(data.samples);
        }
      };
    }

    process(_inputs, outputs) {
      const output = outputs[0][0];
      if (output) this.ring.pull(output);
      // A report every reportQuanta (24 quanta is about 64 ms). The report
      // allocation is outside the per-sample loop, which stays allocation-free.
      this.quanta = (this.quanta + 1) % this.reportQuanta;
      if (this.quanta === 0) {
        this.port.postMessage({
          ...this.ring.report(), currentFrame, sampleRate, at: Date.now(),
        });
      }
      return true;
    }
  });
}
