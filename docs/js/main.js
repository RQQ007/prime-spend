import { renderHome, toggleBlock, delPurchase } from './home.js';
import { initAdd, openAdd, closeAdd, pressKey, pickChip, isOpen as addOpen } from './add.js';
import { initSettings, openSettings, closeSettings, exportCSV, wipe, isOpen as setOpen } from './settings.js';

renderHome(); initAdd(); initSettings();

const closeAll = () => { if (addOpen()) closeAdd(); if (setOpen()) closeSettings(); };
document.addEventListener('click', e => {
  const key = e.target.closest('.key[data-key]');
  if (key) { pressKey(key.dataset.key); return; }
  const a = e.target.closest('[data-action]'); if (!a) return;
  switch (a.dataset.action) {
    case 'add': openAdd(); break;
    case 'settings': openSettings(); break;
    case 'close': closeAll(); break;
    case 'chip': pickChip(a.dataset.v); break;
    case 'block': toggleBlock(a.dataset.k); break;
    case 'del': delPurchase(a); break;
    case 'export': exportCSV(); break;
    case 'import': document.getElementById('fileIn').click(); break;
    case 'wipe': wipe(); break;
  }
});
document.addEventListener('keydown', e => {
  if (e.target.matches('input,select')) return;
  if (e.key === 'Escape') return closeAll();
  if (!addOpen()) return;
  if (/^[0-9]$/.test(e.key)) pressKey(e.key);
  else if (e.key === ',' || e.key === '.') pressKey(',');
  else if (e.key === 'Backspace') pressKey('del');
});
if ('serviceWorker' in navigator && location.protocol === 'https:') navigator.serviceWorker.register('sw.js').catch(() => {});
