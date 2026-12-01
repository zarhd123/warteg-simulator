// Warteg Simulator — render.js
// Gambar kanvas (tampak samping warteg) + sinkronisasi panel DOM.
var Warteg = (typeof Warteg !== 'undefined') ? Warteg : {};

Warteg.MENU_COLORS = {
  rames: '#d35400', ayam: '#f39c12', tempe: '#c0392b', asem: '#27ae60',
  telur: '#f1c40f', sambal: '#e74c3c', esteh: '#3498db', paket: '#8e44ad',
};

// Posisi kursi (anchor = tengah bangku). 8 kursi: 2 meja x 2 baris x 2 sisi.
Warteg.SEATS = [
  { x: 655, y: 352 }, { x: 725, y: 352 },
  { x: 805, y: 352 }, { x: 875, y: 352 },
  { x: 655, y: 442 }, { x: 725, y: 442 },
  { x: 805, y: 442 }, { x: 875, y: 442 },
];

Warteg.seatPos = function (seat) { return Warteg.SEATS[seat]; };

function rr(ctx, x, y, w, h, r) {
  ctx.beginPath();
  ctx.moveTo(x + r, y);
  ctx.arcTo(x + w, y, x + w, y + h, r);
  ctx.arcTo(x + w, y + h, x, y + h, r);
  ctx.arcTo(x, y + h, x, y, r);
  ctx.arcTo(x, y, x + w, y, r);
  ctx.closePath();
}

