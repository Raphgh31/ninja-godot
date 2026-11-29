// Compare les trajectoires du jeu JS et de Godot (traces_js.json, traces_godot.json) : mesures et écarts.
//   node tests/comparer.mjs        → tableau Markdown dans tests/comparaison.md, et code de sortie 1 si un écart > 1 px
import { readFileSync, writeFileSync } from 'node:fs';
const js = JSON.parse(readFileSync(new URL('./traces_js.json', import.meta.url), 'utf8'));
const gd = JSON.parse(readFileSync(new URL('./traces_godot.json', import.meta.url), 'utf8'));
const SOL = 192;

const premier = (t, f, from = 0) => { for (let i = from; i < t.length; i++) if (f(t[i], i)) return i; return -1; };
const hauteur = (t, from = 0) => t[from][1] - Math.min(...t.slice(from).map((p) => p[1]));
const atterrit = (t, from) => premier(t, (p, i) => i > from && p[2] === 'land', from);
const MESURES = [
  ['Saut plein : hauteur (px)', 'saut_plein', (t) => hauteur(t)],
  ['Saut plein : durée en l\'air (s)', 'saut_plein', (t) => atterrit(t, 0) / 120],
  ['Saut coupé (6 pas) : hauteur (px)', 'saut_coupe', (t) => hauteur(t)],
  ['Saut en course : distance (px)', 'saut_course', (t) => t[atterrit(t, 90)][0] - t[90][0]],
  ['Saut en sprint : distance (px)', 'saut_sprint', (t) => t[atterrit(t, 90)][0] - t[90][0]],
  ['Dash au sol : distance (px)', 'dash', (t) => t[premier(t, (p, i) => i > 0 && p[2] !== 'dash')][0] - t[0][0]],
  ['Dash au sol : durée (s)', 'dash', (t) => premier(t, (p, i) => i > 0 && p[2] !== 'dash') / 120],
  ['Dash en l\'air : distance (px)', 'dash_air', (t) => t[premier(t, (p, i) => i > 30 && p[2] !== 'dash')][0] - t[30][0]],
  ['Glissade : distance (px)', 'glissade', (t) => { const a = premier(t, (p) => p[2] === 'slide'); const b = premier(t, (p, i) => i > a && p[2] !== 'slide'); return t[b][0] - t[a][0]; }],
  ['Glissade : durée (s)', 'glissade', (t) => { const a = premier(t, (p) => p[2] === 'slide'); return (premier(t, (p, i) => i > a && p[2] !== 'slide') - a) / 120; }],
  ['Glissade murale : début (pas)', 'saut_mural', (t) => premier(t, (p) => p[2] === 'wall_slide')],
  ['Saut mural : recul à 0,3 s (px)', 'saut_mural', (t) => { const a = premier(t, (p) => p[2] === 'wall_jump'); return t[a][0] - t[a + 36][0]; }],
  ['Saut mural : hauteur gagnée (px)', 'saut_mural', (t) => hauteur(t, premier(t, (p) => p[2] === 'wall_jump'))],
  ['Salto : hauteur max (px)', 'salto', (t) => SOL - Math.min(...t.map((p) => p[1]))],
  ['Salto : durée en l\'air (s)', 'salto', (t) => atterrit(t, 0) / 120],
  ['Salto : distance (px)', 'salto', (t) => t[atterrit(t, 0)][0] - t[0][0]],
  ['Salto arrière : distance (px)', 'salto_arriere', (t) => t[atterrit(t, 0)][0] - t[0][0]],
  ['Coup du salto : départ (pas)', 'coup_salto', (t) => premier(t, (p) => p[2] === 'flip_attack')],
  ['Coup du salto : réception (pas)', 'coup_salto', (t) => atterrit(t, 30)],
  ['Sabre au sol : fente (px)', 'sabre_sol', (t) => t[t.length - 1][0] - t[0][0]],
  ['Sabre au sol : durée (s)', 'sabre_sol', (t) => premier(t, (p, i) => i > 0 && p[2] !== 'attack') / 120],
  ['Sabre en l\'air : réception (pas)', 'sabre_air', (t) => atterrit(t, 0)],
  ['Coup de pied : glissé (px)', 'coup_de_pied', (t) => { const a = premier(t, (p) => p[2] === 'kick'); const b = premier(t, (p, i) => i > a && p[2] !== 'kick'); return t[b][0] - t[a][0]; }],
  ['Coup de pied sauté : réception (pas)', 'pied_saute', (t) => atterrit(t, 0)],
  ['Dérapage : distance (px)', 'derapage', (t) => { const a = premier(t, (p) => p[2] === 'skid'); const b = premier(t, (p, i) => i > a && p[2] !== 'skid'); return t[b][0] - t[a][0]; }],
  ['Sprint 10 s : distance (px)', 'sprint_long', (t) => t[t.length - 1][0] - t[0][0]],
  ['Sprint 10 s : passage à la marche (pas)', 'sprint_long', (t) => premier(t, (p) => p[2] === 'walk')],
  ['Parade : durée (s)', 'parade', (t) => premier(t, (p, i) => i > 0 && p[2] !== 'parry') / 120],
];

// écart maximal de position, pas par pas, sur tous les scénarios, et états différents
let ecartMax = 0, etats = 0, pas = 0;
const parSc = {};
for (const nom of Object.keys(js)) {
  const a = js[nom], b = gd[nom];
  let m = 0, e = 0;
  for (let i = 0; i < a.length; i++) {
    m = Math.max(m, Math.abs(a[i][0] - b[i][0]), Math.abs(a[i][1] - b[i][1]));
    if (a[i][2] !== b[i][2]) e++;
  }
  parSc[nom] = { m, e, n: a.length };
  ecartMax = Math.max(ecartMax, m); etats += e; pas += a.length;
}
const f = (v) => (Number.isInteger(v) ? String(v) : v.toFixed(2));
let md = '| Mesure | JS | Godot | Écart |\n|---|---:|---:|---:|\n';
let pire = 0;
for (const [lib, sc, fn] of MESURES) {
  const a = fn(js[sc]), b = fn(gd[sc]);
  pire = Math.max(pire, Math.abs(a - b));
  md += `| ${lib} | ${f(a)} | ${f(b)} | ${f(Math.abs(a - b))} |\n`;
}
md += `\nPas par pas, sur ${Object.keys(js).length} scénarios (${pas} pas) : écart de position maximal **${ecartMax.toExponential(2)} px**, états différents : **${etats}**.\n`;
md += '\n| Scénario | pas | écart max (px) | états différents |\n|---|---:|---:|---:|\n';
for (const [n, r] of Object.entries(parSc)) md += `| ${n} | ${r.n} | ${r.m.toExponential(1)} | ${r.e} |\n`;
writeFileSync(new URL('./comparaison.md', import.meta.url), md);
console.log(md);
process.exit(ecartMax > 1 || etats > 0 ? 1 : 0);
