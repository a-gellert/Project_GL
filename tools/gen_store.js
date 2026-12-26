// Обложки, значок и снимки для витрины — прямо из игры, в невидимом браузере.
//
//   python tools/build.py bridge --bench --stage=bench      (съёмке нужна сборка с тестовым мостом)
//   node tools/gen_store.js covers                          → store/cover_*.png|jpg, store/icon_512.png
//   node tools/gen_store.js screens ru en                   → store/screens/<язык>/*.png
const fs = require('fs');
const os = require('os');
const path = require('path');
const { spawnSync } = require('child_process');
const ROOT = path.join(__dirname, '..');
const STORE = path.join(ROOT, 'store');
const BUILD = path.join(ROOT, 'dist', 'web', 'bench');
const RAW = path.join(ROOT, 'dist', 'store_raw');
const EDGE = ['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', 'C:/Program Files/Microsoft/Edge/Application/msedge.exe', 'C:/Program Files/Google/Chrome/Application/chrome.exe'].find((p) => fs.existsSync(p));

const lua = (s) => 'js:window.__cmd=[`' + s.replace(/\s*\n\s*/g, ' ').trim() + '`]';
const START = ['ready', 'until:window.__game&&window.__game.ready,20', 'wait:0.6'];

function smoke(dir, size, steps, extra = []) {
  const r = spawnSync('node', ['tools/web_smoke.js', BUILD, dir, '--size=' + size, '--cfg=game.skip_first=1', '--steps=' + steps.join(';'), ...extra], { cwd: ROOT, encoding: 'utf8' });
  const bad = (r.stdout || '').split('\n').filter((l) => /CMD ERROR|ERROR:|ошибок: [1-9]/.test(l));
  if (r.status !== 0 || bad.length) { console.error(r.stdout, r.stderr); process.exit(1); }
}

