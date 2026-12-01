// Playtest Warteg Simulator dari Node: simulasi 2 hari penuh dengan bot pemain.
// Memuat file logika (config/state/market/cooking/customers/main) via vm,
// tanpa DOM. Gagal (exit 1) kalau ada exception atau aturan ekonomi dilanggar.
import fs from 'node:fs';
import vm from 'node:vm';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const dir = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(dir, '..');
const sandbox = { console };
vm.createContext(sandbox);
for (const f of ['config.js', 'state.js', 'market.js', 'cooking.js', 'customers.js', 'main.js']) {
  vm.runInContext(fs.readFileSync(path.join(root, 'js', f), 'utf8'), sandbox, { filename: f });
}
const W = sandbox.Warteg;
let fails = 0;
function check(cond, msg) {
  if (!cond) { fails++; console.log('FAIL: ' + msg); }
  else console.log('ok: ' + msg);
}

// 1) Modal menu harus sama dengan spek bedah prototipe.
const expectedCost = { rames: 4000, ayam: 7000, tempe: 2000, asem: 2000, telur: 3000, sambal: 1000, esteh: 1000, paket: 9000 };
for (const m of W.MENUS) check(W.menuCost(m) === expectedCost[m.id], 'modal ' + m.name + ' = ' + W.menuCost(m) + ' (spek ' + expectedCost[m.id] + ')');
for (const m of W.MENUS) check(m.price > W.menuCost(m), 'harga ' + m.name + ' (' + m.price + ') > modal (' + W.menuCost(m) + ')');

// 2) Simulasi hari dengan bot pemain (strategi manusia yang wajar:
//    stok retail dulu, katering dikerjakan di sela-sela, bukan diburu buta).
function botCook(g) {
  const cookingIds = new Set(g.cooking.map(s => s.menuId));
  // (1) Pesanan pelanggan yang sedang menunggu & stoknya kosong.
  for (const c of g.customers) {
    if (g.stock[c.menuId] <= 0 && !cookingIds.has(c.menuId)) {
      const r = W.startCook(g, c.menuId);
      if (r.ok) return true;
    }
  }
  // (2) Katering — hanya kalau tidak ada yang menunggu dan masih sebelum 19:00.
  if (g.phase === 'serve' && g.clockMin >= 19 * 60) return botStock(g);
  if (g.catering && g.catering.active && !g.catering.fulfilled) {
    const r = W.startCook(g, g.catering.menuId);
    if (r.ok) return true;
  }
  return botStock(g);
}
function botStock(g) {
  // (3) Isi stok retail sampai 3 porsi per menu populer.
  for (const id of ['rames', 'ayam', 'tempe', 'esteh', 'telur', 'asem', 'paket', 'sambal']) {
    if (g.stock[id] >= 3) continue;
    const r = W.startCook(g, id);
    if (r.ok) return true;
  }
  return false;
}
function botServe(g) {
  // Layani semua pelanggan yang menunya ada di stok.
  for (const c of [...g.customers]) {
    if (g.stock[c.menuId] > 0) W.serveCustomer(g, c.id);
  }
}
function runDay(g, dayLabel) {
  const moneyStart = g.money;
  const repStart = g.rep;
  // Pasar: beli bahan katering dulu (misi ber-deadline), lalu paket saran dari sisa uang.
  const catMenu = W.menuById(g.catering.menuId);
  for (const k in catMenu.needs) {
    const want = catMenu.needs[k] * g.catering.portions - g.inv[k];
    if (want <= 0) continue;
    const afford = Math.floor(g.money / g.prices[k]);
    const qty = Math.min(want, afford);
    if (qty > 0) W.buyIngredient(g, k, qty);
  }
  const sug = W.suggestShopping(g);
  for (const k in sug.need) {
    const want = sug.need[k] - g.inv[k];
    if (want <= 0) continue;
    const afford = Math.floor(g.money / g.prices[k]);
    const qty = Math.min(want, afford);
    if (qty > 0) W.buyIngredient(g, k, qty);
  }
  check(g.phase === 'market', dayLabel + ': fase pasar');
  W.startDay(g);
  check(g.phase === 'prep', dayLabel + ': fase persiapan setelah buka');
  // Persiapan: masak terus sampai waktu habis.
  while (g.phase === 'prep') { botCook(g); W.tick(g, 0.5); }
  check(g.phase === 'serve', dayLabel + ': fase layani setelah persiapan');
  // Layani: masak + sajikan sampai tutup.
  let steps = 0;
  while (g.phase === 'serve' && steps < 2000) {
    botCook(g);
    botServe(g);
    W.tick(g, 0.5);
    steps++;
  }
  check(g.phase === 'report', dayLabel + ': fase laporan setelah tutup (21:00)');
  const r = g.report;
  // revenue sudah termasuk tips + katering — jangan ditambah lagi.
  const net = r.revenue - r.fines - r.marketSpend;
  console.log(dayLabel + ': omzet=' + W.rupiah(r.revenue) + ' tips=' + W.rupiah(r.tips) +
    ' katering=' + W.rupiah(r.cateringPay) + (r.cateringDone ? ' (selesai)' : ' (gagal)') +
    ' denda=' + W.rupiah(r.fines) + ' belanja=' + W.rupiah(r.marketSpend) +
    ' untung=' + W.rupiah(net) + ' dilayani=' + r.served + ' marah=' + r.angry +
    ' rep ' + r.repStart.toFixed(1) + '->' + g.rep.toFixed(1) + ' uang ' + W.rupiah(moneyStart) + '->' + W.rupiah(g.money));
  check(g.rep >= 1 && g.rep <= 5, dayLabel + ': reputasi dalam 1..5 (' + g.rep.toFixed(2) + ')');
  check(r.served > 0, dayLabel + ': ada pelanggan dilayani (' + r.served + ')');
  check(g.money > -100000, dayLabel + ': uang tidak bangkrut (' + W.rupiah(g.money) + ')');
  return { net, served: r.served, angry: r.angry };
}

const g = W.newGame(12345);
console.log('Hari 1: event=' + (g.event ? g.event.name : 'tidak ada') +
  ', katering=' + g.catering.portions + 'x ' + W.menuById(g.catering.menuId).name + ' bayar ' + W.rupiah(g.catering.pay));
const d1 = runDay(g, 'Hari 1');
// Beli upgrade kalau mampu, lalu hari ke-2.
const bought = W.buyUpgrade(g, 'kompor2');
console.log('Beli Kompor 2: ' + (bought.ok ? 'OK' : bought.msg) + ' — uang ' + W.rupiah(g.money));
W.nextDay(g);
console.log('Hari 2: event=' + (g.event ? g.event.name : 'tidak ada') +
  ', katering=' + g.catering.portions + 'x ' + W.menuById(g.catering.menuId).name + ' bayar ' + W.rupiah(g.catering.pay));
const d2 = runDay(g, 'Hari 2');
check(d1.served + d2.served > 10, 'total dilayani 2 hari > 10 (' + (d1.served + d2.served) + ')');
check(g.day === 2, 'hari ke-2 tercapai');

console.log(fails === 0 ? '\nPLAYTEST LULUS (' + (d1.served + d2.served) + ' pelanggan, untung total ' + W.rupiah(d1.net + d2.net) + ')' : '\nPLAYTEST GAGAL: ' + fails + ' check');
process.exit(fails === 0 ? 0 : 1);
