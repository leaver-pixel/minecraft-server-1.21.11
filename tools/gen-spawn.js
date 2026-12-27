// Generates the "spawnbuild" datapack that builds a spawn plaza at x=0, z=0.
// Usage: node tools/gen-spawn.js <datapack-dir>
const fs = require('fs');
const path = require('path');
const outRoot = path.resolve(process.argv[2] || 'datapack');
const outDir = path.join(outRoot, 'data', 'spawnbuild', 'function');
fs.mkdirSync(outDir, { recursive: true });
fs.writeFileSync(path.join(outRoot, 'pack.mcmeta'), JSON.stringify({
  pack: {
    pack_format: 94,
    supported_formats: { min_inclusive: 40, max_inclusive: 200 },
    description: 'Spawn plaza builder'
  }
}, null, 2) + '\n');

const C = [];
const fill = (x1, y1, z1, x2, y2, z2, block) => {
  const a = [Math.min(x1, x2), Math.min(y1, y2), Math.min(z1, z2)];
  const b = [Math.max(x1, x2), Math.max(y1, y2), Math.max(z1, z2)];
  const vol = (b[0] - a[0] + 1) * (b[1] - a[1] + 1) * (b[2] - a[2] + 1);
  if (vol > 32768) {
    const per = (b[0] - a[0] + 1) * (b[2] - a[2] + 1);
    const h = Math.max(1, Math.floor(32768 / per));
    for (let y = a[1]; y <= b[1]; y += h) fill(a[0], y, a[2], b[0], Math.min(b[1], y + h - 1), b[2], block);
    return;
  }
  C.push(`fill ${a[0]} ${a[1]} ${a[2]} ${b[0]} ${b[1]} ${b[2]} ${block}`);
};
const sb = (x, y, z, block) => C.push(`setblock ${x} ${y} ${z} ${block}`);
const R = 31;

// clear volume above the plaza
fill(-40, 73, -40, 40, 104, 40, 'air');

