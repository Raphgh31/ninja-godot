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
const donnees = {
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
