-- Comprehensive 12-language localization module for Project_GL
-- Languages: en, es, pt, tr, vi, ru, de, fr, it, ja, zh, ko
local profile = require("modules.profile")

local M = {}

M.LANGUAGES = {
	{ id = "ru", name = "Русский", short = "RU" },
	{ id = "en", name = "English", short = "EN" },
	{ id = "es", name = "Español", short = "ES" },
	{ id = "pt", name = "Português", short = "PT" },
	{ id = "de", name = "Deutsch", short = "DE" },
	{ id = "fr", name = "Français", short = "FR" },
	{ id = "it", name = "Italiano", short = "IT" },
	{ id = "tr", name = "Türkçe", short = "TR" },
	{ id = "vi", name = "Tiếng Việt", short = "VI" },
	{ id = "ja", name = "日本語", short = "JA" },
	{ id = "zh", name = "简体中文", short = "ZH" },
	{ id = "ko", name = "한국어", short = "KO" },
}

M.SUPPORTED = {
	ru = true,
	en = true,
	es = true,
	pt = true,
	de = true,
	fr = true,
	it = true,
	tr = true,
	vi = true,
	ja = true,
	zh = true,
	ko = true,
}

local STRINGS = {
	["a_cyber"] = {
		de = "Cyber-Plünderer-Rüstung",
		en = "Cyber Raider Armor",
		es = "Armadura ciberbárbara",
		fr = "Armure cyber-barbare",
		it = "Armatura cyber-predone",
		ja = "サイバーウォーリア",
		ko = "사이버 레이더",
		pt = "Armadura ciberbárbara",
		ru = "Кибер-варвар",
		tr = "Siber Yağmacı Zırhı",
		vi = "Giáp chiến binh mạng",
		zh = "赛博掠夺者",
	},
	["a_plate"] = {
		de = "Blechpanzer",
		en = "Sheet Metal Cuirass",
		es = "Coraza de chapa metálica",
		fr = "Cuirasse en tôle",
		it = "Corazza di lamiera",
		ja = "鋼板プレートメイル",
		ko = "강철판 갑옷",
		pt = "Armadura de chapa",
		ru = "Листовая сталь",
		tr = "Çelik Zırh",
		vi = "Giáp thép tấm",
		zh = "铁板胸甲",
	},
	["a_rags"] = {
		de = "Sklavenfetzen",
		en = "Slave Rags",
		es = "Harapos de esclavo",
		fr = "Haillons d'esclave",
		it = "Stracci da schiavo",
		ja = "奴隷のボロ布",
		ko = "노예의 누더기",
		pt = "Farrapos de escravo",
		ru = "Лохмотья раба",
		tr = "Köle Paçavraları",
		vi = "Giẻ rách nô lệ",
		zh = "奴隶破布",
	},
	["a_vest"] = {
		de = "Reifenweste",
		en = "Tire Armor Vest",
		es = "Chaleco de neumáticos",
		fr = "Gilet en pneus",
		it = "Giubbotto di pneumatici",
		ja = "タイヤアーマー",
		ko = "타이어 조끼",
		pt = "Colete de pneus",
		ru = "Жилет из покрышек",
		tr = "Lastik Yelek",
		vi = "Áo giáp lốp xe",
		zh = "轮胎护甲背心",
	},
	["ammo_desc"] = {
		de = "Schaden %d, Kapazität %d, aufhebbar",
		en = "Damage %d, capacity %d, retrievable",
		es = "Daño %d, capacidad %d, recuperables",
		fr = "Dégâts %d, capacité %d, récupérables",
		it = "Danno %d, capacità %d, recuperabili",
		ja = "ダメージ %d, 装弾数 %d, 回収可能",
		ko = "피해량 %d, 탄약 %d개, 회수 가능",
		pt = "Dano %d, capacidade %d, recuperáveis",
		ru = "Урон %d, запас %d шт, подбираются",
		tr = "Hasar %d, kapasite %d, toplanabilir",
		vi = "Sát thương %d, sức chứa %d, có thể nhặt lại",
		zh = "伤害 %d, 弹药容量 %d, 可回收",
	},
	["arena_1"] = {
		de = "Schrottgrube",
		en = "Scrap Pit",
		es = "Foso de chatarra",
		fr = "Fosse à ferraille",
		it = "Fossa dei rottami",
		ja = "スクラップピット",
		ko = "고철 구덩이",
		pt = "Fosso de sucata",
		ru = "Яма Металлолома",
		tr = "Hurda Çukuru",
		vi = "Hố phế liệu",
		zh = "废料矿坑",
	},
	["arena_2"] = {
		de = "Sandskelett",
		en = "Sand Skeleton",
		es = "Esqueleto de arena",
		fr = "Squelette de sable",
		it = "Scheletro di sabbia",
		ja = "サンドスケルトン",
		ko = "모래 뼈대",
		pt = "Esqueleto de areia",
		ru = "Песчаный Каркас",
		tr = "Kum İskeleti",
		vi = "Khung xương cát",
		zh = "沙漠废墟",
	},
	["arena_3"] = {
		de = "Reaktorkolosseum",
		en = "Reactor Colosseum",
		es = "Coliseo del reactor",
		fr = "Colisée du réacteur",
		it = "Colosseo del reattore",
		ja = "リアクターコロシアム",
		ko = "원자로 투기장",
		pt = "Coliseu do reator",
		ru = "Реакторная Сечь",
		tr = "Reaktör Meydanı",
		vi = "Đấu trường lò phản ứng",
		zh = "反应堆斗兽场",
	},
	["armor_absorb"] = {
		de = "Absorbiert %d%% Schaden",
		en = "Absorbs %d%% damage",
		es = "Absorbe %d%% del daño",
		fr = "Absorbe %d%% des dégâts",
		it = "Assorbe il %d%% dei danni",
		ja = "ダメージの%d%%を軽減",
		ko = "피해의 %d%% 흡수",
		pt = "Absorve %d%% do dano",
		ru = "Поглощение %d%% урона",
		tr = "Hasarın %%%d kadarını emer",
		vi = "Hấp thụ %d%% sát thương",
		zh = "减免 %d%% 伤害",
	},
	["bleed_suffix"] = {
		de = ", Blutung",
		en = ", bleed",
		es = ", sangrado",
		fr = ", saignement",
		it = ", sanguinamento",
		ja = ", 出血",
		ko = ", 출혈",
		pt = ", sangramento",
		ru = ", кровотечение",
		tr = ", kanama",
		vi = ", chảy máu",
		zh = ", 流血",
	},
	["boss_butcher"] = {
		de = "Schrottplatz-Schlächter",
		en = "Junkyard Butcher",
		es = "Carnicero del desguace",
		fr = "Boucher de la décharge",
		it = "Macellaio della discarica",
		ja = "ジャンクヤードの解体魔",
		ko = "고철 폐기장의 도살자",
		pt = "Açougueiro do ferro-velho",
		ru = "Мясник Свалки",
		tr = "Hurdalık Kasabı",
		vi = "Đồ tể bãi rác",
		zh = "垃圾场屠夫",
	},
	["boss_queen"] = {
		de = "Dünenkönigin",
		en = "Dune Queen",
		es = "Reina de las dunas",
		fr = "Reine des dunes",
		it = "Regina delle dune",
		ja = "砂丘の女王",
		ko = "사구의 여왕",
		pt = "Rainha das dunas",
		ru = "Королева Дюн",
		tr = "Kumul Kraliçesi",
		vi = "Nữ hoàng đụn cát",
		zh = "沙丘女王",
	},
	["boss_reactor"] = {
		de = "Reaktorfaust",
		en = "Reactor-Fist",
		es = "Puño-Reactor",
		fr = "Poing-Réacteur",
		it = "Pugno Reattore",
		ja = "リアクターフィスト",
		ko = "리액터 피스트",
		pt = "Punho-Reator",
		ru = "Реактор-Кулак",
		tr = "Reaktör Yumruk",
		vi = "Nắm đấm lò phản ứng",
		zh = "反应堆之拳",
	},
	["btn_block"] = {
		de = "BLOCK",
		en = "BLOCK",
		es = "BLOQUEO",
		fr = "GARDE",
		it = "PARATA",
		ja = "ガード",
		ko = "방어",
		pt = "BLOQUEIO",
		ru = "БЛОК",
		tr = "BLOK",
		vi = "ĐỠ",
		zh = "格挡",
	},
	["btn_block_shield"] = {
		de = "BLOCK: SCHILD",
		en = "GUARD: SHIELD",
		es = "BLOQUEO: ESCUDO",
		fr = "GARDE : BOUCLIER",
		it = "PARATA: SCUDO",
		ja = "ガード: 盾",
		ko = "방어: 방패",
		pt = "BLOQUEIO: ESCUDO",
		ru = "БЛОК: ЩИТ",
		tr = "BLOK: KALKAN",
		vi = "ĐỠ: KHIÊN",
		zh = "格挡: 盾牌",
	},
	["btn_block_weapon"] = {
		de = "BLOCK: WAFFE",
		en = "GUARD: WEAPON",
		es = "BLOQUEO: ARMA",
		fr = "GARDE : ARME",
		it = "PARATA: ARMA",
		ja = "ガード: 武器",
		ko = "방어: 무기",
		pt = "BLOQUEIO: ARMA",
		ru = "БЛОК: ОРУЖИЕ",
		tr = "BLOK: SİLAH",
		vi = "ĐỠ: VŨ KHÍ",
		zh = "格挡: 武器",
	},
	["btn_camp"] = {
		de = "Zum Lager",
		en = "To Camp",
		es = "Al campamento",
		fr = "Au camp",
		it = "Al campo",
		ja = "キャンプへ",
		ko = "캠프로",
		pt = "Ao acampamento",
		ru = "В лагерь",
		tr = "Kampa dön",
		vi = "Về trại",
		zh = "回营地",
	},
	["btn_claim_reward"] = {
		de = "Belohnung abholen",
		en = "Claim Reward",
		es = "Reclamar recompensa",
		fr = "Récupérer récompense",
		it = "Riscatta ricompensa",
		ja = "報酬を受け取る",
		ko = "보상 받기",
		pt = "Coletar recompensa",
		ru = "Забрать награду",
		tr = "Ödülü al",
		vi = "Nhận thưởng",
		zh = "领取奖励",
	},
	["btn_continue"] = {
		de = "Weiter",
		en = "Continue",
		es = "Continuar",
		fr = "Continuer",
		it = "Continua",
		ja = "続ける",
		ko = "계속하기",
		pt = "Continuar",
		ru = "Продолжить",
		tr = "Devam et",
		vi = "Tiếp tục",
		zh = "继续",
	},
	["btn_dart"] = {
		de = "WURFPFEIL",
		en = "DART",
		es = "DARDO",
		fr = "FLÉCHETTE",
		it = "DARDO",
		ja = "投げ矢",
		ko = "다트",
		pt = "DARDO",
		ru = "ДРОТИК",
		tr = "DART",
		vi = "PHI TIÊU",
		zh = "飞镖",
	},
	["btn_dash"] = {
		de = "SPURT",
		en = "DASH",
		es = "ESQUIVA",
		fr = "ESQUIVE",
		it = "SCATTO",
		ja = "ダッシュ",
		ko = "돌진",
		pt = "ESQUIVA",
		ru = "РЫВОК",
		tr = "ATILMA",
		vi = "LƯỚT",
		zh = "冲刺",
	},
	["btn_into_ring"] = {
		de = "In den Ring",
		en = "Into Ring",
		es = "Al ring",
		fr = "Sur le ring",
		it = "Sul ring",
		ja = "リングへ",
		ko = "링으로",
		pt = "Ao ringue",
		ru = "В ринг",
		tr = "Ringe gir",
		vi = "Lên sàn",
		zh = "进入擂台",
	},
	["btn_kick"] = {
		de = "TRITT",
		en = "KICK",
		es = "PATADA",
		fr = "COUP DE PIED",
		it = "CALCIO",
		ja = "蹴り",
		ko = "발차기",
		pt = "CHUTE",
		ru = "ПИНОК",
		tr = "TEKME",
		vi = "ĐÁ",
		zh = "踢击",
	},
	["btn_pause"] = {
		de = "Pause",
		en = "Pause",
		es = "Pausa",
		fr = "Pause",
		it = "Pausa",
		ja = "一時停止",
		ko = "일시정지",
		pt = "Pausa",
		ru = "Пауза",
		tr = "Duraklat",
		vi = "Tạm dừng",
		zh = "暂停",
	},
	["btn_pickup_key"] = {
		de = "E — Aufheben",
		en = "E — Pick up",
		es = "E — Recoger",
		fr = "E — Ramasser",
		it = "E — Raccogli",
		ja = "E — 拾う",
		ko = "E — 줍기",
		pt = "E — Pegar",
		ru = "E — подобрать",
		tr = "E — Al",
		vi = "E — Nhặt",
		zh = "E — 拾取",
	},
	["btn_revive"] = {
		de = "Wiederbeleben (Werbung)",
		en = "Revive (Ad)",
		es = "Revivir (Anuncio)",
		fr = "Réanimer (Pub)",
		it = "Rinasci (Pubblicità)",
		ja = "復活 (広告)",
		ko = "부활 (광고)",
		pt = "Reviver (Anúncio)",
		ru = "Воскреснуть (реклама)",
		tr = "Canlan (Reklam)",
		vi = "Hồi sinh (QC)",
		zh = "复活 (看广告)",
	},
	["btn_shield"] = {
		de = "SCHILD",
		en = "SHIELD",
		es = "ESCUDO",
		fr = "BOUCLIER",
		it = "SCUDO",
		ja = "盾",
		ko = "방패",
		pt = "ESCUDO",
		ru = "ЩИТ",
		tr = "KALKAN",
		vi = "KHIÊN",
		zh = "盾牌",
	},
	["btn_start"] = {
		de = "Starten",
		en = "Start",
		es = "Comenzar",
		fr = "Commencer",
		it = "Inizia",
		ja = "開始",
		ko = "시작",
		pt = "Iniciar",
		ru = "Начать",
		tr = "Başla",
		vi = "Bắt đầu",
		zh = "开始",
	},
	["btn_strike"] = {
		de = "SCHLAG",
		en = "STRIKE",
		es = "GOLPE",
		fr = "COUP",
		it = "ATTACCO",
		ja = "攻撃",
		ko = "공격",
		pt = "GOLPE",
		ru = "УДАР",
		tr = "VURUŞ",
		vi = "ĐÁNH",
		zh = "攻击",
	},
	["btn_surrender"] = {
		de = "Aufgeben",
		en = "Surrender (To Camp)",
		es = "Rendirse",
		fr = "Abandonner",
		it = "Arrenditi",
		ja = "降伏 (キャンプへ)",
		ko = "항복 (캠프로)",
		pt = "Render-se",
		ru = "Сдаться (в лагерь)",
		tr = "Teslim ol",
		vi = "Đầu hàng",
		zh = "投降 (回营地)",
	},
	["btn_take"] = {
		de = "NEHMEN",
		en = "TAKE",
		es = "TOMAR",
		fr = "PRENDRE",
		it = "PRENDI",
		ja = "取る",
		ko = "줍기",
		pt = "PEGAR",
		ru = "ВЗЯТЬ",
		tr = "AL",
		vi = "LẤY",
		zh = "拾取",
	},
	["ch_darts"] = {
		de = "10 Läufer — Nur Wurfpfeile",
		en = "10 Runners — Darts Only",
		es = "10 corredores: solo dardos",
		fr = "10 Coureurs — Fléchettes uniquement",
		it = "10 Corridori — Solo dardi",
		ja = "10体のランナー — 投げ矢のみ",
		ko = "달리는 적 10명 — 다트 전용",
		pt = "10 corredores: apenas dardos",
		ru = "10 бегунов — только дротики",
		tr = "10 Koşucu: Sadece Dart",
		vi = "10 Kẻ chạy: Chỉ dùng phi tiêu",
		zh = "10个跑者 — 仅用飞镖",
	},
	["ch_darts_desc"] = {
		de = "Nahkampf deaktiviert. Töte 10 Läufer mit Wurfpfeilen.",
		en = "Melee disabled. Kill 10 runners with darts.",
		es = "Cuerpo a cuerpo desactivado. Elimina a 10 corredores con dardos.",
		fr = "Mêlée désactivée. Tuez 10 coureurs aux fléchettes.",
		it = "Mischia disattivata. Uccidi 10 corridori con i dardi.",
		ja = "近接無効。投げ矢で10体のランナーを倒せ。",
		ko = "근접 공격 비활성화. 다트로 달리는 적 10명을 처치하세요.",
		pt = "Corpo a corpo desativado. Elimine 10 corredores com dardos.",
		ru = "Ближний бой отключён. Убей 10 бегунов дротиками.",
		tr = "Yakın dövüş devre dışı. 10 koşucuyu dartla alt et.",
		vi = "Cận chiến bị tắt. Tiêu diệt 10 kẻ chạy bằng phi tiêu.",
		zh = "禁用近战。用飞镖消灭10个跑者。",
	},
	["ch_survive"] = {
		de = "60s überleben",
		en = "Survive 60s",
		es = "Sobrevive 60 s",
		fr = "Survivre 60 s",
		it = "Sopravvivi 60s",
		ja = "60秒間生き残れ",
		ko = "60초 생존",
		pt = "Sobreviva 60s",
		ru = "Выжить 60 сек",
		tr = "60 sn Hayatta Kal",
		vi = "Sống sót 60 giây",
		zh = "生存60秒",
	},
	["ch_survive_desc"] = {
		de = "Nur Block und Spurt. Halte 60 Sekunden durch.",
		en = "Block and dash only. Last for 60 seconds.",
		es = "Solo bloqueo y esquiva. Resiste 60 segundos.",
		fr = "Blocage et esquive uniquement. Tenez 60 secondes.",
		it = "Solo parata e scatto. Resisti per 60 secondi.",
		ja = "ガードとダッシュのみ。60秒間耐え抜け。",
		ko = "방어와 대시만 가능. 60초 동안 버티세요.",
		pt = "Apenas bloqueio e esquiva. Resista por 60 segundos.",
		ru = "Только блок и рывок. Продержись 60 секунд.",
		tr = "Sadece blok ve atılma. 60 saniye dayan.",
		vi = "Chỉ đỡ và lướt. Chống chịu trong 60 giây.",
		zh = "仅可格挡和冲刺。坚守60秒。",
	},
	["challenge_prefix"] = {
		de = "Prüfung: %s",
		en = "Challenge: %s",
		es = "Desafío: %s",
		fr = "Défi : %s",
		it = "Sfida: %s",
		ja = "試練: %s",
		ko = "도전: %s",
		pt = "Desafio: %s",
		ru = "Испытание: %s",
		tr = "Meydan Okuma: %s",
		vi = "Thử thách: %s",
		zh = "挑战：%s",
	},
	["challenge_reward"] = {
		de = "Belohnung: %d Zahnr.",
		en = "Reward: %d gears",
		es = "Recompensa: %d engr.",
		fr = "Récompense : %d engren.",
		it = "Ricompensa: %d ingr.",
		ja = "報酬: %d 歯車",
		ko = "보상: %d 톱니",
		pt = "Recompensa: %d engren.",
		ru = "Награда: %d шест.",
		tr = "Ödül: %d dişli",
		vi = "Thưởng: %d bánh răng",
		zh = "奖励：%d 齿轮",
	},
	["damage_maxed"] = {
		de = "Schaden %d — Maximum",
		en = "Damage %d — maximum",
		es = "Daño %d — máximo",
		fr = "Dégâts %d — maximum",
		it = "Danno %d — massimo",
		ja = "ダメージ %d — 最大",
		ko = "피해량 %d — 최대",
		pt = "Dano %d — máximo",
		ru = "Урон %d — максимум",
		tr = "Hasar %d — maksimum",
		vi = "Sát thương %d — tối đa",
		zh = "伤害 %d — 已达上限",
	},
	["damage_stat"] = {
		de = "Schaden %d » %d",
		en = "Damage %d » %d",
		es = "Daño %d » %d",
		fr = "Dégâts %d » %d",
		it = "Danno %d » %d",
		ja = "ダメージ %d » %d",
		ko = "피해량 %d » %d",
		pt = "Dano %d » %d",
		ru = "Урон %d » %d",
		tr = "Hasar %d » %d",
		vi = "Sát thương %d » %d",
		zh = "伤害 %d » %d",
	},
	["equip"] = {
		de = "Ausrüsten",
		en = "Equip",
		es = "Equipar",
		fr = "Équiper",
		it = "Equipaggia",
		ja = "装備する",
		ko = "장착",
		pt = "Equipar",
		ru = "Надеть",
		tr = "Kuşan",
		vi = "Trang bị",
		zh = "装备",
	},
	["equipped"] = {
		de = "Ausgerüstet",
		en = "Equipped",
		es = "Equipado",
		fr = "Équipé",
		it = "Equipaggiato",
		ja = "装備中",
		ko = "장착 중",
		pt = "Equipado",
		ru = "Надето",
		tr = "Kuşanıldı",
		vi = "Đang dùng",
		zh = "已装备",
	},
	["free_points"] = {
		de = "Freie Punkte: %d  (10 pro Stufe)",
		en = "Unassigned points: %d  (10 per level)",
		es = "Puntos libres: %d  (10 por nivel)",
		fr = "Points libres : %d  (10 par niveau)",
		it = "Punti disponibili: %d  (10 per livello)",
		ja = "未割り当てポイント: %d  (レベル毎に10)",
		ko = "미사용 포인트: %d  (레벨당 10)",
		pt = "Pontos disponíveis: %d  (10 por nível)",
		ru = "Свободные очки: %d  (10 за уровень)",
		tr = "Boş puanlar: %d  (seviye başına 10)",
		vi = "Điểm tự do: %d  (10 mỗi cấp)",
		zh = "可用点数: %d  (每级10点)",
	},
	["gate_desc"] = {
		de = "Turnier, Überleben, Prüfungen",
		en = "Tournament, survival, challenges",
		es = "Torneo, supervivencia, desafíos",
		fr = "Tournoi, survie, défis",
		it = "Torneo, sopravvivenza, sfide",
		ja = "トーナメント・サバイバル・試練",
		ko = "토너먼트, 서바이벌, 도전",
		pt = "Torneio, sobrevivência, desafios",
		ru = "Турнир, выживание, испытания",
		tr = "Turnuva, hayatta kalma, meydan okuma",
		vi = "Giải đấu, sinh tồn, thử thách",
		zh = "锦标赛、生存、挑战",
	},
	["gate_title"] = {
		de = "ZUR ARENA",
		en = "ENTER THE ARENA",
		es = "ENTRAR A LA ARENA",
		fr = "ENTRER DANS L'ARÈNE",
		it = "ENTRA NELL'ARENA",
		ja = "闘技場へ出陣",
		ko = "투기장 입장",
		pt = "ENTRAR NA ARENA",
		ru = "ВЫЙТИ НА АРЕНУ",
		tr = "ARENAYA GİR",
		vi = "VÀO ĐẤU TRƯỜNG",
		zh = "进入竞技场",
	},
	["gears"] = {
		de = "Zahnräder: %d",
		en = "Gears: %d",
		es = "Engranajes: %d",
		fr = "Engrenages : %d",
		it = "Ingranaggi: %d",
		ja = "歯車: %d",
		ko = "톱니바퀴: %d",
		pt = "Engrenagens: %d",
		ru = "Шестерни: %d",
		tr = "Dişliler: %d",
		vi = "Bánh răng: %d",
		zh = "齿轮: %d",
	},
	["gears_currency"] = {
		de = "Zahnr.",
		en = "gears",
		es = "engr.",
		fr = "engren.",
		it = "ingr.",
		ja = "歯車",
		ko = "톱니",
		pt = "engren.",
		ru = "шест.",
		tr = "dişli",
		vi = "bánh răng",
		zh = "齿轮",
	},
	["hud_boss"] = {
		de = "BOSS: %s",
		en = "BOSS: %s",
		es = "JEFE: %s",
		fr = "BOSS : %s",
		it = "BOSS: %s",
		ja = "ボス: %s",
		ko = "보스: %s",
		pt = "CHEFE: %s",
		ru = "БОСС: %s",
		tr = "PATRON: %s",
		vi = "TRÙM: %s",
		zh = "首领: %s",
	},
	["hud_brawl"] = {
		de = "Jeder gegen jeden",
		en = "Free-for-All",
		es = "Todos contra todos",
		fr = "Mêlée générale",
		it = "Tutti contro tutti",
		ja = "大乱闘",
		ko = "대난투",
		pt = "Todos contra todos",
		ru = "Побоище",
		tr = "Meydan Savaşı",
		vi = "Hỗn chiến",
		zh = "大乱斗",
	},
	["hud_enemies"] = {
		de = "Feinde: %d",
		en = "Enemies: %d",
		es = "Enemigos: %d",
		fr = "Ennemis : %d",
		it = "Nemici: %d",
		ja = "敵数: %d",
		ko = "남은 적: %d",
		pt = "Inimigos: %d",
		ru = "Врагов: %d",
		tr = "Düşman: %d",
		vi = "Kẻ thù: %d",
		zh = "敌人: %d",
	},
	["hud_horde"] = {
		de = "Horde-Höhepunkt",
		en = "Horde Climax",
		es = "Clímax: horda",
		fr = "Climax : horde",
		it = "Climax: orda",
		ja = "激闘：大群",
		ko = "클라이맥스: 호드",
		pt = "Clímax: horda",
		ru = "Разрядка: толпа",
		tr = "Doruk: kalabalık",
		vi = "Cao trào: đại đàn",
		zh = "决战：敌群",
	},
	["hud_round_1"] = {
		de = "Runde 1",
		en = "Round 1",
		es = "Ronda 1",
		fr = "Manche 1",
		it = "Round 1",
		ja = "ラウンド1",
		ko = "라운드 1",
		pt = "Rodada 1",
		ru = "Раунд 1",
		tr = "Raund 1",
		vi = "Vòng 1",
		zh = "第1回合",
	},
	["hud_round_2"] = {
		de = "Runde 2",
		en = "Round 2",
		es = "Ronda 2",
		fr = "Manche 2",
		it = "Round 2",
		ja = "ラウンド2",
		ko = "라운드 2",
		pt = "Rodada 2",
		ru = "Раунд 2",
		tr = "Raund 2",
		vi = "Vòng 2",
		zh = "第2回合",
	},
	["hud_round_3"] = {
		de = "Runde 3",
		en = "Round 3",
		es = "Ronda 3",
		fr = "Manche 3",
		it = "Round 3",
		ja = "ラウンド3",
		ko = "라운드 3",
		pt = "Rodada 3",
		ru = "Раунд 3",
		tr = "Raund 3",
		vi = "Vòng 3",
		zh = "第3回合",
	},
	["hud_wave"] = {
		de = "Welle %d/%d",
		en = "Wave %d/%d",
		es = "Oleada %d/%d",
		fr = "Vague %d/%d",
		it = "Ondata %d/%d",
		ja = "ウェーブ %d/%d",
		ko = "웨이브 %d/%d",
		pt = "Onda %d/%d",
		ru = "Волна %d/%d",
		tr = "Dalga %d/%d",
		vi = "Đợt %d/%d",
		zh = "波次 %d/%d",
	},
	["installed"] = {
		de = "Installiert",
		en = "Installed",
		es = "Instalado",
		fr = "Installé",
		it = "Installato",
		ja = "装着済み",
		ko = "장착됨",
		pt = "Instalado",
		ru = "Установлено",
		tr = "Takılı",
		vi = "Đã gắn",
		zh = "已安装",
	},
	["item_range_desc"] = {
		de = "Schaden %d, Reichweite %.1f",
		en = "Damage %d, range %.1f",
		es = "Daño %d, alcance %.1f",
		fr = "Dégâts %d, portée %.1f",
		it = "Danno %d, portata %.1f",
		ja = "ダメージ %d, 射程 %.1f",
		ko = "피해량 %d, 사거리 %.1f",
		pt = "Dano %d, alcance %.1f",
		ru = "Урон %d, дальность %.1f",
		tr = "Hasar %d, menzil %.1f",
		vi = "Sát thương %d, tầm %.1f",
		zh = "伤害 %d, 攻击距离 %.1f",
	},
	["kills_stat"] = {
		de = "Abschüsse: %d",
		en = "Kills: %d",
		es = "Bajas: %d",
		fr = "Éliminations : %d",
		it = "Uccisioni: %d",
		ja = "撃破数: %d",
		ko = "처치: %d",
		pt = "Abates: %d",
		ru = "Убийств: %d",
		tr = "Öldürme: %d",
		vi = "Hạ gục: %d",
		zh = "击杀: %d",
	},
	["knocks_stat"] = {
		de = "• K.o.s: %d",
		en = "• knockouts: %d",
		es = "• noqueos: %d",
		fr = "• K.-O. : %d",
		it = "• K.O.: %d",
		ja = "• ノックアウト: %d",
		ko = "• 녹다운: %d",
		pt = "• nocautes: %d",
		ru = "• нокауты: %d",
		tr = "• nakavt: %d",
		vi = "• hạ đo ván: %d",
		zh = "• 击倒: %d",
	},
	["language"] = {
		de = "Sprache",
		en = "Language",
		es = "Idioma",
		fr = "Langue",
		it = "Lingua",
		ja = "言語",
		ko = "언어",
		pt = "Idioma",
		ru = "Язык",
		tr = "Dil",
		vi = "Ngôn ngữ",
		zh = "语言",
	},
	["locked_xp"] = {
		de = "Gesperrt: %d EP benötigt",
		en = "Locked: requires %d XP",
		es = "Bloqueado: requiere %d XP",
		fr = "Verrouillé : nécessite %d XP",
		it = "Bloccatо: richiede %d XP",
		ja = "未解放: %d XP必要",
		ko = "잠김: %d 경험치 필요",
		pt = "Bloqueado: requer %d XP",
		ru = "Закрыто: нужно %d опыта",
		tr = "Kilitli: %d TP gerekir",
		vi = "Khóa: cần %d EXP",
		zh = "未解锁：需要 %d 经验",
	},
	["lvl"] = {
		de = "St. %d",
		en = "Lv. %d",
		es = "Niv. %d",
		fr = "Niv. %d",
		it = "Liv. %d",
		ja = "Lv. %d",
		ko = "레벨 %d",
		pt = "Nív. %d",
		ru = "Ур. %d",
		tr = "Sv. %d",
		vi = "Cấp %d",
		zh = "等级 %d",
	},
	["max_level"] = {
		de = "Max.",
		en = "Max",
		es = "Máx.",
		fr = "Max",
		it = "Max",
		ja = "最大",
		ko = "최대",
		pt = "Máx.",
		ru = "Макс.",
		tr = "Maks.",
		vi = "Tối đa",
		zh = "已满级",
	},
	["mod_bleed"] = {
		de = "Stacheldrahtwicklung",
		en = "Barbed Wire Wrap",
		es = "Envoltura de alambre",
		fr = "Fil barbelé",
		it = "Filo spinato",
		ja = "有刺鉄線巻き",
		ko = "가시철조망 감기",
		pt = "Arame farpado",
		ru = "Колючая проволока",
		tr = "Dikenli Tel Sarma",
		vi = "Quấn dây kẽm gai",
		zh = "刺铁丝缠绕",
	},
	["mod_bleed_desc"] = {
		de = "+25% Blutungschance (Nahkampf)",
		en = "+25% bleed chance (melee)",
		es = "+25% prob. de sangrado (c. a c.)",
		fr = "+25% de chance de saignement (mêlée)",
		it = "+25% prob. sanguinamento (mischia)",
		ja = "+25% 出血確率 (近接攻撃)",
		ko = "+25% 출혈 확률 (근접)",
		pt = "+25% chance de sangramento (corpo a corpo)",
		ru = "+25% шанс кровотечения (ближний бой)",
		tr = "+%25 kanama şansı (yakın dövüş)",
		vi = "+25% cơ hội chảy máu (cận chiến)",
		zh = "+25% 流血概率 (近战)",
	},
	["mod_burn"] = {
		de = "Propan-Brennerzünder",
		en = "Propane Torch Igniter",
		es = "Soplete de propano",
		fr = "Allumeur au propane",
		it = "Accenditore al propano",
		ja = "プロパントーチ",
		ko = "프로판 토치",
		pt = "Tocha de propano",
		ru = "Баллон с пропаном",
		tr = "Propan Ateşleyici",
		vi = "Bình gas bắt lửa",
		zh = "丙烷点火器",
	},
	["mod_burn_desc"] = {
		de = "Brandgeschosse",
		en = "Incendiary projectiles",
		es = "Proyectiles incendiarios",
		fr = "Projectiles incendiaires",
		it = "Proiettili incendiari",
		ja = "着火弾・炎上付与",
		ko = "발화 투사체",
		pt = "Projéteis incendiários",
		ru = "Поджигающие снаряды",
		tr = "Yanıcı mermiler",
		vi = "Đạn bắt lửa",
		zh = "燃烧弹药",
	},
	["mod_shock"] = {
		de = "Autobatterie-Kondensator",
		en = "Car Battery Capacitor",
		es = "Batería de coche",
		fr = "Condensateur de batterie",
		it = "Condensatore batteria auto",
		ja = "カーバッテリー蓄電器",
		ko = "자동차 배터리",
		pt = "Bateria de carro",
		ru = "Аккумулятор",
		tr = "Araç Aküsü Şoku",
		vi = "Ắc quy tích điện",
		zh = "车载蓄电池",
	},
	["mod_shock_desc"] = {
		de = "Schockt Angreifer beim Blocken",
		en = "Shocks attackers on block",
		es = "Descarga al atacante al bloquear",
		fr = "Électrocute l'attaquant au blocage",
		it = "Elettrifica chi attacca in parata",
		ja = "ガード成功時に攻撃者を感電",
		ko = "방어 성공 시 공격자 감전",
		pt = "Dá choque em quem ataca no bloqueio",
		ru = "Электрошок атакующего при блоке",
		tr = "Bloklandığında saldırgana elektrik şoku",
		vi = "Giật điện kẻ tấn công khi đỡ",
		zh = "格挡时电击攻击者",
	},
	["mode_survival"] = {
		de = "Überleben",
		en = "Survival",
		es = "Supervivencia",
		fr = "Survie",
		it = "Sopravvivenza",
		ja = "サバイバル",
		ko = "서바이벌",
		pt = "Sobrevivência",
		ru = "Выживание",
		tr = "Hayatta Kalma",
		vi = "Sinh tồn",
		zh = "生存",
	},
	["mode_tournament"] = {
		de = "Turnier",
		en = "Tournament",
		es = "Torneo",
		fr = "Tournoi",
		it = "Torneo",
		ja = "トーナメント",
		ko = "토너먼트",
		pt = "Torneio",
		ru = "Турнир",
		tr = "Turnuva",
		vi = "Giải đấu",
		zh = "锦标赛",
	},
	["msg_counter"] = {
		de = "KONTER!",
		en = "COUNTER!",
		es = "¡CONTRAATAQUE!",
		fr = "CONTRE !",
		it = "CONTRO!",
		ja = "カウンター！",
		ko = "카운터!",
		pt = "CONTRA-ATAQUE!",
		ru = "ПЕРЕХВАТ!",
		tr = "KARŞI ATAK!",
		vi = "PHẢN CÔNG!",
		zh = "截击！",
	},
	["msg_crowd_more"] = {
		de = "Die Menge will mehr!",
		en = "The crowd wants more!",
		es = "¡El público quiere más!",
		fr = "La foule en redemande !",
		it = "La folla vuole di più!",
		ja = "観客が熱狂している！",
		ko = "관중이 더 원합니다!",
		pt = "A multidão quer mais!",
		ru = "Толпа требует продолжения!",
		tr = "Kalabalık devamını istiyor!",
		vi = "Khán giả muốn xem tiếp!",
		zh = "观众意犹未尽！",
	},
	["msg_defeat"] = {
		de = "NIEDERLAGE",
		en = "DEFEAT",
		es = "DERROTA",
		fr = "DÉFAITE",
		it = "SCONFITTA",
		ja = "敗北",
		ko = "패배",
		pt = "DERROTA",
		ru = "ПОРАЖЕНИЕ",
		tr = "YENİLGİ",
		vi = "THẤT BẠI",
		zh = "失败",
	},
	["msg_dodge"] = {
		de = "Ausweichen",
		en = "Dodge",
		es = "Esquiva",
		fr = "Esquive",
		it = "Schivata",
		ja = "回避",
		ko = "회피",
		pt = "Esquiva",
		ru = "Уклон",
		tr = "Kaçış",
		vi = "Né",
		zh = "闪避",
	},
	["msg_double_scrap"] = {
		de = "x2 Schrott (Werbung)",
		en = "x2 Scrap (Ad)",
		es = "x2 Chatarra (Anuncio)",
		fr = "x2 Ferraille (Pub)",
		it = "x2 Rottami (Pubblicità)",
		ja = "x2 スクラップ (広告)",
		ko = "x2 고철 (광고)",
		pt = "x2 Sucata (Anúncio)",
		ru = "x2 металлолом (реклама)",
		tr = "x2 Hurda (Reklam)",
		vi = "x2 Phế liệu (QC)",
		zh = "x2 废料 (看广告)",
	},
	["msg_finish"] = {
		de = "GNADENSTOSS!",
		en = "FINISH!",
		es = "¡REMATE!",
		fr = "ACHÈVEMENT !",
		it = "COLPO DI GRAZIA!",
		ja = "処刑！",
		ko = "처형!",
		pt = "FINALIZAÇÃO!",
		ru = "ДОБИВАНИЕ!",
		tr = "BİTİRİCİ!",
		vi = "KẾT LIỄU!",
		zh = "处决！",
	},
	["msg_guard_broken"] = {
		de = "DECKUNG DURCHBROCHEN",
		en = "GUARD BROKEN",
		es = "DEFENSA ROTA",
		fr = "GARDE BRISÉE",
		it = "GUARDIA SPEZZATA",
		ja = "ガードブレイク",
		ko = "방어 파괴",
		pt = "GUARDA QUEBRADA",
		ru = "ЗАЩИТА ПРОБИТА",
		tr = "SAVUNMA KIRILDI",
		vi = "VỠ PHÒNG THỦ",
		zh = "防御被破",
	},
	["msg_level_up"] = {
		de = "LEVEL AUFSTIEG! +%d Punkte beim Trainer",
		en = "LEVEL UP! +%d points at Trainer",
		es = "¡SUBIDA DE NIVEL! +%d puntos con el Entrenador",
		fr = "NIVEAU SUPÉRIEUR ! +%d points chez l'Entraîneur",
		it = "LIVELLO SUPERATO! +%d punti dall'Allenatore",
		ja = "レベルアップ！ 訓練師で+%dポイント",
		ko = "레벨 업! 훈련사에게 +%d 포인트",
		pt = "NOVO NÍVEL! +%d pontos no Treinador",
		ru = "НОВЫЙ УРОВЕНЬ! +%d очков у Тренера",
		tr = "YENİ SEVİYE! Eğitmende +%d puan",
		vi = "LÊN CẤP! +%d điểm ở Huấn luyện viên",
		zh = "等级提升！ 训练师处+%d点数",
	},
	["msg_parry"] = {
		de = "PARIERT!",
		en = "PARRY!",
		es = "¡PARADA!",
		fr = "PARADE !",
		it = "PARATA!",
		ja = "パリィ！",
		ko = "패링!",
		pt = "APARADO!",
		ru = "ПАРИРОВАНИЕ!",
		tr = "PARİ!",
		vi = "ĐỠ ĐÒN!",
		zh = "招架！",
	},
	["msg_reloading"] = {
		de = ": Nachladen...",
		en = ": reloading...",
		es = ": recargando...",
		fr = ": rechargement...",
		it = ": ricarica...",
		ja = ": リロード中...",
		ko = ": 재장전 중...",
		pt = ": recarregando...",
		ru = ": перезарядка...",
		tr = ": yeniden dolduruluyor...",
		vi = ": đang nạp...",
		zh = ": 装填中...",
	},
	["msg_round_passed"] = {
		de = "Runde geschafft!",
		en = "Round complete!",
		es = "¡Ronda superada!",
		fr = "Manche réussie !",
		it = "Round superato!",
		ja = "ラウンドクリア！",
		ko = "라운드 통과!",
		pt = "Rodada concluída!",
		ru = "Раунд пройден!",
		tr = "Raund geçildi!",
		vi = "Vượt qua vòng!",
		zh = "回合完成！",
	},
	["msg_second_wind"] = {
		de = "Zweiter Wind!",
		en = "Second Wind!",
		es = "¡Segundo aire!",
		fr = "Second souffle !",
		it = "Secondo respiro!",
		ja = "起死回生！",
		ko = "재기!",
		pt = "Segundo fôlego!",
		ru = "Второе дыхание!",
		tr = "İkinci nefes!",
		vi = "Hồi phục!",
		zh = "重获新生！",
	},
	["msg_shock"] = {
		de = "SCHOCK",
		en = "SHOCK",
		es = "DESCARGA",
		fr = "CHOC",
		it = "SHOCK",
		ja = "感電",
		ko = "감전",
		pt = "CHOQUE",
		ru = "ШОК",
		tr = "ŞOK",
		vi = "SỐC",
		zh = "电击",
	},
	["msg_victory"] = {
		de = "SIEG",
		en = "VICTORY",
		es = "VICTORIA",
		fr = "VICTOIRE",
		it = "VITTORIA",
		ja = "勝利",
		ko = "승리",
		pt = "VITÓRIA",
		ru = "ПОБЕДА",
		tr = "ZAFER",
		vi = "CHIẾN THẮNG",
		zh = "胜利",
	},
	["msg_you_fell"] = {
		de = "Du bist in der Arena gefallen",
		en = "You fell in the arena",
		es = "Has caído en la arena",
		fr = "Tu es tombé dans l'arène",
		it = "Sei caduto nell'arena",
		ja = "闘技場に倒れた",
		ko = "투기장에서 쓰러졌습니다",
		pt = "Você caiu na arena",
		ru = "Ты пал на арене",
		tr = "Arenada düştün",
		vi = "Bạn đã ngã xuống đấu trường",
		zh = "你倒在了竞技场",
	},
	["name_cassius"] = {
		de = "Cassius",
		en = "Cassius",
		es = "Casio",
		fr = "Cassius",
		it = "Cassio",
		ja = "カッシウス",
		ko = "카시우스",
		pt = "Cássio",
		ru = "Кассий",
		tr = "Cassius",
		vi = "Cassius",
		zh = "卡修斯",
	},
	["name_raider"] = {
		de = "Plünderer",
		en = "Raider",
		es = "Saqueador",
		fr = "Pillard",
		it = "Predone",
		ja = "レイダー",
		ko = "레이더",
		pt = "Saqueador",
		ru = "Рейдер",
		tr = "Yağmacı",
		vi = "Kẻ cướp",
		zh = "掠夺者",
	},
	["name_runner"] = {
		de = "Läufer",
		en = "Runner",
		es = "Corredor",
		fr = "Coureur",
		it = "Corridore",
		ja = "ランナー",
		ko = "러너",
		pt = "Corredor",
		ru = "Бегун",
		tr = "Koşucu",
		vi = "Kẻ chạy",
		zh = "奔跑者",
	},
	["name_shaitan"] = {
		de = "Shaitan",
		en = "Shaitan",
		es = "Shaitán",
		fr = "Shaitan",
		it = "Shaitan",
		ja = "シャイタン",
		ko = "샤이탄",
		pt = "Shaitan",
		ru = "Шайтан",
		tr = "Şeytan",
		vi = "Shaitan",
		zh = "夏坦",
	},
	["name_vulcan"] = {
		de = "Vulcan",
		en = "Vulcan",
		es = "Vulcano",
		fr = "Vulcan",
		it = "Vulcano",
		ja = "バルカン",
		ko = "불칸",
		pt = "Vulcano",
		ru = "Вулкан",
		tr = "Vulcan",
		vi = "Vulcan",
		zh = "伏尔甘",
	},
	["no_shield"] = {
		de = "Kein Schild",
		en = "No Shield",
		es = "Sin escudo",
		fr = "Sans bouclier",
		it = "Senz'arma",
		ja = "盾なし",
		ko = "방패 없음",
		pt = "Sem escudo",
		ru = "Без щита",
		tr = "Kalkansız",
		vi = "Không khiên",
		zh = "不持盾",
	},
	["no_shield_desc"] = {
		de = "Parieren: 0.4s Zeitfenster, betäubt Feind",
		en = "Parry: 0.4s window, stuns enemy",
		es = "Parada: ventana de 0.4 s, aturde al enemigo",
		fr = "Parade : fenêtre 0,4 s, étourdit l'ennemi",
		it = "Parata: finestra di 0.4s, stordisce il nemico",
		ja = "パリィ: 0.4秒の猶予、敵をスタン",
		ko = "패링: 0.4초 판정 시간, 적 기절",
		pt = "Aparo: janela de 0.4 s, atordoa inimigo",
		ru = "Парирование: окно 0.4 с, оглушает врага",
		tr = "Savuşturma: 0.4 sn aralık, düşmanı sersemletir",
		vi = "Đỡ đòn: cửa sổ 0.4s, làm choáng kẻ thù",
		zh = "招架：0.4秒判定窗口，击晕敌人",
	},
	["npc_blacksmith"] = {
		de = "SCHMIED VULCAN",
		en = "BLACKSMITH VULCAN",
		es = "HERRERO VULCANO",
		fr = "FORGERON VULCAN",
		it = "FABBRO VULCANO",
		ja = "鍛冶屋バルカン",
		ko = "대장장이 불칸",
		pt = "FERREIRO VULCANO",
		ru = "КУЗНЕЦ ВУЛКАН",
		tr = "DEMİRCİ VULCAN",
		vi = "THỢ RÈN VULCAN",
		zh = "铁匠伏尔甘",
	},
	["npc_blacksmith_desc"] = {
		de = "Waffen-Upgrades & Werkbank",
		en = "Weapon upgrades & workbench",
		es = "Mejoras de armas y banco",
		fr = "Amélioration d'armes & établi",
		it = "Potenziamenti armi & banco",
		ja = "武器強化と作業台",
		ko = "무기 강화 및 작업대",
		pt = "Melhorias de armas e bancada",
		ru = "Улучшение оружия и верстак",
		tr = "Silah geliştirme ve tezgâh",
		vi = "Nâng cấp vũ khí & bàn rèn",
		zh = "武器强化与工作台",
	},
	["npc_merchant"] = {
		de = "HÄNDLER SHAITAN",
		en = "MERCHANT SHAITAN",
		es = "COMERCIANTE SHAITAN",
		fr = "MARCHAND SHAITAN",
		it = "MERCANTE SHAITAN",
		ja = "商人シャイタン",
		ko = "상인 샤이탄",
		pt = "MERCADOR SHAITAN",
		ru = "ТОРГОВЕЦ ШАЙТАН",
		tr = "TÜCCAR ŞEYTAN",
		vi = "THƯƠNG NHÂN SHAITAN",
		zh = "商人夏坦",
	},
	["npc_merchant_desc"] = {
		de = "Waffen, Schilde & Rüstung kaufen",
		en = "Buy weapons, shields & armor",
		es = "Compra armas, escudos y armaduras",
		fr = "Achat armes, boucliers & armure",
		it = "Compra armi, scudi e armature",
		ja = "武器・盾・防具の購入",
		ko = "무기, 방패 및 방어구 구매",
		pt = "Comprar armas, escudos e armadura",
		ru = "Покупка оружия, щитов и брони",
		tr = "Silah, kalkan ve zırh alımı",
		vi = "Mua vũ khí, khiên & giáp",
		zh = "购买武器、盾牌与防具",
	},
	["npc_trainer"] = {
		de = "TRAINER CASSIUS",
		en = "TRAINER CASSIUS",
		es = "ENTRENADOR CASIO",
		fr = "ENTRAÎNEUR CASSIUS",
		it = "ALLENATORE CASSIO",
		ja = "訓練師カッシウス",
		ko = "훈련사 카시우스",
		pt = "TREINADOR CÁSSIO",
		ru = "ТРЕНЕР КАССИЙ",
		tr = "EĞİTMEN CASSIUS",
		vi = "HUẤN LUYỆN VIÊN CASSIUS",
		zh = "训练师卡修斯",
	},
	["npc_trainer_desc"] = {
		de = "Werte & Sparring",
		en = "Stats & sparring",
		es = "Atributos y combate",
		fr = "Statistiques & entraînement",
		it = "Statistiche & sparring",
		ja = "能力値とスパーリング",
		ko = "능력치 및 대련",
		pt = "Atributos e treino",
		ru = "Характеристики и спарринг",
		tr = "Özellikler ve antrenman",
		vi = "Thuộc tính & đấu tập",
		zh = "属性与练习赛",
	},
	["player_summary"] = {
		de = "Stufe %d  •  Waffe: %s  •  Rüstung: %s",
		en = "Level %d  •  Weapon: %s  •  Armor: %s",
		es = "Nivel %d  •  Arma: %s  •  Armadura: %s",
		fr = "Niveau %d  •  Arme : %s  •  Armure : %s",
		it = "Livello %d  •  Arma: %s  •  Armatura: %s",
		ja = "レベル %d  •  武器: %s  •  防具: %s",
		ko = "레벨 %d  •  무기: %s  •  방어구: %s",
		pt = "Nível %d  •  Arma: %s  •  Armadura: %s",
		ru = "Уровень %d  •  Оружие: %s  •  Броня: %s",
		tr = "Seviye %d  •  Silah: %s  •  Zırh: %s",
		vi = "Cấp %d  •  Vũ khí: %s  •  Áo giáp: %s",
		zh = "等级 %d  •  武器: %s  •  防具: %s",
	},
	["points_prompt"] = {
		de = "Punkte: %d » Trainer",
		en = "Points: %d » Trainer",
		es = "Puntos: %d » Entrenador",
		fr = "Points : %d » Entraîneur",
		it = "Punti: %d » Allenatore",
		ja = "ポイント: %d » 訓練師",
		ko = "포인트: %d » 훈련사",
		pt = "Pontos: %d » Treinador",
		ru = "Очки: %d » Тренер",
		tr = "Puan: %d » Eğitmen",
		vi = "Điểm: %d » Huấn luyện",
		zh = "点数: %d » 训练师",
	},
	["ranged_reload_desc"] = {
		de = "Schaden %d, Nachladen %.1fs",
		en = "Damage %d, reload %.1fs",
		es = "Daño %d, recarga %.1f s",
		fr = "Dégâts %d, recharge %.1f s",
		it = "Danno %d, ricarica %.1f s",
		ja = "ダメージ %d, リロード %.1f秒",
		ko = "피해량 %d, 재장전 %.1f초",
		pt = "Dano %d, recarga %.1f s",
		ru = "Урон %d, перезарядка %.1f c",
		tr = "Hasar %d, doldurma %.1f sn",
		vi = "Sát thương %d, nạp đạn %.1fs",
		zh = "伤害 %d, 装填时间 %.1f秒",
	},
	["s_door"] = {
		de = "Schachtdeckelschild",
		en = "Manhole Cover Shield",
		es = "Escudo de tapa de alcantarilla",
		fr = "Bouclier plaque d'égout",
		it = "Scudo tombino",
		ja = "マンホール盾",
		ko = "맨홀 뚜껑 방패",
		pt = "Escudo de tampa de bueiro",
		ru = "Крышка люка",
		tr = "Rögar Kapağı Kalkanı",
		vi = "Khiên nắp cống",
		zh = "井盖盾",
	},
	["s_round"] = {
		de = "Runder Schrottschild",
		en = "Round Scrap Shield",
		es = "Escudo redondo de chatarra",
		fr = "Bouclier rond en ferraille",
		it = "Scudo rotondo di rottami",
		ja = "丸型スクラップ盾",
		ko = "둥근 고철 방패",
		pt = "Escudo redondo de sucata",
		ru = "Круглый щит",
		tr = "Yuvarlak Hurda Kalkan",
		vi = "Khiên tròn phế liệu",
		zh = "圆形废料盾",
	},
	["scrap"] = {
		de = "Schrott: %d",
		en = "Scrap: %d",
		es = "Chatarra: %d",
		fr = "Ferraille: %d",
		it = "Rottami: %d",
		ja = "スクラップ: %d",
		ko = "고철: %d",
		pt = "Sucata: %d",
		ru = "Лом: %d",
		tr = "Hurda: %d",
		vi = "Phế liệu: %d",
		zh = "废料: %d",
	},
	["scrap_currency"] = {
		de = "Schrott",
		en = "scrap",
		es = "de chatarra",
		fr = "de ferraille",
		it = "rottami",
		ja = "スクラップ",
		ko = "고철",
		pt = "de sucata",
		ru = "лома",
		tr = "hurda",
		vi = "phế liệu",
		zh = "废料",
	},
	["sec_unit"] = {
		de = "s",
		en = "s",
		es = "s",
		fr = "s",
		it = "s",
		ja = "秒",
		ko = "초",
		pt = "s",
		ru = "сек",
		tr = "sn",
		vi = "s",
		zh = "秒",
	},
	["shield_block_desc"] = {
		de = "Blockt %d%% Frontalschaden",
		en = "Blocks %d%% frontal damage",
		es = "Bloquea el %d%% de daño frontal",
		fr = "Bloque %d%% des dégâts frontaux",
		it = "Blocca il %d%% dei danni frontali",
		ja = "正面からのダメージを%d%%防御",
		ko = "전방 피해의 %d%% 방어",
		pt = "Bloqueia %d%% do dano frontal",
		ru = "Блок %d%% урона спереди",
		tr = "Önden gelen hasarın %%%d kadarını engeller",
		vi = "Chặn %d%% sát thương phía trước",
		zh = "格挡正面 %d%% 伤害",
	},
	["sparring_desc"] = {
		de = "Gefahrloser Kampf gegen Plünderer. EP bei Sieg.",
		en = "Safe fight with a raider. XP on victory.",
		es = "Pelea segura con un saqueador. XP al ganar.",
		fr = "Combat sans risque contre un pillard. XP à la victoire.",
		it = "Combattimento sicuro contro un predone. XP alla vittoria.",
		ja = "レイダーとの安全な戦い。勝利でXP獲得。",
		ko = "레이더와의 안전한 대결. 승리 시 경험치 획득.",
		pt = "Luta segura contra saqueador. XP na vitória.",
		ru = "Бой с рейдером без риска. Опыт за победу.",
		tr = "Yağmacıyla risksiz dövüş. Zaferde TP.",
		vi = "Đấu với kẻ cướp không rủi ro. Nhận EXP khi thắng.",
		zh = "与掠夺者安全交手，获胜获得经验。",
	},
	["sparring_title"] = {
		de = "1-gegen-1 Trainings-Sparring",
		en = "1-on-1 Training Sparring",
		es = "Combate de entrenamiento 1 contra 1",
		fr = "Sparring d'entraînement 1 contre 1",
		it = "Sparring di addestramento 1 contro 1",
		ja = "1対1 トレーニングスパーリング",
		ko = "1대1 훈련 대련",
		pt = "Treino 1 contra 1",
		ru = "Тренировочный спарринг 1 на 1",
		tr = "1'e 1 Antrenman Dövüşü",
		vi = "Đấu tập 1 đấu 1",
		zh = "1对1 训练练习赛",
	},
	["stat_agi_desc"] = {
		de = "Tempo +%d%%, Schwung x%.2f, Ausdauer %d",
		en = "Speed +%d%%, swing x%.2f, stamina %d",
		es = "Velocidad +%d%%, ataque x%.2f, resistencia %d",
		fr = "Vitesse +%d%%, frappe x%.2f, endurance %d",
		it = "Velocità +%d%%, fendente x%.2f, vigore %d",
		ja = "速度 +%d%%, 振り速度 x%.2f, スタミナ %d",
		ko = "속도 +%d%%, 휘두르기 x%.2f, 지구력 %d",
		pt = "Velocidade +%d%%, ataque x%.2f, estamina %d",
		ru = "Скорость +%d%%, замах x%.2f, выносливость %d",
		tr = "Hız +%%%d, vuruş x%.2f, dayanıklılık %d",
		vi = "Tốc độ +%d%%, vung x%.2f, thể lực %d",
		zh = "移速 +%d%%, 挥舞 x%.2f, 耐力 %d",
	},
	["stat_agi_title"] = {
		de = "Beweglichkeit (AGI): %d",
		en = "Agility (AGI): %d",
		es = "Agilidad (AGI): %d",
		fr = "Agilité (AGI) : %d",
		it = "Agilità (AGI): %d",
		ja = "敏捷 (AGI): %d",
		ko = "민첩 (AGI): %d",
		pt = "Agilidade (AGI): %d",
		ru = "Ловкость (AGI): %d",
		tr = "Çeviklik (AGI): %d",
		vi = "Nhanh nhẹn (AGI): %d",
		zh = "敏捷 (AGI): %d",
	},
	["stat_hp_desc"] = {
		de = "+1 Gesundheit pro Punkt",
		en = "+1 health per point",
		es = "+1 salud por punto",
		fr = "+1 santé par point",
		it = "+1 salute per punto",
		ja = "1ポイント毎にHP+1",
		ko = "포인트당 +1 체력",
		pt = "+1 vida por ponto",
		ru = "+1 к здоровью за очко",
		tr = "Puan başına +1 can",
		vi = "+1 máu mỗi điểm",
		zh = "每点+1生命值",
	},
	["stat_hp_title"] = {
		de = "Vitalität (HP): %d",
		en = "Vitality (HP): %d",
		es = "Vitalidad (HP): %d",
		fr = "Vitalité (HP) : %d",
		it = "Vitalità (HP): %d",
		ja = "生命力 (HP): %d",
		ko = "생명력 (HP): %d",
		pt = "Vitalidade (HP): %d",
		ru = "Живучесть (HP): %d",
		tr = "Dayanıklılık (HP): %d",
		vi = "Sinh lực (HP): %d",
		zh = "生命力 (HP): %d",
	},
	["stat_str_desc"] = {
		de = "Nahkampfschaden x%.2f",
		en = "Melee damage x%.2f",
		es = "Daño cuerpo a cuerpo x%.2f",
		fr = "Dégâts de mêlée x%.2f",
		it = "Danno corpo a corpo x%.2f",
		ja = "近接ダメージ x%.2f",
		ko = "근접 피해량 x%.2f",
		pt = "Dano corpo a corpo x%.2f",
		ru = "Урон ближнего боя x%.2f",
		tr = "Yakın dövüş hasarı x%.2f",
		vi = "Sát thương cận chiến x%.2f",
		zh = "近战伤害 x%.2f",
	},
	["stat_str_title"] = {
		de = "Stärke (STR): %d",
		en = "Strength (STR): %d",
		es = "Fuerza (STR): %d",
		fr = "Force (STR) : %d",
		it = "Forza (STR): %d",
		ja = "筋力 (STR): %d",
		ko = "근력 (STR): %d",
		pt = "Força (STR): %d",
		ru = "Сила (STR): %d",
		tr = "Güç (STR): %d",
		vi = "Sức mạnh (STR): %d",
		zh = "力量 (STR): %d",
	},
	["tab_armor"] = {
		de = "Rüstung",
		en = "Armor",
		es = "Armadura",
		fr = "Armure",
		it = "Armatura",
		ja = "防具",
		ko = "방어구",
		pt = "Armadura",
		ru = "Броня",
		tr = "Zırh",
		vi = "Áo giáp",
		zh = "防具",
	},
	["tab_melee"] = {
		de = "Nahkampf",
		en = "Melee",
		es = "Armas",
		fr = "Armes",
		it = "Armi",
		ja = "近接武器",
		ko = "근접 무기",
		pt = "Armas",
		ru = "Оружие",
		tr = "Silahlar",
		vi = "Vũ khí",
		zh = "近战武器",
	},
	["tab_secondary"] = {
		de = "Fernkampf",
		en = "Ranged",
		es = "A distancia",
		fr = "Distance",
		it = "Distanza",
		ja = "遠隔・投擲",
		ko = "원거리 무기",
		pt = "À distância",
		ru = "Метательное",
		tr = "Fırlatmalı",
		vi = "Ném",
		zh = "投掷武器",
	},
	["tab_shield"] = {
		de = "Schilde",
		en = "Shields",
		es = "Escudos",
		fr = "Boucliers",
		it = "Scudi",
		ja = "盾",
		ko = "방패",
		pt = "Escudos",
		ru = "Щиты",
		tr = "Kalkanlar",
		vi = "Khiên",
		zh = "盾牌",
	},
	["toast_match_defeat"] = {
		de = "Niederlage...  •  Schrott +%d",
		en = "Defeat...  •  scrap +%d",
		es = "Derrota...  •  chatarra +%d",
		fr = "Défaite...  •  ferraille +%d",
		it = "Sconfitta...  •  rottami +%d",
		ja = "敗北...  •  スクラップ +%d",
		ko = "패배...  •  고철 +%d",
		pt = "Derrota...  •  sucata +%d",
		ru = "Поражение...  •  лом +%d",
		tr = "Yenilgi...  •  hurda +%d",
		vi = "Thất bại...  •  phế liệu +%d",
		zh = "失败...  •  废料 +%d",
	},
	["toast_match_win"] = {
		de = "Sieg!  •  Schrott +%d",
		en = "Victory!  •  scrap +%d",
		es = "¡Victoria!  •  chatarra +%d",
		fr = "Victoire !  •  ferraille +%d",
		it = "Vittoria!  •  rottami +%d",
		ja = "勝利！  •  スクラップ +%d",
		ko = "승리!  •  고철 +%d",
		pt = "Vitória!  •  sucata +%d",
		ru = "Победа!  •  лом +%d",
		tr = "Zafer!  •  hurda +%d",
		vi = "Chiến thắng!  •  phế liệu +%d",
		zh = "胜利！  •  废料 +%d",
	},
	["tournament_desc"] = {
		de = "5 Runden Serie + Horde. Belohnung %d Schrott",
		en = "5-round series + horde. Reward %d scrap",
		es = "Serie de 5 rondas + horda. Recompensa %d chatarra",
		fr = "Série de 5 manches + horde. Récompense %d ferraille",
		it = "Serie da 5 round + orda. Ricompensa %d rottami",
		ja = "5ラウンド連戦＋大群。報酬 %d スクラップ",
		ko = "5라운드 연전 + 호드. 보상 %d 고철",
		pt = "Série de 5 rodadas + horda. Recompensa %d sucata",
		ru = "Серия 5 раундов + разрядка. Награда %d лома",
		tr = "5 raund seri + sürü. Ödül %d hurda",
		vi = "Chuỗi 5 vòng + quái dồn. Thưởng %d phế liệu",
		zh = "5回合连战+群战。奖励 %d 废料",
	},
	["trophy"] = {
		de = "Trophäe: %s",
		en = "Trophy: %s",
		es = "Trofeo: %s",
		fr = "Trophée : %s",
		it = "Trofeo: %s",
		ja = "トロフィー: %s",
		ko = "트로피: %s",
		pt = "Troféu: %s",
		ru = "Трофей: %s",
		tr = "Kupa: %s",
		vi = "Chiến lợi phẩm: %s",
		zh = "战利品：%s",
	},
	["upgrade"] = {
		de = "Verbessern: %d",
		en = "Upgrade: %d",
		es = "Mejorar: %d",
		fr = "Améliorer : %d",
		it = "Potenzia: %d",
		ja = "強化: %d",
		ko = "강화: %d",
		pt = "Melhorar: %d",
		ru = "Улучшить: %d",
		tr = "Geliştir: %d",
		vi = "Nâng cấp: %d",
		zh = "强化: %d",
	},
	["w_club"] = {
		de = "Bewehrungskeule",
		en = "Rebar Club",
		es = "Maza de corrugado",
		fr = "Gourdin en fer à béton",
		it = "Mazza di tondino",
		ja = "鉄筋クラブ",
		ko = "철근 몽둥이",
		pt = "Clava de vergalhão",
		ru = "Арматурная дубина",
		tr = "Demir Çubuk",
		vi = "Gậy cốt thép",
		zh = "钢筋棍",
	},
	["w_crossbow"] = {
		de = "Blattfeder-Armbrust",
		en = "Leaf Spring Crossbow",
		es = "Ballesta de resorte",
		fr = "Arbalète à ressort",
		it = "Balestra a balestra",
		ja = "板バネクロスボウ",
		ko = "판스프링 석궁",
		pt = "Besta de mola",
		ru = "Рессорный арбалет",
		tr = "Makas Arbaleti",
		vi = "Nỏ lò xo",
		zh = "板簧弩",
	},
	["w_darts"] = {
		de = "Bewehrungspfeile",
		en = "Rebar Darts",
		es = "Dardos de corrugado",
		fr = "Fléchettes en fer à béton",
		it = "Dardi di tondino",
		ja = "鉄筋ダーツ",
		ko = "철근 다트",
		pt = "Dardos de vergalhão",
		ru = "Дротики из арматуры",
		tr = "Demir Fırlatma Oku",
		vi = "Phi tiêu cốt thép",
		zh = "钢筋飞镖",
	},
	["w_harpoons"] = {
		de = "Jagdharpunen",
		en = "Hunting Harpoons",
		es = "Arpones de caza",
		fr = "Harpons de chasse",
		it = "Arpioni da caccia",
		ja = "狩猟用ハープーン",
		ko = "사냥용 작살",
		pt = "Arpões de caça",
		ru = "Охотничьи гарпуны",
		tr = "Av Zıpkınları",
		vi = "Lao săn",
		zh = "狩猎鱼叉",
	},
	["w_knife"] = {
		de = "Schrott-Messer",
		en = "Scrap Shiv",
		es = "Cuchillo casero",
		fr = "Surin artisanal",
		it = "Pugnale improvvisato",
		ja = "手製ナイフ",
		ko = "수제 단검",
		pt = "Faca improvisada",
		ru = "Самодельный нож",
		tr = "Paslı Bıçak",
		vi = "Dao tự chế",
		zh = "简易小刀",
	},
	["w_machete"] = {
		de = "Blattfeder-Machete",
		en = "Leaf Spring Machete",
		es = "Machete de ballesta",
		fr = "Machette à ressort",
		it = "Machete a balestra",
		ja = "板バネマチェーテ",
		ko = "판스프링 마체테",
		pt = "Facão de mola",
		ru = "Мачете из рессоры",
		tr = "Makas Palası",
		vi = "Rựa lò xo",
		zh = "板簧砍刀",
	},
	["w_pipe"] = {
		de = "Rostiges Rohr",
		en = "Rusty Pipe",
		es = "Tubería oxidada",
		fr = "Tuyau rouillé",
		it = "Tubo arrugginito",
		ja = "錆びた鉄パイプ",
		ko = "녹슨 파이프",
		pt = "Cano enferrujado",
		ru = "Ржавая труба",
		tr = "Paslı Boru",
		vi = "Ống rỉ sét",
		zh = "生锈铁管",
	},
	["w_saw"] = {
		de = "Kreissägenkeule",
		en = "Circular Saw Club",
		es = "Maza de sierra circular",
		fr = "Massue scie circulaire",
		it = "Mazza circolare",
		ja = "丸鋸メイス",
		ko = "원형톱 방망이",
		pt = "Clava de serra circular",
		ru = "Пила на рукоятке",
		tr = "Testere Başlıklı Sopa",
		vi = "Gậy cưa đĩa",
		zh = "圆锯棒",
	},
	["w_sign"] = {
		de = "Schild-Axt",
		en = "Stop Sign Axe",
		es = "Hacha de señal de tráfico",
		fr = "Hache panneau de signalisation",
		it = "Ascia cartello stradale",
		ja = "標識アックス",
		ko = "표지판 도끼",
		pt = "Machado de placa",
		ru = "Дорожный знак",
		tr = "Levha Baltası",
		vi = "Rìu biển báo",
		zh = "路标斧",
	},
	["wasteland_xp"] = {
		de = "Ödland-EP: %d",
		en = "Wasteland XP: %d",
		es = "XP del páramo: %d",
		fr = "XP des terres désolées : %d",
		it = "XP delle terre desolate: %d",
		ja = "荒地のXP: %d",
		ko = "황무지 경험치: %d",
		pt = "XP do ermo: %d",
		ru = "Опыт пустоши: %d",
		tr = "Çorak arazi TP: %d",
		vi = "EXP hoang mạc: %d",
		zh = "荒原经验: %d",
	},
}

