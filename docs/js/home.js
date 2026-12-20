import { S, sym, removePurchase } from './store.js';
import { compute } from './stats.js';
import { roll } from './odo.js';
import { I, group, group2, plural, esc, fmtN, fmtWD, dm, range, parse, addDays, today, haptic } from './util.js';

const open = new Set();
let armed = null, first = true;

export function renderHome() {
  document.getElementById('app').innerHTML = `
  <header class="top rise" style="--i:0"><div class="brand"><small>PRIME</small><h1>Траты</h1></div><button class="icon-btn press" data-action="settings" aria-label="Настройки">${I.sliders}</button></header>
  <div id="stats"></div>`;
  renderStats();
}

export function renderStats(newId) {
  const st = compute(S.purchases), bl = st.blocks, s = sym();
  const newBlock = newId ? bl.find(b => b.items.some(p => p.id === newId))?.key : null;
  const cls = first ? 'rise' : '';
  document.getElementById('stats').innerHTML = `
  <section class="hero ${cls}" style="--i:1">
    <div class="hero-top"><div class="lbl">Всего</div>${st.count ? `<span class="pill"><i></i>${st.count} ${plural(st.count, ['покупка', 'покупки', 'покупок'])}</span>` : ''}</div>
    <div class="total"><span class="odo" id="stTotal"></span><span class="cur">${s}</span></div>
  </section>
  <div class="tiles">
    <div class="tile ${cls}" style="--i:2"><div class="lbl">Средний чек</div>
      <div class="v"><span class="odo" id="stCheck"></span><span class="cur">${s}</span></div></div>
    <div class="tile ${cls}" style="--i:3"><div class="lbl">Самая дорогая</div>
      <div class="v"><span class="odo" id="stMax"></span><span class="cur">${s}</span></div>
      <div class="cap">${st.maxKey ? range(parse(st.maxKey), addDays(parse(st.maxKey), 6)) : ''}</div></div>
  </div>
  ${bl.length ? `<section class="table ${cls}" style="--i:4">
    <div class="t-title"><h3>По 4 недели</h3></div>
    <div class="t-head"><span>Период</span><span>Чеки</span><span>Сумма</span><span>Δ</span></div>
    ${bl.map(b => `<div class="t-block${b.cur ? ' cur' : ''}${open.has(b.key) ? ' open' : ''}${b.key === newBlock ? ' flash' : ''}" data-key="${b.key}">
      <button class="t-row" data-action="block" data-k="${b.key}">
        <span class="p num">${I.chev.replace('<svg ', '<svg class="ch" ')}<span>${fmtN.format(b.start)} – ${fmtN.format(b.end)}</span>${b.start.getFullYear() !== today().getFullYear() ? `<small>${b.start.getFullYear()}</small>` : ''}</span>
        <span class="c num">${b.items.length || '—'}</span>
        <span class="s"><span class="odo" id="bt_${b.key}"></span></span>
        ${delta(b.delta)}
      </button>
      <div class="t-body"><div>${b.items.map((p, i) => `<div class="t-line${p.id === newId ? ' new' : ''}" style="transition-delay:${open.has(b.key) ? 0 : 60 + i * 35}ms">
        <span class="d">${fmtWD.format(parse(p.date))}, ${dm(parse(p.date))}${p.note ? `<small>${esc(p.note)}</small>` : ''}</span>
        <span class="a num">${group2.format(p.amount)} ${s}</span>
        <button class="del" data-action="del" data-id="${p.id}" aria-label="Удалить">${I.trash}</button></div>`).join('')}</div></div>
    </div>`).join('')}
  </section>` : ''}`;
  first = false;
  roll('stTotal', group.format(st.total));
  roll('stCheck', group.format(st.avg));
  roll('stMax', group.format(st.maxVal));
  bl.forEach(b => roll(`bt_${b.key}`, group.format(b.total)));
}

function delta(d) {
  if (d == null) return '<span class="dl">—</span>';
  const r = Math.round(d * 100);
  if (r === 0) return '<span class="dl">0%</span>';
  return `<span class="dl ${r > 0 ? 'up' : 'down'}">${r > 0 ? '+' : '−'}${Math.abs(r)}%</span>`;
}

export function toggleBlock(k) {
  const b = document.querySelector(`.t-block[data-key="${k}"]`); if (!b) return;
  const o = !open.has(k);
  if (o) open.add(k); else open.delete(k);
  b.querySelectorAll('.t-line').forEach((l, i) => { l.style.transitionDelay = o ? `${90 + i * 40}ms` : '0ms'; });
  b.classList.toggle('open', o);
  haptic();
}

export function delPurchase(btn) {
  const id = btn.dataset.id;
  if (armed !== id) {
    document.querySelectorAll('.del.armed').forEach(x => x.classList.remove('armed'));
    armed = id; btn.classList.add('armed'); haptic(true);
    setTimeout(() => { if (armed === id) { armed = null; btn.classList.remove('armed'); } }, 3000);
    return;
  }
  armed = null; haptic(true);
  btn.closest('.t-line').classList.add('gone');
  setTimeout(() => { removePurchase(id); renderStats(); }, 380);
}
