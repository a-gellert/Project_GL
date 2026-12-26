#!/usr/bin/env node
// Рисует интерфейс и частицы: HTML и SVG в невидимом браузере → PNG с прозрачностью + атласы Defold.
//   node tools/gen_ui.js [--only=часть_имени]
// Значки — game-icons.net (CC BY 3.0), исходники в tools/ui_src/icons, авторы — в assets/CREDITS.md.
const fs = require('fs'), path = require('path'), http = require('http'), os = require('os');
const { spawn, spawnSync } = require('child_process');
const ROOT = path.resolve(__dirname, '..');
const ONLY = (process.argv.find(a => a.startsWith('--only=')) || '').slice(7);
const ICONS = path.join(__dirname, 'ui_src', 'icons');
const SPRITES = [];
const add = (dir, name, w, h, html, slice) => SPRITES.push({ dir, name, w, h, html, slice });
const svgPath = n => (fs.readFileSync(path.join(ICONS, n + '.svg'), 'utf8').match(/<path d="[^"]*" fill="#fff"[^>]*>/g) || fs.readFileSync(path.join(ICONS, n + '.svg'), 'utf8').match(/<path fill="#fff"[^>]*>/g) || []).join('')
  || fs.readFileSync(path.join(ICONS, n + '.svg'), 'utf8').replace(/<svg[^>]*>|<\/svg>/g, '').replace(/<path d="M0 0h512v512H0z"[^>]*>/, '');

// ------------------------------------------------------------------ плашки
const noise = (id, f, o) => `<filter id="${id}" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="${f}" numOctaves="3" seed="7"/><feColorMatrix values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 ${o} -${o * 0.42}"/><feComposite in2="SourceGraphic" operator="in"/></filter>`;
const rivet = (x, y, r = 4.6) => `<circle cx="${x}" cy="${y + 1}" r="${r}" fill="#0008"/><circle cx="${x}" cy="${y}" r="${r}" fill="url(#rv)"/>`;
const defs = `<linearGradient id="rv" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".55"/><stop offset="1" stop-color="#000" stop-opacity=".35"/></linearGradient>`;
function cut(w, h, c, i = 0) { // прямоугольник со срезанными углами
  const a = i, W = w - i, H = h - i;
  return `M${a + c} ${a}H${W - c}L${W} ${a + c}V${H - c}L${W - c} ${H}H${a + c}L${a} ${H - c}V${a + c}Z`;
}
function plate(w, h, c, top, bot, line, opt = {}) {
  return `<svg width="${w}" height="${h}"><defs>${defs}<linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${top}"/><stop offset="1" stop-color="${bot}"/></linearGradient>${noise('n', 0.09, opt.noise ?? 0.5)}</defs>
<path d="${cut(w, h, c)}" fill="${opt.edge || '#0d0b0a'}"/><path d="${cut(w, h, c - 1, 4)}" fill="url(#g)"/><path d="${cut(w, h, c - 1, 4)}" filter="url(#n)" fill="#fff"/>
<path d="${cut(w, h, c - 2, 6)}" fill="none" stroke="${line}" stroke-width="2.5" opacity="${opt.lo ?? 0.55}"/>
${opt.rivets === false ? '' : [[18, 18], [w - 18, 18], [18, h - 18], [w - 18, h - 18]].map(p => rivet(...p)).join('')}</svg>`;
}
add('ui', 'panel', 128, 128, plate(128, 128, 18, '#3a332e', '#241f1c', '#8a7763'), 44);
add('ui', 'panel_dark', 128, 128, plate(128, 128, 18, '#1f1b19', '#151211', '#5a4d42', { rivets: false, lo: 0.4 }), 40);
add('ui', 'card', 96, 96, plate(96, 96, 14, '#4b4139', '#332c27', '#a58f77', { rivets: false, lo: 0.35 }), 32);
add('ui', 'card_on', 96, 96, plate(96, 96, 14, '#6b4a1f', '#46300f', '#ffc24a', { rivets: false, lo: 1, edge: '#ffb52e' }), 32);
add('ui', 'slot', 96, 96, `<svg width="96" height="96"><path d="${cut(96, 96, 14)}" fill="#0c0a09" opacity=".78"/><path d="${cut(96, 96, 13, 3)}" fill="none" stroke="#7c6a59" stroke-width="2.5" opacity=".7"/></svg>`, 32);
// кнопки: выпуклые, с толстым нижним краем
function button(w, h, c, top, bot, side, glow) {
  const d = 12;
  return `<svg width="${w}" height="${h}"><defs>${defs}<linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${top}"/><stop offset="1" stop-color="${bot}"/></linearGradient>${noise('n', 0.12, 0.38)}</defs>
<path d="${cut(w, h, c)}" fill="#120d0a"/><path d="${cut(w, h, c - 1, 4)}" fill="${side}"/>
<g><path d="${cut(w, h - d, c - 1, 4)}" fill="url(#g)"/><path d="${cut(w, h - d, c - 1, 4)}" filter="url(#n)"/><path d="M${c + 6} 7H${w - c - 6}" stroke="${glow}" stroke-width="4" opacity=".75"/></g></svg>`;
}
add('ui', 'btn_main', 128, 112, button(128, 112, 18, '#ffc63d', '#ef8a12', '#9c4c06', '#fff3c0'), 42);
add('ui', 'btn_steel', 128, 112, button(128, 112, 18, '#7d8791', '#525b66', '#2b3138', '#d6e2ee'), 42);
add('ui', 'btn_red', 128, 112, button(128, 112, 18, '#ea5a3c', '#b52a1c', '#5f120c', '#ffd0bb'), 42);
add('ui', 'btn_green', 128, 112, button(128, 112, 18, '#9ccb3f', '#5f9420', '#30520e', '#f0ffc4'), 42);
add('ui', 'btn_blue', 128, 112, button(128, 112, 18, '#58a8dc', '#2c6ea8', '#123a5e', '#d8f1ff'), 42);
add('ui', 'btn_off', 128, 112, button(128, 112, 18, '#5a534d', '#443e39', '#26221f', '#8b8178'), 42);
// полоски
const bar = (top, bot) => `<svg width="48" height="32"><defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${top}"/><stop offset=".48" stop-color="${top}"/><stop offset=".52" stop-color="${bot}"/><stop offset="1" stop-color="${bot}"/></linearGradient></defs><path d="M4 0H48L44 32H0Z" fill="url(#g)"/><path d="M5 3H46L45.6 7H4.6Z" fill="#fff" opacity=".45"/></svg>`;
add('ui', 'bar', 48, 32, bar('#fff', '#cfcfcf'), 10);
add('ui', 'bar_bg', 48, 32, `<svg width="48" height="32"><path d="M4 0H48L44 32H0Z" fill="#0b0908" opacity=".82"/><path d="M5 1.5H46L42.6 30.5H1.8Z" fill="none" stroke="#c9b397" stroke-width="2" opacity=".45"/></svg>`, 10);
add('ui', 'white', 16, 16, `<div style="width:16px;height:16px;background:#fff"></div>`, 4);
add('ui', 'round', 64, 64, `<svg width="64" height="64"><circle cx="32" cy="32" r="31" fill="#fff"/></svg>`);
add('ui', 'glow', 128, 128, `<div style="width:128px;height:128px;background:radial-gradient(circle,rgba(255,255,255,.95),rgba(255,255,255,.35) 35%,rgba(255,255,255,0) 70%)"></div>`);
add('ui', 'fade_l', 128, 16, `<div style="width:128px;height:16px;background:linear-gradient(90deg,#fff,rgba(255,255,255,0))"></div>`);
add('ui', 'fade_b', 16, 128, `<div style="width:16px;height:128px;background:linear-gradient(0deg,#fff,rgba(255,255,255,0))"></div>`);
add('ui', 'vign', 256, 144, `<div style="width:256px;height:144px;background:radial-gradient(ellipse at center,rgba(255,255,255,0) 52%,rgba(255,255,255,.95) 100%)"></div>`);
add('ui', 'hazard', 96, 24, `<div style="width:96px;height:24px;background:repeating-linear-gradient(-45deg,#ffc12e 0 12px,#1a1512 12px 24px);background-size:33.94px 100%"></div>`);
add('ui', 'ribbon', 256, 80, `<svg width="256" height="80"><defs><linearGradient id="g" x1="0" x2="1"><stop offset="0" stop-color="#fff" stop-opacity="0"/><stop offset=".25" stop-color="#fff"/><stop offset=".75" stop-color="#fff"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient></defs><rect width="256" height="80" fill="url(#g)"/></svg>`);
// управление на телефоне
const pad = (d, fill, line, extra = '') => `<svg width="${d}" height="${d}"><defs><radialGradient id="g" cx=".5" cy=".36" r=".68"><stop offset="0" stop-color="${fill[0]}"/><stop offset="1" stop-color="${fill[1]}"/></radialGradient></defs><circle cx="${d / 2}" cy="${d / 2}" r="${d / 2 - 1}" fill="#0a0807" opacity=".55"/><circle cx="${d / 2}" cy="${d / 2}" r="${d / 2 - 7}" fill="url(#g)" opacity=".92"/><circle cx="${d / 2}" cy="${d / 2}" r="${d / 2 - 8}" fill="none" stroke="${line}" stroke-width="4" opacity=".9"/>${extra}</svg>`;
add('ui', 'pad_main', 192, 192, pad(192, ['#f0752c', '#a93211'], '#ffd38a'));
add('ui', 'pad', 160, 160, pad(160, ['#5e5850', '#2f2a26'], '#cbb497'));
add('ui', 'pad_ring', 224, 224, `<svg width="224" height="224"><circle cx="112" cy="112" r="106" fill="#0a0807" opacity=".34"/><circle cx="112" cy="112" r="106" fill="none" stroke="#f0dcc0" stroke-width="5" opacity=".6"/>${[0, 90, 180, 270].map(a => `<path d="M112 14l13 15h-26z" fill="#f0dcc0" opacity=".7" transform="rotate(${a} 112 112)"/>`).join('')}</svg>`);
add('ui', 'pad_cap', 112, 112, pad(112, ['#fff3dc', '#c9b08a'], '#ffffff'));
add('ui', 'ring', 128, 128, `<svg width="128" height="128"><circle cx="64" cy="64" r="56" fill="none" stroke="#fff" stroke-width="10"/></svg>`);
add('ui', 'dir', 96, 96, `<svg width="96" height="96"><path d="M48 8L88 58H64V86H32V58H8Z" fill="#fff" stroke="#120d0a" stroke-width="6" stroke-linejoin="round"/></svg>`);
add('ui', 'lock_on', 96, 96, `<svg width="96" height="96"><g fill="none" stroke="#fff" stroke-width="9" stroke-linecap="square">${[0, 90, 180, 270].map(a => `<path d="M10 30V10H30" transform="rotate(${a} 48 48)"/>`).join('')}</g></svg>`);
add('ui', 'pointer', 48, 48, `<svg width="48" height="48"><path d="M24 40L4 10H44Z" fill="#fff" stroke="#120d0a" stroke-width="4" stroke-linejoin="round"/></svg>`);
add('ui', 'cross', 32, 32, `<svg width="32" height="32"><circle cx="16" cy="16" r="4.5" fill="#fff" stroke="#0009" stroke-width="2.5"/></svg>`);
// валюта
const metal = (id, a, b, c) => `<linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${a}"/><stop offset=".5" stop-color="${b}"/><stop offset="1" stop-color="${c}"/></linearGradient>`;
const coin = (n, a, b, c) => `<svg width="96" height="96" viewBox="-24 -24 560 560"><defs>${metal('m', a, b, c)}</defs><g fill="#140d08" stroke="#140d08" stroke-width="52" stroke-linejoin="round">${svgPath(n).replace(/fill="#fff"/g, '')}</g><g fill="url(#m)">${svgPath(n).replace(/fill="#fff"/g, '')}</g></svg>`;
add('ui', 'cur_scrap', 96, 96, coin('nut', '#ffe08a', '#f0a02c', '#a85a10'));
add('ui', 'cur_gears', 96, 96, coin('gear', '#c8f4ff', '#5fb4d8', '#28648c'));
add('ui', 'i_medal', 96, 96, coin('crown', '#fff0a0', '#ffbe2e', '#b86a10'));
// значки: белые с тёмной обводкой, красит игра
for (const f of fs.readdirSync(ICONS).filter(f => f.endsWith('.svg'))) {
  const n = f.slice(0, -4), p = svgPath(n).replace(/fill="#fff"/g, '');
  add('ui', 'i_' + n, 96, 96, `<svg width="96" height="96" viewBox="-20 -20 552 552"><g fill="#0d0907" stroke="#0d0907" stroke-width="38" stroke-linejoin="round" opacity=".85">${p}</g><g fill="#fff">${p}</g></svg>`);
}
// заголовок игры
const LOGO = (a, b) => `<div style="width:760px;height:300px;position:relative;font-family:Russo;text-align:center;line-height:.86;letter-spacing:4px">
<svg width="760" height="300" style="position:absolute;left:0;top:0"><defs>${metal('m', '#fff1b8', '#ffb52e', '#d8630d')}${metal('m2', '#ffffff', '#c9ced6', '#7f8894')}</defs>
<g font-family="Russo" text-anchor="middle" stroke-linejoin="round"><text x="380" y="138" font-size="150" stroke="#160e09" stroke-width="30" fill="#160e09">${a}</text><text x="380" y="272" font-size="150" stroke="#160e09" stroke-width="30" fill="#160e09">${b}</text>
<text x="380" y="138" font-size="150" fill="url(#m2)">${a}</text><text x="380" y="272" font-size="150" fill="url(#m)">${b}</text></g></svg></div>`;
add('ui', 'logo', 760, 300, LOGO('SCRAP', 'PIT'));

// ------------------------------------------------------------------ частицы
const P = (name, w, h, html) => add('fx', name, w, h, html);
P('soft', 64, 64, `<div style="width:64px;height:64px;background:radial-gradient(circle,#fff,rgba(255,255,255,.5) 40%,rgba(255,255,255,0) 70%)"></div>`);
P('puff', 96, 96, `<svg width="96" height="96"><g fill="#fff"><circle cx="48" cy="52" r="26"/><circle cx="30" cy="46" r="18"/><circle cx="66" cy="44" r="20"/><circle cx="46" cy="32" r="18"/></g><g fill="#000" opacity=".10"><circle cx="50" cy="66" r="18"/><circle cx="70" cy="56" r="12"/></g></svg>`);
P('star', 128, 128, `<svg width="128" height="128" viewBox="-64 -64 128 128"><path d="${Array.from({ length: 18 }, (_, i) => { const r = i % 2 ? 24 : [62, 48, 58, 44, 60, 50, 56, 46, 60][i / 2 | 0], a = i / 18 * Math.PI * 2; return (i ? 'L' : 'M') + (Math.cos(a) * r).toFixed(1) + ' ' + (Math.sin(a) * r).toFixed(1); }).join('')}Z" fill="#fff"/><circle r="20" fill="#fff"/></svg>`);
P('streak', 96, 24, `<svg width="96" height="24"><defs><linearGradient id="g" x1="0" x2="1"><stop offset="0" stop-color="#fff" stop-opacity="0"/><stop offset=".8" stop-color="#fff"/><stop offset="1" stop-color="#fff"/></linearGradient></defs><path d="M0 12L84 4Q96 12 84 20Z" fill="url(#g)"/></svg>`);
P('shard', 48, 48, `<svg width="48" height="48"><path d="M8 30L20 6L42 18L34 42Z" fill="#fff"/><path d="M8 30L20 6L26 26Z" fill="#000" opacity=".22"/></svg>`);
P('ring', 128, 128, `<svg width="128" height="128"><circle cx="64" cy="64" r="52" fill="none" stroke="#fff" stroke-width="12"/></svg>`);
P('flame', 96, 128, `<svg width="96" height="128"><path d="M48 4C58 30 88 48 84 86C82 112 64 124 48 124C32 124 14 112 12 86C9 58 34 52 48 4Z" fill="#fff"/><path d="M48 54C54 72 68 82 66 98C64 112 56 118 48 118C40 118 32 112 30 98C29 82 42 76 48 54Z" fill="#fff"/></svg>`);
P('confetti', 32, 32, `<svg width="32" height="32"><rect x="4" y="9" width="24" height="14" rx="2" fill="#fff"/></svg>`);
P('chip', 32, 32, `<svg width="32" height="32"><path d="M16 2L30 16L16 30L2 16Z" fill="#fff"/></svg>`);

// ------------------------------------------------------------------ браузер
const BROWSER = ['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', 'C:/Program Files/Google/Chrome/Application/chrome.exe'].find(p => fs.existsSync(p));
const LOCK = path.join(os.tmpdir(), 'scrap_pit_smoke.lock');
for (let t0 = Date.now(); ;) {
  try { fs.writeFileSync(LOCK, String(process.pid), { flag: 'wx' }); break; } catch {}
  let alive = false; try { process.kill(Number(fs.readFileSync(LOCK, 'utf8')), 0); alive = true; } catch {}
  if (!alive) { try { fs.unlinkSync(LOCK); } catch {} continue; }
  if (Date.now() - t0 > 300000) { console.error('браузер занят'); process.exit(1); }
  Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 400);
}
process.on('exit', () => { try { if (fs.readFileSync(LOCK, 'utf8') === String(process.pid)) fs.unlinkSync(LOCK); } catch {} });
(async () => {
  const port = 9800 + Math.floor(Math.random() * 100), prof = fs.mkdtempSync(path.join(os.tmpdir(), 'pit_ui_'));
  const proc = spawn(BROWSER, ['--headless=new', '--disable-gpu', `--remote-debugging-port=${port}`, `--user-data-dir=${prof}`, '--window-size=900,700', '--no-first-run', 'about:blank'], { stdio: 'ignore' });
  const sleep = ms => new Promise(r => setTimeout(r, ms));
  let page; for (let i = 0; i < 60 && !page; i++) { await sleep(200); try { page = (await (await fetch(`http://127.0.0.1:${port}/json`)).json()).find(t => t.type === 'page'); } catch {} }
  const ws = new WebSocket(page.webSocketDebuggerUrl); await new Promise(r => ws.onopen = r);
  let id = 0; const wait = new Map();
  ws.onmessage = m => { const d = JSON.parse(m.data); if (wait.has(d.id)) { wait.get(d.id)(d.result); wait.delete(d.id); } };
  const cdp = (method, params = {}) => new Promise(r => { wait.set(++id, r); ws.send(JSON.stringify({ id, method, params })); });
  await cdp('Page.enable'); await cdp('Emulation.setDefaultBackgroundColorOverride', { color: { r: 0, g: 0, b: 0, a: 0 } });
  const font = fs.readFileSync(path.join(__dirname, 'ui_src', 'RussoOne-Regular.ttf')).toString('base64');
  const frame = (await cdp('Page.getFrameTree')).frameTree.frame.id;
  const css = `<style>@font-face{font-family:Russo;src:url(data:font/ttf;base64,${font})}*{margin:0;padding:0}body{background:transparent;overflow:hidden}svg{display:block}</style>`;
  await cdp('Page.setDocumentContent', { frameId: frame, html: css + '<div style="font-family:Russo">.</div><div id="x"></div>' });
  await cdp('Runtime.evaluate', { expression: 'document.fonts.load("20px Russo").then(()=>1)', awaitPromise: true });
  let n = 0;
  for (const s of SPRITES) {
    if (ONLY && !s.name.includes(ONLY)) continue;
    await cdp('Runtime.evaluate', { expression: `document.body.innerHTML=${JSON.stringify(s.html)}` });
    const r = await cdp('Page.captureScreenshot', { format: 'png', clip: { x: 0, y: 0, width: s.w, height: s.h, scale: 1 } });
    fs.mkdirSync(path.join(ROOT, 'assets', s.dir), { recursive: true });
    fs.writeFileSync(path.join(ROOT, 'assets', s.dir, s.name + '.png'), Buffer.from(r.data, 'base64')); n++;
  }
  ws.close(); spawnSync('taskkill', ['/pid', String(proc.pid), '/T', '/F'], { stdio: 'ignore' });
  await sleep(300); try { fs.rmSync(prof, { recursive: true, force: true }); } catch {}
  for (const dir of ['ui', 'fx']) {
    const list = SPRITES.filter(s => s.dir === dir);
    fs.writeFileSync(path.join(ROOT, 'assets', dir, dir + '.atlas'), list.map(s => `images {\n  image: "/assets/${dir}/${s.name}.png"\n}\n`).join('') + 'margin: 0\nextrude_borders: 2\ninner_padding: 1\n');
  }
  const sl = SPRITES.filter(s => s.slice).map(s => `\t${s.name} = ${s.slice},`).join('\n');
  fs.writeFileSync(path.join(ROOT, 'modules', 'ui', 'slices.lua'), `-- создано tools/gen_ui.js: края растягиваемых картинок\nreturn {\n${sl}\n}\n`);
  console.log(`${n} картинок`); process.exit(0);
})();
