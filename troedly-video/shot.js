// Kontrollbilder: node shot.js  -> .shots/NN.jpg (je Szene kurz vor Ende) 
const { chromium } = require('playwright'); const fs = require('fs'); const path = require('path');
(async () => {
  fs.mkdirSync('.shots', { recursive: true });
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1920, height: 1080 } });
  const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.goto('file://' + path.join(__dirname, 'index.html') + '?render=1'); await p.waitForFunction('window.READY');
  const ST = await p.evaluate('ST'), LEN = await p.evaluate('LEN'); console.log('TOTAL', await p.evaluate('TOTAL'), errs);
  const off = (process.argv[2] ? +process.argv[2] : null);
  for (let i = 0; i < ST.length; i++) {
    const t = ST[i] + (off !== null ? off : LEN[i] * 2.4 - 1.2);
    await p.evaluate(t => seek(t), t); await p.screenshot({ path: `.shots/${String(i + 1).padStart(2, '0')}.jpg`, type: 'jpeg', quality: 80 });
  }
  await b.close();
})();
