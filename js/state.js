// Warteg Simulator — state.js
// State game + pergantian hari (harga pasar, event, katering). Murni logika,
// tanpa DOM, supaya bisa diuji dari Node.
var Warteg = (typeof Warteg !== 'undefined') ? Warteg : {};

Warteg.newGame = function (seed) {
  var g = {
    seed: seed || (Date.now() % 2147483647),
    rng: null,
    day: 1,
    money: Warteg.CONFIG.startMoney,
    rep: Warteg.CONFIG.repStart,
    inv: {},          // stok bahan {id: jumlah}
    stock: {},        // stok menu masak {id: jumlah}
    upgrades: { kompor2: false, kursi: false, kipas: false, qris: false },
    phase: 'market',  // market | prep | serve | report
    clockMin: 6 * 60, // 06:00
    prepLeft: 0,
    prices: {},       // harga bahan hari ini {id: harga}
    priceDelta: {},   // % vs harga dasar (untuk panah naik/turun)
    event: null,      // null | {id, name, desc}
    catering: null,   // {menuId, portions, done, pay, fulfilled}
    cooking: [],      // slot masak {menuId, left, total}
    customers: [],    // {id, type, menuId, wantSambal, patience, maxPatience, seat}
    nextCustomerId: 1,
    spawnTimer: 0,
    waveAnnounced: {},
    stats: null,      // statistik hari ini (direset tiap newDay)
    report: null,     // laporan tutup (dibuat saat close)
    toasts: [],       // {text, t} untuk UI
  };
  for (var i = 0; i < Warteg.INGREDIENTS.length; i++) g.inv[Warteg.INGREDIENTS[i].id] = 0;
  for (var j = 0; j < Warteg.MENUS.length; j++) g.stock[Warteg.MENUS[j].id] = 0;
  g.rng = Warteg.makeRng(g.seed);
  Warteg.newDay(g);
  return g;
};

Warteg.weekdayOf = function (day) {
  return Warteg.WEEKDAYS[(day - 1) % 7];
};

Warteg.rollEvent = function (g) {
  var wd = Warteg.weekdayOf(g.day);
  if (wd === 'Jumat') {
    return { id: 'jumat', name: 'Jumat Berkah', desc: 'Pelanggan siang +30% — siapkan stok lebih!' };
  }
  if (g.rng() < 0.25) {
    return { id: 'hujan', name: 'Hujan Deras', desc: 'Pelanggan -30%, tapi Es Teh lebih laris.' };
  }
  return null;
};

Warteg.rollPrices = function (g) {
  for (var i = 0; i < Warteg.INGREDIENTS.length; i++) {
    var ing = Warteg.INGREDIENTS[i];
    var d = (g.rng() * 2 - 1) * Warteg.CONFIG.marketFluctuation; // ±20%
    g.prices[ing.id] = Math.max(100, Math.round(ing.base * (1 + d) / 100) * 100);
    g.priceDelta[ing.id] = d;
  }
};

Warteg.rollCatering = function (g) {
  var opts = Warteg.CATERING_OPTIONS;
  var o = opts[Math.floor(g.rng() * opts.length)];
  var menu = Warteg.menuById(o.menuId);
  // Porsi diskalakan dengan hari (hari 1 lebih kecil supaya masih muat
  // di kapasitas masak + modal awal Rp 100rb).
  var scale = 0.7 + 0.1 * g.day; // hari 1: 0.8x, hari 3: 1.0x, hari 5: 1.2x
  var portions = Math.max(5, Math.round(o.portions * scale));
  return {
    menuId: o.menuId,
    portions: portions,
    done: 0,
    pay: portions * menu.price * Warteg.CONFIG.cateringPayMultiplier,
    fulfilled: false,
    active: true,
  };
};

Warteg.newDay = function (g) {
  g.phase = 'market';
  g.clockMin = 6 * 60;
  g.prepLeft = Warteg.CONFIG.prepSeconds;
  g.event = Warteg.rollEvent(g);
  Warteg.rollPrices(g);
  g.catering = Warteg.rollCatering(g);
  g.cooking = [];
  g.customers = [];
  g.spawnTimer = 0;
  g.waveAnnounced = {};
  // Stok menu kemarin basi — dibuang (warteg jualan fresh tiap hari).
  for (var j = 0; j < Warteg.MENUS.length; j++) g.stock[Warteg.MENUS[j].id] = 0;
  g.stats = {
    revenue: 0, tips: 0, cateringPay: 0, fines: 0,
    marketSpend: 0, served: 0, angry: 0, cooked: 0,
    repStart: g.rep,
  };
  g.report = null;
  Warteg.toast(g, 'Hari ' + g.day + ' — ' + Warteg.weekdayOf(g.day) + '. Belanja bahan dulu di pasar!');
  if (g.event) Warteg.toast(g, g.event.name + ': ' + g.event.desc);
};

Warteg.toast = function (g, text) {
  g.toasts.push({ text: text, t: 0 });
  if (g.toasts.length > 5) g.toasts.shift();
};

Warteg.maxPatience = function (g) {
  return Warteg.CONFIG.basePatience + (g.upgrades.kipas ? Warteg.CONFIG.patienceKipasBonus : 0);
};

Warteg.maxSeats = function (g) {
  return Warteg.CONFIG.baseSeats + (g.upgrades.kursi ? Warteg.CONFIG.kursiBonusSeats : 0);
};

Warteg.cookSlots = function (g) {
  return g.upgrades.kompor2 ? 2 : 1;
};

Warteg.addRep = function (g, d) {
  g.rep = Math.max(1, Math.min(5, g.rep + d));
};

Warteg.stars = function (g) {
  return Math.round(g.rep);
};

Warteg.clockText = function (g) {
  var h = Math.floor(g.clockMin / 60);
  var m = Math.floor(g.clockMin % 60);
  return (h < 10 ? '0' : '') + h + ':' + (m < 10 ? '0' : '') + m;
};

Warteg.currentWave = function (g) {
  var h = g.clockMin / 60;
  for (var i = 0; i < Warteg.WAVES.length; i++) {
    var w = Warteg.WAVES[i];
    if (h >= w.startHour && h < w.endHour) return w;
  }
  return null;
};

Warteg.waveFactor = function (g, wave) {
  // Faktor pengali jumlah pelanggan: reputasi & event.
  var f = 0.7 + 0.1 * g.rep; // rep 3 -> 1.0x, rep 5 -> 1.2x, rep 1 -> 0.8x
  if (g.event && g.event.id === 'hujan') f *= 0.7; // -30%
  if (g.event && g.event.id === 'jumat' && wave.id === 'siang') f *= 1.3; // +30%
  return f;
};

if (typeof module !== 'undefined') module.exports = Warteg;
