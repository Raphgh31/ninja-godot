// Export du Potager pour ninja-godot (fichier NON suivi par Git). Fait tourner le vrai code de peinture du jeu
// (Level, PotagerArt : World + Backdrop) et rend, au pixel de jeu près (1 pixel de jeu = 1 pixel d'image) :
//   - la carte (lignes de texte), les zones, le départ ;
//   - les tranches « back » et « front » de World (512 px, lumière cuite) sur la zone demandée + une tranche de marge ;
//   - la colline au loin (terraces_bg) si elle touche ces tranches ;
//   - le ciel, les plans du paysage (far, mid, foot, village, near, fore) et leurs coefficients, les nuages,
//     les cheminées du village, la caisse.
// Résultat : window.__export = { donnees, images: { nom: dataURL } }.
import { Level } from '/src/game/level.js';
import * as C from '/src/game/potager/palette.js';
import { Lights } from '/src/game/daylight.js';
import { paintMoon } from '/src/game/intro.js';

const params = new URLSearchParams(location.search);
const zoneId = params.get('zone') ?? '01';
const marge = +(params.get('marge') ?? 1);
const CHUNK = 512;
const images = {};
const png = (nom, c) => { images[nom] = c.toDataURL('image/png'); return nom + '.png'; };
const t0 = performance.now();

const level = new Level('potager');
const art = level.art, world = art.world, bd = art.backdrop;
const zone = level.zones.find((z) => z.id === zoneId);
const i0 = Math.max(0, Math.floor(zone.px0 / CHUNK) - marge), i1 = Math.min(world.n - 1, Math.floor((zone.px1 - 1) / CHUNK) + marge);
const tranches = [];
for (let i = i0; i <= i1; i++) {
  world.ensure(i);
  tranches.push({ i, x: i * CHUNK, back: png(`back_${i}`, world.back[i]), front: world.frontEmpty[i] ? null : png(`front_${i}`, world.front[i]) });
}
const collines = world.hills.filter((h) => h.x0 < (i1 + 1) * CHUNK && h.x0 + h.c.width > i0 * CHUNK)
  .map((h, k) => ({ x: h.x0, image: png(`colline_${k}`, h.c) }));
// le ciel (4 colonnes, étiré sur la largeur) pour une image de 252 px de haut
const dummy = document.createElement('canvas').getContext('2d');
bd.drawSkyOnly(dummy, { x: 0, y: 0 }, 448, 252);
const plans = {};
for (const nom of ['far', 'mid', 'foot', 'village', 'near']) {
  const s = bd[nom];
  plans[nom] = { image: png(`plan_${nom}`, s.img), W: s.W, ...s.plane };
}
plans.fore = { image: png('plan_fore', bd.fore.img), W: bd.fore.W, fx: 1.22, h: 70 };
const nuages = bd.clouds.map((c, k) => ({ image: png(`nuage_${k}`, c.img), x: c.x, y: c.y, dy: c.dy ?? 0, speed: c.speed, f: c.f, high: c.high, w: c.img.width }));
// la lumière (daylight.js) : rais du soleil (peints à basse définition), lune, étoiles, poussières, brumes, sources
const boite = document.createElement('div'), jeu = document.createElement('canvas');
boite.append(jeu); document.body.append(boite);
const L = new Lights(jeu);
const rais = L.raysOf(L.theme(level), 448, 252);
const lune = paintMoon(13);
const lumiere = {
  rais: png('rais', rais), lune: png('lune', lune.c), lune_o: lune.o,
  etoiles: L.stars, poussieres: L.motes, brumes: L.mists,
  // sources de lumière (lightSources de main.js) : lanternes de sauvegarde, lanternes de pierre, échoppes, ryō
  checkpoints: level.checkpoints.map((c) => ({ x: c.x, y: c.y })),
  sources_fixes: (level.props ?? []).flatMap((p) => p.type === 'lantern_stone' ? [{ x: p.x * 16 + 8, y: p.y * 16 - 22, k: 0.8, r: 0.8 }]
    : p.type === 'stall' ? [{ x: p.x * 16 + 8 - 34, y: p.y * 16 - 40, k: 0.75, r: 0.8 }, { x: p.x * 16 + 8 + 36, y: p.y * 16 - 40, k: 0.75, r: 0.8 }] : []),
  coins: level.coins.map((c) => ({ x: c.x, y: c.y })),
  // fumée des fermes (live.js, Live.drawBehind : X = h.x * TILE + 8 + 30, Y = h.y * TILE - 6 - 30 - 40) ; écart voulu par Raph :
  // pour une ferme lointaine (far), la cheminée est 30 px plus à gauche (le JS fait sortir la fumée à côté)
  maisons: (level.props ?? []).filter((p) => p.type === 'house').map((p) => ({ x: p.x * 16 + 8 + (p.far ? 0 : 30), y: p.y * 16 - 6 - 30 - 40 })),
};
const donnees = {
  lumiere,
  source: 'ninja-video-game, src/game/chapters/potager.js (Level, PotagerArt)',
  zone: zoneId, zones: level.zones.map(({ id, name, x0, x1 }) => ({ id, name, x0, x1 })),
  map: level.rows, spawn: level.spawn, w: level.w, h: level.h,
  crates: [...level.crates.values()].map((c) => ({ tx: c.tx, ty: c.ty })), caisse: png('caisse', art.crate),
  tranche: CHUNK, tranches, collines,
  ciel: png('ciel', bd.sky), plans, nuages, fumees: bd.village.smoke ?? [],
  constantes: { GROUND_ROW: 19, GROUND_AT: 0.86, haie: C.HEDGE[0], oiseaux: '#4a5468', fumee: '#f1f3ef' },
  ms: Math.round(performance.now() - t0), buildMs: art.buildMs,
};
window.__export = { donnees, images };
document.body.textContent = `export prêt : ${Object.keys(images).length} images en ${donnees.ms} ms`;