Warteg.drawScene = function (g, ctx, W, H) {
  var hour = g.clockMin / 60;
  // Langit
  var sky = ctx.createLinearGradient(0, 0, 0, 160);
  sky.addColorStop(0, '#7ec8e3'); sky.addColorStop(1, '#ffe8b3');
  ctx.fillStyle = sky; ctx.fillRect(0, 0, W, 160);
  // Matahari / bulan
  ctx.fillStyle = hour >= 18 ? '#f5f3ce' : '#ffd93b';
  ctx.beginPath(); ctx.arc(880, 55, 26, 0, Math.PI * 2); ctx.fill();
  // Awan
  ctx.fillStyle = 'rgba(255,255,255,0.85)';
  ctx.beginPath(); ctx.ellipse(150, 50, 55, 16, 0, 0, Math.PI * 2); ctx.fill();
  ctx.beginPath(); ctx.ellipse(420, 35, 45, 13, 0, 0, Math.PI * 2); ctx.fill();
  // Jalan
  ctx.fillStyle = '#5d6d7e'; ctx.fillRect(0, 470, W, H - 470);
  ctx.fillStyle = '#f7dc6f';
  for (var d = 0; d < W; d += 60) ctx.fillRect(d, 500, 30, 5);
  // Motor parkir
  ctx.fillStyle = '#2c3e50';
  ctx.beginPath(); ctx.arc(60, 505, 12, 0, Math.PI * 2); ctx.fill();
  ctx.beginPath(); ctx.arc(120, 505, 12, 0, Math.PI * 2); ctx.fill();
  ctx.fillRect(55, 488, 70, 8);
  // Bangunan warteg
  ctx.fillStyle = '#f9e79f'; ctx.fillRect(30, 150, 900, 320);
  ctx.fillStyle = '#a04000'; ctx.fillRect(30, 140, 900, 16); // atap
  ctx.fillStyle = '#7b241c'; ctx.fillRect(30, 150, 900, 8);
  // Plang
  ctx.fillStyle = '#1a1a1a'; rr(ctx, 250, 165, 460, 62, 8); ctx.fill();
  ctx.fillStyle = '#f7dc6f'; ctx.font = 'bold 26px sans-serif'; ctx.textAlign = 'center';
  ctx.fillText('WARTEG SIMULATOR', 480, 192);
  ctx.fillStyle = '#ffffff'; ctx.font = '15px sans-serif';
  ctx.fillText('Nasi Rames 10rb  •  Ayam Goreng 13rb  •  Es Teh 4rb', 480, 216);
  // Lantai
  ctx.fillStyle = '#d5c6a5'; ctx.fillRect(30, 440, 900, 30);

  // --- Dapur (kiri) ---
  ctx.fillStyle = '#6e2c00'; ctx.font = 'bold 14px sans-serif'; ctx.textAlign = 'left';
  ctx.fillText('DAPUR', 60, 250);
  // Kompor + wajan
  ctx.fillStyle = '#2c3e50'; rr(ctx, 60, 380, 220, 55, 6); ctx.fill();
  ctx.fillStyle = '#e74c3c';
  ctx.beginPath(); ctx.arc(110, 372, 26, 0, Math.PI); ctx.fill();
  ctx.beginPath(); ctx.arc(230, 372, 26, 0, Math.PI); ctx.fill();
  ctx.fillStyle = '#f1c40f'; ctx.font = '11px sans-serif'; ctx.textAlign = 'center';
  ctx.fillText('KOMPOR', 170, 415);
  // Panci nasi
  ctx.fillStyle = '#b0b7bd'; rr(ctx, 90, 300, 60, 45, 6); ctx.fill();
  ctx.fillStyle = '#ffffff'; ctx.beginPath(); ctx.ellipse(120, 302, 30, 8, 0, 0, Math.PI * 2); ctx.fill();
  ctx.fillStyle = '#2c3e50'; ctx.fillText('NASI', 120, 330);
  // Slot masak (progress)
  for (var s = 0; s < Warteg.cookSlots(g); s++) {
    var slot = g.cooking[s];
    ctx.fillStyle = 'rgba(0,0,0,0.55)'; rr(ctx, 60, 258 + s * 26, 220, 20, 5); ctx.fill();
    if (slot) {
      var menu = Warteg.menuById(slot.menuId);
      var frac = 1 - slot.left / slot.total;
      ctx.fillStyle = Warteg.MENU_COLORS[slot.menuId];
      rr(ctx, 62, 260 + s * 26, 216 * frac, 16, 4); ctx.fill();
      ctx.fillStyle = '#fff'; ctx.font = '11px sans-serif'; ctx.textAlign = 'left';
      ctx.fillText(menu.short + ' ' + Math.ceil(slot.left) + ' dtk', 66, 272 + s * 26);
    } else {
      ctx.fillStyle = '#bbb'; ctx.font = '11px sans-serif'; ctx.textAlign = 'left';
      ctx.fillText('kompor ' + (s + 1) + ' kosong', 66, 272 + s * 26);
    }
  }

  // --- Etalase (tengah) ---
  ctx.fillStyle = '#6e2c00'; ctx.font = 'bold 14px sans-serif'; ctx.textAlign = 'left';
  ctx.fillText('ETALASE', 330, 250);
  ctx.fillStyle = '#aed6f1'; rr(ctx, 330, 265, 270, 170, 8); ctx.fill();
  ctx.strokeStyle = '#7b241c'; ctx.lineWidth = 4; rr(ctx, 330, 265, 270, 170, 8); ctx.stroke();
  ctx.lineWidth = 1;
  var order = ['rames', 'ayam', 'tempe', 'asem', 'telur', 'sambal', 'esteh', 'paket'];
  for (var i = 0; i < order.length; i++) {
    var m = Warteg.menuById(order[i]);
    var tx = 340 + (i % 4) * 66;
    var ty = 278 + Math.floor(i / 4) * 82;
    ctx.fillStyle = '#fff'; rr(ctx, tx, ty, 58, 70, 5); ctx.fill();
    ctx.fillStyle = Warteg.MENU_COLORS[m.id];
    ctx.beginPath(); ctx.ellipse(tx + 29, ty + 24, 20, 12, 0, 0, Math.PI * 2); ctx.fill();
    ctx.fillStyle = '#222'; ctx.font = 'bold 10px sans-serif'; ctx.textAlign = 'center';
    ctx.fillText(m.short, tx + 29, ty + 50);
    var st = g.stock[m.id];
    ctx.fillStyle = st > 0 ? '#1e8449' : '#c0392b';
    ctx.font = 'bold 12px sans-serif';
    ctx.fillText('x' + st, tx + 29, ty + 64);
  }

  // --- Meja & kursi (kanan) ---
  ctx.fillStyle = '#6e2c00'; ctx.font = 'bold 14px sans-serif'; ctx.textAlign = 'left';
  ctx.fillText('LESEHAN', 640, 250);
  var tables = [{ x: 690, y: 368 }, { x: 840, y: 368 }, { x: 690, y: 458 }, { x: 840, y: 458 }];
  for (var t = 0; t < tables.length; t++) {
    ctx.fillStyle = '#7e5109';
    ctx.beginPath(); ctx.ellipse(tables[t].x, tables[t].y, 42, 12, 0, 0, Math.PI * 2); ctx.fill();
  }
  // Pelanggan
  for (var c = 0; c < g.customers.length; c++) {
    var cust = g.customers[c];
    var pos = Warteg.SEATS[cust.seat];
    var type = Warteg.CUSTOMER_TYPES[cust.type];
    // badan
    ctx.fillStyle = type.color; rr(ctx, pos.x - 16, pos.y - 12, 32, 26, 8); ctx.fill();
    // kepala
    ctx.fillStyle = type.skin; ctx.beginPath(); ctx.arc(pos.x, pos.y - 22, 12, 0, Math.PI * 2); ctx.fill();
    if (cust.type === 'buruh') { ctx.fillStyle = '#f39c12'; ctx.fillRect(pos.x - 12, pos.y - 34, 24, 6); }
    if (cust.type === 'kantoran') { ctx.fillStyle = '#fff'; ctx.fillRect(pos.x - 2, pos.y - 12, 4, 14); }
    // bubble pesanan
    var menu = Warteg.menuById(cust.menuId);
    var label = menu.short + (cust.wantSambal ? ' +Sambal' : '');
    ctx.font = 'bold 12px sans-serif';
    var bw = ctx.measureText(label).width + 16;
    ctx.fillStyle = 'rgba(255,255,255,0.95)';
    rr(ctx, pos.x - bw / 2, pos.y - 72, bw, 22, 8); ctx.fill();
    ctx.strokeStyle = '#888'; ctx.stroke();
    ctx.fillStyle = '#222'; ctx.textAlign = 'center';
    ctx.fillText(label, pos.x, pos.y - 57);
    // bar sabar
    var frac = Math.max(0, cust.patience / cust.maxPatience);
    ctx.fillStyle = '#ccc'; ctx.fillRect(pos.x - bw / 2, pos.y - 48, bw, 5);
    ctx.fillStyle = frac > 0.5 ? '#27ae60' : (frac > 0.25 ? '#f39c12' : '#e74c3c');
    ctx.fillRect(pos.x - bw / 2, pos.y - 48, bw * frac, 5);
  }

  // Gelap malam
  if (hour >= 17) {
    ctx.fillStyle = 'rgba(20,30,80,' + (hour >= 19 ? 0.28 : 0.15) + ')';
    ctx.fillRect(0, 0, W, H);
  }
};
// ---------- Panel DOM ----------
Warteg.$ = function (id) { return document.getElementById(id); };