// Страница → картинка точного размера.
function render(html, w, h, out) {
  const page = path.join(RAW, '_page.html');
  fs.writeFileSync(page, `<!doctype html><meta charset="utf-8"><style>*{margin:0;box-sizing:border-box}body{width:${w}px;height:${h}px;overflow:hidden;position:relative;background:#241610}</style>` + html);
  const prof = fs.mkdtempSync(path.join(os.tmpdir(), 'store_'));
  const png = path.join(RAW, '_out.png');
  spawnSync(EDGE, ['--headless=new', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files', '--user-data-dir=' + prof, `--window-size=${w},${h}`, '--screenshot=' + png, 'file:///' + page.replace(/\\/g, '/')], { stdio: 'ignore', timeout: 60000 });
  fs.rmSync(prof, { recursive: true, force: true });
  spawnSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', png, '-vf', `crop=${w}:${h}:0:0`, ...(out.endsWith('.jpg') ? ['-q:v', '2'] : []), out]);
  console.log(path.relative(ROOT, out), Math.round(fs.statSync(out).size / 1024) + ' КБ');
}
const url = (f) => 'file:///' + path.resolve(f).replace(/\\/g, '/');

const HERO = `local d=P.data d.career=23 d.gear={weapon=[[gladius]],shield=[[scutum]],helm=[[legion]],torso=[[plate]],arms=[[plate]],legs=[[skirt]],boots=[[leather]],back=[[cape]]}
  d.look.face=[[angry]] d.look.beard=[[none]] d.look.cloth=1 d.look.accent=1`;
// Герой слева, Бочка справа, оба вполоборота к камере; время останавливается на замахе.
const DUEL = `local w=app.match.w local p=app.match.player app.banner=nil app.photo={pos={0,1,5},look={0,1.5,0}}
  for i,u in ipairs(w.units) do u.ai=nil u.mx=0 u.mz=0 if u.team~=1 then u.x=1.0 u.z=-0.35 u.face=-math.pi/2+0.55 u.want=u.face u.hp=900 app.foe=u end end
  p.ai=nil p.x=-0.95 p.z=0.45 p.face=math.pi/2-0.58 p.want=p.face
  C.attack(w,p,[[right]],true) C.block(w,app.foe,true)`;
const cam = (pos, look, fov) => `app.photo={pos={${pos}},look={${look}}} cam.FOV=${fov} cam.c.fov=${fov}`;
const SPARK = 'local fx=require([[modules.view.fx]]) fx.play([[sparks]],0.05,1.75,0.5) fx.play([[dust]],-1.0,0.15,0.6) fx.play([[dust]],1.1,0.15,0.2)';

const COVERS = [
  // имя, размер, камера, ширина логотипа, его верх
  ['cover_1920x1080.jpg', 1920, 1080, [[-0.1, 0.8, 4.15], [0.0, 1.62, 0], 0.86], 0.36, 0.015],
  ['cover_800x470.png', 800, 470, [[-0.1, 0.8, 4.1], [0.0, 1.6, 0], 0.86], 0.38, 0.01],
  ['cover_800x800.png', 800, 800, [[-0.05, 0.8, 4.2], [0.0, 1.62, 0], 0.80], 0.60, 0.015, [-0.62, 0.9, 0.62, -0.5]],
  ['cover_1080x1920.jpg', 1080, 1920, [[-0.05, 0.6, 3.1], [0.0, 1.62, 0], 0.76], 0.86, 0.09, [-0.45, 1.0, 0.5, -0.45]],
];

function covers() {
  const steps = [...START, lua(HERO + ' DO.fight({mode=[[career]],fight=8})'), 'wait:4', lua(DUEL), 'wait:0.55', lua('battle.slowmo(900,0.0001)')];
  for (const [name, w, h, c, , , at] of COVERS) steps.push(`size:${w},${h}`, lua(cam(...c) + (at ? ` local p,f=app.match.player,app.foe p.x=${at[0]} p.z=${at[1]} f.x=${at[2]} f.z=${at[3]}` : '')), 'wait:0.5', lua(SPARK), 'wait:0.07', 'shot:' + name.split('.')[0]);
  steps.push('size:1024,1024', lua('app.match.player.x=-0.95 app.match.player.z=0.45 app.foe.x=9 ' + cam([-1.55, 1.35, 2.35], [-0.90, 1.43, 0.45], 0.60)), 'wait:0.5', 'shot:icon');
  smoke(RAW, '1920x1080', steps);
  const raw = (n) => url(path.join(RAW, fs.readdirSync(RAW).filter((f) => f.startsWith(n + '_') || f === n + '.png').sort((a, b) => fs.statSync(path.join(RAW, b)).mtimeMs - fs.statSync(path.join(RAW, a)).mtimeMs)[0]));
  for (const [name, w, h, , lw, top] of COVERS) {
    render(`<img src="${raw(name.split('.')[0])}" style="position:absolute;inset:0;width:100%;height:100%;object-fit:cover;filter:saturate(1.12) contrast(1.05)">
      <div style="position:absolute;inset:0;background:radial-gradient(ellipse at 50% 58%,rgba(255,170,60,.16),transparent 45%),radial-gradient(ellipse at center,transparent 55%,rgba(40,14,4,.62)),linear-gradient(rgba(30,12,6,.42),transparent 34%)"></div>
      <img src="${url(path.join(ROOT, 'assets/ui/logo.png'))}" style="position:absolute;left:50%;top:${top * 100}%;width:${lw * 100}%;transform:translateX(-50%);filter:drop-shadow(0 ${h * 0.008}px ${h * 0.012}px rgba(0,0,0,.65))">`, w, h, path.join(STORE, name));
  }
  render(`<img src="${raw('icon')}" style="position:absolute;inset:0;width:100%;height:100%;object-fit:cover;filter:saturate(1.15) contrast(1.06)">
    <div style="position:absolute;inset:0;background:radial-gradient(circle at 50% 45%,transparent 48%,rgba(50,14,4,.7))"></div>`, 512, 512, path.join(STORE, 'icon_512.png'));
}

// Снимки: шесть с компьютера и три с телефона. Героем управляет бот, подсказки обучения выключены.
const KIT = HERO + ` for _,k in ipairs({[[move]],[[look]],[[attack]],[[block]],[[kick]],[[dodge]],[[side]],[[throw]],[[spikes]],[[orders]]}) do d.tips[k]=1 end
  d.scrap=4820 d.gears=16 d.level=14 d.points=0 d.attrs={str=10,agi=6,vit=8,sta=4} d.fights=60 d.gear.ranged=[[javelin]]
  d.mercs={merc_shield={level=6,xp=20},merc_spear={level=5,xp=10},merc_brute={level=4,xp=5}} d.squad={[[merc_shield]],[[merc_spear]],[[merc_brute]]}
  for _,id in ipairs({[[weapon:gladius]],[[weapon:signaxe]],[[weapon:trident]],[[weapon:bat]],[[shield:scutum]],[[shield:stop]],[[helm:legion]],[[torso:plate]],[[arms:plate]],[[legs:skirt]],[[boots:leather]],[[back:cape]],[[ranged:javelin]]}) do d.owned[id]=true end`;
const BOT = 'AI.init(app.match.player,{aggr=1,guard=0.5,react=0.2,mix=0.7,kick=0.25,dodge=0.05},1.5) app.match.player.max_hp=400 app.match.player.hp=330';
const FIRE = `local w=app.match.w w.time=math.floor(w.time/6)*6+11.7 local v=w.vents[2] local p=app.match.player p.x=v.x-4.6 p.z=v.z+1.2 cam.c.yaw=math.pi/2 for i,u in ipairs(w.units) do if u.team~=1 then u.x=v.x+(i%3-1)*0.9 u.z=v.z+(i%2)*1.1-0.5 u.root=6 u.hp=900 end end`;
const fight = (req) => lua(`DO.fight({${req}})`);

function screens(lang) {
  const dir = path.join(STORE, 'screens', lang);
  fs.mkdirSync(dir, { recursive: true });
  const pc = [...START, lua(KIT + ' rev() DO.dress(true)'), 'wait:0.8', 'shot:pc1_camp',
    lua('DO.page([[gear]])'), 'wait:0.9', 'shot:pc5_gear', lua('DO.page([[looks]])'), 'wait:0.9', 'shot:pc6_looks',
    fight('mode=[[career]],fight=7'), 'wait:4.4', lua(BOT), 'wait:3.1', 'shot:pc2_squad',
    fight('mode=[[career]],fight=16'), 'wait:4.4', lua(BOT), 'wait:2.6', 'shot:pc3_boss',
    fight('mode=[[career]],fight=21'), 'wait:4.4', lua(FIRE), 'wait:0.75', 'shot:pc4_fire'];
  smoke(dir, '1920x1080', pc, ['--lang=' + lang]);
  const phone = [...START, lua(KIT + ' rev() DO.dress(true)'), 'wait:0.6', fight('mode=[[career]],fight=1'), 'wait:4.4', lua(BOT), 'wait:2.2', 'shot:phone1_duel',
    fight('mode=[[horde]],arena=2'), 'wait:4.4', lua(BOT), 'wait:2.4', 'shot:phone2_horde',
    lua('DO.leave()'), 'wait:2', lua('DO.page([[squad]])'), 'wait:0.8', 'shot:phone3_squad'];
  smoke(dir, '960x540', phone, ['--lang=' + lang, '--touch=1', '--dpr=2']);
  for (const f of fs.readdirSync(dir)) {
    const to = f.replace(/_\d+x\d+(?=\.png$)/, '').replace('.png', '.jpg');
    if (!f.endsWith('.png')) continue;
    spawnSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', path.join(dir, f), '-q:v', '2', path.join(dir, to)]);
    fs.unlinkSync(path.join(dir, f));
  }
  console.log(lang, fs.readdirSync(dir).length + ' снимков');
}

fs.mkdirSync(RAW, { recursive: true });
fs.mkdirSync(STORE, { recursive: true });
const [, , what, ...langs] = process.argv;
if (what === 'covers') covers();
else if (what === 'screens') for (const l of langs.length ? langs : ['ru', 'en', 'tr', 'es', 'pt', 'de']) screens(l);
else { console.error('covers | screens <языки>'); process.exit(2); }
