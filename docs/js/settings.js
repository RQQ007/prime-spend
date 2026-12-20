import { S, save, saveSettings, clearAll, sym } from './store.js';
import { renderStats } from './home.js';
import { I, SYMBOLS, NAMES, plural, haptic } from './util.js';

let sheet, scrim, wipeArmed = false;
export function initSettings() { sheet = document.getElementById('setSheet'); scrim = document.getElementById('scrim'); }
export const isOpen = () => sheet.classList.contains('open');

export function openSettings() {
  const c = S.settings.currency; wipeArmed = false;
  sheet.innerHTML = `<div class="grabber"></div>
    <div class="shead"><span class="ghost"></span><b>Настройки</b><button class="icon-btn press" data-action="close" aria-label="Закрыть">${I.x}</button></div>
    <div class="field"><label>Валюта<select id="sCur">${Object.keys(SYMBOLS).map(k => `<option value="${k}" ${k === c ? 'selected' : ''}>${SYMBOLS[k]}  ${NAMES[k]}</option>`).join('')}</select></label></div>
    <div class="actions">
      <button class="action press" data-action="export">${I.share}Экспорт CSV</button>
      <button class="action press" data-action="import">${I.import}Импорт CSV</button>
      <button class="action press danger" data-action="wipe" id="wipeBtn">${I.trash}Удалить все траты</button>
    </div><input type="file" id="fileIn" accept=".csv,text/csv" hidden>`;
  document.getElementById('sCur').onchange = e => {
    S.settings.currency = e.target.value; saveSettings(); haptic(true); renderStats();
  };
  document.getElementById('fileIn').onchange = importCSV;
  haptic();
  requestAnimationFrame(() => { sheet.classList.add('open'); scrim.classList.add('open'); document.body.classList.add('sheet-open'); });
}
export function closeSettings() {
  sheet.classList.remove('open'); scrim.classList.remove('open'); document.body.classList.remove('sheet-open'); wipeArmed = false;
}
export function exportCSV() {
  const lines = ['date;amount;note', ...[...S.purchases].sort((a, b) => a.date.localeCompare(b.date)).map(p => `${p.date};${p.amount.toFixed(2)};${(p.note || '').replace(/[;\n]/g, ',')}`)];
  const blob = new Blob(['\ufeff' + lines.join('\n')], { type: 'text/csv;charset=utf-8' });
  const file = new File([blob], 'traty.csv', { type: 'text/csv' });
  if (navigator.canShare?.({ files: [file] })) navigator.share({ files: [file] }).catch(() => {});
  else { const a = document.createElement('a'); a.href = URL.createObjectURL(blob); a.download = 'traty.csv'; a.click(); setTimeout(() => URL.revokeObjectURL(a.href), 2000); }
}
function importCSV(e) {
  const f = e.target.files?.[0]; if (!f) return;
  f.text().then(text => {
    const key = p => `${p.date}|${p.amount}|${p.note}`, have = new Set(S.purchases.map(key));
    text.replace(/^\ufeff/, '').split(/\r?\n/).slice(1).forEach(line => {
      const [date, amount, ...rest] = line.split(';'), v = parseFloat((amount || '').replace(',', '.'));
      if (!/^\d{4}-\d{2}-\d{2}$/.test(date || '') || !(v > 0)) return;
      const p = { id: crypto.randomUUID?.() || String(Math.random()), date, amount: v, note: rest.join(';').trim(), createdAt: Date.now() };
      if (!have.has(key(p))) { have.add(key(p)); S.purchases.push(p); }
    });
    save(); closeSettings(); setTimeout(renderStats, 400);
  });
}
export function wipe() {
  const b = document.getElementById('wipeBtn');
  if (!S.purchases.length) return;
  if (!wipeArmed) {
    wipeArmed = true; haptic(true);
    b.innerHTML = `${I.trash}Удалить ${S.purchases.length} ${plural(S.purchases.length, ['запись', 'записи', 'записей'])}?`;
    setTimeout(() => { if (wipeArmed && b.isConnected) { wipeArmed = false; b.innerHTML = `${I.trash}Удалить все траты`; } }, 4000);
    return;
  }
  clearAll(); closeSettings(); setTimeout(renderStats, 400);
}