local current_lang = "en"

local WEAPON_KEYS = {
	rusty_pipe = "w_pipe",
	spring_machete = "w_machete",
	nail_bat = "w_club",
	saw_blade = "w_saw",
	rebar_dart = "w_darts",
	harpoon = "w_harpoons",
	spring_crossbow = "w_crossbow",
}

local SHIELD_KEYS = {
	round = "s_round",
	door = "s_door",
}

local MOD_KEYS = {
	barbed_wire = "mod_bleed",
	battery = "mod_shock",
	propane = "mod_burn",
}

local MOD_DESC_KEYS = {
	barbed_wire = "mod_bleed_desc",
	battery = "mod_shock_desc",
	propane = "mod_burn_desc",
}

local ARMOR_KEYS = {
	rags = "a_rags",
	tire_vest = "a_vest",
	sheet_steel = "a_plate",
	cyber_barbarian = "a_cyber",
}

local ARENA_KEYS = {
	[1] = "arena_1",
	[2] = "arena_2",
	[3] = "arena_3",
	scrap_pit = "arena_1",
	dune_colosseum = "arena_2",
	grand_reactor = "arena_3",
}

local CHALLENGE_KEYS = {
	darts_runners = "ch_darts",
	shield_60 = "ch_survive",
}

local CHALLENGE_DESC_KEYS = {
	darts_runners = "ch_darts_desc",
	shield_60 = "ch_survive_desc",
}

