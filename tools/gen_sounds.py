#!/usr/bin/env python3
"""Собирает assets/audio/*.ogg из скачанных записей CC0 (список и ссылки — assets/CREDITS.md).

    python -B tools/gen_sounds.py <папка с записями> [имя ...]

В папке — по каталогу на запись: sfx100, sword2, swish, melee, metal27, rpg, crowd, applause, ooo, horn3, camp, fight1, fight2.
После сборки: python -B tools/gen_audio.py
"""
import array, concurrent.futures as cf, os, re, subprocess, sys, tempfile
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SRC = os.path.abspath(sys.argv[1])
ONLY = sys.argv[2:]
CUT = "silenceremove=start_periods=1:start_threshold=-36dB"

# имя: (длина, с; громкость пика; слои). Слой: файл, скорость, громкость, задержка мс, фильтр
S = {
    "swing1": (0.22, 0.8, [("swish/swish-7.wav", 0.95, 1, 0, "")]),
    "swing2": (0.22, 0.8, [("swish/swish-9.wav", 1.0, 1, 0, "")]),
    "swing3": (0.22, 0.8, [("swish/swish-3.wav", 0.85, 1, 0, "")]),
    "swing_big1": (0.34, 0.9, [("swish/swish-9.wav", 0.62, 1, 0, "")]),
    "swing_big2": (0.34, 0.9, [("swish/swish-7.wav", 0.58, 1, 0, "")]),
    "hit1": (0.32, 0.95, [("melee/melee sound.wav", 1.05, 1, 0, ""), ("sfx100/hit_03.ogg", 1.0, 0.5, 0, "")]),
    "hit2": (0.32, 0.95, [("melee/animal melee sound.wav", 1.1, 1, 0, ""), ("sfx100/hit_02.ogg", 0.9, 0.4, 0, "")]),
    "hit3": (0.32, 0.95, [("melee/sword sound.wav", 1.0, 1, 0, ""), ("sfx100/hit_03.ogg", 0.85, 0.6, 0, "")]),
    "hit_big1": (0.5, 0.98, [("melee/melee sound.wav", 0.8, 1, 0, ""), ("sfx100/slam_02.ogg", 0.85, 0.8, 0, "")]),
    "hit_big2": (0.5, 0.98, [("melee/animal melee sound.wav", 0.8, 1, 0, ""), ("sfx100/slam_04.ogg", 0.8, 0.8, 0, "")]),
    "metal1": (0.42, 0.85, [("sword2/sword_clash.2.ogg", 1.0, 1, 0, "")]),
    "metal2": (0.42, 0.85, [("sword2/sword_clash.4.ogg", 1.0, 1, 0, "")]),
    "metal3": (0.42, 0.85, [("sword2/sword_clash.3.ogg", 0.92, 1, 0, "")]),
    "wood1": (0.3, 0.9, [("sfx100/wooden_01.ogg", 1.0, 1, 0, "")]),
    "wood2": (0.3, 0.9, [("sfx100/wooden_02.ogg", 0.85, 1, 0, "")]),
    "parry": (0.7, 0.95, [("sword2/sword_clash.6.ogg", 1.0, 1, 0, ""), ("sfx100/bell_01.ogg", 1.3, 0.35, 0, "")]),
    "kick": (0.36, 0.95, [("sfx100/hit_03.ogg", 0.75, 1, 0, ""), ("rpg/cloth-heavy.wav", 1.2, 0.4, 0, "")]),
    "step1": (0.13, 0.7, [("rpg/armor-light.wav", 0.9, 1, 0, "lowpass=f=1900")]),
    "step2": (0.13, 0.7, [("rpg/cloth.wav", 1.0, 1, 0, "lowpass=f=1700")]),
    "dash": (0.4, 0.8, [("rpg/cloth-heavy.wav", 1.1, 0.7, 0, ""), ("swish/swish-3.wav", 0.7, 1, 40, "")]),
    "shot": (0.32, 0.9, [("sfx100/wooden_02.ogg", 1.25, 1, 0, ""), ("swish/swish-1.wav", 0.9, 0.9, 20, "")]),
    "stick": (0.24, 0.85, [("sfx100/wooden_03.ogg", 1.1, 1, 0, ""), ("melee/melee sound.wav", 1.3, 0.4, 0, "")]),
    "fall": (0.5, 0.9, [("sfx100/slam_03.ogg", 0.85, 1, 0, ""), ("rpg/chainmail1.wav", 1.0, 0.3, 30, "")]),
    "fire": (1.1, 0.8, [("sfx100/explosion.ogg", 0.7, 1, 0, "lowpass=f=1500"), ("sfx100/noise_02.ogg", 0.5, 0.7, 60, "lowpass=f=2600")]),
    "breaks": (0.7, 0.98, [("sfx100/slam_06.ogg", 0.9, 1, 0, ""), ("sfx100/dishes_01.ogg", 0.85, 0.6, 30, ""), ("sfx100/wooden_01.ogg", 0.8, 0.7, 0, "")]),
    "pickup": (0.3, 0.8, [("rpg/metal-small2.wav", 1.0, 1, 0, "")]),
    "click": (0.12, 0.7, [("sfx100/switch_01.ogg", 1.0, 1, 0, "")]),
    "deny": (0.26, 0.7, [("rpg/interface6.wav", 0.85, 1, 0, "")]),
    "coin": (0.36, 0.75, [("rpg/coin3.wav", 1.0, 1, 0, "")]),
    "buy": (0.9, 0.8, [("rpg/coin2.wav", 1.0, 1, 0, "")]),
    "forge": (0.7, 0.9, [("sword2/sword_clash.9.ogg", 0.8, 1, 0, ""), ("sfx100/metal_05.ogg", 1.0, 0.9, 0, "")]),
    "level": (1.5, 0.85, [("sfx100/bell_01.ogg", 0.84, 1, 0, ""), ("sfx100/bell_01.ogg", 1.06, 0.9, 130, ""), ("sfx100/bell_01.ogg", 1.26, 0.9, 260, "")]),
    "gong": (1.6, 0.95, [("sfx100/gong_01.ogg", 0.78, 1, 0, ""), ("sfx100/gong_02.ogg", 0.7, 0.6, 0, "")]),
    "horn": (2.3, 0.85, [("horn3/a.ogg", 1.0, 1, 0, "")]),
    "cheer1": (2.1, 0.85, [("crowd/a.ogg@4", 1.05, 1, 0, ""), ("applause/a.wav@8", 1.0, 0.5, 0, "")]),
    "cheer2": (2.1, 0.85, [("crowd/a.ogg@14", 1.12, 1, 0, ""), ("applause/a.wav@16", 1.0, 0.6, 0, "")]),
    "boo": (1.9, 0.75, [("crowd/a.ogg@20", 0.72, 1, 0, "lowpass=f=1500"), ("ooo/a.ogg", 0.9, 0.9, 0, "")]),
}
FADE_IN = {"cheer1": 0.12, "cheer2": 0.12, "boo": 0.15}
# петли: файл, начало, длина, нахлёст, битрейт, каналы, громкость пика
LOOPS = {
    "music_camp": ("camp/a.mp3", 60.0, 72.0, 3.0, "64k", 2, 0.85),
    "music_fight": ("fight1/a.mp3", None, 57.66, 0.05, "64k", 2, 0.85),
    "music_fight2": ("fight2/a.wav", 0.0, None, 0.0, "64k", 2, 0.85),
    "amb_crowd": ("crowd/a.ogg", 0.4, 24.0, 2.0, "48k", 1, 0.8),
}


