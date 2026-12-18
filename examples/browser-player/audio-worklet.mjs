// SPDX-License-Identifier: Apache-2.0
// Mono output ring for libfuturo-player.mjs. No shared memory: the player
// posts copies of each frame's samples.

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
  registerProcessor("libfuturo-audio", class extends AudioWorkletProcessor {
    constructor() {
      super();
      this.ring = new AudioRing();
      this.quanta = 0;
      this.port.onmessage = ({ data }) => {
        if (data.flush) this.ring.flush();
        if (data.push) this.ring.push(data.push);
      };
    }

    process(_inputs, outputs) {
      const output = outputs[0][0];
      if (output) this.ring.pull(output);
      // About four reports a second at 128 samples per quantum.
      this.quanta = (this.quanta + 1) % 96;
      if (this.quanta === 0) this.port.postMessage(this.ring.report());
      return true;
    }
  });
}