local NPC_KEYS = {
	blacksmith = "name_vulcan",
	trainer = "name_cassius",
	merchant = "name_shaitan",
	boss_tier_1 = "boss_butcher",
	boss_tier_2 = "boss_queen",
	boss_tier_3 = "boss_reactor",
	runner = "name_runner",
	raider = "name_raider",
}

local function normalize_lang(code)
	if not code or type(code) ~= "string" then return nil end
	code = string.gsub(code, "^[%s\"']+", "")
	code = string.gsub(code, "[%s\"';]+$", "")
	if code == "" then return nil end

	-- Check autonyms & non-ASCII before lowercase (since string.lower only touches ASCII in Lua 5.1)
	if string.find(code, "рус") or string.find(code, "Рус") or string.find(code, "РУС") then return "ru" end
	if string.find(code, "việt") or string.find(code, "Việt") or string.find(code, "VIỆT")
		or string.find(code, "tiếng") or string.find(code, "Tiếng") then return "vi" end
	if string.find(code, "türk") or string.find(code, "Türk") or string.find(code, "TÜRK") then return "tr" end
	if string.find(code, "españ") or string.find(code, "Españ") or string.find(code, "ESPAÑ") then return "es" end
	if string.find(code, "portug") or string.find(code, "Portug") then return "pt" end
	if string.find(code, "franç") or string.find(code, "Franç") then return "fr" end
	if string.find(code, "日本") or string.find(code, "にほん") or string.find(code, "ニホン") then return "ja" end
	if string.find(code, "中文") or string.find(code, "汉语") or string.find(code, "漢語") then return "zh" end
	if string.find(code, "한국") or string.find(code, "조선") then return "ko" end

	code = string.lower(code)

	local two = string.sub(code, 1, 2)
	if two == "zh" then return "zh" end
	if two == "pt" then return "pt" end
	if two == "es" then return "es" end
	if two == "ja" then return "ja" end
	if two == "ko" then return "ko" end
	if two == "de" then return "de" end
	if two == "fr" then return "fr" end
	if two == "it" then return "it" end
	if two == "tr" then return "tr" end
	if two == "vi" then return "vi" end
	if two == "ru" then return "ru" end
	if two == "en" then return "en" end

	-- Regional Cyrillic / CIS locales fallback to Russian
	if two == "be" or two == "uk" or two == "kk" or two == "ky" or two == "uz" or two == "tg" or two == "az" or two == "hy" then
		return "ru"
	end

	-- 3-letter ISO 639-2/3 & common aliases
	local three = string.sub(code, 1, 3)
	if three == "rus" or three == "bel" or three == "ukr" or three == "kaz" then return "ru" end
	if three == "eng" then return "en" end
	if three == "spa" then return "es" end
	if three == "por" then return "pt" end
	if three == "deu" or three == "ger" then return "de" end
	if three == "fra" or three == "fre" then return "fr" end
	if three == "ita" then return "it" end
	if three == "tur" then return "tr" end
	if three == "vie" then return "vi" end
	if three == "jpn" then return "ja" end
	if three == "zho" or three == "chi" then return "zh" end
	if three == "kor" then return "ko" end

	-- Full language names
	if string.find(code, "rus") then return "ru" end
	if string.find(code, "eng") then return "en" end
	if string.find(code, "span") or string.find(code, "espa") then return "es" end
	if string.find(code, "port") then return "pt" end
	if string.find(code, "deut") or string.find(code, "germ") then return "de" end
	if string.find(code, "fran") or string.find(code, "fren") then return "fr" end
	if string.find(code, "ital") then return "it" end
	if string.find(code, "turk") then return "tr" end
	if string.find(code, "viet") then return "vi" end
	if string.find(code, "japa") or string.find(code, "nihon") then return "ja" end
	if string.find(code, "chin") or string.find(code, "zhong") then return "zh" end
	if string.find(code, "kore") or string.find(code, "hang") then return "ko" end

	return nil
