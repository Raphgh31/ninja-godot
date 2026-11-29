// Parcours de la zone 1 du Potager dans le VRAI jeu JS (Level('potager') + Player, dans le navigateur, servi par
// `npx vite` du clone) : écrit tests/traces_parcours_js.json.
//   node tests/parcours_js.mjs
import { chromium } from '../tools/export_potager/node_modules/playwright/index.mjs';
import { readFileSync, writeFileSync } from 'node:fs';
const cfg = JSON.parse(readFileSync(new URL('./parcours.json', import.meta.url), 'utf8'));
const b = await chromium.launch();
const p = await b.newPage();
p.on('pageerror', (e) => console.log('ERREUR PAGE', e.message));
await p.goto('http://127.0.0.1:5173/export-godot/vide.html');
const out = await p.evaluate(async (cfg) => {
  const { Level } = await import('/src/game/level.js');
  const { Player } = await import('/src/game/player.js');
  const meta = await (await fetch('/characters/kage/kage.json')).json();
  const res = {};
  for (const [nom, pl] of Object.entries(cfg.pilotes)) {
    const level = new Level('potager');
    const k = new Player(meta, level);
    const tr = [[k.x, k.y, k.state]];
    let tenu = 0;
    for (let t = 0; t < pl.ticks && k.x < cfg.x_max; t++) {
      const held = new Set([pl.sens]), pressed = new Set(t === 0 ? [pl.sens] : []);
      if (pl.sprint) { held.add('sprint'); if (t === 0) pressed.add('sprint'); }
      if (pl.reflexe) {
        const S = (x, y) => level.solid(Math.floor(x / 16), Math.floor(y / 16));
        const mur = S(k.x + 12, k.y - 1) || S(k.x + 12, k.y - 17), trou = !S(k.x + 14, k.y) && !level.ledge(Math.floor((k.x + 14) / 16), Math.floor(k.y / 16));
        if (k.onGround && tenu <= 0 && (mur || trou)) { pressed.add('jump'); tenu = 30; }
        if (tenu-- > 0) held.add('jump');
      } else {
        if (t % pl.periode === 0) pressed.add('jump');
        if (t % pl.periode < pl.tenue) held.add('jump');
        if (pl.dash && t % pl.dash === 7) pressed.add('dash_right');
      }
      k.update(1 / 120, { isHeld: (a) => held.has(a), wasPressed: (a) => pressed.has(a) });
      tr.push([k.x, k.y, k.state]);
    }
    res[nom] = tr;
  }
  return res;
}, cfg);
writeFileSync(new URL('./traces_parcours_js.json', import.meta.url), JSON.stringify(out));
console.log('parcours JS :', Object.entries(out).map(([n, t]) => `${n} ${t.length} pas → x ${t[t.length - 1][0].toFixed(0)}`).join(' ; '));
await b.close();
