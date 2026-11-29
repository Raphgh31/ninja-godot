// Sonde : quels calques le jeu JS affiche-t-il (taille, position), pour photographier au pixel de jeu près.
import { chromium } from 'playwright';
const url = process.argv[2] ?? 'http://127.0.0.1:5173/#terrain';
const b = await chromium.launch();
const p = await b.newPage({ viewport: { width: 1344, height: 756 } });
await p.addInitScript(() => { window.__KAGE_SKIP_INTRO = true; });
p.on('pageerror', (e) => console.log('ERREUR PAGE', e.message));
await p.goto(url);
await p.waitForFunction(() => window.__kage?.player, null, { timeout: 60000 });
await p.waitForTimeout(1500);
console.log(JSON.stringify(await p.evaluate(() => ({
  view: window.__kage.view(), state: window.__kage.player.state, x: window.__kage.player.x, y: window.__kage.player.y,
  calques: [...document.querySelectorAll('canvas')].map((c) => {
    const r = c.getBoundingClientRect();
    return { cls: c.className, id: c.id, w: c.width, h: c.height, css: [Math.round(r.x), Math.round(r.y), Math.round(r.width), Math.round(r.height)], vis: getComputedStyle(c).display !== 'none' && getComputedStyle(c).visibility !== 'hidden' };
  }),
})), null, 1));
await b.close();