Warteg.syncHud = function (g) {
  var $ = Warteg.$;
  if ($('hud-day')) $('hud-day').textContent = 'Hari ' + g.day + ' — ' + Warteg.weekdayOf(g.day);
  if ($('hud-clock')) $('hud-clock').textContent = Warteg.clockText(g);
  if ($('hud-money')) $('hud-money').textContent = Warteg.rupiah(g.money);
  if ($('hud-rep')) {
    var s = '';
    for (var i = 1; i <= 5; i++) s += (i <= Warteg.stars(g) ? '★' : '☆');
    $('hud-rep').textContent = s + ' (' + g.rep.toFixed(1) + ')';
  }
  if ($('hud-event')) {
    $('hud-event').textContent = g.event ? g.event.name + ': ' + g.event.desc : 'Cuaca cerah — hari biasa.';
  }
  if ($('phase-label')) {
    $('phase-label').textContent =
      g.phase === 'market' ? 'PASAR PAGI — belanja bahan' :
      g.phase === 'prep' ? 'PERSIAPAN — masak untuk hari ini (' + Math.ceil(g.prepLeft) + ' dtk)' :
      g.phase === 'serve' ? (Warteg.currentWave(g) ? 'MELAYANI — ' + Warteg.currentWave(g).name : 'Warteg buka — masak selagi sepi') :
      'TUTUP — laporan hari ' + g.day;
  }
};

