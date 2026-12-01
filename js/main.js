// Warteg Simulator — main.js
// Loop game, mesin fase (pasar → persiapan → layani → laporan), input klik.
var Warteg = (typeof Warteg !== 'undefined') ? Warteg : {};

Warteg.tick = function (g, dt) {
  // Umur toast
  for (var i = g.toasts.length - 1; i >= 0; i--) {
    g.toasts[i].t += dt;
    if (g.toasts[i].t > 5) g.toasts.splice(i, 1);
  }
  if (g.phase === 'prep') {
    g.prepLeft -= dt;
    Warteg.tickCooking(g, dt);
    if (g.prepLeft <= 0) {
      g.phase = 'serve';
      Warteg.toast(g, 'Warteg buka! Pelanggan pertama datang jam 07:00.');
    }
    return;
  }
  if (g.phase !== 'serve') return;
  g.clockMin += dt * 60 / Warteg.CONFIG.secondsPerGameHour;
  Warteg.tickCooking(g, dt);
  Warteg.tickCustomers(g, dt);
  if (g.clockMin >= 21 * 60) Warteg.closeDay(g);
};

Warteg.closeDay = function (g) {
  var cat = g.catering;
  if (cat && cat.active && !cat.fulfilled) {
    g.money -= Warteg.CONFIG.cateringFine;
    g.stats.fines += Warteg.CONFIG.cateringFine;
    Warteg.addRep(g, Warteg.CONFIG.repCateringFail);
    Warteg.toast(g, 'Katering gagal — denda ' + Warteg.rupiah(Warteg.CONFIG.cateringFine) + ', reputasi turun.');
  }
  if (g.stats.angry === 0) Warteg.addRep(g, Warteg.CONFIG.repNoAngryDayBonus);
  g.report = {
    revenue: g.stats.revenue,
    tips: g.stats.tips,
    cateringPay: g.stats.cateringPay,
    fines: g.stats.fines,
    marketSpend: g.stats.marketSpend,
    served: g.stats.served,
    angry: g.stats.angry,
    cateringDone: cat ? cat.fulfilled : false,
    repStart: g.stats.repStart,
  };
  g.phase = 'report';
};

Warteg.buyUpgrade = function (g, id) {
  var u = null;
  for (var i = 0; i < Warteg.UPGRADES.length; i++) if (Warteg.UPGRADES[i].id === id) u = Warteg.UPGRADES[i];
  if (!u) return { ok: false, msg: 'Upgrade tidak dikenal.' };
  if (g.upgrades[id]) return { ok: false, msg: u.name + ' sudah dimiliki.' };
  if (g.money < u.price) return { ok: false, msg: 'Uang tidak cukup untuk ' + u.name + '.' };
  g.money -= u.price;
  g.upgrades[id] = true;
  return { ok: true, msg: u.name + ' dibeli — ' + u.desc + '.' };
};

Warteg.startDay = function (g) {
  if (g.phase !== 'market') return;
  var hasStock = false;
  for (var k in g.inv) if (g.inv[k] > 0) hasStock = true;
  if (!hasStock) Warteg.toast(g, 'Kamu belum beli bahan — pelanggan akan kecewa kalau stok kosong!');
  g.phase = 'prep';
  g.prepLeft = Warteg.CONFIG.prepSeconds;
  Warteg.toast(g, 'Persiapan ' + Warteg.CONFIG.prepSeconds + ' detik — masak menu hari ini!');
};

Warteg.nextDay = function (g) {
  g.day++;
  Warteg.newDay(g);
};

// ---------- Demo states untuk screenshot (?phase=...) ----------
Warteg.demoState = function (g, phase) {
  if (phase === 'noon') {
    g.money = 145000;
    g.rep = 3.4;
    g.inv = { beras: 12, ayam: 6, tempe: 8, sayur: 8, telur: 6, minyak: 10, teh: 8, cabai: 6 };
    g.stock = { rames: 5, ayam: 3, tempe: 3, asem: 2, telur: 2, sambal: 2, esteh: 4, paket: 1 };
    g.phase = 'serve';
    g.clockMin = 11 * 60 + 30;
    var wave = Warteg.WAVES[1];
    for (var i = 0; i < 4; i++) Warteg.spawnCustomer(g, wave);
    g.catering.done = Math.max(0, g.catering.portions - 2);
    return g;
  }
  if (phase === 'report') {
    // Angka konsisten: omzet 245.000 + tips 3.200 + katering 200.000 = 448.200;
    // untung = 448.200 - 98.000 = 350.200; uang = 100.000 + 350.200 = 450.200.
    g.money = 450200;
    g.rep = 3.2;
    g.stats = {
      revenue: 448200, tips: 3200, cateringPay: 200000, fines: 0,
      marketSpend: 98000, served: 21, angry: 3, cooked: 30, repStart: 3.0,
    };
    g.catering.fulfilled = true;
    g.catering.done = g.catering.portions;
    g.report = {
      revenue: 448200, tips: 3200, cateringPay: 200000, fines: 0,
      marketSpend: 98000, served: 21, angry: 3, cateringDone: true, repStart: 3.0,
    };
    g.phase = 'report';
    return g;
  }
  return g;
};

