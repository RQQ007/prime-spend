export const pad = n => String(n).padStart(2, '0');
export const ymd = d => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
export const parse = s => { const [y, m, d] = s.split('-').map(Number); return new Date(y, m - 1, d); };
export const addDays = (d, n) => new Date(d.getFullYear(), d.getMonth(), d.getDate() + n);
export const weekStart = d => addDays(d, -((d.getDay() + 6) % 7));
export const today = () => { const n = new Date(); return new Date(n.getFullYear(), n.getMonth(), n.getDate()); };
const fmtDM = new Intl.DateTimeFormat('ru-RU', { day: 'numeric', month: 'short' });
const fmtD = new Intl.DateTimeFormat('ru-RU', { day: 'numeric' });
export const fmtWD = new Intl.DateTimeFormat('ru-RU', { weekday: 'short' });
export const fmtN = new Intl.DateTimeFormat('ru-RU', { day: '2-digit', month: '2-digit' });
export const dm = d => fmtDM.format(d).replace('.', '');
export const range = (a, b) => a.getMonth() === b.getMonth() ? `${fmtD.format(a)} – ${dm(b)}` : `${dm(a)} – ${dm(b)}`;

export const SYMBOLS = { KZT: '₸', RUB: '₽', USD: '$', EUR: '€', BYN: 'Br', UAH: '₴' };
export const NAMES = { KZT: 'Казахстанский тенге', RUB: 'Российский рубль', USD: 'Доллар США', EUR: 'Евро', BYN: 'Белорусский рубль', UAH: 'Гривна' };
export const group = new Intl.NumberFormat('ru-RU', { maximumFractionDigits: 0 });
export const group2 = new Intl.NumberFormat('ru-RU', { maximumFractionDigits: 2 });
export const plural = (n, f) => { const a = n % 10, b = n % 100; if (a === 1 && b !== 11) return f[0]; if (a >= 2 && a <= 4 && (b < 12 || b > 14)) return f[1]; return f[2]; };
export const esc = s => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

const lbl = document.getElementById('hapticLbl');
let hapT = 0;
export function haptic(force) {
  const now = performance.now();
  if (!force && now - hapT < 45) return;
  hapT = now;
  if (navigator.vibrate) navigator.vibrate(force ? 14 : 6); else lbl?.click();
}

const svg = (p, w = 1.9) => `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round">${p}</svg>`;
export const I = {
  sliders: svg('<path d="M4 7h10M18 7h2M4 17h4M12 17h8"/><circle cx="16" cy="7" r="2"/><circle cx="10" cy="17" r="2"/>'),
  x: svg('<path d="M6 6l12 12M18 6 6 18"/>', 2.2),
  plus: svg('<path d="M12 5v14M5 12h14"/>', 2.6),
  trash: svg('<path d="M4 7h16M9 7V4.5h6V7M6.5 7l1 13h9l1-13"/>'),
  back: svg('<path d="M21 6H9l-6 6 6 6h12z"/><path d="m12 9.5 5 5M17 9.5l-5 5"/>', 1.7),
  cal: svg('<rect x="4" y="5" width="16" height="15" rx="3"/><path d="M4 10h16M9 3v4M15 3v4"/>'),
  go: svg('<path d="M5 12h14M13 6l6 6-6 6"/>', 2.4).replace('<svg ', '<svg class="k-go" '),
  ok: '<svg class="k-ok" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round"><path pathLength="1" d="M5 12.5l4.5 4.5L19 7.5"/></svg>',
  chev: svg('<path d="M9 6l6 6-6 6"/>', 2.4),
  share: svg('<path d="M12 15V3M7.5 7.5 12 3l4.5 4.5M5 12v7a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-7"/>'),
  import: svg('<path d="M12 3v12M7.5 10.5 12 15l4.5-4.5M5 12v7a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-7"/>'),
};
