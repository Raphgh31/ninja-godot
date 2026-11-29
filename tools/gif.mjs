// Planche ANIMÉE (GIF) : plusieurs suites d'images (dossiers 000.png, 001.png… enregistrés par `-- --gif`) côte à côte,
// avec leur étiquette, agrandies ×k (pixels nets). Sans dépendance : PNG lu avec zlib de Node, GIF écrit à la main
// (une palette de 256 couleurs pour toute l'animation, la plus fréquente ; pas de tramage : pixels nets).
//   node tools\gif.mjs <sortie.gif> <k> <colonnes> <x,y,l,h | -> <centièmes de s par image> <étiquette>=<dossier> …
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';

function lirePng(fichier) {
  const b = fs.readFileSync(fichier);
  let p = 8, w = 0, h = 0, type = 0, idat = [];
  while (p < b.length) {
    const n = b.readUInt32BE(p), t = b.toString('ascii', p + 4, p + 8), d = b.subarray(p + 8, p + 8 + n);
    if (t === 'IHDR') { w = d.readUInt32BE(0); h = d.readUInt32BE(4); type = d[9]; if (d[8] !== 8 || d[12]) throw new Error('PNG non pris en charge'); }
    if (t === 'IDAT') idat.push(d);
    p += 12 + n;
  }
  const bpp = type === 6 ? 4 : type === 2 ? 3 : 0;
  if (!bpp) throw new Error('PNG : RGB ou RGBA attendu');
  const raw = zlib.inflateSync(Buffer.concat(idat)), ligne = w * bpp, px = Buffer.alloc(w * h * 4);
  let prev = Buffer.alloc(ligne), cur = Buffer.alloc(ligne);
  for (let y = 0; y < h; y++) {
    const f = raw[y * (ligne + 1)], s = raw.subarray(y * (ligne + 1) + 1, (y + 1) * (ligne + 1));
    for (let i = 0; i < ligne; i++) {
      const a = i >= bpp ? cur[i - bpp] : 0, u = prev[i], c = i >= bpp ? prev[i - bpp] : 0;
      let v = s[i];
      if (f === 1) v += a; else if (f === 2) v += u; else if (f === 3) v += (a + u) >> 1;
      else if (f === 4) { const q = a + u - c, pa = Math.abs(q - a), pb = Math.abs(q - u), pc = Math.abs(q - c); v += pa <= pb && pa <= pc ? a : pb <= pc ? u : c; }
      cur[i] = v & 255;
    }
    for (let x = 0; x < w; x++) for (let k = 0; k < 4; k++) px[(y * w + x) * 4 + k] = k < 3 || bpp === 4 ? cur[x * bpp + k] : 255;
    [prev, cur] = [cur, prev];
  }
  return { w, h, px };
}

// lettres de 3 × 5 (comme tools/planche.gd), agrandies ×2
const L = {
  A: '010101111101101', B: '110101110101110', C: '011100100100011', D: '110101101101110', E: '111100110100111', F: '111100110100100',
  G: '011100101101011', H: '101101111101101', I: '111010010010111', J: '001001001101010', K: '101101110101101', L: '100100100100111',
  M: '101111111101101', N: '110101101101101', O: '010101101101010', P: '110101110100100', Q: '010101101110011', R: '110101110101101',
  S: '011100010001110', T: '111010010010010', U: '101101101101111', V: '101101101101010', W: '101101111111101', X: '101101010101101',
  Y: '101101010010010', Z: '111001010100111', 0: '111101101101111', 1: '010110010010111', 2: '111001111100111', 3: '111001111001111',
  4: '101101111001001', 5: '111100111001111', 6: '111100111101111', 7: '111001001001001', 8: '111101111101111', 9: '111101111001111',
  ' ': '000000000000000', '-': '000000111000000', '.': '000000000000010', ':': '000010000010000', '(': '010100100100010', ')': '010001001001010',
};

const [sortie, kS, colsS, zoneS, csS, ...items] = process.argv.slice(2);
const k = +kS, cols = +colsS, cs = +csS;
const suites = items.map((it) => { const [e, d] = it.split('='); return { e, d, f: fs.readdirSync(d).filter((n) => n.endsWith('.png')).sort() }; });
const n = Math.min(...suites.map((s) => s.f.length));
const premier = lirePng(path.join(suites[0].d, suites[0].f[0]));
const zone = zoneS === '-' ? [0, 0, premier.w, premier.h] : zoneS.split(',').map(Number);
const lw = zone[2] * k, lh = zone[3] * k, marge = 6, bande = 16, lignes = Math.ceil(suites.length / cols);
const W = cols * (lw + marge) + marge, H = lignes * (lh + bande + marge) + marge;

