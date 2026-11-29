// Photographie l'image interne du jeu JS (canvas #game, 448×252, 1 pixel de jeu = 1 pixel d'image),
// ninja posé à x (px) au sol, caméra posée comme snapCamera de main.js. Le serveur `npm run dev` doit tourner.
//   node capture_js.mjs <url> <sortie.png> [x …]   → <sortie>_<x>.png pour chaque x (ou <sortie>.png sans x)
import { chromium } from 'playwright';
import { writeFileSync } from 'node:fs';
const [url, sortie, ...xs] = process.argv.slice(2);
const b = await chromium.launch();
const p = await b.newPage({ viewport: { width: 1344, height: 756 } });
await p.addInitScript(() => { window.__KAGE_SKIP_INTRO = true; localStorage.clear(); });
await p.goto(url);
await p.waitForFunction(() => window.__kage?.player, null, { timeout: 60000 });
await p.waitForTimeout(1500);
for (const x of xs.length ? xs : [null]) {
  const png = await p.evaluate(async (x) => {
    const k = window.__kage, pl = k.player, v = k.view();
    k.step(0);                                    // (le temps réel est suspendu)
    if (x != null) { pl.x = +x; pl.vx = 0; pl.vy = 0; }
    pl.setState('idle');
    const l = k.level;
    k.camera.x = Math.min(Math.max(pl.x - v.w * 0.42, 0), l.width - v.w);
    k.camera.y = Math.min(Math.max(pl.y - v.h * 0.86, 0), l.height - v.h);
    k.step(1);
    await new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r)));
    return document.getElementById('game').toDataURL('image/png');
  }, x);
  const f = x != null ? `${sortie}_${x}.png` : `${sortie}.png`;
  writeFileSync(f, Buffer.from(png.split(',')[1], 'base64'));
  console.log('capture', f);
}
await b.close();