def ff(*a):
    r = subprocess.run(["ffmpeg", "-v", "error", "-y", *a], capture_output=True, text=True)
    if r.returncode:
        raise SystemExit(" ".join(a) + "\n" + r.stderr)


def peak(path):
    r = subprocess.run(["ffmpeg", "-i", path, "-af", "volumedetect", "-f", "null", "-"], capture_output=True, text=True).stderr
    return float(re.search(r"max_volume: (-?[\d.]+) dB", r)[1])


def finish(wav, name, top, extra):
    import math
    gain = 20 * math.log10(top) - peak(wav)
    ff("-i", wav, "-af", "volume=%.2fdB" % gain, *extra, os.path.join(ROOT, "assets/audio", name + ".ogg"))


def one(name, tmp):
    length, top, layers = S[name]
    args, graph, mix = [], [], []
    for i, (f, speed, vol, delay, flt) in enumerate(layers):
        f, _, at = f.partition("@")
        args += (["-ss", at, "-t", str(length * 1.6 + 0.2)] if at else []) + ["-i", os.path.join(SRC, f)]
        chain = ["aresample=44100", "pan=mono|c0=c0" if not at else "aformat=channel_layouts=mono"]
        if not at:
            chain.append(CUT.replace("-36", "-13") if f.startswith("melee") else CUT) # у этих записей перед ударом слышен замах
        chain += ["asetrate=%d" % (44100 * speed), "aresample=44100"] + ([flt] if flt else [])
        chain += ["volume=%.3f" % vol] + (["adelay=%d" % delay] if delay else [])
        graph.append("[%d:a]%s[a%d]" % (i, ",".join(chain), i))
        mix.append("[a%d]" % i)
    fade = min(length * 0.55, 0.9)
    tail = "amix=inputs=%d:duration=longest:normalize=0,atrim=0:%.2f,afade=t=out:st=%.3f:d=%.3f" % (len(layers), length, length - fade, fade)
    if name in FADE_IN:
        tail += ",afade=t=in:d=%.2f" % FADE_IN[name]
    wav = os.path.join(tmp, name + ".wav")
    ff(*args, "-filter_complex", ";".join(graph) + ";" + "".join(mix) + tail, wav)
    finish(wav, name, top, ["-c:a", "libvorbis", "-q:a", "1.5", "-ac", "1", "-ar", "44100"])
    return name


