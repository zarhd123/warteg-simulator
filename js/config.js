// Warteg Simulator — config.js
// Semua angka ekonomi & gameplay. Harga bahan dipilih supaya modal tiap menu
// (jumlah harga bahan) sama persis dengan bedah prototipe.
var Warteg = (typeof Warteg !== 'undefined') ? Warteg : {};

Warteg.CONFIG = {
  startMoney: 100000,
  secondsPerGameHour: 20,   // 1 jam game = 20 detik nyata (06:00-21:00 = 300 dtk)
  prepSeconds: 120,         // fase masak persiapan sebelum gelombang pertama
  basePatience: 40,         // detik sabar pelanggan
  patienceKipasBonus: 10,
  baseSeats: 4,
  kursiBonusSeats: 4,
  repStart: 3.0,
  repHappy: 0.06,           // per pelanggan dilayani
  repAngry: -0.08,          // per pelanggan pergi marah
  repNoAngryDayBonus: 0.2,
  repCateringFail: -0.5,
  cateringFine: 50000,
  cateringPayMultiplier: 1.5, // katering borongan + deadline: bayar 1,5x harga eceran
  marketFluctuation: 0.20,  // harga pasar naik-turun ±20% tiap hari
};

Warteg.INGREDIENTS = [
  { id: 'beras',  name: 'Beras',  base: 2000, unit: 'kg' },
  { id: 'ayam',   name: 'Ayam',   base: 6000, unit: 'kg' },
  { id: 'tempe',  name: 'Tempe',  base: 1000, unit: 'papan' },
  { id: 'sayur',  name: 'Sayur',  base: 1000, unit: 'ikat' },
  { id: 'telur',  name: 'Telur',  base: 2000, unit: 'butir' },
  { id: 'minyak', name: 'Minyak', base: 1000, unit: 'L' },
  { id: 'teh',    name: 'Teh',    base: 1000, unit: 'bungkus' },
  { id: 'cabai',  name: 'Cabai',  base: 1000, unit: 'ons' },
];

// Modal = jumlah harga bahan (dicek di playtest): Rames 4rb, Ayam 7rb,
// Tempe 2rb, Asem 2rb, Telur 3rb, Sambal 1rb, Es Teh 1rb, Paket 9rb.
Warteg.MENUS = [
  { id: 'rames',  name: 'Nasi Rames',   short: 'Rames', price: 10000, cookTime: 15, kind: 'main',  weight: 30, needs: { beras: 1, sayur: 1, tempe: 1 } },
  { id: 'ayam',   name: 'Ayam Goreng',  short: 'Ayam',  price: 13000, cookTime: 25, kind: 'main',  weight: 20, needs: { ayam: 1, minyak: 1 } },
  { id: 'tempe',  name: 'Tempe Goreng', short: 'Tempe', price: 5000,  cookTime: 10, kind: 'main',  weight: 12, needs: { tempe: 1, minyak: 1 } },
  { id: 'asem',   name: 'Sayur Asem',   short: 'Asem',  price: 5000,  cookTime: 12, kind: 'main',  weight: 10, needs: { sayur: 1, cabai: 1 } },
  { id: 'telur',  name: 'Telur Dadar',  short: 'Telur', price: 7000,  cookTime: 12, kind: 'main',  weight: 12, needs: { telur: 1, minyak: 1 } },
  { id: 'sambal', name: 'Sambal',       short: 'Sambal', price: 3000, cookTime: 5,  kind: 'addon', weight: 0,  needs: { cabai: 1 } },
  { id: 'esteh',  name: 'Es Teh',       short: 'Es Teh', price: 4000, cookTime: 5,  kind: 'drink', weight: 10, needs: { teh: 1 } },
  { id: 'paket',  name: 'Paket Kenyang', short: 'Paket', price: 16000, cookTime: 25, kind: 'main',  weight: 6,  needs: { beras: 1, ayam: 1, teh: 1 } },
];

Warteg.WAVES = [
  { id: 'pagi',  name: 'Pagi — Buruh',    startHour: 7,  endHour: 9,  baseInterval: 10, type: 'buruh' },
  { id: 'siang', name: 'Siang — Kantoran', startHour: 11, endHour: 13, baseInterval: 8, type: 'kantoran' },
  { id: 'malam', name: 'Malam — Tetangga', startHour: 17, endHour: 20, baseInterval: 9, type: 'tetangga' },
];

Warteg.CUSTOMER_TYPES = {
  buruh:    { name: 'Buruh',    color: '#e67e22', skin: '#f1c27d' },
  kantoran: { name: 'Kantoran', color: '#2c3e50', skin: '#f1c27d' },
  tetangga: { name: 'Tetangga', color: '#27ae60', skin: '#e0ac69' },
};

Warteg.UPGRADES = [
  { id: 'kompor2', name: 'Kompor 2',  desc: 'Masak 2 menu sekaligus',        price: 50000 },
  { id: 'kursi',   name: 'Kursi +4',  desc: '+4 pelanggan bisa duduk',       price: 30000 },
  { id: 'kipas',   name: 'Kipas',     desc: 'Pelanggan sabar +10 detik',     price: 25000 },
  { id: 'qris',    name: 'QRIS',      desc: '+10% tips dari kantoran',       price: 40000 },
];

// Katering: menu acak, porsi & bayar = porsi x harga x 1,5 (borongan ber-deadline).
// Contoh spek (20 Rames = 200rb) diskalakan supaya muat di kapasitas masak 1 hari.
Warteg.CATERING_OPTIONS = [
  { menuId: 'rames', portions: 15 },
  { menuId: 'ayam', portions: 10 },
  { menuId: 'paket', portions: 8 },
];

Warteg.WEEKDAYS = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Ahad'];

// RNG sederhana yang bisa di-seed (deterministik untuk playtest).
Warteg.makeRng = function (seed) {
  var s = seed >>> 0 || 1;
  return function () {
    s = (s + 0x6D2B79F5) >>> 0;
    var t = s;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
};

Warteg.rupiah = function (n) {
  var neg = n < 0;
  var s = String(Math.abs(Math.round(n))).replace(/\B(?=(\d{3})+(?!\d))/g, '.');
  return (neg ? '-Rp ' : 'Rp ') + s;
};

Warteg.menuById = function (id) {
  for (var i = 0; i < Warteg.MENUS.length; i++) if (Warteg.MENUS[i].id === id) return Warteg.MENUS[i];
  return null;
};

Warteg.ingredientById = function (id) {
  for (var i = 0; i < Warteg.INGREDIENTS.length; i++) if (Warteg.INGREDIENTS[i].id === id) return Warteg.INGREDIENTS[i];
  return null;
};

Warteg.menuCost = function (menu) {
  var c = 0;
  for (var k in menu.needs) c += Warteg.ingredientById(k).base * menu.needs[k];
  return c;
};

if (typeof module !== 'undefined') module.exports = Warteg;
