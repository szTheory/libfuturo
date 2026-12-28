// SPDX-License-Identifier: Apache-2.0
// Both picture modes at the pixel level, on synthetic patterns.
import assert from "node:assert/strict";
import test from "node:test";

import { columnTable, fitNesPicture, layout, resampleColumns }
  from "../../examples/browser-player/libfuturo-player.mjs";

test("NES overscan crop fits the visible 248×224 picture at TV or square pixel proportions", () => {
  assert.deepEqual(fitNesPicture(1280, 760, 8, 7), { outW: 962, outH: 760 });
  assert.deepEqual(fitNesPicture(390, 760, 8, 7), { outW: 390, outH: 308 });
  assert.deepEqual(fitNesPicture(1280, 760, 1, 1), { outW: 841, outH: 760 });
});

test("NES crop skips the first eight columns on every row and keeps the right edge", () => {
  const source = new Uint8Array(256 * 2 * 4);
  source.fill(255, 8 * 4, 256 * 4);
  source.fill(120, 264 * 4);
  const output = new Uint8Array(248 * 2 * 4);
  resampleColumns(source, 256, 2, columnTable(248, 248, 8), output);
  assert.ok(output.subarray(0, 248 * 4).every(value => value === 255));
  assert.ok(output.subarray(248 * 4).every(value => value === 120));
});

const SYSTEMS = [
  { name: "7800", srcW: 320, srcH: 242, parN: 6, parD: 7 },
  { name: "256x240 at 8:7", srcW: 256, srcH: 240, parN: 8, parD: 7 },
];
// CSS boxes: exactly 1x, mid sizes, 1080p-like, and one too small for 1x.
const BOXES = [[320, 244], [700, 500], [1000, 600], [1408, 880], [1920, 1080], [2560, 1400], [100, 80]];
const RATIOS = [1, 1.25, 1.5, 2];

// Every channel differs from its neighbours, so any mixing shows.
function pattern(width, height) {
  const data = new Uint8Array(width * height * 4);
  for (let at = 0; at < width * height; at += 1) {
    const x = at % width;
    const y = Math.floor(at / width);
    data.set([(x * 97 + y) & 255, x % 2 ? 255 : 0, (x * 13 + y * 31) & 255, 255], at * 4);
  }
  return data;
}

// The definition, not the implementation: cut every source pixel into outW
// units and average each run of srcW units.
function reference(source, srcW, height, outW) {
  const out = new Uint8Array(outW * height * 4);
  for (let y = 0; y < height; y += 1) {
    for (let column = 0; column < outW; column += 1) {
      for (let channel = 0; channel < 4; channel += 1) {
        let sum = 0;
        for (let unit = column * srcW; unit < (column + 1) * srcW; unit += 1) {
          sum += source[(y * srcW + Math.floor(unit / outW)) * 4 + channel];
        }
        out[(y * outW + column) * 4 + channel] = Math.floor((sum + srcW / 2) / srcW);
      }
    }
  }
  return out;
}

function resampled(srcW, height, outW) {
  const source = pattern(srcW, height);
  const out = new Uint8Array(outW * height * 4);
  resampleColumns(source, srcW, height, columnTable(srcW, outW), out);
  return { source, out };
}

const weightsOf = (table, column) => {
  const at = column * table.taps;
  return [...table.weights.subarray(at, at + table.taps)].filter(weight => weight > 0);
};

for (const { name, srcW, srcH, parN, parD } of SYSTEMS) {
  for (const sharp of [false, true]) {
    test(`${name} ${sharp ? "Sharp pixels" : "TV shape"}: the largest whole multiple that fits`, () => {
      const width = sharp ? () => srcW : () => srcW * parN / parD;
      for (const ratio of RATIOS) {
        for (const [cssW, cssH] of BOXES) {
          const boxW = Math.floor(cssW * ratio);
          const boxH = Math.floor(cssH * ratio);
          const { outW, outH, N } = layout(boxW, boxH, srcW, srcH, parN, parD, sharp);
          assert.ok(Number.isInteger(N) && N >= 1, `${boxW}x${boxH}: N=${N}`);
          assert.equal(outH, srcH * N);
          assert.equal(outW, Math.round(width() * N));
          if (N > 1) assert.ok(outW <= boxW && outH <= boxH, `${boxW}x${boxH} overflows`);
          assert.ok((N + 1) * srcH > boxH || (N + 1) * width() > boxW, `${boxW}x${boxH} could be larger`);
        }
      }
    });
  }

  test(`${name}: TV shape mixes only the columns that straddle two source pixels`, () => {
    for (const N of [1, 2, 3, 4]) {
      const outW = Math.round(srcW * N * parN / parD);
      const table = columnTable(srcW, outW);
      for (let column = 0; column < outW; column += 1) {
        const weights = weightsOf(table, column);
        assert.equal(weights.reduce((sum, weight) => sum + weight, 0), srcW);
        const firstPixel = Math.floor(column * srcW / outW);
        const lastPixel = Math.floor(((column + 1) * srcW - 1) / outW);
        assert.equal(weights.length, lastPixel - firstPixel + 1);
      }
      const { source, out } = resampled(srcW, 3, outW);
      assert.deepEqual(out, reference(source, srcW, 3, outW), `N=${N}`);
    }
  });

  test(`${name}: Sharp pixels is exact N-wide blocks`, () => {
    for (const N of [1, 2, 3, 7]) {
      const { source, out } = resampled(srcW, 3, srcW * N);
      for (let at = 0; at < out.length; at += 4) {
        const pixel = at / 4;
        const y = Math.floor(pixel / (srcW * N));
        const x = Math.floor((pixel % (srcW * N)) / N);
        for (let channel = 0; channel < 4; channel += 1) {
          assert.equal(out[at + channel], source[(y * srcW + x) * 4 + channel]);
        }
      }
    }
  });
}

test("7800 at N=7 is 1920 wide and blends no column", () => {
  const { outW } = layout(1920, 1694, 320, 242, 6, 7, false);
  assert.equal(outW, 1920);
  const table = columnTable(320, outW);
  for (let column = 0; column < outW; column += 1) assert.deepEqual(weightsOf(table, column), [320]);
});

test("7800 at N=1 is narrower than the source and a column can take three pixels", () => {
  const { outW, N } = layout(100, 100, 320, 242, 6, 7, false);
  assert.deepEqual([outW, N], [274, 1]);
  const table = columnTable(320, outW);
  assert.ok(Array.from({ length: outW }, (_, column) => weightsOf(table, column).length).includes(3));
});

test("the largest tested picture is prepared in under 8 ms", () => {
  const source = pattern(320, 242);
  const table = columnTable(320, 2194); // N = 8, a blending width
  const out = new Uint8Array(2194 * 242 * 4);
  const times = Array.from({ length: 200 }, () => {
    const start = performance.now();
    resampleColumns(source, 320, 242, table, out);
    return performance.now() - start;
  }).sort((a, b) => a - b);
  const median = (times[99] + times[100]) / 2;
  console.log(`resample 320x242 to 2194x242: median ${median.toFixed(2)} ms of 200 runs`);
  assert.ok(median < 8, `median ${median} ms`);
});
