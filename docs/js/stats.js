import { ymd, parse, addDays, weekStart, today } from './util.js';

export function compute(ps) {
  const total = ps.reduce((a, p) => a + p.amount, 0), count = ps.length;
  const weeks = new Map();
  ps.forEach(p => { const k = ymd(weekStart(parse(p.date))); weeks.set(k, (weeks.get(k) || 0) + p.amount); });
  let maxKey = null, maxVal = 0;
  weeks.forEach((v, k) => { if (v > maxVal) { maxVal = v; maxKey = k; } });
  return { total, count, avg: count ? total / count : 0, maxKey, maxVal, blocks: blocks(ps) };
}

// периоды по 4 недели, последний заканчивается текущей неделей
function blocks(ps) {
  const curWeek = weekStart(today()), list = [];
  const earliest = ps.length ? ps.reduce((m, p) => p.date < m ? p.date : m, ps[0].date) : '0000-00-00';
  for (let k = 0; k < 80; k++) {
    const start = addDays(curWeek, -7 * (4 * k + 3)), end = addDays(start, 27);
    if (k > 0 && (!ps.length || ymd(end) < earliest)) break;
    const items = ps.filter(p => p.date >= ymd(start) && p.date <= ymd(end))
      .sort((a, b) => b.date.localeCompare(a.date) || b.createdAt - a.createdAt);
    list.push({ key: ymd(start), start, end, items, total: items.reduce((a, p) => a + p.amount, 0), cur: k === 0 });
  }
  list.forEach((b, i) => { const p = list[i + 1]; b.delta = p && p.total > 0 ? (b.total - p.total) / p.total : null; });
  return list;
}
