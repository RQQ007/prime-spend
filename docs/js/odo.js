const DIGITS = '<span class="oc">' + '0123456789'.split('').map(x => `<span>${x}</span>`).join('') + '</span>';
function mkSlot(ch) {
  const s = document.createElement('span'), d = /\d/.test(ch);
  s.className = d ? 'od' : 'os'; s.dataset.t = d ? 'd' : ch;
  if (d) s.innerHTML = DIGITS; else s.textContent = ch;
  s._d = ch; return s;
}
export function odo(el, str, from) {
  if (!el) return;
  if (from != null && !el._slots && from !== str) { build(el, from, true); void el.offsetWidth; }
  build(el, str, false);
}
function build(el, str, instant) {
  const chars = [...str].reverse(), slots = el._slots || (el._slots = []);
  const setT = n => { n.firstChild.style.transform = `translateY(${-n._d * 10}%)`; };
  const raf2 = f => requestAnimationFrame(() => requestAnimationFrame(f));
  for (let i = 0; i < chars.length; i++) {
    const ch = chars[i], dig = /\d/.test(ch), t = dig ? 'd' : ch;
    let s = slots[i];
    if (s && s.dataset.t === t) {
      if (dig) {
        s._d = ch;
        if (instant) { s.firstChild.style.transition = 'none'; setT(s); void s.offsetWidth; s.firstChild.style.transition = ''; }
        else setT(s);
      }
      continue;
    }
    const n = mkSlot(ch);
    if (s) s.replaceWith(n);
    else { el.querySelectorAll('.out').forEach(x => x.remove()); el.prepend(n); if (!instant) n.classList.add('in'); }
    slots[i] = n;
    if (!dig) { if (!instant) raf2(() => n.classList.remove('in')); continue; }
    if (instant) { n.firstChild.style.transition = 'none'; setT(n); void n.offsetWidth; n.firstChild.style.transition = ''; }
    else raf2(() => { n.classList.remove('in'); setT(n); });
  }
  while (slots.length > chars.length) {
    const s = slots.pop();
    if (instant) { s.remove(); continue; }
    s.classList.add('out'); setTimeout(() => s.remove(), 500);
  }
}
const prev = {};
/* число прокручивается от прошлого значения */
export function roll(id, str) {
  const el = document.getElementById(id);
  if (!el) return;
  odo(el, str, prev[id] ?? str.replace(/\d/g, '0'));
  prev[id] = str;
}