// ---------- Browser wiring (tidak dipakai saat diuji dari Node) ----------
Warteg.start = function () {
  var params = new URLSearchParams(window.location.search);
  var seed = parseInt(params.get('seed') || '0', 10) || (Date.now() % 2147483647);
  var g = Warteg.newGame(seed);
  var phase = params.get('phase');
  if (phase) Warteg.demoState(g, phase);

  var canvas = document.getElementById('game');
  var ctx = canvas.getContext('2d');

  function syncPhaseVisibility() {
    var market = document.getElementById('market-panel');
    var cook = document.getElementById('cook-panel');
    var cater = document.getElementById('catering-panel');
    if (market) market.style.display = (g.phase === 'market') ? 'block' : 'none';
    if (cook) cook.style.display = (g.phase === 'prep' || g.phase === 'serve') ? 'block' : 'none';
    if (cater) cater.style.display = (g.phase === 'prep' || g.phase === 'serve') ? 'block' : 'none';
    if (g.phase === 'report') Warteg.showReport(g); else Warteg.hideReport();
  }

  // Klik pelanggan di kanvas = layani
  canvas.addEventListener('click', function (e) {
    if (g.phase !== 'serve') return;
    var rect = canvas.getBoundingClientRect();
    var x = (e.clientX - rect.left) * 960 / rect.width;
    var y = (e.clientY - rect.top) * 540 / rect.height;
    for (var i = 0; i < g.customers.length; i++) {
      var c = g.customers[i];
      var p = Warteg.SEATS[c.seat];
      if (Math.abs(x - p.x) < 32 && Math.abs(y - (p.y - 10)) < 42) {
        var r = Warteg.serveCustomer(g, c.id);
        Warteg.toast(g, r.msg);
        Warteg.syncCook(g); Warteg.syncCatering(g); Warteg.syncHud(g);
        return;
      }
    }
  });

  // Delegasi klik tombol (beli bahan / masak / upgrade / buka / hari berikut)
  document.addEventListener('click', function (e) {
    var t = e.target.closest('[data-buy],[data-cook],[data-upgrade],#btn-open,#btn-next-day');
    if (!t) return;
    var r = null;
    if (t.dataset.buy) {
      r = Warteg.buyIngredient(g, t.dataset.buy, parseInt(t.dataset.qty, 10));
      Warteg.syncMarket(g);
    } else if (t.dataset.cook) {
      r = Warteg.startCook(g, t.dataset.cook);
      Warteg.syncCook(g);
    } else if (t.dataset.upgrade) {
      r = Warteg.buyUpgrade(g, t.dataset.upgrade);
      Warteg.syncShop(g);
    } else if (t.id === 'btn-open') {
      Warteg.startDay(g);
      syncPhaseVisibility();
    } else if (t.id === 'btn-next-day') {
      Warteg.nextDay(g);
      syncPhaseVisibility();
      Warteg.syncMarket(g);
    }
    if (r) Warteg.toast(g, r.msg);
    Warteg.syncHud(g); Warteg.syncToasts(g);
  });

  Warteg.syncMarket(g);
  Warteg.syncCook(g);
  Warteg.syncCatering(g);
  Warteg.syncHud(g);
  syncPhaseVisibility();

  var last = performance.now();
  var syncAcc = 1;
  function frame(now) {
    var dt = Math.min(0.25, (now - last) / 1000);
    last = now;
    var prevPhase = g.phase;
    Warteg.tick(g, dt);
    if (g.phase !== prevPhase) syncPhaseVisibility();
    Warteg.drawScene(g, ctx, 960, 540);
    Warteg.syncHud(g);
    syncAcc += dt;
    if (syncAcc > 0.5) {
      syncAcc = 0;
      Warteg.syncCook(g);
      Warteg.syncCatering(g);
      Warteg.syncToasts(g);
    }
    requestAnimationFrame(frame);
  }
  requestAnimationFrame(frame);
};

if (typeof module !== 'undefined') module.exports = Warteg;
if (typeof window !== 'undefined') window.addEventListener('DOMContentLoaded', Warteg.start);
