// Compare les parcours de la zone 1 (traces_parcours_js.json / traces_parcours_godot.json) : distance, morts,
// écart de position pas par pas, états différents. Code de sortie 1 si un écart > 1 px ou un état différent.
import { readFileSync, writeFileSync } from 'node:fs';
const js = JSON.parse(readFileSync(new URL('./traces_parcours_js.json', import.meta.url), 'utf8'));
const gd = JSON.parse(readFileSync(new URL('./traces_parcours_godot.json', import.meta.url), 'utf8'));
let md = '| Pilote | pas | x final JS | x final Godot | morts JS / Godot | écart max (px) | états différents |\n|---|---:|---:|---:|---:|---:|---:|\n';
let ko = false;
for (const nom of Object.keys(js)) {
  const a = js[nom], b = gd[nom], n = Math.min(a.length, b.length);
  let m = 0, e = 0;
  for (let i = 0; i < n; i++) { m = Math.max(m, Math.abs(a[i][0] - b[i][0]), Math.abs(a[i][1] - b[i][1])); if (a[i][2] !== b[i][2]) e++; }
  const morts = (t) => t.filter((p, i) => i > 0 && p[2] === 'death' && t[i - 1][2] !== 'death').length;
  if (m > 1 || e > 0 || a.length !== b.length) ko = true;
  md += `| ${nom} | ${a.length}${a.length !== b.length ? ' / ' + b.length : ''} | ${a[a.length - 1][0].toFixed(1)} | ${b[b.length - 1][0].toFixed(1)} | ${morts(a)} / ${morts(b)} | ${m.toExponential(1)} | ${e} |\n`;
}
writeFileSync(new URL('./comparaison_parcours.md', import.meta.url), md);
console.log(md);
process.exit(ko ? 1 : 0);