end

local function territory_to_lang(territory)
	if not territory or type(territory) ~= "string" or territory == "" then return nil end
	local t = string.upper(string.sub(territory, 1, 2))
	-- CIS / Russian speaking
	if t == "RU" or t == "BY" or t == "KZ" or t == "KG" or t == "UZ" or t == "TJ"
		or t == "AM" or t == "AZ" or t == "MD" or t == "GE" or t == "UA" then
		return "ru"
	end
	-- Spanish speaking
	if t == "ES" or t == "MX" or t == "AR" or t == "CO" or t == "CL" or t == "PE"
		or t == "VE" or t == "EC" or t == "GT" or t == "CU" or t == "BO" or t == "DO"
		or t == "HN" or t == "PY" or t == "SV" or t == "NI" or t == "CR" or t == "PA"
		or t == "UY" or t == "PR" then
		return "es"
	end
	-- Portuguese speaking
	if t == "BR" or t == "PT" or t == "AO" or t == "MZ" then
		return "pt"
	end
	-- German speaking
	if t == "DE" or t == "AT" or t == "CH" or t == "LI" then
		return "de"
	end
	-- French speaking
	if t == "FR" or t == "BE" or t == "MC" or t == "SN" or t == "CI" or t == "CD" then
		return "fr"
	end
	-- Italian speaking
	if t == "IT" or t == "SM" or t == "VA" then
		return "it"
	end
	-- Turkish
	if t == "TR" or t == "CY" then
		return "tr"
	end
	-- Vietnamese
	if t == "VN" then
		return "vi"
	end
	-- Japanese
	if t == "JP" then
		return "ja"
	end
	-- Chinese
	if t == "CN" or t == "TW" or t == "HK" or t == "MO" then
		return "zh"
	end
	-- Korean
	if t == "KR" or t == "KP" then
		return "ko"
	end
	-- English speaking
	if t == "US" or t == "GB" or t == "UK" or t == "CA" or t == "AU" or t == "NZ" or t == "IE" or t == "ZA" then
		return "en"
	end
	return nil
