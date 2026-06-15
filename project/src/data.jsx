// data.jsx — mock data for Grocery Saver

// ── Stores (generic, invented brands) ──────────────────────────
const STORES = {
  fresh:  { id: 'fresh',  name: 'FreshMart',     short: 'FM', color: '#15A85A', area: 'Riverside' },
  green:  { id: 'green',  name: 'GreenGrocer',   short: 'GG', color: '#3A8DDE', area: 'Old Town' },
  valu:   { id: 'valu',   name: 'ValuMart',      short: 'VM', color: '#E8893A', area: 'Eastgate' },
  corner: { id: 'corner', name: 'Corner Co-op',  short: 'CC', color: '#A05CD6', area: 'Maple St' },
  bulk:   { id: 'bulk',   name: 'Bulk Barn',     short: 'BB', color: '#D6485C', area: 'Westfield' },
};

const money = (n) => (n < 0 ? '-$' + Math.abs(n).toFixed(2) : '$' + n.toFixed(2));

// ── Receipts (parsed) ──────────────────────────────────────────
const RECEIPTS = [
  {
    id: 'r1', store: 'fresh', date: 'Today · 6:12 PM', dateShort: 'Jun 14',
    location: '210 Riverside Ave', total: 38.74, tax: 1.82, saved: 4.20, items: 9,
    lines: [
      { name: 'Organic Bananas', qty: '1.2 kg', price: 2.39, cat: 'Produce' },
      { name: 'Oat Milk 1L',     qty: '2 ×',    price: 7.18, cat: 'Dairy', unit: 3.59 },
      { name: 'Free-range Eggs', qty: '12 ct',  price: 5.49, cat: 'Dairy' },
      { name: 'Cherry Tomatoes', qty: '500 g',  price: 3.99, cat: 'Produce' },
      { name: 'Sourdough Loaf',  qty: '1 ×',    price: 4.25, cat: 'Bakery' },
      { name: 'Chicken Breast',  qty: '0.8 kg', price: 9.60, cat: 'Meat' },
      { name: 'Olive Oil 500ml', qty: '1 ×',    price: 6.49, cat: 'Pantry' },
      { name: 'Basil',           qty: '1 ×',    price: 2.49, cat: 'Produce' },
      { name: 'Sea Salt',        qty: '1 ×',    price: 1.86, cat: 'Pantry' },
    ],
  },
  { id: 'r2', store: 'green',  date: 'Jun 11 · 5:40 PM', dateShort: 'Jun 11', location: 'Old Town Market', total: 24.10, tax: 1.14, saved: 1.65, items: 6 },
  { id: 'r3', store: 'valu',   date: 'Jun 7 · 1:05 PM',  dateShort: 'Jun 7',  location: 'Eastgate Plaza',  total: 61.92, tax: 2.95, saved: 7.80, items: 14 },
  { id: 'r4', store: 'corner', date: 'Jun 3 · 8:22 AM',  dateShort: 'Jun 3',  location: 'Maple St 14',     location2: true, total: 12.40, tax: 0.59, saved: 0.40, items: 3 },
  { id: 'r5', store: 'fresh',  date: 'May 30 · 6:55 PM',  dateShort: 'May 30', location: '210 Riverside Ave', total: 44.18, tax: 2.10, saved: 5.10, items: 11 },
];

// ── Price comparison: a product across stores ──────────────────
// prices sorted best→worst handled in UI
const COMPARE = {
  'Oat Milk 1L': {
    cat: 'Dairy', unit: 'per litre', yourAvg: 3.59,
    prices: [
      { store: 'green',  price: 2.79, note: 'Own brand' },
      { store: 'valu',   price: 2.99 },
      { store: 'fresh',  price: 3.59, you: true },
      { store: 'corner', price: 3.89 },
      { store: 'bulk',   price: 3.40 },
    ],
    trend: [3.79, 3.69, 3.59, 3.59, 3.49, 3.59, 3.59], // your paid price over time
  },
  'Free-range Eggs 12ct': {
    cat: 'Dairy', unit: 'per dozen', yourAvg: 5.49,
    prices: [
      { store: 'valu',   price: 4.79 },
      { store: 'bulk',   price: 4.95 },
      { store: 'green',  price: 5.20 },
      { store: 'fresh',  price: 5.49, you: true },
      { store: 'corner', price: 5.99 },
    ],
    trend: [5.20, 5.49, 5.49, 5.65, 5.49, 5.49, 5.49],
  },
  'Olive Oil 500ml': {
    cat: 'Pantry', unit: 'per 500ml', yourAvg: 6.49,
    prices: [
      { store: 'bulk',   price: 5.49 },
      { store: 'valu',   price: 5.99 },
      { store: 'green',  price: 6.29 },
      { store: 'fresh',  price: 6.49, you: true },
      { store: 'corner', price: 7.10 },
    ],
    trend: [6.99, 6.79, 6.49, 6.49, 6.29, 6.49, 6.49],
  },
  'Chicken Breast': {
    cat: 'Meat', unit: 'per kg', yourAvg: 12.00,
    prices: [
      { store: 'valu',   price: 10.50 },
      { store: 'fresh',  price: 12.00, you: true },
      { store: 'green',  price: 12.40 },
      { store: 'bulk',   price: 11.20 },
      { store: 'corner', price: 13.90 },
    ],
    trend: [12.5, 12.0, 12.0, 11.8, 12.0, 12.0, 12.0],
  },
};

