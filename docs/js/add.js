import { S, sym, addPurchase, recentStores } from './store.js';
import { odo } from './odo.js';
import { renderStats } from './home.js';
import { I, ymd, parse, addDays, today, dm, group, esc, haptic } from './util.js';

const A = { input: '', date: ymd(today()), note: '' };
const $ = id => document.getElementById(id);
let sheet, scrim, sl;
export const isOpen = () => sheet.classList.contains('open');
const value = () => parseFloat((A.input || '0').replace(',', '.')) || 0;

export function initAdd() {
  sheet = $('addSheet'); scrim = $('scrim');
  sheet.innerHTML = `<div class="grabber"></div>
    <div class="a-head stg" style="--i:0">
      <label class="date-pill press">${I.cal}<span id="dateText"></span><input type="date" id="fDate"></label>
      <button class="icon-btn press" data-action="close" aria-label="Закрыть">${I.x}</button>
    </div>
    <input class="store stg" style="--i:1" id="fNote" placeholder="Магазин" autocomplete="off" enterkeyhint="done">
    <div class="chips stg" style="--i:1" id="chips"></div>
    <div class="amount-wrap stg" style="--i:2" id="amtWrap"><span class="amount odo zero" id="amt"></span><span class="cur" id="amtCur"></span></div>
    <div class="keypad stg" style="--i:3">${['1','2','3','4','5','6','7','8','9',',','0','del'].map(k => `<button class="key" data-key="${k}" aria-label="${k === 'del' ? 'Стереть' : k}">${k === 'del' ? I.back : `<span>${k}</span>`}</button>`).join('')}</div>
    <div class="slider off stg" style="--i:4" id="slider">
      <div class="s-fill" id="sFill"></div>
      <div class="chev">${I.chev}${I.chev}${I.chev}</div>
      <div class="knob" id="knob"><div class="knob-body" id="knobBody">${I.go}${I.ok}</div></div>
    </div>`;
  const fDate = $('fDate'), fNote = $('fNote');
  fDate.onchange = () => { if (fDate.value) { A.date = fDate.value; updateDate(); haptic(true); } };
  fNote.oninput = () => { A.note = fNote.value; syncChips(); };
  fNote.onkeydown = e => { if (e.key === 'Enter') fNote.blur(); };
  bindKeys(); initSlider(); sl = $('slider');
  odo($('amt'), '0');
}

export function openAdd() {
  A.input = ''; A.note = ''; A.date = ymd(today());
  $('fNote').value = ''; $('fDate').value = A.date; $('amtCur').textContent = sym();
  renderChips(); updateDate(); updateAmount();
  haptic();
  requestAnimationFrame(() => { sheet.classList.add('open'); scrim.classList.add('open'); document.body.classList.add('sheet-open'); });
}
export function closeAdd() {
  document.activeElement?.blur?.();
  sheet.classList.remove('open'); scrim.classList.remove('open'); document.body.classList.remove('sheet-open');
}

function updateDate() {
  const t = ymd(today()), y = ymd(addDays(today(), -1));
  $('dateText').textContent = A.date === t ? 'Сегодня' : A.date === y ? 'Вчера' : dm(parse(A.date));
}
function renderChips() {
  $('chips').innerHTML = recentStores().map(c => `<button class="chip" data-action="chip" data-v="${esc(c)}">${esc(c)}</button>`).join('');
  syncChips();
}
const syncChips = () => document.querySelectorAll('#chips .chip').forEach(c => c.classList.toggle('on', c.dataset.v === A.note));
export function pickChip(v) { A.note = A.note === v ? '' : v; $('fNote').value = A.note; syncChips(); haptic(); }

function updateAmount() {
  let text = '0';
  if (A.input) { const [i, f] = A.input.split(','); text = group.format(+i || 0) + (f !== undefined ? ',' + f : ''); }
  odo($('amt'), text);
  $('amt').classList.toggle('zero', !A.input);
  $('slider')?.classList.toggle('off', value() <= 0);
}

