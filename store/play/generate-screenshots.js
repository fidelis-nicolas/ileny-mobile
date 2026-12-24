/**
 * Google Play phone screenshots — 1080x1920, ileny.
 *
 * Input is the Pixel emulator captures in store/raw/, which come wrapped in the
 * emulator's device skin. The skin is a fixed overlay, so the real framebuffer
 * sits at a constant offset: 1080x2424 (the Pixel 9's native resolution) at
 * (59, 55). Extracting that recovers the original capture pixel-for-pixel — no
 * upscaling anywhere in this pipeline.
 *
 * Two strips then come off the top and bottom. The skin paints a punch-hole
 * camera over the status bar and a gesture pill over the foot of the screen;
 * both are device chrome rather than the app, and both look like artefacts once
 * the frame around them is gone.
 *
 * The result is inset on the same dark ground as the feature graphic, with a
 * caption above it. Captions carry the listing: most people read those and the
 * first two images and nothing else, which is also why the order below is
 * deliberate rather than the order they were captured in.
 */
const fs = require("fs");
const path = require("path");
const sharp = require("sharp");

const SRC = path.resolve(__dirname, "../raw");
const OUT = path.join(__dirname, "screenshots");

const W = 1080;
const H = 1920;

// Device-skin geometry, measured off the captures rather than assumed.
const SCREEN = { left: 59, top: 55, width: 1080, height: 2424 };
const TRIM_TOP = 140; // status bar + the skin's punch-hole camera
const TRIM_BOTTOM = 70; // the gesture pill

const C = { p900: "#12241d", p700: "#1e4038", accent: "#c1663f", cream: "#f7f4ef" };

/**
 * Chosen and ordered for the store, not for the capture session.
 *
 * Play shows the first two in search results, so attendance and payslips lead:
 * clocking in is the daily action and the payslip is what an employee opens the
 * app for. The two admin frames close, speaking to the buyer rather than the user.
 *
 * Two captures are deliberately unused. 01 is the sign-in screen — a login form
 * sells nothing and Play allows only eight. 07 is the employee notification list,
 * which ends in three identical "Attendance Penalty Applied" rows.
 */
const PLAN = [
  { src: "Screenshot_20260907_150219.png", caption: "Clock in from your phone, or by QR" },
  { src: "Screenshot_20260907_150400.png", caption: "Every payslip, the day it is issued" },
  { src: "Screenshot_20260907_150245.png", caption: "Request leave, track your balance" },
  { src: "Screenshot_20260907_150415.png", caption: "Company news and polls in one place" },
  { src: "Screenshot_20260907_150135.png", caption: "Your whole workplace, in one app" },
  { src: "Screenshot_20260907_150515.png", caption: "Set goals and track your progress" },
  { src: "Screenshot_20260907_150605.png", caption: "Managers see the whole organisation" },
  { src: "Screenshot_20260907_150627.png", caption: "Approve leave, act on reports" },
];

// Layout: caption block, then the device shot filling what is left.
const CAP_BASELINE = 176;
const SHOT_TOP = 258;
const SHOT_BOTTOM = 1860;

const escapeXml = (s) =>
  s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

(async () => {
  fs.mkdirSync(OUT, { recursive: true });

  for (let i = 0; i < PLAN.length; i++) {
    const { src, caption } = PLAN[i];
    const n = String(i + 1).padStart(2, "0");

    const shot = await sharp(path.join(SRC, src))
      .extract(SCREEN)
      .extract({
        left: 0,
        top: TRIM_TOP,
        width: SCREEN.width,
        height: SCREEN.height - TRIM_TOP - TRIM_BOTTOM,
      })
      .toBuffer();

    const meta = await sharp(shot).metadata();
    const shotH = SHOT_BOTTOM - SHOT_TOP;
    const shotW = Math.round((meta.width * shotH) / meta.height);
    const shotX = Math.round((W - shotW) / 2);
    const radius = 26;

    // Round the corners: the skin painted its own rounded corners over the
    // framebuffer, so square corners here would keep those dark wedges.
    const mask = Buffer.from(
      `<svg xmlns="http://www.w3.org/2000/svg" width="${shotW}" height="${shotH}">
         <rect width="${shotW}" height="${shotH}" rx="${radius}" ry="${radius}" fill="#fff"/>
       </svg>`
    );
    const rounded = await sharp(shot)
      .resize(shotW, shotH)
      .composite([{ input: mask, blend: "dest-in" }])
      .png()
      .toBuffer();

    const bg = Buffer.from(
      `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">
         <defs>
           <linearGradient id="g" x1="0" y1="0" x2="0.6" y2="1">
             <stop offset="0" stop-color="${C.p700}"/>
             <stop offset="0.5" stop-color="${C.p900}"/>
             <stop offset="1" stop-color="${C.p900}"/>
           </linearGradient>
         </defs>
         <rect width="${W}" height="${H}" fill="url(#g)"/>
         <rect x="${(W - 72) / 2}" y="${CAP_BASELINE - 96}" width="72" height="4" rx="2" fill="${C.accent}"/>
         <text x="${W / 2}" y="${CAP_BASELINE}" text-anchor="middle"
               font-family="Georgia, serif" font-size="52" fill="${C.cream}"
               >${escapeXml(caption)}</text>
       </svg>`
    );

    const file = path.join(OUT, `${n}.png`);
    // Composite runs late in sharp's pipeline, so a flatten() in the same chain
    // is applied before it and leaves the alpha channel behind. Drop it in a
    // second pass, so what ships has no transparency to resolve at display time.
    const composed = await sharp(bg, { density: 144 })
      .resize(W, H, { fit: "fill" })
      .composite([{ input: rounded, left: shotX, top: SHOT_TOP }])
      .png()
      .toBuffer();
    await sharp(composed)
      .flatten({ background: C.p900 })
      .removeAlpha()
      .png({ compressionLevel: 9 })
      .toFile(file);

    const m = await sharp(file).metadata();
    console.log(
      `${n}.png  ${m.width}x${m.height}  ${m.channels}ch  ` +
        `${(fs.statSync(file).size / 1024).toFixed(0)} KB  ${caption}`
    );
  }
})();
