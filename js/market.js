// Warteg Simulator — market.js
// Jual-beli bahan di pasar pagi.
var Warteg = (typeof Warteg !== 'undefined') ? Warteg : {};

Warteg.buyIngredient = function (g, id, qty) {
  if (g.phase !== 'market') return { ok: false, msg: 'Pasar sudah tutup — belanja besok pagi.' };
  var ing = Warteg.ingredientById(id);
  if (!ing || qty <= 0) return { ok: false, msg: 'Bahan tidak dikenal.' };
  var cost = g.prices[id] * qty;
  if (g.money < cost) return { ok: false, msg: 'Uang tidak cukup untuk ' + qty + ' ' + ing.name + ' (' + Warteg.rupiah(cost) + ').' };
  g.money -= cost;
  g.inv[id] += qty;
  g.stats.marketSpend += cost;
  return { ok: true, msg: 'Beli ' + qty + ' ' + ing.name + ' — ' + Warteg.rupiah(cost) + '.' };
};

// Rekomendasi belanja: bahan yang dibutuhkan untuk sekian porsi menu andalan.
Warteg.suggestShopping = function (g) {
  // Hitung kebutuhan untuk 6 Rames + 3 Ayam + 4 Tempe + 3 Telur + 3 Asem + 4 Es Teh + 2 Paket.
  var plan = { rames: 6, ayam: 3, tempe: 4, telur: 3, asem: 3, esteh: 4, paket: 2 };
  var need = {};
  for (var m in plan) {
    var menu = Warteg.menuById(m);
    for (var k in menu.needs) need[k] = (need[k] || 0) + menu.needs[k] * plan[m];
  }
  var cost = 0;
  for (var k2 in need) cost += g.prices[k2] * need[k2];
  return { need: need, cost: cost };
};

if (typeof module !== 'undefined') module.exports = Warteg;