// "Smart switches" — top savings opportunities for home
const SWITCHES = [
  { product: 'Oat Milk 1L',        from: 'fresh', to: 'green', save: 0.80, freq: 'buy weekly' },
  { product: 'Free-range Eggs',    from: 'fresh', to: 'valu',  save: 0.70, freq: 'buy weekly' },
  { product: 'Olive Oil 500ml',    from: 'fresh', to: 'bulk',  save: 1.00, freq: 'monthly' },
  { product: 'Chicken Breast',     from: 'fresh', to: 'valu',  save: 1.50, freq: 'buy weekly' },
];

// ── Savings dashboard / gamification ───────────────────────────
const STATS = {
  savedYear: 342.18,
  savedMonth: 47.60,
  monthGoal: 60,
  streakWeeks: 7,
  scansThisMonth: 3,
  freeScanLimit: 5,
  level: 3,
  levelName: 'Smart Shopper',
  nextLevel: 'Bargain Pro',
  levelProgress: 0.64, // toward next
  // monthly spend (last 6 months) + saved
  months: [
    { m: 'Jan', spend: 286, saved: 22 },
    { m: 'Feb', spend: 254, saved: 31 },
    { m: 'Mar', spend: 312, saved: 28 },
    { m: 'Apr', spend: 268, saved: 44 },
    { m: 'May', spend: 241, saved: 52 },
    { m: 'Jun', spend: 138, saved: 48 },
  ],
  categories: [
    { name: 'Produce', pct: 28, color: '#15A85A' },
    { name: 'Meat',    pct: 22, color: '#D6485C' },
    { name: 'Dairy',   pct: 18, color: '#3A8DDE' },
    { name: 'Pantry',  pct: 16, color: '#E8893A' },
    { name: 'Bakery',  pct: 9,  color: '#A05CD6' },
    { name: 'Other',   pct: 7,  color: '#8E8E93' },
  ],
  badges: [
    { id: 'streak', name: '7-week streak', icon: 'flame', earned: true },
    { id: 'switch', name: 'First smart switch', icon: 'route', earned: true },
    { id: 'fifty',  name: 'Saved $50 in a month', icon: 'star', earned: true },
    { id: 'compare',name: 'Compared 25 products', icon: 'chart', earned: false },
  ],
};

// ── Shopping list (Sage-built, routed by cheapest store) ───────
const LIST = [
  { store: 'green', items: [
      { name: 'Cannellini beans', qty: '2 ×', price: 1.98, done: false },
      { name: 'Crushed tomatoes', qty: '1 ×', price: 1.29, done: false },
      { name: 'Carrots', qty: '500 g', price: 0.99, done: true },
      { name: 'Celery', qty: '1 ×', price: 1.49, done: false },
    ] },
  { store: 'valu', items: [
      { name: 'Pancetta', qty: '150 g', price: 3.20, done: false },
      { name: 'Parmesan', qty: '1 ×', price: 4.49, done: false },
      { name: 'Small pasta', qty: '500 g', price: 1.10, done: false },
    ] },
  { store: 'fresh', items: [
      { name: 'Yellow onion', qty: '2 ×', price: 0.70, done: false },
      { name: 'Garlic', qty: '1 ×', price: 0.59, done: true },
      { name: 'Fresh basil', qty: '1 ×', price: 2.49, done: false },
      { name: 'Vegetable stock', qty: '1 L', price: 1.79, done: false },
    ] },
];

Object.assign(window, { STORES, RECEIPTS, COMPARE, SWITCHES, STATS, LIST, money });
