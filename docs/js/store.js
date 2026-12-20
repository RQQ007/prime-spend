import { SYMBOLS } from './util.js';
const KEY = 'primeSpend.purchases.v1', SKEY = 'primeSpend.settings.v1';
const read = (k, d) => { try { return JSON.parse(localStorage.getItem(k)) ?? d; } catch { return d; } };
const write = (k, v) => { try { localStorage.setItem(k, JSON.stringify(v)); } catch {} };

export const S = {
  purchases: read(KEY, []),
  settings: Object.assign({ currency: 'KZT' }, read(SKEY, {})),
};
if (!S.settings.kztMigrated) {
  if (S.settings.currency === 'RUB') S.settings.currency = 'KZT';
  S.settings.kztMigrated = true; write(SKEY, S.settings);
}
export const sym = () => SYMBOLS[S.settings.currency] || '₸';
export const save = () => write(KEY, S.purchases);
export const saveSettings = () => write(SKEY, S.settings);
export function addPurchase(amount, date, note) {
  const id = crypto.randomUUID?.() || String(Date.now() + Math.random());
  S.purchases.push({ id, amount, date, note: (note || '').trim(), createdAt: Date.now() });
  save(); return id;
}
export function removePurchase(id) { S.purchases = S.purchases.filter(p => p.id !== id); save(); }
export function clearAll() { S.purchases = []; save(); }
export function recentStores(n = 6) {
  const seen = new Set(), out = [];
  for (const p of [...S.purchases].sort((a, b) => b.createdAt - a.createdAt)) {
    if (p.note && !seen.has(p.note)) { seen.add(p.note); out.push(p.note); }
    if (out.length === n) break;
  }
  return out;
}
