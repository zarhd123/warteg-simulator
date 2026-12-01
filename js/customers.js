// Warteg Simulator — customers.js
// Pelanggan datang bergelombang, pesan menu, sabar 40 detik, dilayani dengan klik.
var Warteg = (typeof Warteg !== 'undefined') ? Warteg : {};

Warteg.pickMenu = function (g) {
  // Bobot pesanan; hujan bikin Es Teh lebih laris.
  var total = 0;
  var entries = [];
  for (var i = 0; i < Warteg.MENUS.length; i++) {
    var m = Warteg.MENUS[i];
    if (m.kind === 'addon') continue;
    var w = m.weight;
    if (g.event && g.event.id === 'hujan' && m.id === 'esteh') w *= 2;
    if (w > 0) { entries.push({ m: m, w: w }); total += w; }
  }
  var r = g.rng() * total;
  for (var j = 0; j < entries.length; j++) {
    r -= entries[j].w;
    if (r <= 0) return entries[j].m;
  }
  return entries[entries.length - 1].m;
};

Warteg.freeSeat = function (g) {
  var used = {};
  for (var i = 0; i < g.customers.length; i++) used[g.customers[i].seat] = true;
  for (var s = 0; s < Warteg.maxSeats(g); s++) if (!used[s]) return s;
  return -1;
};

Warteg.spawnCustomer = function (g, wave) {
  var seat = Warteg.freeSeat(g);
  if (seat < 0) return null; // penuh — pelanggan lewat saja
  var menu = Warteg.pickMenu(g);
  var c = {
    id: g.nextCustomerId++,
    type: wave.type,
    menuId: menu.id,
    wantSambal: g.rng() < 0.3 && menu.kind === 'main',
    patience: Warteg.maxPatience(g),
    maxPatience: Warteg.maxPatience(g),
    seat: seat,
    state: 'waiting',
  };
  g.customers.push(c);
  return c;
};

Warteg.spawnInterval = function (g, wave) {
  return wave.baseInterval / Warteg.waveFactor(g, wave);
};

Warteg.tickCustomers = function (g, dt) {
  var wave = Warteg.currentWave(g);
  if (wave) {
    if (!g.waveAnnounced[wave.id]) {
      g.waveAnnounced[wave.id] = true;
      Warteg.toast(g, 'Gelombang ' + wave.name + ' — pelanggan berdatangan!');
    }
    g.spawnTimer -= dt;
    if (g.spawnTimer <= 0) {
      Warteg.spawnCustomer(g, wave);
      g.spawnTimer = Warteg.spawnInterval(g, wave);
    }
  }
  for (var i = g.customers.length - 1; i >= 0; i--) {
    var c = g.customers[i];
    c.patience -= dt;
    if (c.patience <= 0) {
      g.customers.splice(i, 1);
      g.stats.angry++;
      Warteg.addRep(g, Warteg.CONFIG.repAngry);
      Warteg.toast(g, Warteg.CUSTOMER_TYPES[c.type].name + ' pergi marah — kelamaan nunggu ' + Warteg.menuById(c.menuId).name + '.');
    }
  }
};

// Layani pelanggan: klik pelanggan di kanvas. Kalau stok menu habis, dia
// langsung pergi marah. Sambal (addon) ikut tersaji otomatis kalau ada stok.
Warteg.serveCustomer = function (g, customerId) {
  var idx = -1;
  for (var i = 0; i < g.customers.length; i++) if (g.customers[i].id === customerId) idx = i;
  if (idx < 0) return { ok: false, msg: 'Pelanggan sudah pergi.' };
  var c = g.customers[idx];
  var menu = Warteg.menuById(c.menuId);
  if (g.stock[c.menuId] <= 0) {
    g.customers.splice(idx, 1);
    g.stats.angry++;
    Warteg.addRep(g, Warteg.CONFIG.repAngry);
    return { ok: false, msg: 'Stok ' + menu.name + ' habis! ' + Warteg.CUSTOMER_TYPES[c.type].name + ' pulang marah.' };
  }
  g.stock[c.menuId]--;
  var total = menu.price;
  var sambalOk = false;
  if (c.wantSambal && g.stock.sambal > 0) {
    g.stock.sambal--;
    total += Warteg.menuById('sambal').price;
    sambalOk = true;
  }
  var tip = 0;
  if (c.type === 'kantoran' && g.upgrades.qris) {
    tip = Math.round(total * 0.10);
    total += tip;
    g.stats.tips += tip;
  }
  g.money += total;
  g.stats.revenue += total;
  g.stats.served++;
  Warteg.addRep(g, Warteg.CONFIG.repHappy);
  g.customers.splice(idx, 1);
  var msg = Warteg.CUSTOMER_TYPES[c.type].name + ' bayar ' + Warteg.rupiah(total) + ' (' + menu.name + (sambalOk ? ' + Sambal' : '') + (tip > 0 ? ', tips QRIS ' + Warteg.rupiah(tip) : '') + ').';
  return { ok: true, msg: msg };
};

if (typeof module !== 'undefined') module.exports = Warteg;
