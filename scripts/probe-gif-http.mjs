import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.join(path.dirname(fileURLToPath(import.meta.url)), '..');
const base = process.argv[2] || 'http://localhost:3000';

function toRenderableGifSrc(url) {
  const parts = url.split('/');
  return parts
    .map((segment) => {
      if (!segment) return '';
      try {
        return encodeURIComponent(decodeURIComponent(segment));
      } catch {
        return encodeURIComponent(segment);
      }
    })
    .join('/');
}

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
const paths = [];
let fm;
while ((fm = folderRe.exec(body))) {
  const folder = fm[1];
  const arrStart = fm.index + fm[0].length;
  const arrEnd = body.indexOf('],', arrStart);
  const arrBody = body.slice(arrStart, arrEnd > -1 ? arrEnd : body.length);
  const files = [...arrBody.matchAll(/'([^']+\.gif)'/g)].map((m) => m[1]).slice(0, 2);
  for (const f of files) paths.push(`/GIFS/${folder}/${f}`);
}

const sample = paths.slice(0, 20);
let ok = 0;
let fail = 0;
for (const p of sample) {
  const encoded = toRenderableGifSrc(p);
  const url = base + encoded;
  try {
    const res = await fetch(url, { method: 'GET' });
    const ct = res.headers.get('content-type') || '';
    const buf = await res.arrayBuffer();
    const isGif = ct.includes('image/gif') || (buf.byteLength > 3 && new Uint8Array(buf)[0] === 0x47);
    const good = res.ok && isGif;
    console.log(
      good ? 'OK' : 'BAD',
      res.status,
      ct.split(';')[0],
      `bytes=${buf.byteLength}`,
      p.length > 55 ? p.slice(0, 52) + '…' : p,
    );
    if (good) ok++;
    else fail++;
  } catch (e) {
    console.log('ERR', p, e.message);
    fail++;
  }
}
console.log('---', { ok, fail, total: sample.length });
process.exit(fail > 0 ? 1 : 0);