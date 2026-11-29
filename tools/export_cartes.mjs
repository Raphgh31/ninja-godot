// Exporte les cartes du jeu JS (src/game/maps.js) en JSON pour Godot : assets/niveaux/<id>.json.
//   node tools/export_cartes.mjs [terrain …]     (par défaut : terrain)
import { mkdirSync, writeFileSync } from 'node:fs';
const { LEVELS } = await import('file:///C:/Jeux/ninja-video-game/src/game/maps.js');
const ids = process.argv.slice(2).length ? process.argv.slice(2) : ['terrain'];
const dir = new URL('../assets/niveaux/', import.meta.url);
mkdirSync(dir, { recursive: true });
for (const id of ids) {
  const def = LEVELS[id];
  if (!def) { console.error('carte inconnue :', id); process.exit(1); }
  const out = { id, name: def.name, map: def.map, zones: def.zones ?? [] };
  writeFileSync(new URL(`${id}.json`, dir), JSON.stringify(out, null, 1));
  console.log(`${id} : ${def.map[0].length}×${def.map.length} cases`);
}
