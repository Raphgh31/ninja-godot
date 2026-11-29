// Images par seconde du jeu JS sur ce PC : Edge (Chromium, profil vierge) en fenêtre (vrai affichage, carte graphique), le ninja court,
// saute et dashe pendant `duree` secondes. Avec --sans-vsync : Chromium sans limite (marge de calcul).
//   node mesure_fps_js.mjs <url> <duree> [--sans-vsync] [--debut <action JS à évaluer>]
import { chromium } from 'playwright';
const [url, duree = '10', ...opts] = process.argv.slice(2);
const libre = opts.includes('--sans-vsync');
const i = opts.indexOf('--debut');
const debut = i >= 0 ? opts[i + 1] : null;
const b = await chromium.launch({ headless: false, channel: process.env.NAVIGATEUR ?? 'msedge', args: libre ? ['--disable-gpu-vsync', '--disable-frame-rate-limit'] : [] });
const p = await b.newPage({ viewport: { width: 1344, height: 756 } });
await p.addInitScript(() => { window.__KAGE_SKIP_INTRO = true; localStorage.clear(); });
await p.goto(url);
await p.waitForFunction(() => window.__kage?.player, null, { timeout: 60000 });
if (!url.includes('#')) {
  // l'aventure : le monde ne se construit qu'au choix d'une aventure
  await p.waitForTimeout(300);
  await p.click('[data-menu="aventure"]');
  await p.waitForTimeout(150);
  await p.click('[data-new]');
  await p.waitForFunction(() => window.__kage?.level?.art && !window.__loading, null, { timeout: 60000 });
  await p.waitForTimeout(2500);   // (fondu d'entrée, carte du chapitre)
  await p.keyboard.press('Space');
}
if (debut) await p.evaluate(debut);
await p.waitForTimeout(1500);
await p.evaluate(() => {
  const m = (window.__mesure = { n: 0, pire: 0, t0: performance.now(), last: performance.now() });
  const f = (now) => { m.pire = Math.max(m.pire, now - m.last); m.last = now; m.n++; requestAnimationFrame(f); };
  requestAnimationFrame(f);
});
// parcours : droite 4 s, gauche 4 s, sauts toutes les 1,3 s, dash toutes les 2,9 s, sprint par moments
const t0 = Date.now();
let sens = 'ArrowRight';
await p.keyboard.down(sens);
while (Date.now() - t0 < +duree * 1000) {
  const t = (Date.now() - t0) / 1000;
  const voulu = t % 8 < 4 ? 'ArrowRight' : 'ArrowLeft';
  if (voulu !== sens) { await p.keyboard.up(sens); sens = voulu; await p.keyboard.down(sens); }
  if (t % 1.3 < 0.1) { await p.keyboard.down('Space'); await p.waitForTimeout(200); await p.keyboard.up('Space'); }
  if (t % 3.7 > 2) await p.keyboard.down('ShiftLeft'); else await p.keyboard.up('ShiftLeft');
  await p.waitForTimeout(50);
}
const r = await p.evaluate(() => { const m = window.__mesure; return { fps: (m.n * 1000) / (performance.now() - m.t0), pire: m.pire, jeu: window.__kage.perf.fps }; });
console.log(`MESURE JS images/s=${r.fps.toFixed(1)} pire_image=${r.pire.toFixed(1)}ms vsync=${libre ? 'non' : 'oui'} (compteur du jeu : ${r.jeu.toFixed(1)})`);
await b.close();
