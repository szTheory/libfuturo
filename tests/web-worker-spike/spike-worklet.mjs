// SPDX-License-Identifier: Apache-2.0
// Copied with provenance from examples/browser-player/audio-worklet.mjs. The
// AudioRing class and its constants are the release algorithm; the processor
// below is spike-specific: it consumes 4 ms chunks over the entangled end of
// the node port and echoes a Date.now() tail. `performance`, `self`, timers and
// microtasks do not exist in AudioWorkletGlobalScope; do not use them here.

// The target is the sound's delay behind the picture, apart from the device's
// own. It is the smallest value that stayed clean in the simulated displays of
// tests/web-module/audio-ring.test.mjs with 6 ms to spare; 44 ms was the least
// that survived them with none, and 40 ms underran a 59.7 Hz display.
export const RING_CAPACITY = 6000; // 125 ms at 48 kHz: the target and a 4-frame burst
export const RING_TARGET = 2400; // 50 ms at 48 kHz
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
  registerProcessor("spike", class extends AudioWorkletProcessor {
    constructor(options) {
      super();
      // processorOptions carries data only; a MessagePort here would throw.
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
        // Positive route A: a new port arrives through the node port; answer on
        // the new port so the page receives it on the other end.
        if (data.takePort) {
          const takePort = data.takePort;
          takePort.onmessage = () => {};
          takePort.start();
          takePort.postMessage({ type: "port-ok", route: "into-worklet" });
          return;
        }
        // Positive route B: the worker posted on the transferred node port;
        // echo so the worker can report the round trip to the page.
        if (data.type === "port-ok" && data.route === "to-worker") {
          this.port.postMessage({ type: "port-ok", route: "to-worker", seen: true });
          return;
        }
        // The worker asks for one final snapshot at stop. It is sampled here,
        // before the producer's last chunks drain, so the counters cover the
        // whole measured window rather than the last periodic report.
        if (data.flush === true) {
          this.port.postMessage({
            ...this.ring.report(), currentFrame, sampleRate, at: Date.now(), flush: true,
          });
          return;
        }
        if (Number.isInteger(data.seq) && Number.isFinite(data.t0Date) &&
            ArrayBuffer.isView(data.samples)) {
          // Echo before the copy so the tail covers the message hop only.
          this.port.postMessage({ seq: data.seq, session: data.session, t0Date: data.t0Date, t1: Date.now() });
          this.ring.push(data.samples);
        }
      };
    }

    process(_inputs, outputs) {
      const output = outputs[0][0];
      if (output) this.ring.pull(output);
      this.quanta = (this.quanta + 1) % this.reportQuanta;
      if (this.quanta === 0) {
        this.port.postMessage({ ...this.ring.report(), currentFrame, sampleRate, at: Date.now() });
      }
      return true;
    }
  });
}