function bindKeys() {
  document.querySelectorAll('#addSheet .key').forEach(k => {
    let hold;
    k.onpointerdown = () => {
      k.classList.add('down');
      if (k.dataset.key === 'del') hold = setTimeout(() => { A.input = ''; updateAmount(); haptic(true); }, 480);
    };
    const up = () => { clearTimeout(hold); setTimeout(() => k.classList.remove('down'), 70); };
    k.onpointerup = up; k.onpointerleave = up; k.onpointercancel = up;
  });
}
export function pressKey(k) {
  let s = A.input;
  if (k === 'del') s = s.slice(0, -1);
  else if (k === ',') { if (s.includes(',')) return deny(); s = s ? s + ',' : '0,'; }
  else {
    const c = s.indexOf(',');
    if (c >= 0) { if (s.length - c > 2) return deny(); s += k; }
    else if (s === '0') s = k;
    else if (s.length < 8) s += k;
    else return deny();
  }
  A.input = s; haptic(); updateAmount();
}
function deny() {
  const w = $('amtWrap');
  w.classList.remove('shake'); void w.offsetWidth; w.classList.add('shake');
  haptic(true);
}

/* свайп вправо — добавить */
function initSlider() {
  const sl = $('slider'), knob = $('knob'), body = $('knobBody'), fill = $('sFill');
  const KW = 56;
  let x = 0, startX = 0, max = 0, dragging = false, lastX = 0, lastT = 0, armed = false, relax;
  const place = () => {
    knob.style.transform = `translateX(${x}px)`;
    fill.style.width = `${x + KW}px`;
    sl.querySelector('.chev').style.opacity = String(Math.max(0, 1 - x / ((max || 200) * 0.6)));
  };
  const nudge = () => { sl.classList.remove('nudge'); void sl.offsetWidth; sl.classList.add('nudge'); };
  sl.onpointerdown = e => {
    if (sl.classList.contains('done')) return;
    if (value() <= 0) { deny(); nudge(); return; }
    const kr = knob.getBoundingClientRect();
    if (e.clientX > kr.right + 20) { nudge(); haptic(); return; }
    sl.setPointerCapture(e.pointerId);
    max = sl.clientWidth - 10 - KW;
    dragging = true; armed = false; startX = e.clientX - x; lastX = e.clientX; lastT = performance.now();
    sl.classList.remove('release', 'nudge'); sl.classList.add('drag');
    body.style.transform = 'scale(1.08)';
    document.activeElement?.blur?.();
    haptic();
  };
  sl.onpointermove = e => {
    if (!dragging) return;
    const now = performance.now(), dt = Math.max(1, now - lastT), v = (e.clientX - lastX) / dt;
    lastX = e.clientX; lastT = now;
    let nx = e.clientX - startX;
    if (nx > max) nx = max + (nx - max) * 0.18;
    if (nx < 0) nx = nx * 0.18;
    x = nx; place();
    const s = Math.min(0.32, Math.abs(v) * 0.11);
    body.style.transform = `scale(${1.08 + s}, ${1.08 - s * 0.55})`;
    clearTimeout(relax); relax = setTimeout(() => { body.style.transform = 'scale(1.08)'; }, 70);
    const nowArmed = x >= max * 0.86;
    if (nowArmed !== armed) { armed = nowArmed; haptic(true); }
  };
  sl.onpointerup = sl.onpointercancel = () => {
    if (!dragging) return;
    dragging = false; clearTimeout(relax);
    sl.classList.remove('drag'); sl.classList.add('release');
    body.style.transform = '';
    if (armed) { x = max; place(); complete(); } else { x = 0; place(); }
  };
  function complete() {
    sl.classList.add('done'); haptic(true);
    const id = addPurchase(value(), A.date, A.note);
    setTimeout(() => {
      closeAdd();
      window.scrollTo({ top: 0, behavior: 'smooth' });
      setTimeout(() => renderStats(id), 520);
      setTimeout(() => { sl.classList.remove('done', 'release'); x = 0; place(); A.input = ''; updateAmount(); }, 900);
    }, 800);
  }
}
