// Génère les images du mode d'emploi (assets/images/manual/) depuis
// docs/captures/, selon tool/manual_captures.json.
//
// Usage : node tool/build_manual_captures.mjs   (après `npm ci` dans portal/)
import { createRequire } from 'node:module';
import { mkdir, readFile, readdir, rm, stat } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.join(path.dirname(fileURLToPath(import.meta.url)), '..');
const sharp = createRequire(path.join(root, 'portal', 'package.json'))('sharp');

const sourceDir = path.join(root, 'docs', 'captures');
const outputDir = path.join(root, 'assets', 'images', 'manual');

const SOURCE = { width: 1080, height: 2424 };
/** Barre d'état en haut, barre de navigation en bas. */
const CROP = { top: 130, bottom: 60 };
const OUTPUT_WIDTH = 720;
const QUALITY = 75;
const MAX_TOTAL_BYTES = 5 * 1024 * 1024;

/** Couleur du pixel situé juste à gauche du masque : l'aplat s'y fond. */
async function colorLeftOf(file, [x, y, , h]) {
  const { data } = await sharp(file)
    .extract({ left: x - 1, top: y + Math.floor(h / 2), width: 1, height: 1 })
    .removeAlpha()
    .raw()
    .toBuffer({ resolveWithObject: true });
  return { r: data[0], g: data[1], b: data[2] };
}

/** Points blancs dessinés au centre d'un masque, à la place d'un code. */
function dotsOverlay([x, y, w, h], count) {
  const gap = 56;
  const first = w / 2 - ((count - 1) * gap) / 2;
  const circles = Array.from(
    { length: count },
    (_, i) => `<circle cx="${first + i * gap}" cy="${h / 2}" r="14" fill="#fff"/>`,
  ).join('');
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}">${circles}</svg>`;
  return { input: Buffer.from(svg), left: x, top: y };
}

/** Écrit une image du mode d'emploi : masques, recadrage, réduction, WebP. */
async function buildImage({ source, masks = [], dots = 0 }, output) {
  const file = path.join(sourceDir, `${source}.png`);
  const { width, height } = await sharp(file).metadata();
  if (width !== SOURCE.width || height !== SOURCE.height) {
    throw new Error(`${source} : ${width}×${height}, attendu 1080×2424`);
  }
  const overlays = await Promise.all(
    masks.map(async (mask) => ({
      input: {
        create: {
          width: mask[2],
          height: mask[3],
          channels: 3,
          background: await colorLeftOf(file, mask),
        },
      },
      left: mask[0],
      top: mask[1],
    })),
  );
  // `dots` : le premier masque cache un code de cette longueur.
  if (dots > 0) overlays.push(dotsOverlay(masks[0], dots));
  // Deux passes : sharp applique `composite` après `extract` et `resize`.
  const masked = await sharp(file).composite(overlays).png().toBuffer();
  await sharp(masked)
    .extract({
      left: 0,
      top: CROP.top,
      width: SOURCE.width,
      height: SOURCE.height - CROP.top - CROP.bottom,
    })
    .resize({ width: OUTPUT_WIDTH })
    .webp({ quality: QUALITY })
    .toFile(output);
}

const manifest = JSON.parse(
  await readFile(path.join(root, 'tool', 'manual_captures.json'), 'utf8'),
);

await mkdir(outputDir, { recursive: true });
for (const name of await readdir(outputDir)) {
  if (name.endsWith('.webp')) await rm(path.join(outputDir, name));
}

let count = 0;
let total = 0;
for (const [entryId, steps] of Object.entries(manifest)) {
  for (const [index, step] of steps.entries()) {
    const output = path.join(outputDir, `${entryId}_${index + 1}.webp`);
    await buildImage(step, output);
    count += 1;
    total += (await stat(output)).size;
  }
}
console.log(`${count} images, ${(total / 1024 / 1024).toFixed(2)} Mo`);
if (total > MAX_TOTAL_BYTES) throw new Error('Budget de 5 Mo dépassé');
