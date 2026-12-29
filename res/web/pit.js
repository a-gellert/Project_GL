// Общее для страниц обеих сборок (engine_template.html и poki_template.html): загрузка, захват мыши, видеокарта.

// ==================================================================== ЗАГРУЗКА
// Полоса видна до первого кадра игры: main.script зовёт pitReady.
var pitText = (function () {
    var t = {
        en: ['The game did not load. Check your connection and try again.', 'TRY AGAIN', 'This browser has no WebGL support. Open the game in another one.'],
        ru: ['Игра не загрузилась. Проверь интернет и попробуй ещё раз.', 'ПОВТОРИТЬ', 'Этот браузер не поддерживает WebGL. Открой игру в другом.'],
        pt: ['O jogo não carregou. Verifique a conexão e tente de novo.', 'TENTAR DE NOVO', 'Este navegador não tem WebGL. Abra o jogo em outro.'],
        es: ['El juego no cargó. Revisa la conexión e inténtalo de nuevo.', 'REINTENTAR', 'Este navegador no tiene WebGL. Abre el juego en otro.'],
        de: ['Das Spiel wurde nicht geladen. Prüfe die Verbindung und versuche es noch einmal.', 'NOCH EINMAL', 'Dieser Browser hat kein WebGL. Öffne das Spiel in einem anderen.'],
        tr: ['Oyun yüklenmedi. Bağlantını kontrol edip tekrar dene.', 'TEKRAR DENE', 'Bu tarayıcı WebGL desteklemiyor. Oyunu başka bir tarayıcıda aç.']
    };
    var l = (new URLSearchParams(location.search).get('lang') || navigator.language || 'en').slice(0, 2).toLowerCase();
    if (/^(be|uk|kk|uz|ky|tg|hy|az)$/.test(l)) l = 'ru';
    return t[l] || t.en;
})();
var pitMoved = Date.now(), pitLast = -1, pitSuspect = false, pitStarted = false;
function pitProgress(p) {
    if (p !== pitLast) { pitLast = p; pitMoved = Date.now(); }
    var f = document.getElementById('fill');
    if (f) f.style.width = Math.max(4, Math.min(100, p)) + '%';
}
function pitReady() {
    pitStarted = true;
    // минута игры без сбоев — счёт перезапусков с нуля
    setTimeout(function () { try { sessionStorage.removeItem('pit_again'); } catch (e) {} }, 60000);
    var l = document.getElementById('loader');
    if (!l) return;
    l.className = 'off';
    setTimeout(function () { if (l.parentNode) l.parentNode.removeChild(l); }, 500);
}
function pitFail(i) {
    var n = document.getElementById('note'), b = document.getElementById('retry');
    if (!n) return;
    document.getElementById('bar').style.display = 'none';
    n.textContent = pitText[i]; n.style.display = 'block';
    if (i === 0) { b.textContent = pitText[1]; b.style.display = 'block'; b.onclick = function () { location.reload(); }; }
}
// Загрузчик движка сообщает о файле, который не скачался, только необработанной ошибкой. Ошибка и 4 секунды без
// движения или 45 секунд тишины — предлагаем начать заново. Ожившая загрузка всё равно откроет игру.
window.addEventListener('error', function () { pitSuspect = true; });
window.addEventListener('unhandledrejection', function (e) {
    // Браузер вправе не отдать мышь (страница не в фокусе, запрет площадки): играть можно и так, это не ошибка.
    var r = e.reason || {};
    if (/pointer ?lock|WrongDocument/i.test(r.name + ' ' + r.message)) e.preventDefault(); else pitSuspect = true;
});
var pitWatch = setInterval(function () {
    if (pitStarted) { clearInterval(pitWatch); return; }
    if (document.hidden) { pitMoved = Date.now(); return; }
    if (Date.now() - pitMoved > (pitSuspect ? 4000 : 45000)) { clearInterval(pitWatch); pitFail(0); }
}, 1000);
document.addEventListener('contextmenu', function (e) { e.preventDefault(); });

// =============================================================== РАЗМЕР КАРТИНКИ
// У телефонов 3–4 точки на пиксель: бой с ними стоит вдвое дороже, а разницы не видно.
(function () {
    if ((window.devicePixelRatio || 1) > 2) try { Object.defineProperty(window, 'devicePixelRatio', { get: function () { return 2; }, configurable: true }); } catch (e) {}
})();
// Слабое устройство: игра просит картинку мельче (main/main.script). Возвращает новое число точек или 0.
function pitLow() {
    try {
        var d = Math.max(0.7, GLFW.dpi * 0.75);
        if (d >= GLFW.dpi) return '0';
        GLFW.dpi = d; // по нему считаются касания
        Object.defineProperty(window, 'devicePixelRatio', { get: function () { return d; }, configurable: true });
        CUSTOM_PARAMETERS.resize_window_prev_inner_width = -1; // иначе загрузчик не заметит перемены
        window.dispatchEvent(new Event('resize'));
        return String(d);
    } catch (e) { return '0'; }
}

// ================================================================== ЗАХВАТ МЫШИ
// Браузер отдаёт мышь только внутри нажатия, а движок просит её из своего кадра: Safari отвечает ошибкой
// «Pointer lock requires a user gesture». Поэтому просьбу запоминаем и выполняем при ближайшем нажатии.
var pitLock = (function () {
    var C = HTMLCanvasElement.prototype, real = C.requestPointerLock, want = null;
    if (!real) return function () {};
    C.requestPointerLock = function () { want = this; };
    function press(e) {
        if (!want || !e.isTrusted || e.key === 'Escape' || document.pointerLockElement) return;
        try {
            var p = real.call(want);
            if (p && p.catch) p.catch(function () {});
        } catch (x) {}
    }
    ['mousedown', 'mouseup', 'keydown'].forEach(function (n) { window.addEventListener(n, press, true); });
    document.addEventListener('pointerlockchange', function () { if (!document.pointerLockElement) want = null; });
    // игра больше не ждёт мышь: открыто окно или кончился бой
    return function () { want = null; };
})();

// =================================================================== ВИДЕОКАРТА
// Браузер может отобрать видеокарту: мало памяти, сбой драйвера. Движок этого не переживает: при загрузке не
// собираются шейдеры, посреди игры экран остаётся чёрным, даже когда видеокарту вернули. Поэтому страница
// начинает заново сама, не больше двух раз подряд. Прогресс сохранён, теряется только текущий бой.
document.getElementById('canvas').addEventListener('webglcontextlost', function (e) {
    e.preventDefault();
    var n = 9;
    try { n = Number(sessionStorage.getItem('pit_again') || 0); sessionStorage.setItem('pit_again', n + 1); } catch (x) {}
    if (n < 2) setTimeout(function () { location.reload(); }, 300);
    else if (!pitStarted) pitFail(0);
});
