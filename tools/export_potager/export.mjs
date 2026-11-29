// Export du décor du Potager depuis le jeu JS (relançable à chaque changement du décor JS).
//   1. dans le clone : `npx vite --port 5173` (la page export-godot/ y est servie, non suivie par Git) ;
//   2. ici : `node export.mjs [zone] [marge]` → ninja-godot/assets/potager/<zone>/ (PNG + potager.json).
// La page vit dans C:\Jeux\ninja-video-game\export-godot\ ; sa copie de référence est dans ce dossier (page/).
import { chromium } from 'playwright';
import { mkdirSync, writeFileSync, copyFileSync, existsSync } from 'node:fs';
const [zone = '01', marge = '1'] = process.argv.slice(2);
const CLONE = 'C:/Jeux/ninja-video-game/export-godot/';
const ICI = new URL('./page/', import.meta.url);
// la page est gardée dans ninja-godot (page/) et recopiée dans le clone (dossier exclu de Git)
mkdirSync(CLONE, { recursive: true });
for (const f of ['export.html', 'export.js']) if (existsSync(new URL(f, ICI))) copyFileSync(new URL(f, ICI), CLONE + f);
const out = new URL(`../../assets/potager/${zone}/`, import.meta.url);
mkdirSync(out, { recursive: true });
const b = await chromium.launch();
const p = await b.newPage();
p.on('pageerror', (e) => console.log('ERREUR PAGE', e.message));
await p.goto(`http://127.0.0.1:5173/export-godot/export.html?zone=${zone}&marge=${marge}`);
await p.waitForFunction(() => window.__export, null, { timeout: 120000 });
const { donnees, images } = await p.evaluate(() => window.__export);
for (const [nom, url] of Object.entries(images)) writeFileSync(new URL(nom + '.png', out), Buffer.from(url.split(',')[1], 'base64'));
writeFileSync(new URL('potager.json', out), JSON.stringify(donnees, null, 1));
const z = donnees.zones.find((zz) => zz.id === zone);
console.log(`zone ${zone} « ${z.name} » : cases ${z.x0}–${z.x1} ; ${Object.keys(images).length} images, ${donnees.tranches.length} tranches ; peint en ${donnees.ms} ms (décor complet du chapitre : ${donnees.buildMs} ms)`);
await b.close();