Warteg.syncMarket = function (g) {
  var tbody = Warteg.$('market-rows');
  if (!tbody) return;
  var html = '';
  for (var i = 0; i < Warteg.INGREDIENTS.length; i++) {
    var ing = Warteg.INGREDIENTS[i];
    var d = g.priceDelta[ing.id];
    var arrow = d > 0.02 ? '▲' : (d < -0.02 ? '▼' : '•');
    html += '<tr><td>' + ing.name + '</td><td>' + Warteg.rupiah(ing.base) + '</td>' +
      '<td class="' + (d > 0.02 ? 'up' : (d < -0.02 ? 'down' : '')) + '">' + arrow + ' ' + Warteg.rupiah(g.prices[ing.id]) + '</td>' +
      '<td>' + g.inv[ing.id] + ' ' + ing.unit + '</td>' +
      '<td><button data-buy="' + ing.id + '" data-qty="1">+1</button> ' +
      '<button data-buy="' + ing.id + '" data-qty="5">+5</button></td></tr>';
  }
  tbody.innerHTML = html;
  var sug = Warteg.suggestShopping(g);
  var hint = Warteg.$('market-hint');
  if (hint) hint.textContent = 'Paket belanja saran (6 Rames, 3 Ayam, 4 Tempe, 3 Telur, 3 Asem, 4 Es Teh, 2 Paket): ' + Warteg.rupiah(sug.cost) + '. Uangmu: ' + Warteg.rupiah(g.money) + '.';
};

Warteg.syncCook = function (g) {
  var grid = Warteg.$('cook-grid');
  if (!grid) return;
  var html = '';
  for (var i = 0; i < Warteg.MENUS.length; i++) {
    var m = Warteg.MENUS[i];
    var needs = [];
    for (var k in m.needs) needs.push(Warteg.ingredientById(k).name + '×' + m.needs[k]);
    var can = Warteg.canCook(g, m.id);
    var cookingThis = 0;
    for (var s = 0; s < g.cooking.length; s++) if (g.cooking[s].menuId === m.id) cookingThis++;
    html += '<button class="cook-btn" data-cook="' + m.id + '" ' + (can.ok ? '' : 'disabled') + '>' +
      '<b>' + m.name + '</b><span class="price">' + Warteg.rupiah(m.price) + '</span>' +
      '<span class="needs">' + needs.join(' + ') + ' • ' + m.cookTime + ' dtk</span>' +
      '<span class="stock">Stok: ' + g.stock[m.id] + (cookingThis ? ' • masak ' + cookingThis : '') + '</span>' +
      (can.ok ? '' : '<span class="why">' + can.msg + '</span>') +
      '</button>';
  }
  grid.innerHTML = html;
};

