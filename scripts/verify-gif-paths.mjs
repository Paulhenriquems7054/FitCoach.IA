import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.join(path.dirname(fileURLToPath(import.meta.url)), '..');
const text = fs.readFileSync(path.join(root, 'services/exerciseGifService.ts'), 'utf8');
const start = text.indexOf('const availableGifsByGroup');
const slice = text.slice(start);
const brace = slice.indexOf('{');
let depth = 0;
let end = brace;
for (let i = brace; i < slice.length; i++) {
  if (slice[i] === '{') depth++;
  if (slice[i] === '}') {
    depth--;
    if (depth === 0) {
      end = i;
      break;
    }
  }
}
const body = slice.slice(brace + 1, end);
const folderRe = /'([^']+)':\s*\[/g;
const missing = [];
let fm;
while ((fm = folderRe.exec(body))) {
  const folder = fm[1];
  const arrStart = fm.index + fm[0].length;
  const arrEnd = body.indexOf('],', arrStart);
  const arrBody = body.slice(arrStart, arrEnd > -1 ? arrEnd : body.length);
  const files = [...arrBody.matchAll(/'([^']+\.gif)'/g)].map((m) => m[1]);
  const dir = path.join(root, 'public', 'GIFS', folder);
  if (!fs.existsSync(dir)) {
    missing.push({ folder, reason: 'no dir', count: files.length });
    continue;
  }
  const disk = new Set(fs.readdirSync(dir));
  for (const f of files) {
    if (!disk.has(f)) missing.push({ folder, file: f });
  }
}
console.log('missing count', missing.length);
console.log(missing.slice(0, 20));