// circular foundation and stone brick base
for (let z = -R; z <= R; z++) {
  const w = Math.floor(Math.sqrt(R * R - z * z));
  fill(-w, 40, z, w, 70, z, 'stone');
  fill(-w, 71, z, w, 71, z, 'stone_bricks');
}
// inner polished floor (radius 23)
const R2 = 23;
for (let z = -R2; z <= R2; z++) {
  const w = Math.floor(Math.sqrt(R2 * R2 - z * z));
  fill(-w, 72, z, w, 72, z, 'polished_andesite');
}
// grass ring between R2 and R
for (let z = -R; z <= R; z++) {
  const w = Math.floor(Math.sqrt(R * R - z * z));
  const w2 = Math.abs(z) <= R2 ? Math.floor(Math.sqrt(R2 * R2 - z * z)) : -1;
  if (w2 + 1 <= w) {
    fill(-w, 72, z, -w2 - 1, 72, z, 'grass_block');
    fill(w2 + 1, 72, z, w, 72, z, 'grass_block');
  }
}
// cross paths
fill(-31, 72, -4, 31, 72, 4, 'polished_granite');
fill(-31, 72, -5, 31, 72, -5, 'chiseled_quartz_block');
fill(-31, 72, 5, 31, 72, 5, 'chiseled_quartz_block');
fill(-4, 72, -31, 4, 72, 31, 'polished_granite');
fill(-5, 72, -31, -5, 72, 31, 'chiseled_quartz_block');
fill(5, 72, -31, 5, 72, 31, 'chiseled_quartz_block');
// center dais (spawn): quartz, raised 1 block
for (let z = -4; z <= 4; z++) {
  const w = Math.floor(Math.sqrt(16 - z * z));
  fill(-w, 73, z, w, 73, z, 'quartz_block');
}
for (let z = -5; z <= 5; z++) {
  const w = Math.floor(Math.sqrt(25 - z * z));
  fill(-w, 72, z, w, 72, z, 'chiseled_quartz_block');
}
sb(0, 73, 0, 'sea_lantern');
// floor ring accents
for (let deg = 0; deg < 360; deg += 15) {
  const a = deg * Math.PI / 180;
  sb(Math.round(Math.cos(a) * 12), 72, Math.round(Math.sin(a) * 12), 'polished_diorite');
  sb(Math.round(Math.cos(a) * 17), 72, Math.round(Math.sin(a) * 17), 'chiseled_quartz_block');
}
// fountains
function fountain(cx, cz) {
  for (let dx = -3; dx <= 3; dx++) for (let dz = -3; dz <= 3; dz++) {
    const d = Math.hypot(dx, dz);
    if (d <= 3.2) sb(cx + dx, 72, cz + dz, 'stone_bricks');
    if (d <= 2.1) sb(cx + dx, 72, cz + dz, 'water');
    if (d > 3.2 && d <= 4.2) sb(cx + dx, 72, cz + dz, 'chiseled_stone_bricks');
  }
  fill(cx, 73, cz, cx, 75, cz, 'stone_bricks');
  sb(cx, 76, cz, 'sea_lantern');
  if (cx !== 0) { sb(cx, 73, cz, 'water'); sb(cx, 74, cz, 'water'); sb(cx, 75, cz, 'water'); }
}
fountain(14, 0); fountain(-14, 0); fountain(0, 14); fountain(0, -14);
// lamp posts along paths
function lamp(x, z) {
  fill(x, 73, z, x, 76, z, 'stone_brick_wall');
  sb(x, 77, z, 'sea_lantern');
}
for (const d of [-26, -21, 21, 26]) {
  lamp(d, 6); lamp(d, -6); lamp(6, d); lamp(-6, d);
}
for (const [x, z] of [[7, 7], [7, -7], [-7, 7], [-7, -7]]) sb(x, 73, z, 'lantern[hanging=false]');
// trees
function tree(cx, cz, kind) {
  const trunk = kind === 'cherry' ? 'cherry_log' : kind === 'dark' ? 'dark_oak_log' : 'oak_log';
  const leaves = kind === 'cherry' ? 'cherry_leaves[persistent=true]' : kind === 'dark' ? 'dark_oak_leaves[persistent=true]' : 'oak_leaves[persistent=true]';
  const h = 5;
  for (let y = 73; y < 73 + h; y++) sb(cx, y, cz, trunk);
  const top = 73 + h;
  for (let dy = -2; dy <= 2; dy++) {
    const r = dy === 2 ? 1 : dy === -2 ? 2 : 3;
    for (let dx = -r; dx <= r; dx++) for (let dz = -r; dz <= r; dz++) {
      if (Math.abs(dx) === r && Math.abs(dz) === r && r > 1) continue;
      if (dy === 2 && Math.abs(dx) + Math.abs(dz) > 1) continue;
      const y = top + dy;
      if (y < 73 + 3) continue;
      if (dx === 0 && dz === 0 && y < top + 1) continue;
      sb(cx + dx, y, cz + dz, leaves);
    }
  }
  sb(cx, top, cz, leaves);
}
const treeSpots = [
  [21, 21, 'oak'], [-21, 21, 'cherry'], [21, -21, 'cherry'], [-21, -21, 'oak'],
  [0, 27, 'dark'], [27, 0, 'cherry'], [-27, 0, 'oak'], [0, -27, 'dark'],
];
for (const [x, z, k] of treeSpots) tree(x, z, k);
// flowers and grass on the green ring
const flowers = ['poppy', 'dandelion', 'azure_bluet', 'cornflower', 'oxeye_daisy', 'allium', 'lily_of_the_valley'];
let seed = 12345;
const rnd = () => { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x7fffffff; };
for (let i = 0; i < 140; i++) {
  const a = rnd() * Math.PI * 2, r = 24 + rnd() * 6.5;
  const x = Math.round(Math.cos(a) * r), z = Math.round(Math.sin(a) * r);
  if (Math.abs(x) <= 5 || Math.abs(z) <= 5) continue;
  if (treeSpots.some(([tx, tz]) => Math.abs(tx - x) <= 2 && Math.abs(tz - z) <= 2)) continue;
  if (Math.hypot(x, z) > 30.5) continue;
  sb(x, 73, z, rnd() < 0.75 ? flowers[Math.floor(rnd() * flowers.length)] : 'short_grass');
}
// outer stone brick rim with gaps on the paths, lanterns every 30 degrees
for (let deg = 0; deg < 360; deg += 3) {
  const a = deg * Math.PI / 180;
  const x = Math.round(Math.cos(a) * 31), z = Math.round(Math.sin(a) * 31);
  if (Math.abs(x) <= 5 || Math.abs(z) <= 5) continue;
  sb(x, 72, z, 'stone_bricks');
  sb(x, 73, z, 'stone_brick_wall');
  if (deg % 30 === 0) sb(x, 74, z, 'lantern[hanging=false]');
}
// gate pillars at the four path entrances
function gatePost(x, z) {
  fill(x, 73, z, x, 78, z, 'stone_bricks');
  sb(x, 79, z, 'sea_lantern');
}
for (const [x, z] of [[6, 31], [-6, 31], [6, -31], [-6, -31], [31, 6], [31, -6], [-31, 6], [-31, -6]]) gatePost(x, z);

fs.writeFileSync(path.join(outDir, 'build.mcfunction'), C.join('\n') + '\n');
console.log('spawn datapack written to', outRoot, '- commands:', C.length);