def envelope(path, start, length):
    """Громкость по 10 мс — чтобы найти точный шаг повтора."""
    raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", str(start), "-t", str(length), "-i", path, "-ac", "1", "-ar", "8000", "-f", "s16le", "-"], capture_output=True).stdout
    x = array.array("h", raw[:len(raw) // 2 * 2])
    return [sum(abs(v) for v in x[i:i + 40]) / 40 for i in range(0, len(x) - 40, 40)]  # шаг 5 мс


def period(path, start, guess):
    e = envelope(path, start, 6)
    f = envelope(path, start + guess - 0.6, 7.2)
    d = [max(0, b - a) for a, b in zip(e, e[1:])]
    g = [max(0, b - a) for a, b in zip(f, f[1:])]
    best = max(range(240), key=lambda k: sum(a * b for a, b in zip(d, g[k:])))
    return guess - 0.6 + best * 0.005


def loop(name, tmp):
    f, start, length, over, rate, ch, top = LOOPS[name]
    path, wav = os.path.join(SRC, f), os.path.join(tmp, name + ".wav")
    if length is None:
        ff("-i", path, "-ac", str(ch), "-ar", "44100", wav)
    else:
        if start is None:
            start = 19.22
            length = period(path, start, length)
            print("%s: шаг петли %.3f с" % (name, length))
        # хвост после конца петли вмешивается в её начало: стыка не слышно
        ff("-ss", str(start), "-t", str(length + over), "-i", path, "-filter_complex",
           "[0:a]aresample=44100,asplit[a][b];[a]atrim=0:{L},afade=t=in:d={O}:curve=qsin[h];[b]atrim={L}:{E},asetpts=PTS-STARTPTS,afade=t=out:d={O}:curve=qsin[t];[h][t]amix=inputs=2:duration=first:normalize=0".format(L=length, O=over, E=length + over),
           "-ac", str(ch), wav)
    finish(wav, name, top, ["-c:a", "libvorbis", "-b:a", rate, "-ar", "44100"])
    return name


with tempfile.TemporaryDirectory() as tmp, cf.ThreadPoolExecutor(4) as ex:
    jobs = [ex.submit(one, n, tmp) for n in S if not ONLY or n in ONLY] + [ex.submit(loop, n, tmp) for n in LOOPS if not ONLY or n in ONLY]
    for j in jobs:
        j.result()
size = sum(os.path.getsize(os.path.join(ROOT, "assets/audio", f)) for f in os.listdir(os.path.join(ROOT, "assets/audio")))
print(len(jobs), "звуков,", size // 1024, "КБ")