end

M.normalize_lang = normalize_lang
M.territory_to_lang = territory_to_lang

function M.detect_language()
	-- 1. If player has an explicitly manual choice saved in profile, respect it!
	local p = profile.data
	if p and p.lang_manual and p.lang and M.SUPPORTED[p.lang] then
		return p.lang
	end

	-- 2. HTML5: check URL query params, portal SDKs, and browser preferences
	if html5 then
		local ok, candidates = pcall(function()
			return html5.run([[(function() {
				var res = [];
				try {
					var sp = new URLSearchParams(window.location.search || '');
					var q = sp.get('lang') || sp.get('locale') || sp.get('hl') || sp.get('language');
					if (q) res.push(q);
					var h = window.location.hash || '';
					var m = h.match(/[?&#](?:lang|locale|hl)=([a-zA-Z_-]+)/);
					if (m && m[1]) res.push(m[1]);
					if (window.poki_sdk && window.poki_sdk.getLanguage) {
						var pl = window.poki_sdk.getLanguage();
						if (pl) res.push(pl);
					}
					if (window.ysdk && window.ysdk.environment && window.ysdk.environment.i18n && window.ysdk.environment.i18n.lang) {
						res.push(window.ysdk.environment.i18n.lang);
					}
					if (navigator.languages && navigator.languages.length) {
						for (var i = 0; i < navigator.languages.length; i++) {
							if (navigator.languages[i]) res.push(navigator.languages[i]);
						}
					}
					if (navigator.language) res.push(navigator.language);
					if (navigator.userLanguage) res.push(navigator.userLanguage);
				} catch(e) {}
				return res.join('|');
			})()]])
		end)
		if ok and candidates and candidates ~= "" then
			for token in string.gmatch(candidates, "[^|]+") do
				local norm = normalize_lang(token)
				if norm then return norm end
			end
		end
	end

	-- 3. Defold system info
	local info = sys and sys.get_sys_info and sys.get_sys_info()
	if info then
		local dev_norm = normalize_lang(info.device_language)
		local lang_norm = normalize_lang(info.language)
		local terr_norm = territory_to_lang(info.territory)

		-- If device_language is non-English, prefer it (e.g. Russian Windows with English UI)
		if dev_norm and dev_norm ~= "en" then
			return dev_norm
		end

		-- If territory indicates non-English (e.g. RU, ES, TR, JP, CN, BR, DE, etc.),
		-- and info.language is "en" (common default on dev machines), territory takes precedence
		if terr_norm and terr_norm ~= "en" then
			return terr_norm
		end

		if dev_norm then return dev_norm end
		if lang_norm then return lang_norm end
		if terr_norm then return terr_norm end
	end

	return "en"
end

function M.init()
	local p = profile.data
	if p and p.lang_manual and p.lang and M.SUPPORTED[p.lang] then
		current_lang = p.lang
	else
		current_lang = M.detect_language()
		if p then
			p.lang = current_lang
			p.lang_manual = false
		end
	end
end

function M.set_language(lang, manual)
	if M.SUPPORTED[lang] then
		current_lang = lang
		if profile.data then
			profile.data.lang = lang
			if manual ~= false then
				profile.data.lang_manual = true
			end
			profile.save()
		end
		return true
	end
	return false
end

function M.get_language()
	return current_lang
end

function M.cycle_language()
	local idx = 1
	for i, l in ipairs(M.LANGUAGES) do
		if l.id == current_lang then
			idx = i
			break
		end
	end
	local next_idx = (idx % #M.LANGUAGES) + 1
	local next_lang = M.LANGUAGES[next_idx].id
	M.set_language(next_lang, true)
	return next_lang
end

function M.t(key, ...)
	local row = STRINGS[key]
	if not row then
		return key
	end
	local text = row[current_lang] or row["en"] or row["ru"] or key
	if select("#", ...) > 0 then
		return string.format(text, ...)
	end
	return text
end

M.get = M.t

function M.weapon_title(id)
	local key = WEAPON_KEYS[id]
	return key and M.t(key) or id
end

function M.shield_title(id)
	local key = SHIELD_KEYS[id]
	return key and M.t(key) or id
end

function M.mod_title(id)
	local key = MOD_KEYS[id]
	return key and M.t(key) or id
end

function M.mod_desc(id)
	local key = MOD_DESC_KEYS[id]
	return key and M.t(key) or ""
end

function M.armor_title(id)
	local key = ARMOR_KEYS[id]
	return key and M.t(key) or id
end

function M.arena_title(id)
	local key = ARENA_KEYS[id]
	return key and M.t(key) or id
end

function M.challenge_title(id)
	local key = CHALLENGE_KEYS[id]
	return key and M.t(key) or id
end

function M.challenge_desc(id)
	local key = CHALLENGE_DESC_KEYS[id]
	return key and M.t(key) or ""
end

function M.npc_name(id)
	local key = NPC_KEYS[id]
	return key and M.t(key) or id
end

M.init()

return M
