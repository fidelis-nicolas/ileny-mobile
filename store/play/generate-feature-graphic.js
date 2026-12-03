/**
 * Google Play feature graphic generator — 1024x500, ileny.
 *
 * Composition rule driving all three: everything meaningful sits in the LEFT
 * two-thirds. Play overlays a large play button dead centre when a promo video
 * is attached, and crops the edges differently per surface. Nothing important
 * goes within 80px of any edge, and nothing important sits under the centre.
 *
 * The wordmark is the real brand lockup (a PNG), so the brand type is exact.
 * The tagline falls back to Georgia — which is the third entry in the site's
 * own --font-display stack, so it is a sanctioned fallback, not an invention.
 */
const fs = require("fs");
const path = require("path");
const sharp = require("sharp");

const PUB = path.resolve(__dirname, "../../../front-end/marketing/public");
const OUT = __dirname;

const W = 1024;
const H = 500;

// Brand tokens, verbatim from marketing/src/app/globals.css.
const C = {
  p900: "#12241d",
  p800: "#1a3830",
  p700: "#1e4038",
  p600: "#22483a",
  accent: "#c1663f",
  cream: "#f7f4ef",
  paper: "#f0ebe3",
  border: "#e4ddd2",
  heading: "#1a1714",
  body: "#403a34",
};

const dataUri = (file) =>
  "data:image/png;base64," + fs.readFileSync(path.join(PUB, file)).toString("base64");

/** The brand mark's arch, scaled up as a watermark. Geometry from ileny-mark.svg. */
const arch = ({ x, y, scale, stroke, strokeOpacity, dotFill, dotOpacity }) => `
  <g transform="translate(${x} ${y}) scale(${scale})">
    <path d="M12 48 V40 a20 20 0 0 1 40 0 v8" fill="none" stroke="${stroke}"
          stroke-opacity="${strokeOpacity}" stroke-width="7" stroke-linecap="round"/>
    <circle cx="24" cy="42" r="5.5" fill="${dotFill}" fill-opacity="${dotOpacity}"/>
    <circle cx="40" cy="42" r="5.5" fill="${dotFill}" fill-opacity="${dotOpacity}"/>
  </g>`;

/** Shared type block: lockup image + rule + tagline. */
const wordmark = ({ lockup, lockupW, x, y }) => {
  const h = Math.round((lockupW * 384) / 939);
  return `<image href="${lockup}" x="${x}" y="${y}" width="${lockupW}" height="${h}"/>`;
};

