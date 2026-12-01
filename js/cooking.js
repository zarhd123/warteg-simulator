// Warteg Simulator — cooking.js
// Slot masak (1, atau 2 kalau punya Kompor 2). Porsi yang selesai masuk
// etalase — kecuali menu katering yang masih kurang, masuk ke order katering.
var Warteg = (typeof Warteg !== 'undefined') ? Warteg : {};

Warteg.canCook = function (g, menuId) {
  var menu = Warteg.menuById(menuId);
  if (!menu) return { ok: false, msg: 'Menu tidak dikenal.' };
  if (g.phase !== 'prep' && g.phase !== 'serve') return { ok: false, msg: 'Dapur belum buka.' };
  if (g.cooking.length >= Warteg.cookSlots(g)) return { ok: false, msg: 'Kompor penuh — tunggu yang sedang dimasak.' };
  for (var k in menu.needs) {
    if (g.inv[k] < menu.needs[k]) {
      return { ok: false, msg: 'Bahan kurang: ' + Warteg.ingredientById(k).name + ' (butuh ' + menu.needs[k] + ').' };
    }
  }
  return { ok: true };
};

Warteg.startCook = function (g, menuId) {
  var chk = Warteg.canCook(g, menuId);
  if (!chk.ok) return chk;
  var menu = Warteg.menuById(menuId);
  for (var k in menu.needs) g.inv[k] -= menu.needs[k];
  g.cooking.push({ menuId: menuId, left: menu.cookTime, total: menu.cookTime });
  return { ok: true, msg: 'Memasak ' + menu.name + ' (' + menu.cookTime + ' dtk)...' };
};

Warteg.tickCooking = function (g, dt) {
  for (var i = g.cooking.length - 1; i >= 0; i--) {
    var slot = g.cooking[i];
    slot.left -= dt;
    if (slot.left > 0) continue;
    g.cooking.splice(i, 1);
    var menu = Warteg.menuById(slot.menuId);
    g.stats.cooked++;
    var cat = g.catering;
    if (cat && cat.active && !cat.fulfilled && cat.menuId === slot.menuId) {
      cat.done++;
      Warteg.toast(g, '1 porsi ' + menu.name + ' → Katering (' + cat.done + '/' + cat.portions + ').');
      if (cat.done >= cat.portions) {
        cat.fulfilled = true;
        g.money += cat.pay;
        g.stats.cateringPay += cat.pay;
        g.stats.revenue += cat.pay;
        Warteg.toast(g, 'Katering selesai! Dibayar ' + Warteg.rupiah(cat.pay) + '.');
      }
    } else {
      g.stock[slot.menuId]++;
    }
  }
};

if (typeof module !== 'undefined') module.exports = Warteg;
