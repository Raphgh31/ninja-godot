// Rejoue tests/scenarios.json dans le VRAI code du jeu JS (player.js + level.js, carte TERRAIN), sans navigateur,
// et écrit les trajectoires (x, y, état, au pas près) dans tests/traces_js.json.
//   node tests/mesure_js.mjs
import { readFileSync, writeFileSync } from 'node:fs';
const JS = 'C:/Jeux/ninja-video-game/';
const { Level } = await import('file:///' + JS + 'src/game/level.js');
const { Player } = await import('file:///' + JS + 'src/game/player.js');
const meta = JSON.parse(readFileSync(JS + 'assets/characters/kage/kage.json', 'utf8'));
const { scenarios } = JSON.parse(readFileSync(new URL('./scenarios.json', import.meta.url), 'utf8'));

const out = {};
for (const [nom, sc] of Object.entries(scenarios)) {
  const level = new Level('terrain');
  const p = new Player(meta, level);
  p.canParry = true;   // (comme la salle Godot : la parade s'y essaie)
  if (sc.start) { p.x = sc.start.x; p.y = sc.start.y; p.fallFrom = p.y; p.airY0 = p.y; }
  const trace = [[p.x, p.y, p.state]];
  for (const seg of sc.segments) {
    for (let i = 0; i < seg.ticks; i++) {
      const held = new Set(seg.hold ?? []), pressed = new Set(i === 0 ? seg.press ?? [] : []);
      p.update(1 / 120, { isHeld: (a) => held.has(a), wasPressed: (a) => pressed.has(a) });
      trace.push([p.x, p.y, p.state]);
    }
  }
  out[nom] = trace;
}
writeFileSync(new URL('./traces_js.json', import.meta.url), JSON.stringify(out));
console.log('traces JS :', Object.keys(out).length, 'scénarios');
