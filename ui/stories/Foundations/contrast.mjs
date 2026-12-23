// WCAG 2.x relative luminance and contrast ratio, computed from the hex values
// rather than copied from a table. The brand book's measured pairs are the
// expected result; this module proves the catalog agrees with them.

const CHANNELS = { r: 0.2126, g: 0.7152, b: 0.0722 };

export function parseHex(hex) {
  const match = /^#([0-9a-f]{6})$/i.exec(hex.trim());
  if (!match) throw new Error(`Not a six-digit hex colour: ${hex}`);
  const value = Number.parseInt(match[1], 16);
  return {
    r: (value >> 16) & 0xff,
    g: (value >> 8) & 0xff,
    b: value & 0xff,
  };
}

export function relativeLuminance(hex) {
  const { r, g, b } = parseHex(hex);
  const linear = channel => {
    const c = channel / 255;
    return c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
  };
  return (
    CHANNELS.r * linear(r) +
    CHANNELS.g * linear(g) +
    CHANNELS.b * linear(b)
  );
}

export function contrastRatio(foreground, background) {
  const a = relativeLuminance(foreground);
  const b = relativeLuminance(background);
  const [light, dark] = a >= b ? [a, b] : [b, a];
  return (light + 0.05) / (dark + 0.05);
}

// Rounded the way the brand book reports it: one decimal.
export const measure = (foreground, background) =>
  Math.round(contrastRatio(foreground, background) * 10) / 10;

export const AA_TEXT = 4.5;
export const AA_LARGE = 3;
