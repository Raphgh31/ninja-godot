// Photographie l'image du jeu JS au pixel de jeu près (448×252) : le paysage (calque .bg-layer, à la résolution
// de l'écran, ramené au pixel de jeu) puis l'image du jeu (#game). Ninja posé à x (px) sur le sol de sa colonne,
// caméra posée comme snapCamera de main.js (arrondie au pixel), horloge du monde à 1/120 s.
// Le serveur `npx vite` du clone doit tourner.
//   node capture_js.mjs <url> <sortie> [--midi] [--lumiere] [x …]   → <sortie>_<x>.png
//   --midi : le cycle du jour à midi (DayCycle.set('midi')) ; --lumiere : ajoute les calques de lumière
//   (sinon ils sont exclus : la lumière est l'étape 3).
import { chromium } from 'playwright';
import { writeFileSync } from 'node:fs';
const args = process.argv.slice(2);
const [url, sortie] = args;
const midi = args.includes('--midi'), lumiere = args.includes('--lumiere'), lanterne = args.includes('--lanterne');
const ih = args.indexOf('--heure'), heure = ih >= 0 ? args[ih + 1] : (midi ? 'midi' : null);
const xs = args.slice(2).filter((a, i, l) => !a.startsWith('--') && l[i - 1] !== '--heure');
const b = await chromium.launch();
const p = await b.newPage({ viewport: { width: 1344, height: 756 } });
await p.addInitScript(() => { window.__KAGE_SKIP_INTRO = true; localStorage.clear(); });
p.on('pageerror', (e) => console.log('ERREUR PAGE', e.message));
await p.goto(url);
await p.waitForFunction(() => window.__kage?.player, null, { timeout: 60000 });
if (!url.includes('#')) {
  // l'aventure (adresse sans ancre) : le monde ne se construit qu'au choix d'une aventure (comme tools/capture.cjs)
  await p.waitForTimeout(300);
  await p.click('[data-menu="aventure"]');
  await p.waitForTimeout(150);
  await p.click('[data-new]');
  await p.waitForFunction(() => window.__kage?.level?.art && !window.__loading, null, { timeout: 60000 });
}
await p.waitForTimeout(1500);
for (const x of xs.length ? xs : [null]) {
  const png = await p.evaluate(async ({ x, heure, lumiere, lanterne }) => {
    const k = window.__kage, pl = k.player, v = k.view(), l = k.level;
    k.step(0);                                    // (le temps réel est suspendu)
    if (heure) k.cycle.set(heure === 'jour' ? 'midi' : heure);
    if (lanterne) for (const c of k.level.checkpoints) c.lit = true;
    if (x != null) {
      pl.x = +x; pl.vx = 0; pl.vy = 0;
      const tx = Math.floor(pl.x / 16);
      for (let ty = 0; ty < l.h; ty++) if (l.solid(tx, ty) || l.ledge(tx, ty)) { pl.y = ty * 16; break; }
      pl.fallFrom = pl.y;
    }
    pl.setState('idle');
    k.camera.x = Math.round(Math.min(Math.max(pl.x - v.w * 0.42, 0), l.width - v.w));
    k.camera.y = Math.min(Math.max(pl.y - v.h * 0.86, 0), l.height - v.h);
    l.time = 0;
    k.step(1);
    pl.onGround = true;
    await new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r)));
    const out = document.createElement('canvas');
    out.width = v.w; out.height = v.h;
    const g = out.getContext('2d');
    g.imageSmoothingEnabled = false;
    const bg = document.querySelector('.bg-layer');
    if (bg && getComputedStyle(bg).display !== 'none' && bg.width > 0) g.drawImage(bg, 0, 0, v.w, v.h);
    g.drawImage(document.getElementById('game'), 0, 0, v.w, v.h);   // (#game peut être à ×GK)
    if (lumiere) {
      for (const [sel, mode] of [['.grade-layer', 'multiply'], ['.light-layer', 'screen']]) {
        const c = document.querySelector(sel);
        if (c && !c.hidden && c.width > 0) { g.globalCompositeOperation = mode; g.drawImage(c, 0, 0, v.w, v.h); }
      }
      g.globalCompositeOperation = 'source-over';
      // la vignette (CSS : radial-gradient(ellipse 75% 70% at 50% 48%, transparent 58%, rgba(14,12,34,.26) 100%))
      const vig = document.querySelector('.vignette');
      if (vig && !vig.hidden) {
        g.save(); g.translate(v.w * 0.5, v.h * 0.48); g.scale(1, (0.7 * v.h) / (0.75 * v.w));
        const r = 0.75 * v.w, gr = g.createRadialGradient(0, 0, 0, 0, 0, r);
        gr.addColorStop(0.58, 'rgba(14,12,34,0)'); gr.addColorStop(1, 'rgba(14,12,34,0.26)');
        g.fillStyle = gr; g.fillRect(-r * 2, -r * 2, r * 4, r * 4); g.restore();
      }
    }
    const ll = document.querySelector('.light-layer');
    return { url: out.toDataURL('image/png'), x: pl.x, y: pl.y, cam: [k.camera.x, k.camera.y], t: l.time, bgK: bg ? bg.width / v.w : 0, cycle: k.cycle.t, lumiereVisible: ll ? !ll.hidden : false, lumiereTaille: ll ? [ll.width, ll.height] : null };
  }, { x, heure, lumiere, lanterne });
  const f = x != null ? `${sortie}_${x}.png` : `${sortie}.png`;
  writeFileSync(f, Buffer.from(png.url.split(',')[1], 'base64'));
  console.log(`capture ${f} : heure ${png.cycle?.toFixed(3)}, calque de lumière ${png.lumiereVisible ? png.lumiereTaille.join('×') : 'caché'} ; ninja (${png.x}, ${png.y}), caméra (${png.cam.map((c) => c.toFixed(2)).join(', ')}), temps ${png.t.toFixed(4)}, paysage ×${png.bgK}`);
}
await b.close();