function composer(i) {
  const out = Buffer.alloc(W * H * 4);
  for (let p = 0; p < W * H; p++) { out[p * 4] = 0x0d; out[p * 4 + 1] = 0x0e; out[p * 4 + 2] = 0x13; out[p * 4 + 3] = 255; }
  suites.forEach((s, j) => {
    const img = lirePng(path.join(s.d, s.f[i]));
    const x0 = marge + (j % cols) * (lw + marge), y0 = marge + Math.floor(j / cols) * (lh + bande + marge) + bande;
    for (let y = 0; y < lh; y++) for (let x = 0; x < lw; x++) {
      const sx = zone[0] + Math.floor(x / k), sy = zone[1] + Math.floor(y / k), a = (sy * img.w + sx) * 4, b = ((y0 + y) * W + x0 + x) * 4;
      out[b] = img.px[a]; out[b + 1] = img.px[a + 1]; out[b + 2] = img.px[a + 2];
    }
    const t = s.e.toUpperCase();
    for (let c = 0; c < t.length; c++) {
      const g = L[t[c]] ?? L[' '];
      for (let q = 0; q < 15; q++) if (g[q] === '1') for (let dy = 0; dy < 2; dy++) for (let dx = 0; dx < 2; dx++) {
        const b = ((y0 - bande + 2 + Math.floor(q / 3) * 2 + dy) * W + x0 + c * 8 + (q % 3) * 2 + dx) * 4;
        out[b] = 0xe8; out[b + 1] = 0xe2; out[b + 2] = 0xd0;
      }
    }
  });
  return out;
}

// palette : les 256 teintes (sur 5 bits par canal) les plus fréquentes de quelques images, moyennées
const images = [];
for (let i = 0; i < n; i++) images.push(composer(i));
const compte = new Float64Array(32768), somme = new Float64Array(32768 * 3);
for (let i = 0; i < n; i += Math.max(1, Math.floor(n / 8))) {
  const im = images[i];
  for (let p = 0; p < W * H; p++) {
    const r = im[p * 4], g = im[p * 4 + 1], b = im[p * 4 + 2], c = (r >> 3) << 10 | (g >> 3) << 5 | (b >> 3);
    compte[c]++; somme[c * 3] += r; somme[c * 3 + 1] += g; somme[c * 3 + 2] += b;
  }
}
const cles = [...compte.keys()].filter((c) => compte[c] > 0).sort((a, b) => compte[b] - compte[a]).slice(0, 256);
const pal = cles.map((c) => [somme[c * 3] / compte[c], somme[c * 3 + 1] / compte[c], somme[c * 3 + 2] / compte[c]].map(Math.round));
while (pal.length < 256) pal.push([0, 0, 0]);
const vers = new Int16Array(32768).fill(-1);
function indice(r, g, b) {
  const c = (r >> 3) << 10 | (g >> 3) << 5 | (b >> 3);
  if (vers[c] >= 0) return vers[c];
  let m = 1e9, j = 0;
  for (let q = 0; q < 256; q++) { const d = (pal[q][0] - r) ** 2 * 3 + (pal[q][1] - g) ** 2 * 4 + (pal[q][2] - b) ** 2 * 2; if (d < m) { m = d; j = q; } }
  return (vers[c] = j);
}

// GIF89a : en-tête, palette globale, boucle infinie, puis chaque image (LZW, codes de 8 bits)
const parts = [];
const u16 = (v) => Buffer.from([v & 255, v >> 8]);
parts.push(Buffer.from('GIF89a'), u16(W), u16(H), Buffer.from([0xf7, 0, 0]), Buffer.from(pal.flat()));
parts.push(Buffer.from([0x21, 0xff, 11]), Buffer.from('NETSCAPE2.0'), Buffer.from([3, 1, 0, 0, 0]));
function lzw(idx) {
  const out = []; let cur = 0, nb = 0, taille = 9, prochain = 258, dict = new Map();
  const ecrire = (c) => { cur |= c << nb; nb += taille; while (nb >= 8) { out.push(cur & 255); cur >>>= 8; nb -= 8; } };
  ecrire(256);
  let w = idx[0];
  for (let i = 1; i < idx.length; i++) {
    const c = idx[i], cle = w * 256 + c, v = dict.get(cle);
    if (v !== undefined) { w = v; continue; }
    ecrire(w);
    if (prochain < 4096) { dict.set(cle, prochain++); if (prochain > (1 << taille) && taille < 12) taille++; }
    else { ecrire(256); dict = new Map(); prochain = 258; taille = 9; }
    w = c;
  }
  ecrire(w); ecrire(257);
  if (nb > 0) out.push(cur & 255);
  const blocs = [Buffer.from([8])];
  for (let i = 0; i < out.length; i += 255) { const s = out.slice(i, i + 255); blocs.push(Buffer.from([s.length]), Buffer.from(s)); }
  blocs.push(Buffer.from([0]));
  return Buffer.concat(blocs);
}
for (const im of images) {
  const idx = new Uint8Array(W * H);
  for (let p = 0; p < W * H; p++) idx[p] = indice(im[p * 4], im[p * 4 + 1], im[p * 4 + 2]);
  parts.push(Buffer.from([0x21, 0xf9, 4, 0, cs & 255, cs >> 8, 0, 0]));
  parts.push(Buffer.from([0x2c]), u16(0), u16(0), u16(W), u16(H), Buffer.from([0]), lzw(idx));
}
parts.push(Buffer.from([0x3b]));
fs.writeFileSync(sortie, Buffer.concat(parts));
// une image fixe (au milieu) pour la regarder sans lecteur de GIF
console.log(`${path.basename(sortie)} : ${n} images, ${W} × ${H}, ${(fs.statSync(sortie).size / 1048576).toFixed(1)} Mo`);