Warteg.syncCatering = function (g) {
  var el = Warteg.$('catering-body');
  if (!el) return;
  var cat = g.catering;
  if (!cat || !cat.active) { el.innerHTML = '<p>Tidak ada order katering hari ini.</p>'; return; }
  var menu = Warteg.menuById(cat.menuId);
  var pct = Math.min(100, Math.round(cat.done / cat.portions * 100));
  el.innerHTML = '<b>KATERING: ' + cat.portions + ' porsi ' + menu.name + '</b>' +
    '<div class="bar"><div class="bar-fill" style="width:' + pct + '%"></div></div>' +
    '<p>' + cat.done + '/' + cat.portions + ' porsi • Bayar ' + Warteg.rupiah(cat.pay) +
    ' • Deadline sebelum 21:00' + (cat.fulfilled ? ' • <b class="ok">SELESAI ✓</b>' : '') + '</p>' +
    (cat.fulfilled ? '' : '<p class="warn">Porsi yang dimasak otomatis masuk ke katering dulu.</p>');
};

Warteg.syncToasts = function (g) {
  var el = Warteg.$('toast-wrap');
  if (!el) return;
  var html = '';
  var list = g.toasts.slice(-4);
  for (var i = 0; i < list.length; i++) html += '<div class="toast">' + list[i].text + '</div>';
  el.innerHTML = html;
};

Warteg.showReport = function (g) {
  var ov = Warteg.$('report-overlay');
  var body = Warteg.$('report-body');
  if (!ov || !body || !g.report) return;
  var r = g.report;
  // revenue sudah termasuk tips + katering (lihat serveCustomer & tickCooking),
  // jadi untung = revenue - denda - biaya bahan (jangan ditambah lagi).
  var net = r.revenue - r.fines - r.marketSpend;
  body.innerHTML =
    '<h2>Laporan Hari ' + g.day + ' — ' + Warteg.weekdayOf(g.day) + '</h2>' +
    '<table class="report-table">' +
    '<tr><td>Omzet penjualan</td><td>' + Warteg.rupiah(r.revenue - r.cateringPay - r.tips) + '</td></tr>' +
    '<tr><td>Tips QRIS</td><td>' + Warteg.rupiah(r.tips) + '</td></tr>' +
    '<tr><td>Katering (' + (r.cateringDone ? 'selesai' : 'gagal') + ')</td><td>' + Warteg.rupiah(r.cateringPay) + '</td></tr>' +
    '<tr><td>Denda katering</td><td>-' + Warteg.rupiah(r.fines) + '</td></tr>' +
    '<tr><td>Biaya bahan (pasar)</td><td>-' + Warteg.rupiah(r.marketSpend) + '</td></tr>' +
    '<tr class="total"><td>Untung / Rugi</td><td>' + Warteg.rupiah(net) + '</td></tr>' +
    '<tr><td>Pelanggan dilayani</td><td>' + r.served + ' orang</td></tr>' +
    '<tr><td>Pelanggan marah</td><td>' + r.angry + ' orang</td></tr>' +
    '<tr><td>Reputasi</td><td>' + r.repStart.toFixed(1) + ' → ' + g.rep.toFixed(1) + ' ★</td></tr>' +
    '<tr><td>Uang sekarang</td><td>' + Warteg.rupiah(g.money) + '</td></tr>' +
    '</table>';
  Warteg.syncShop(g);
  ov.style.display = 'block';
};

Warteg.syncShop = function (g) {
  var grid = Warteg.$('shop-grid');
  if (!grid) return;
  var html = '';
  for (var i = 0; i < Warteg.UPGRADES.length; i++) {
    var u = Warteg.UPGRADES[i];
    var owned = g.upgrades[u.id];
    var afford = g.money >= u.price;
    html += '<div class="shop-card"><b>' + u.name + '</b><p>' + u.desc + '</p>' +
      '<p>' + Warteg.rupiah(u.price) + '</p>' +
      (owned ? '<button disabled>DIMILIKI ✓</button>' :
        '<button data-upgrade="' + u.id + '" ' + (afford ? '' : 'disabled') + '>Beli</button>') +
      '</div>';
  }
  grid.innerHTML = html;
};

Warteg.hideReport = function () {
  var ov = Warteg.$('report-overlay');
  if (ov) ov.style.display = 'none';
};

if (typeof module !== 'undefined') module.exports = Warteg;