const variants = {
  /* A — Arch. The mark blown up as a watermark bleeding off the right edge. */
  "feature-graphic-arch": `
    <svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">
      <defs>
        <linearGradient id="g" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0" stop-color="${C.p700}"/>
          <stop offset="0.55" stop-color="${C.p900}"/>
          <stop offset="1" stop-color="${C.p900}"/>
        </linearGradient>
        <radialGradient id="glow" cx="0.78" cy="0.72" r="0.55">
          <stop offset="0" stop-color="${C.accent}" stop-opacity="0.28"/>
          <stop offset="1" stop-color="${C.accent}" stop-opacity="0"/>
        </radialGradient>
      </defs>
      <rect width="${W}" height="${H}" fill="url(#g)"/>
      <rect width="${W}" height="${H}" fill="url(#glow)"/>
      ${arch({ x: 600, y: 30, scale: 8.2, stroke: C.cream, strokeOpacity: 0.07, dotFill: C.accent, dotOpacity: 0.38 })}
      ${wordmark({ lockup: dataUri("ileny-lockup-reversed.png"), lockupW: 372, x: 88, y: 138 })}
      <rect x="92" y="322" width="72" height="4" rx="2" fill="${C.accent}"/>
      <text x="92" y="386" font-family="Georgia, serif" font-size="40"
            fill="${C.cream}" fill-opacity="0.94">HR, attendance and payroll</text>
    </svg>`,

  /* B — Records. Abstract stacked cards: the product, without being a screenshot. */
  "feature-graphic-records": `
    <svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">
      <defs>
        <linearGradient id="g2" x1="0" y1="0" x2="1" y2="0">
          <stop offset="0" stop-color="${C.p800}"/>
          <stop offset="1" stop-color="${C.p900}"/>
        </linearGradient>
      </defs>
      <rect width="${W}" height="${H}" fill="url(#g2)"/>
      <g transform="translate(672 96) rotate(-6)">
        <rect width="250" height="104" rx="16" fill="${C.cream}" fill-opacity="0.10"/>
        <rect x="24" y="30" width="104" height="12" rx="6" fill="${C.cream}" fill-opacity="0.35"/>
        <rect x="24" y="58" width="62" height="12" rx="6" fill="${C.accent}" fill-opacity="0.85"/>
      </g>
      <g transform="translate(654 210) rotate(-3)">
        <rect width="250" height="104" rx="16" fill="${C.cream}" fill-opacity="0.14"/>
        <rect x="24" y="30" width="132" height="12" rx="6" fill="${C.cream}" fill-opacity="0.45"/>
        <rect x="24" y="58" width="80" height="12" rx="6" fill="${C.cream}" fill-opacity="0.22"/>
      </g>
      <g transform="translate(690 324)">
        <rect width="250" height="104" rx="16" fill="${C.cream}" fill-opacity="0.08"/>
        <rect x="24" y="30" width="86" height="12" rx="6" fill="${C.cream}" fill-opacity="0.30"/>
        <rect x="24" y="58" width="118" height="12" rx="6" fill="${C.cream}" fill-opacity="0.16"/>
      </g>
      ${wordmark({ lockup: dataUri("ileny-lockup-reversed.png"), lockupW: 356, x: 84, y: 146 })}
      <rect x="88" y="320" width="72" height="4" rx="2" fill="${C.accent}"/>
      <text x="88" y="384" font-family="Georgia, serif" font-size="38"
            fill="${C.cream}" fill-opacity="0.94">HR, attendance and payroll</text>
    </svg>`,

  /* C — Paper. The light counterpart, on the site's own warm neutral. */
  "feature-graphic-paper": `
    <svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">
      <defs>
        <linearGradient id="g3" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0" stop-color="#ffffff"/>
          <stop offset="1" stop-color="${C.paper}"/>
        </linearGradient>
      </defs>
      <rect width="${W}" height="${H}" fill="url(#g3)"/>
      ${arch({ x: 600, y: 30, scale: 8.2, stroke: C.p600, strokeOpacity: 0.10, dotFill: C.accent, dotOpacity: 0.45 })}
      ${wordmark({ lockup: dataUri("ileny-lockup.png"), lockupW: 372, x: 88, y: 138 })}
      <rect x="92" y="322" width="72" height="4" rx="2" fill="${C.accent}"/>
      <text x="92" y="386" font-family="Georgia, serif" font-size="40"
            fill="${C.heading}">HR, attendance and payroll</text>
    </svg>`,
};

(async () => {
  fs.mkdirSync(OUT, { recursive: true });
  for (const [name, svg] of Object.entries(variants)) {
    const file = path.join(OUT, `${name}.png`);
    await sharp(Buffer.from(svg), { density: 144 })
      .resize(W, H, { fit: "fill" })
      // Play rejects nothing for alpha, but a transparent PNG renders on an
      // unpredictable ground. Flatten so what ships is what was designed.
      .flatten({ background: name.endsWith("paper") ? "#ffffff" : C.p900 })
      .png({ compressionLevel: 9 })
      .toFile(file);
    const m = await sharp(file).metadata();
    console.log(
      `${name}.png  ${m.width}x${m.height}  ${m.channels}ch  ` +
        `${(fs.statSync(file).size / 1024).toFixed(0)} KB`
    );
  }
})();
