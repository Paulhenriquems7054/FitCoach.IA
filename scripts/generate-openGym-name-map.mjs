/**
 * Gera constants/openGymNameToId.json a partir do catálogo openGym (nomes PT + EN).
 * Uso: node scripts/generate-openGym-name-map.mjs
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.join(path.dirname(fileURLToPath(import.meta.url)), '..');

function normalizeKey(name) {
  return name
    .toLowerCase()
    .normalize('NFD')
    .replace(/\p{M}/gu, '')
    .replace(/\s+/g, ' ')
    .trim();
}

function altKey(name) {
  return normalizeKey(name)
    .replace(/\s+/g, '-')
    .replace(/[()]/g, '')
    .replace(/-+/g, '-');
}

const map = {};

function add(name, id) {
  if (!name || !id) return;
  map[normalizeKey(name)] = id;
  const a = altKey(name);
  if (a) map[a] = id;
}

const i18nFiles = ['pt-BR.json', 'pt.json'];
for (const file of i18nFiles) {
  const p = path.join(root, 'openGym-main/catalogue/i18n', file);
  if (!fs.existsSync(p)) continue;
  const data = JSON.parse(fs.readFileSync(p, 'utf8'));
  for (const [id, entry] of Object.entries(data)) {
    if (entry?.name) add(entry.name, id.padStart(4, '0'));
  }
}

const exDir = path.join(root, 'openGym-main/catalogue/exercises');
if (fs.existsSync(exDir)) {
  for (const f of fs.readdirSync(exDir)) {
    if (!f.endsWith('.json')) continue;
    const ex = JSON.parse(fs.readFileSync(path.join(exDir, f), 'utf8'));
    const id = String(ex.id ?? f.replace('.json', '')).padStart(4, '0');
    if (ex.name) add(ex.name, id);
  }
}

const out = path.join(root, 'public/data/openGymNameToId.json');
fs.mkdirSync(path.dirname(out), { recursive: true });
fs.writeFileSync(out, JSON.stringify(map));
console.log(`Wrote ${Object.keys(map).length} keys → ${out}`);