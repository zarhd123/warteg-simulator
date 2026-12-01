// Screenshot Warteg Simulator (3 fase) via Playwright headless.
// Gagal kalau ada error console / pageerror.
import { createRequire } from 'node:module';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const require = createRequire(import.meta.url);
const { chromium } = require('/home/hatch/workspace/n8n/node_modules/playwright-core');
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

const shots = [
  { phase: 'market', file: 'pasar-pagi.png' },
  { phase: 'noon', file: 'layani-siang.png' },
  { phase: 'report', file: 'laporan-tutup.png' },
];

const browser = await chromium.launch({
  executablePath: '/home/hatch/.cache/ms-playwright/chromium_headless_shell-1255/chrome-headless-shell-linux64/chrome-headless-shell',
  args: ['--no-sandbox', '--disable-gpu'],
});
const errors = [];
for (const s of shots) {
  const page = await browser.newPage({ viewport: { width: 1280, height: 900 } });
  page.on('console', m => { if (m.type() === 'error') errors.push(s.phase + ': ' + m.text()); });
  page.on('pageerror', e => errors.push(s.phase + ': ' + e.message));
  await page.goto('file://' + root + '/index.html?phase=' + s.phase + '&seed=12345', { waitUntil: 'load' });
  await page.waitForTimeout(2000); // biar kanvas & panel ter-render
  await page.screenshot({ path: path.join(root, 'screenshots', s.file), fullPage: true });
  console.log('shot: ' + s.file);
  await page.close();
}
await browser.close();
if (errors.length) { console.log('CONSOLE ERRORS:\n' + errors.join('\n')); process.exit(1); }
console.log('SHOTS OK — tanpa error console.');
