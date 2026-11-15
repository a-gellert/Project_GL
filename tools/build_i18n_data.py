# LEGACY DATA (not used by the game): modules/i18n.lua is the source of truth.
# Kept only because tools/build_i18n_runner.py references it; that generator is
# disabled so it cannot overwrite the live dictionary.
import json

# Complete dictionary of strings for all 12 languages
# Languages: en, es, pt, tr, vi, ru, de, fr, it, ja, zh, ko

translations = {
    # UI Buttons & Common
    "btn_camp": {
        "ru": "В лагерь", "en": "To Camp", "es": "Al campamento", "pt": "Ao acampamento",
        "tr": "Kampa dön", "vi": "Về trại", "de": "Zum Lager", "fr": "Au camp",
        "it": "Al campo", "ja": "キャンプへ", "zh": "回营地", "ko": "캠프로"
    },
    "btn_continue": {
        "ru": "Продолжить", "en": "Continue", "es": "Continuar", "pt": "Continuar",
        "tr": "Devam et", "vi": "Tiếp tục", "de": "Weiter", "fr": "Continuer",
        "it": "Continua", "ja": "続ける", "zh": "继续", "ko": "계속하기"
    },
    "btn_revive": {
        "ru": "Воскреснуть (реклама)", "en": "Revive (Ad)", "es": "Revivir (Anuncio)", "pt": "Reviver (Anúncio)",
        "tr": "Canlan (Reklam)", "vi": "Hồi sinh (QC)", "de": "Wiederbeleben (Werbung)", "fr": "Réanimer (Pub)",
        "it": "Rinasci (Pubblicità)", "ja": "復活 (広告)", "zh": "复活 (看广告)", "ko": "부활 (광고)"
    },
    "btn_claim_reward": {
        "ru": "Забрать награду", "en": "Claim Reward", "es": "Reclamar recompensa", "pt": "Coletar recompensa",
        "tr": "Ödülü al", "vi": "Nhận thưởng", "de": "Belohnung abholen", "fr": "Récupérer récompense",
        "it": "Riscatta ricompensa", "ja": "報酬を受け取る", "zh": "领取奖励", "ko": "보상 받기"
    },
    "btn_surrender": {
        "ru": "Сдаться (в лагерь)", "en": "Surrender (To Camp)", "es": "Rendirse", "pt": "Render-se",
        "tr": "Teslim ol", "vi": "Đầu hàng", "de": "Aufgeben", "fr": "Abandonner",
        "it": "Arrenditi", "ja": "降伏 (キャンプへ)", "zh": "投降 (回营地)", "ko": "항복 (캠프로)"
    },
    "btn_pause": {
        "ru": "Пауза", "en": "Pause", "es": "Pausa", "pt": "Pausa",
        "tr": "Duraklat", "vi": "Tạm dừng", "de": "Pause", "fr": "Pause",
        "it": "Pausa", "ja": "一時停止", "zh": "暂停", "ko": "일시정지"
    },
    "btn_take": {
        "ru": "ВЗЯТЬ", "en": "TAKE", "es": "TOMAR", "pt": "PEGAR",
        "tr": "AL", "vi": "LẤY", "de": "NEHMEN", "fr": "PRENDRE",
        "it": "PRENDI", "ja": "取る", "zh": "拾取", "ko": "줍기"
    },
    "btn_pickup_key": {
        "ru": "E — подобрать", "en": "E — Pick up", "es": "E — Recoger", "pt": "E — Pegar",
        "tr": "E — Al", "vi": "E — Nhặt", "de": "E — Aufheben", "fr": "E — Ramasser",
        "it": "E — Raccogli", "ja": "E — 拾う", "zh": "E — 拾取", "ko": "E — 줍기"
    },
    "btn_strike": {
        "ru": "УДАР", "en": "STRIKE", "es": "GOLPE", "pt": "GOLPE",
        "tr": "VURUŞ", "vi": "ĐÁNH", "de": "SCHLAG", "fr": "COUP",
        "it": "ATTACCO", "ja": "攻撃", "zh": "攻击", "ko": "공격"
    },
    "btn_block": {
        "ru": "БЛОК", "en": "BLOCK", "es": "BLOQUEO", "pt": "BLOQUEIO",
        "tr": "BLOK", "vi": "ĐỠ", "de": "BLOCK", "fr": "GARDE",
        "it": "PARATA", "ja": "ガード", "zh": "格挡", "ko": "방어"
    },
    "btn_block_weapon": {
        "ru": "БЛОК: ОРУЖИЕ", "en": "GUARD: WEAPON", "es": "BLOQUEO: ARMA", "pt": "BLOQUEIO: ARMA",
        "tr": "BLOK: SİLAH", "vi": "ĐỠ: VŨ KHÍ", "de": "BLOCK: WAFFE", "fr": "GARDE : ARME",
        "it": "PARATA: ARMA", "ja": "ガード: 武器", "zh": "格挡: 武器", "ko": "방어: 무기"
    },
    "btn_block_shield": {
        "ru": "БЛОК: ЩИТ", "en": "GUARD: SHIELD", "es": "BLOQUEO: ESCUDO", "pt": "BLOQUEIO: ESCUDO",
        "tr": "BLOK: KALKAN", "vi": "ĐỠ: KHIÊN", "de": "BLOCK: SCHILD", "fr": "GARDE : BOUCLIER",
        "it": "PARATA: SCUDO", "ja": "ガード: 盾", "zh": "格挡: 盾牌", "ko": "방어: 방패"
    },
    "btn_kick": {
        "ru": "ПИНОК", "en": "KICK", "es": "PATADA", "pt": "CHUTE",
        "tr": "TEKME", "vi": "ĐÁ", "de": "TRITT", "fr": "COUP DE PIED",
        "it": "CALCIO", "ja": "蹴り", "zh": "踢击", "ko": "발차기"
    },
    "btn_dash": {
        "ru": "РЫВОК", "en": "DASH", "es": "ESQUIVA", "pt": "ESQUIVA",
        "tr": "ATILMA", "vi": "LƯỚT", "de": "SPURT", "fr": "ESQUIVE",
        "it": "SCATTO", "ja": "ダッシュ", "zh": "冲刺", "ko": "돌진"
    },
    "btn_dart": {
        "ru": "ДРОТИК", "en": "DART", "es": "DARDO", "pt": "DARDO",
        "tr": "DART", "vi": "PHI TIÊU", "de": "WURFPFEIL", "fr": "FLÉCHETTE",
        "it": "DARDO", "ja": "投げ矢", "zh": "飞镖", "ko": "다트"
    },
    "btn_shield": {
        "ru": "ЩИТ", "en": "SHIELD", "es": "ESCUDO", "pt": "ESCUDO",
        "tr": "KALKAN", "vi": "KHIÊN", "de": "SCHILD", "fr": "BOUCLIER",
        "it": "SCUDO", "ja": "盾", "zh": "盾牌", "ko": "방패"
    },
    "msg_guard_broken": {
        "ru": "ЗАЩИТА ПРОБИТА", "en": "GUARD BROKEN", "es": "DEFENSA ROTA", "pt": "GUARDA QUEBRADA",
        "tr": "SAVUNMA KIRILDI", "vi": "VỠ PHÒNG THỦ", "de": "DECKUNG DURCHBROCHEN", "fr": "GARDE BRISÉE",
        "it": "GUARDIA SPEZZATA", "ja": "ガードブレイク", "zh": "防御被破", "ko": "방어 파괴"
    },
    "msg_reloading": {
        "ru": ": перезарядка...", "en": ": reloading...", "es": ": recargando...", "pt": ": recarregando...",
        "tr": ": yeniden dolduruluyor...", "vi": ": đang nạp...", "de": ": Nachladen...", "fr": ": rechargement...",
        "it": ": ricarica...", "ja": ": リロード中...", "zh": ": 装填中...", "ko": ": 재장전 중..."
    },
    "msg_double_scrap": {
        "ru": "x2 металлолом (реклама)", "en": "x2 Scrap (Ad)", "es": "x2 Chatarra (Anuncio)", "pt": "x2 Sucata (Anúncio)",
        "tr": "x2 Hurda (Reklam)", "vi": "x2 Phế liệu (QC)", "de": "x2 Schrott (Werbung)", "fr": "x2 Ferraille (Pub)",
        "it": "x2 Rottami (Pubblicità)", "ja": "x2 スクラップ (広告)", "zh": "x2 废料 (看广告)", "ko": "x2 고철 (광고)"
    },
    "msg_crowd_more": {
        "ru": "Толпа требует продолжения!", "en": "The crowd wants more!", "es": "¡El público quiere más!", "pt": "A multidão quer mais!",
        "tr": "Kalabalık devamını istiyor!", "vi": "Khán giả muốn xem tiếp!", "de": "Die Menge will mehr!", "fr": "La foule en redemande !",
        "it": "La folla vuole di più!", "ja": "観客が熱狂している！", "zh": "观众意犹未尽！", "ko": "관중이 더 원합니다!"
    },
    "msg_you_fell": {
        "ru": "Ты пал на арене", "en": "You fell in the arena", "es": "Has caído en la arena", "pt": "Você caiu na arena",
        "tr": "Arenada düştün", "vi": "Bạn đã ngã xuống đấu trường", "de": "Du bist in der Arena gefallen", "fr": "Tu es tombé dans l'arène",
        "it": "Sei caduto nell'arena", "ja": "闘技場に倒れた", "zh": "你倒在了竞技场", "ko": "투기장에서 쓰러졌습니다"
    },
    "msg_victory": {
        "ru": "ПОБЕДА", "en": "VICTORY", "es": "VICTORIA", "pt": "VITÓRIA",
        "tr": "ZAFER", "vi": "CHIẾN THẮNG", "de": "SIEG", "fr": "VICTOIRE",
        "it": "VITTORIA", "ja": "勝利", "zh": "胜利", "ko": "승리"
    },
    "msg_defeat": {
        "ru": "ПОРАЖЕНИЕ", "en": "DEFEAT", "es": "DERROTA", "pt": "DERROTA",
        "tr": "YENİLGİ", "vi": "THẤT BẠI", "de": "NIEDERLAGE", "fr": "DÉFAITE",
        "it": "SCONFITTA", "ja": "敗北", "zh": "失败", "ko": "패배"
    },
    "msg_round_passed": {
        "ru": "Раунд пройден!", "en": "Round complete!", "es": "¡Ronda superada!", "pt": "Rodada concluída!",
        "tr": "Raund geçildi!", "vi": "Vượt qua vòng!", "de": "Runde geschafft!", "fr": "Manche réussie !",
        "it": "Round superato!", "ja": "ラウンドクリア！", "zh": "回合完成！", "ko": "라운드 통과!"
    },
    "msg_second_wind": {
        "ru": "Второе дыхание!", "en": "Second Wind!", "es": "¡Segundo aire!", "pt": "Segundo fôlego!",
        "tr": "İkinci nefes!", "vi": "Hồi phục!", "de": "Zweiter Wind!", "fr": "Second souffle !",
        "it": "Secondo respiro!", "ja": "起死回生！", "zh": "重获新生！", "ko": "재기!"
    },
    "msg_parry": {
        "ru": "ПАРИРОВАНИЕ!", "en": "PARRY!", "es": "¡PARADA!", "pt": "APARADO!",
        "tr": "PARİ!", "vi": "ĐỠ ĐÒN!", "de": "PARIERT!", "fr": "PARADE !",
        "it": "PARATA!", "ja": "パリィ！", "zh": "招架！", "ko": "패링!"
    },
    "msg_counter": {
        "ru": "ПЕРЕХВАТ!", "en": "COUNTER!", "es": "¡CONTRAATAQUE!", "pt": "CONTRA-ATAQUE!",
        "tr": "KARŞI ATAK!", "vi": "PHẢN CÔNG!", "de": "KONTER!", "fr": "CONTRE !",
        "it": "CONTRO!", "ja": "カウンター！", "zh": "截击！", "ko": "카운터!"
    },
    "msg_dodge": {
        "ru": "Уклон", "en": "Dodge", "es": "Esquiva", "pt": "Esquiva",
        "tr": "Kaçış", "vi": "Né", "de": "Ausweichen", "fr": "Esquive",
        "it": "Schivata", "ja": "回避", "zh": "闪避", "ko": "회피"
    },
    "msg_shock": {
        "ru": "ШОК", "en": "SHOCK", "es": "DESCARGA", "pt": "CHOQUE",
        "tr": "ŞOK", "vi": "SỐC", "de": "SCHOCK", "fr": "CHOC",
        "it": "SHOCK", "ja": "感電", "zh": "电击", "ko": "감전"
    },
    "msg_finish": {
        "ru": "ДОБИВАНИЕ!", "en": "FINISH!", "es": "¡REMATE!", "pt": "FINALIZAÇÃO!",
        "tr": "BİTİRİCİ!", "vi": "KẾT LIỄU!", "de": "GNADENSTOSS!", "fr": "ACHÈVEMENT !",
        "it": "COLPO DI GRAZIA!", "ja": "処刑！", "zh": "处决！", "ko": "처형!"
    },
    "msg_level_up": {
        "ru": "НОВЫЙ УРОВЕНЬ! +%d очков у Тренера", "en": "LEVEL UP! +%d points at Trainer",
        "es": "¡SUBIDA DE NIVEL! +%d puntos con el Entrenador", "pt": "NOVO NÍVEL! +%d pontos no Treinador",
        "tr": "YENİ SEVİYE! Eğitmende +%d puan", "vi": "LÊN CẤP! +%d điểm ở Huấn luyện viên",
        "de": "LEVEL AUFSTIEG! +%d Punkte beim Trainer", "fr": "NIVEAU SUPÉRIEUR ! +%d points chez l'Entraîneur",
        "it": "LIVELLO SUPERATO! +%d punti dall'Allenatore", "ja": "レベルアップ！ 訓練師で+%dポイント",
        "zh": "等级提升！ 训练师处+%d点数", "ko": "레벨 업! 훈련사에게 +%d 포인트"
    },

    # Resources & Top Bar
    "lvl": {
        "ru": "Ур. %d", "en": "Lv. %d", "es": "Niv. %d", "pt": "Nív. %d",
        "tr": "Sv. %d", "vi": "Cấp %d", "de": "St. %d", "fr": "Niv. %d",
        "it": "Liv. %d", "ja": "Lv. %d", "zh": "等级 %d", "ko": "레벨 %d"
    },
    "scrap": {
        "ru": "Лом: %d", "en": "Scrap: %d", "es": "Chatarra: %d", "pt": "Sucata: %d",
        "tr": "Hurda: %d", "vi": "Phế liệu: %d", "de": "Schrott: %d", "fr": "Ferraille: %d",
        "it": "Rottami: %d", "ja": "スクラップ: %d", "zh": "废料: %d", "ko": "고철: %d"
    },
    "gears": {
        "ru": "Шестерни: %d", "en": "Gears: %d", "es": "Engranajes: %d", "pt": "Engrenagens: %d",
        "tr": "Dişliler: %d", "vi": "Bánh răng: %d", "de": "Zahnräder: %d", "fr": "Engrenages : %d",
        "it": "Ingranaggi: %d", "ja": "歯車: %d", "zh": "齿轮: %d", "ko": "톱니바퀴: %d"
    },
    "points_prompt": {
        "ru": "Очки: %d » Тренер", "en": "Points: %d » Trainer", "es": "Puntos: %d » Entrenador", "pt": "Pontos: %d » Treinador",
        "tr": "Puan: %d » Eğitmen", "vi": "Điểm: %d » Huấn luyện", "de": "Punkte: %d » Trainer", "fr": "Points : %d » Entraîneur",
        "it": "Punti: %d » Allenatore", "ja": "ポイント: %d » 訓練師", "zh": "点数: %d » 训练师", "ko": "포인트: %d » 훈련사"
    },
    "free_points": {
        "ru": "Свободные очки: %d  (10 за уровень)", "en": "Unassigned points: %d  (10 per level)",
        "es": "Puntos libres: %d  (10 por nivel)", "pt": "Pontos disponíveis: %d  (10 por nível)",
        "tr": "Boş puanlar: %d  (seviye başına 10)", "vi": "Điểm tự do: %d  (10 mỗi cấp)",
        "de": "Freie Punkte: %d  (10 pro Stufe)", "fr": "Points libres : %d  (10 par niveau)",
        "it": "Punti disponibili: %d  (10 per livello)", "ja": "未割り当てポイント: %d  (レベル毎に10)",
        "zh": "可用点数: %d  (每级10点)", "ko": "미사용 포인트: %d  (레벨당 10)"
    },
    "scrap_currency": {
        "ru": "лома", "en": "scrap", "es": "de chatarra", "pt": "de sucata",
        "tr": "hurda", "vi": "phế liệu", "de": "Schrott", "fr": "de ferraille",
        "it": "rottami", "ja": "スクラップ", "zh": "废料", "ko": "고철"
    },
    "gears_currency": {
        "ru": "шест.", "en": "gears", "es": "engr.", "pt": "engren.",
        "tr": "dişli", "vi": "bánh răng", "de": "Zahnr.", "fr": "engren.",
        "it": "ingr.", "ja": "歯車", "zh": "齿轮", "ko": "톱니"
    },

    # NPCs & Prompts
    "npc_blacksmith": {
        "ru": "КУЗНЕЦ ВУЛКАН", "en": "BLACKSMITH VULCAN", "es": "HERRERO VULCANO", "pt": "FERREIRO VULCANO",
        "tr": "DEMİRCİ VULCAN", "vi": "THỢ RÈN VULCAN", "de": "SCHMIED VULCAN", "fr": "FORGERON VULCAN",
        "it": "FABBRO VULCANO", "ja": "鍛冶屋バルカン", "zh": "铁匠伏尔甘", "ko": "대장장이 불칸"
    },
    "npc_blacksmith_desc": {
        "ru": "Улучшение оружия и верстак", "en": "Weapon upgrades & workbench", "es": "Mejoras de armas y banco", "pt": "Melhorias de armas e bancada",
        "tr": "Silah geliştirme ve tezgâh", "vi": "Nâng cấp vũ khí & bàn rèn", "de": "Waffen-Upgrades & Werkbank", "fr": "Amélioration d'armes & établi",
        "it": "Potenziamenti armi & banco", "ja": "武器強化と作業台", "zh": "武器强化与工作台", "ko": "무기 강화 및 작업대"
    },
    "npc_trainer": {
        "ru": "ТРЕНЕР КАССИЙ", "en": "TRAINER CASSIUS", "es": "ENTRENADOR CASIO", "pt": "TREINADOR CÁSSIO",
        "tr": "EĞİTMEN CASSIUS", "vi": "HUẤN LUYỆN VIÊN CASSIUS", "de": "TRAINER CASSIUS", "fr": "ENTRAÎNEUR CASSIUS",
        "it": "ALLENATORE CASSIO", "ja": "訓練師カッシウス", "zh": "训练师卡修斯", "ko": "훈련사 카시우스"
    },
    "npc_trainer_desc": {
        "ru": "Характеристики и спарринг", "en": "Stats & sparring", "es": "Atributos y combate", "pt": "Atributos e treino",
        "tr": "Özellikler ve antrenman", "vi": "Thuộc tính & đấu tập", "de": "Werte & Sparring", "fr": "Statistiques & entraînement",
        "it": "Statistiche & sparring", "ja": "能力値とスパーリング", "zh": "属性与练习赛", "ko": "능력치 및 대련"
    },
    "npc_merchant": {
        "ru": "ТОРГОВЕЦ ШАЙТАН", "en": "MERCHANT SHAITAN", "es": "COMERCIANTE SHAITAN", "pt": "MERCADOR SHAITAN",
        "tr": "TÜCCAR ŞEYTAN", "vi": "THƯƠNG NHÂN SHAITAN", "de": "HÄNDLER SHAITAN", "fr": "MARCHAND SHAITAN",
        "it": "MERCANTE SHAITAN", "ja": "商人シャイタン", "zh": "商人夏坦", "ko": "상인 샤이탄"
    },
    "npc_merchant_desc": {
        "ru": "Покупка оружия, щитов и брони", "en": "Buy weapons, shields & armor", "es": "Compra armas, escudos y armaduras", "pt": "Comprar armas, escudos e armadura",
        "tr": "Silah, kalkan ve zırh alımı", "vi": "Mua vũ khí, khiên & giáp", "de": "Waffen, Schilde & Rüstung kaufen", "fr": "Achat armes, boucliers & armure",
        "it": "Compra armi, scudi e armature", "ja": "武器・盾・防具の購入", "zh": "购买武器、盾牌与防具", "ko": "무기, 방패 및 방어구 구매"
    },
    "gate_title": {
        "ru": "ВЫЙТИ НА АРЕНУ", "en": "ENTER THE ARENA", "es": "ENTRAR A LA ARENA", "pt": "ENTRAR NA ARENA",
        "tr": "ARENAYA GİR", "vi": "VÀO ĐẤU TRƯỜNG", "de": "ZUR ARENA", "fr": "ENTRER DANS L'ARÈNE",
        "it": "ENTRA NELL'ARENA", "ja": "闘技場へ出陣", "zh": "进入竞技场", "ko": "투기장 입장"
    },
    "gate_desc": {
        "ru": "Турнир, выживание, испытания", "en": "Tournament, survival, challenges", "es": "Torneo, supervivencia, desafíos", "pt": "Torneio, sobrevivência, desafios",
        "tr": "Turnuva, hayatta kalma, meydan okuma", "vi": "Giải đấu, sinh tồn, thử thách", "de": "Turnier, Überleben, Prüfungen", "fr": "Tournoi, survie, défis",
        "it": "Torneo, sopravvivenza, sfide", "ja": "トーナメント・サバイバル・試練", "zh": "锦标赛、生存、挑战", "ko": "토너먼트, 서바이벌, 도전"
    },

    # Trainer Window
    "stat_hp_title": {
        "ru": "Живучесть (HP): %d", "en": "Vitality (HP): %d", "es": "Vitalidad (HP): %d", "pt": "Vitalidade (HP): %d",
        "tr": "Dayanıklılık (HP): %d", "vi": "Sinh lực (HP): %d", "de": "Vitalität (HP): %d", "fr": "Vitalité (HP) : %d",
        "it": "Vitalità (HP): %d", "ja": "生命力 (HP): %d", "zh": "生命力 (HP): %d", "ko": "생명력 (HP): %d"
    },
    "stat_hp_desc": {
        "ru": "+1 к здоровью за очко", "en": "+1 health per point", "es": "+1 salud por punto", "pt": "+1 vida por ponto",
        "tr": "Puan başına +1 can", "vi": "+1 máu mỗi điểm", "de": "+1 Gesundheit pro Punkt", "fr": "+1 santé par point",
        "it": "+1 salute per punto", "ja": "1ポイント毎にHP+1", "zh": "每点+1生命值", "ko": "포인트당 +1 체력"
    },
    "stat_str_title": {
        "ru": "Сила (STR): %d", "en": "Strength (STR): %d", "es": "Fuerza (STR): %d", "pt": "Força (STR): %d",
        "tr": "Güç (STR): %d", "vi": "Sức mạnh (STR): %d", "de": "Stärke (STR): %d", "fr": "Force (STR) : %d",
        "it": "Forza (STR): %d", "ja": "筋力 (STR): %d", "zh": "力量 (STR): %d", "ko": "근력 (STR): %d"
    },
    "stat_str_desc": {
        "ru": "Урон ближнего боя x%.2f", "en": "Melee damage x%.2f", "es": "Daño cuerpo a cuerpo x%.2f", "pt": "Dano corpo a corpo x%.2f",
        "tr": "Yakın dövüş hasarı x%.2f", "vi": "Sát thương cận chiến x%.2f", "de": "Nahkampfschaden x%.2f", "fr": "Dégâts de mêlée x%.2f",
        "it": "Danno corpo a corpo x%.2f", "ja": "近接ダメージ x%.2f", "zh": "近战伤害 x%.2f", "ko": "근접 피해량 x%.2f"
    },
    "stat_agi_title": {
        "ru": "Ловкость (AGI): %d", "en": "Agility (AGI): %d", "es": "Agilidad (AGI): %d", "pt": "Agilidade (AGI): %d",
        "tr": "Çeviklik (AGI): %d", "vi": "Nhanh nhẹn (AGI): %d", "de": "Beweglichkeit (AGI): %d", "fr": "Agilité (AGI) : %d",
        "it": "Agilità (AGI): %d", "ja": "敏捷 (AGI): %d", "zh": "敏捷 (AGI): %d", "ko": "민첩 (AGI): %d"
    },
    "stat_agi_desc": {
        "ru": "Скорость +%d%%, замах x%.2f, выносливость %d", "en": "Speed +%d%%, swing x%.2f, stamina %d",
        "es": "Velocidad +%d%%, ataque x%.2f, resistencia %d", "pt": "Velocidade +%d%%, ataque x%.2f, estamina %d",
        "tr": "Hız +%%%d, vuruş x%.2f, dayanıklılık %d", "vi": "Tốc độ +%d%%, vung x%.2f, thể lực %d",
        "de": "Tempo +%d%%, Schwung x%.2f, Ausdauer %d", "fr": "Vitesse +%d%%, frappe x%.2f, endurance %d",
        "it": "Velocità +%d%%, fendente x%.2f, vigore %d", "ja": "速度 +%d%%, 振り速度 x%.2f, スタミナ %d",
        "zh": "移速 +%d%%, 挥舞 x%.2f, 耐力 %d", "ko": "속도 +%d%%, 휘두르기 x%.2f, 지구력 %d"
    },
    "sparring_title": {
        "ru": "Тренировочный спарринг 1 на 1", "en": "1-on-1 Training Sparring", "es": "Combate de entrenamiento 1 contra 1", "pt": "Treino 1 contra 1",
        "tr": "1'e 1 Antrenman Dövüşü", "vi": "Đấu tập 1 đấu 1", "de": "1-gegen-1 Trainings-Sparring", "fr": "Sparring d'entraînement 1 contre 1",
        "it": "Sparring di addestramento 1 contro 1", "ja": "1対1 トレーニングスパーリング", "zh": "1对1 训练练习赛", "ko": "1대1 훈련 대련"
    },
    "sparring_desc": {
        "ru": "Бой с рейдером без риска. Опыт за победу.", "en": "Safe fight with a raider. XP on victory.",
        "es": "Pelea segura con un saqueador. XP al ganar.", "pt": "Luta segura contra saqueador. XP na vitória.",
        "tr": "Yağmacıyla risksiz dövüş. Zaferde TP.", "vi": "Đấu với kẻ cướp không rủi ro. Nhận EXP khi thắng.",
        "de": "Gefahrloser Kampf gegen Plünderer. EP bei Sieg.", "fr": "Combat sans risque contre un pillard. XP à la victoire.",
        "it": "Combattimento sicuro contro un predone. XP alla vittoria.", "ja": "レイダーとの安全な戦い。勝利でXP獲得。",
        "zh": "与掠夺者安全交手，获胜获得经验。", "ko": "레이더와의 안전한 대결. 승리 시 경험치 획득."
    },
    "btn_into_ring": {
        "ru": "В ринг", "en": "Into Ring", "es": "Al ring", "pt": "Ao ringue",
        "tr": "Ringe gir", "vi": "Lên sàn", "de": "In den Ring", "fr": "Sur le ring",
        "it": "Sul ring", "ja": "リングへ", "zh": "进入擂台", "ko": "링으로"
    },
    "player_summary": {
        "ru": "Уровень %d  •  Оружие: %s  •  Броня: %s", "en": "Level %d  •  Weapon: %s  •  Armor: %s",
        "es": "Nivel %d  •  Arma: %s  •  Armadura: %s", "pt": "Nível %d  •  Arma: %s  •  Armadura: %s",
        "tr": "Seviye %d  •  Silah: %s  •  Zırh: %s", "vi": "Cấp %d  •  Vũ khí: %s  •  Áo giáp: %s",
        "de": "Stufe %d  •  Waffe: %s  •  Rüstung: %s", "fr": "Niveau %d  •  Arme : %s  •  Armure : %s",
        "it": "Livello %d  •  Arma: %s  •  Armatura: %s", "ja": "レベル %d  •  武器: %s  •  防具: %s",
        "zh": "等级 %d  •  武器: %s  •  防具: %s", "ko": "레벨 %d  •  무기: %s  •  방어구: %s"
    },

    # Blacksmith Window
    "upgrade": {
        "ru": "Улучшить: %d", "en": "Upgrade: %d", "es": "Mejorar: %d", "pt": "Melhorar: %d",
        "tr": "Geliştir: %d", "vi": "Nâng cấp: %d", "de": "Verbessern: %d", "fr": "Améliorer : %d",
        "it": "Potenzia: %d", "ja": "強化: %d", "zh": "强化: %d", "ko": "강화: %d"
    },
    "max_level": {
        "ru": "Макс.", "en": "Max", "es": "Máx.", "pt": "Máx.",
        "tr": "Maks.", "vi": "Tối đa", "de": "Max.", "fr": "Max",
        "it": "Max", "ja": "最大", "zh": "已满级", "ko": "최대"
    },
    "damage_stat": {
        "ru": "Урон %d » %d", "en": "Damage %d » %d", "es": "Daño %d » %d", "pt": "Dano %d » %d",
        "tr": "Hasar %d » %d", "vi": "Sát thương %d » %d", "de": "Schaden %d » %d", "fr": "Dégâts %d » %d",
        "it": "Danno %d » %d", "ja": "ダメージ %d » %d", "zh": "伤害 %d » %d", "ko": "피해량 %d » %d"
    },
    "damage_maxed": {
        "ru": "Урон %d — максимум", "en": "Damage %d — maximum", "es": "Daño %d — máximo", "pt": "Dano %d — máximo",
        "tr": "Hasar %d — maksimum", "vi": "Sát thương %d — tối đa", "de": "Schaden %d — Maximum", "fr": "Dégâts %d — maximum",
        "it": "Danno %d — massimo", "ja": "ダメージ %d — 最大", "zh": "伤害 %d — 已达上限", "ko": "피해량 %d — 최대"
    },
    "installed": {
        "ru": "Установлено", "en": "Installed", "es": "Instalado", "pt": "Instalado",
        "tr": "Takılı", "vi": "Đã gắn", "de": "Installiert", "fr": "Installé",
        "it": "Installato", "ja": "装着済み", "zh": "已安装", "ko": "장착됨"
    },

    # Merchant Window
    "tab_melee": {
        "ru": "Оружие", "en": "Melee", "es": "Armas", "pt": "Armas",
        "tr": "Silahlar", "vi": "Vũ khí", "de": "Nahkampf", "fr": "Armes",
        "it": "Armi", "ja": "近接武器", "zh": "近战武器", "ko": "근접 무기"
    },
    "tab_secondary": {
        "ru": "Метательное", "en": "Ranged", "es": "A distancia", "pt": "À distância",
        "tr": "Fırlatmalı", "vi": "Ném", "de": "Fernkampf", "fr": "Distance",
        "it": "Distanza", "ja": "遠隔・投擲", "zh": "投掷武器", "ko": "원거리 무기"
    },
    "tab_shield": {
        "ru": "Щиты", "en": "Shields", "es": "Escudos", "pt": "Escudos",
        "tr": "Kalkanlar", "vi": "Khiên", "de": "Schilde", "fr": "Boucliers",
        "it": "Scudi", "ja": "盾", "zh": "盾牌", "ko": "방패"
    },
    "tab_armor": {
        "ru": "Броня", "en": "Armor", "es": "Armadura", "pt": "Armadura",
        "tr": "Zırh", "vi": "Áo giáp", "de": "Rüstung", "fr": "Armure",
        "it": "Armatura", "ja": "防具", "zh": "防具", "ko": "방어구"
    },
    "equipped": {
        "ru": "Надето", "en": "Equipped", "es": "Equipado", "pt": "Equipado",
        "tr": "Kuşanıldı", "vi": "Đang dùng", "de": "Ausgerüstet", "fr": "Équipé",
        "it": "Equipaggiato", "ja": "装備中", "zh": "已装备", "ko": "장착 중"
    },
    "equip": {
        "ru": "Надеть", "en": "Equip", "es": "Equipar", "pt": "Equipar",
        "tr": "Kuşan", "vi": "Trang bị", "de": "Ausrüsten", "fr": "Équiper",
        "it": "Equipaggia", "ja": "装備する", "zh": "装备", "ko": "장착"
    },
    "no_shield": {
        "ru": "Без щита", "en": "No Shield", "es": "Sin escudo", "pt": "Sem escudo",
        "tr": "Kalkansız", "vi": "Không khiên", "de": "Kein Schild", "fr": "Sans bouclier",
        "it": "Senz'arma", "ja": "盾なし", "zh": "不持盾", "ko": "방패 없음"
    },
    "no_shield_desc": {
        "ru": "Парирование: окно 0.4 с, оглушает врага", "en": "Parry: 0.4s window, stuns enemy",
        "es": "Parada: ventana de 0.4 s, aturde al enemigo", "pt": "Aparo: janela de 0.4 s, atordoa inimigo",
        "tr": "Savuşturma: 0.4 sn aralık, düşmanı sersemletir", "vi": "Đỡ đòn: cửa sổ 0.4s, làm choáng kẻ thù",
        "de": "Parieren: 0.4s Zeitfenster, betäubt Feind", "fr": "Parade : fenêtre 0,4 s, étourdit l'ennemi",
        "it": "Parata: finestra di 0.4s, stordisce il nemico", "ja": "パリィ: 0.4秒の猶予、敵をスタン",
        "zh": "招架：0.4秒判定窗口，击晕敌人", "ko": "패링: 0.4초 판정 시간, 적 기절"
    },
    "item_range_desc": {
        "ru": "Урон %d, дальность %.1f", "en": "Damage %d, range %.1f", "es": "Daño %d, alcance %.1f", "pt": "Dano %d, alcance %.1f",
        "tr": "Hasar %d, menzil %.1f", "vi": "Sát thương %d, tầm %.1f", "de": "Schaden %d, Reichweite %.1f", "fr": "Dégâts %d, portée %.1f",
        "it": "Danno %d, portata %.1f", "ja": "ダメージ %d, 射程 %.1f", "zh": "伤害 %d, 攻击距离 %.1f", "ko": "피해량 %d, 사거리 %.1f"
    },
    "bleed_suffix": {
        "ru": ", кровотечение", "en": ", bleed", "es": ", sangrado", "pt": ", sangramento",
        "tr": ", kanama", "vi": ", chảy máu", "de": ", Blutung", "fr": ", saignement",
        "it": ", sanguinamento", "ja": ", 出血", "zh": ", 流血", "ko": ", 출혈"
    },
    "ammo_desc": {
        "ru": "Урон %d, запас %d шт, подбираются", "en": "Damage %d, capacity %d, retrievable",
        "es": "Daño %d, capacidad %d, recuperables", "pt": "Dano %d, capacidade %d, recuperáveis",
        "tr": "Hasar %d, kapasite %d, toplanabilir", "vi": "Sát thương %d, sức chứa %d, có thể nhặt lại",
        "de": "Schaden %d, Kapazität %d, aufhebbar", "fr": "Dégâts %d, capacité %d, récupérables",
        "it": "Danno %d, capacità %d, recuperabili", "ja": "ダメージ %d, 装弾数 %d, 回収可能",
        "zh": "伤害 %d, 弹药容量 %d, 可回收", "ko": "피해량 %d, 탄약 %d개, 회수 가능"
    },
    "ranged_reload_desc": {
        "ru": "Урон %d, перезарядка %.1f c", "en": "Damage %d, reload %.1fs", "es": "Daño %d, recarga %.1f s", "pt": "Dano %d, recarga %.1f s",
        "tr": "Hasar %d, doldurma %.1f sn", "vi": "Sát thương %d, nạp đạn %.1fs", "de": "Schaden %d, Nachladen %.1fs", "fr": "Dégâts %d, recharge %.1f s",
        "it": "Danno %d, ricarica %.1f s", "ja": "ダメージ %d, リロード %.1f秒", "zh": "伤害 %d, 装填时间 %.1f秒", "ko": "피해량 %d, 재장전 %.1f초"
    },
    "shield_block_desc": {
        "ru": "Блок %d%% урона спереди", "en": "Blocks %d%% frontal damage", "es": "Bloquea el %d%% de daño frontal", "pt": "Bloqueia %d%% do dano frontal",
        "tr": "Önden gelen hasarın %%%d kadarını engeller", "vi": "Chặn %d%% sát thương phía trước", "de": "Blockt %d%% Frontalschaden", "fr": "Bloque %d%% des dégâts frontaux",
        "it": "Blocca il %d%% dei danni frontali", "ja": "正面からのダメージを%d%%防御", "zh": "格挡正面 %d%% 伤害", "ko": "전방 피해의 %d%% 방어"
    },
    "armor_absorb": {
        "ru": "Поглощение %d%% урона", "en": "Absorbs %d%% damage", "es": "Absorbe %d%% del daño", "pt": "Absorve %d%% do dano",
        "tr": "Hasarın %%%d kadarını emer", "vi": "Hấp thụ %d%% sát thương", "de": "Absorbiert %d%% Schaden", "fr": "Absorbe %d%% des dégâts",
        "it": "Assorbe il %d%% dei danni", "ja": "ダメージの%d%%を軽減", "zh": "减免 %d%% 伤害", "ko": "피해의 %d%% 흡수"
    },

    # Gate Window
    "wasteland_xp": {
        "ru": "Опыт пустоши: %d", "en": "Wasteland XP: %d", "es": "XP del páramo: %d", "pt": "XP do ermo: %d",
        "tr": "Çorak arazi TP: %d", "vi": "EXP hoang mạc: %d", "de": "Ödland-EP: %d", "fr": "XP des terres désolées : %d",
        "it": "XP delle terre desolate: %d", "ja": "荒地のXP: %d", "zh": "荒原经验: %d", "ko": "황무지 경험치: %d"
    },
    "mode_tournament": {
        "ru": "Турнир", "en": "Tournament", "es": "Torneo", "pt": "Torneio",
        "tr": "Turnuva", "vi": "Giải đấu", "de": "Turnier", "fr": "Tournoi",
        "it": "Torneo", "ja": "トーナメント", "zh": "锦标赛", "ko": "토너먼트"
    },
    "mode_survival": {
        "ru": "Выживание", "en": "Survival", "es": "Supervivencia", "pt": "Sobrevivência",
        "tr": "Hayatta Kalma", "vi": "Sinh tồn", "de": "Überleben", "fr": "Survie",
        "it": "Sopravvivenza", "ja": "サバイバル", "zh": "生存", "ko": "서바이벌"
    },
    "tournament_desc": {
        "ru": "Серия 5 раундов + разрядка. Награда %d лома", "en": "5-round series + horde. Reward %d scrap",
        "es": "Serie de 5 rondas + horda. Recompensa %d chatarra", "pt": "Série de 5 rodadas + horda. Recompensa %d sucata",
        "tr": "5 raund seri + sürü. Ödül %d hurda", "vi": "Chuỗi 5 vòng + quái dồn. Thưởng %d phế liệu",
        "de": "5 Runden Serie + Horde. Belohnung %d Schrott", "fr": "Série de 5 manches + horde. Récompense %d ferraille",
        "it": "Serie da 5 round + orda. Ricompensa %d rottami", "ja": "5ラウンド連戦＋大群。報酬 %d スクラップ",
        "zh": "5回合连战+群战。奖励 %d 废料", "ko": "5라운드 연전 + 호드. 보상 %d 고철"
    },
    "locked_xp": {
        "ru": "Закрыто: нужно %d опыта", "en": "Locked: requires %d XP", "es": "Bloqueado: requiere %d XP", "pt": "Bloqueado: requer %d XP",
        "tr": "Kilitli: %d TP gerekir", "vi": "Khóa: cần %d EXP", "de": "Gesperrt: %d EP benötigt", "fr": "Verrouillé : nécessite %d XP",
        "it": "Bloccatо: richiede %d XP", "ja": "未解放: %d XP必要", "zh": "未解锁：需要 %d 经验", "ko": "잠김: %d 경험치 필요"
    },
    "challenge_prefix": {
        "ru": "Испытание: %s", "en": "Challenge: %s", "es": "Desafío: %s", "pt": "Desafio: %s",
        "tr": "Meydan Okuma: %s", "vi": "Thử thách: %s", "de": "Prüfung: %s", "fr": "Défi : %s",
        "it": "Sfida: %s", "ja": "試練: %s", "zh": "挑战：%s", "ko": "도전: %s"
    },
    "challenge_reward": {
        "ru": "Награда: %d шест.", "en": "Reward: %d gears", "es": "Recompensa: %d engr.", "pt": "Recompensa: %d engren.",
        "tr": "Ödül: %d dişli", "vi": "Thưởng: %d bánh răng", "de": "Belohnung: %d Zahnr.", "fr": "Récompense : %d engren.",
        "it": "Ricompensa: %d ingr.", "ja": "報酬: %d 歯車", "zh": "奖励：%d 齿轮", "ko": "보상: %d 톱니"
    },
    "btn_start": {
        "ru": "Начать", "en": "Start", "es": "Comenzar", "pt": "Iniciar",
        "tr": "Başla", "vi": "Bắt đầu", "de": "Starten", "fr": "Commencer",
        "it": "Inizia", "ja": "開始", "zh": "开始", "ko": "시작"
    },

    # Weapons
    "w_knife": {
        "ru": "Самодельный нож", "en": "Scrap Shiv", "es": "Cuchillo casero", "pt": "Faca improvisada",
        "tr": "Paslı Bıçak", "vi": "Dao tự chế", "de": "Schrott-Messer", "fr": "Surin artisanal",
        "it": "Pugnale improvvisato", "ja": "手製ナイフ", "zh": "简易小刀", "ko": "수제 단검"
    },
    "w_club": {
        "ru": "Арматурная дубина", "en": "Rebar Club", "es": "Maza de corrugado", "pt": "Clava de vergalhão",
        "tr": "Demir Çubuk", "vi": "Gậy cốt thép", "de": "Bewehrungskeule", "fr": "Gourdin en fer à béton",
        "it": "Mazza di tondino", "ja": "鉄筋クラブ", "zh": "钢筋棍", "ko": "철근 몽둥이"
    },
    "w_pipe": {
        "ru": "Ржавая труба", "en": "Rusty Pipe", "es": "Tubería oxidada", "pt": "Cano enferrujado",
        "tr": "Paslı Boru", "vi": "Ống rỉ sét", "de": "Rostiges Rohr", "fr": "Tuyau rouillé",
        "it": "Tubo arrugginito", "ja": "錆びた鉄パイプ", "zh": "生锈铁管", "ko": "녹슨 파이프"
    },
    "w_machete": {
        "ru": "Мачете из рессоры", "en": "Leaf Spring Machete", "es": "Machete de ballesta", "pt": "Facão de mola",
        "tr": "Makas Palası", "vi": "Rựa lò xo", "de": "Blattfeder-Machete", "fr": "Machette à ressort",
        "it": "Machete a balestra", "ja": "板バネマチェーテ", "zh": "板簧砍刀", "ko": "판스프링 마체테"
    },
    "w_saw": {
        "ru": "Пила на рукоятке", "en": "Circular Saw Club", "es": "Maza de sierra circular", "pt": "Clava de serra circular",
        "tr": "Testere Başlıklı Sopa", "vi": "Gậy cưa đĩa", "de": "Kreissägenkeule", "fr": "Massue scie circulaire",
        "it": "Mazza circolare", "ja": "丸鋸メイス", "zh": "圆锯棒", "ko": "원형톱 방망이"
    },
    "w_sign": {
        "ru": "Дорожный знак", "en": "Stop Sign Axe", "es": "Hacha de señal de tráfico", "pt": "Machado de placa",
        "tr": "Levha Baltası", "vi": "Rìu biển báo", "de": "Schild-Axt", "fr": "Hache panneau de signalisation",
        "it": "Ascia cartello stradale", "ja": "標識アックス", "zh": "路标斧", "ko": "표지판 도끼"
    },
    "w_darts": {
        "ru": "Дротики из арматуры", "en": "Rebar Darts", "es": "Dardos de corrugado", "pt": "Dardos de vergalhão",
        "tr": "Demir Fırlatma Oku", "vi": "Phi tiêu cốt thép", "de": "Bewehrungspfeile", "fr": "Fléchettes en fer à béton",
        "it": "Dardi di tondino", "ja": "鉄筋ダーツ", "zh": "钢筋飞镖", "ko": "철근 다트"
    },
    "w_harpoons": {
        "ru": "Охотничьи гарпуны", "en": "Hunting Harpoons", "es": "Arpones de caza", "pt": "Arpões de caça",
        "tr": "Av Zıpkınları", "vi": "Lao săn", "de": "Jagdharpunen", "fr": "Harpons de chasse",
        "it": "Arpioni da caccia", "ja": "狩猟用ハープーン", "zh": "狩猎鱼叉", "ko": "사냥용 작살"
    },
    "w_crossbow": {
        "ru": "Рессорный арбалет", "en": "Leaf Spring Crossbow", "es": "Ballesta de resorte", "pt": "Besta de mola",
        "tr": "Makas Arbaleti", "vi": "Nỏ lò xo", "de": "Blattfeder-Armbrust", "fr": "Arbalète à ressort",
        "it": "Balestra a balestra", "ja": "板バネクロスボウ", "zh": "板簧弩", "ko": "판스프링 석궁"
    },
    "s_round": {
        "ru": "Круглый щит", "en": "Round Scrap Shield", "es": "Escudo redondo de chatarra", "pt": "Escudo redondo de sucata",
        "tr": "Yuvarlak Hurda Kalkan", "vi": "Khiên tròn phế liệu", "de": "Runder Schrottschild", "fr": "Bouclier rond en ferraille",
        "it": "Scudo rotondo di rottami", "ja": "丸型スクラップ盾", "zh": "圆形废料盾", "ko": "둥근 고철 방패"
    },
    "s_door": {
        "ru": "Крышка люка", "en": "Manhole Cover Shield", "es": "Escudo de tapa de alcantarilla", "pt": "Escudo de tampa de bueiro",
        "tr": "Rögar Kapağı Kalkanı", "vi": "Khiên nắp cống", "de": "Schachtdeckelschild", "fr": "Bouclier plaque d'égout",
        "it": "Scudo tombino", "ja": "マンホール盾", "zh": "井盖盾", "ko": "맨홀 뚜껑 방패"
    },

    # Mods
    "mod_bleed": {
        "ru": "Колючая проволока", "en": "Barbed Wire Wrap", "es": "Envoltura de alambre", "pt": "Arame farpado",
        "tr": "Dikenli Tel Sarma", "vi": "Quấn dây kẽm gai", "de": "Stacheldrahtwicklung", "fr": "Fil barbelé",
        "it": "Filo spinato", "ja": "有刺鉄線巻き", "zh": "刺铁丝缠绕", "ko": "가시철조망 감기"
    },
    "mod_bleed_desc": {
        "ru": "+25% шанс кровотечения (ближний бой)", "en": "+25% bleed chance (melee)", "es": "+25% prob. de sangrado (c. a c.)", "pt": "+25% chance de sangramento (corpo a corpo)",
        "tr": "+%25 kanama şansı (yakın dövüş)", "vi": "+25% cơ hội chảy máu (cận chiến)", "de": "+25% Blutungschance (Nahkampf)", "fr": "+25% de chance de saignement (mêlée)",
        "it": "+25% prob. sanguinamento (mischia)", "ja": "+25% 出血確率 (近接攻撃)", "zh": "+25% 流血概率 (近战)", "ko": "+25% 출혈 확률 (근접)"
    },
    "mod_burn": {
        "ru": "Баллон с пропаном", "en": "Propane Torch Igniter", "es": "Soplete de propano", "pt": "Tocha de propano",
        "tr": "Propan Ateşleyici", "vi": "Bình gas bắt lửa", "de": "Propan-Brennerzünder", "fr": "Allumeur au propane",
        "it": "Accenditore al propano", "ja": "プロパントーチ", "zh": "丙烷点火器", "ko": "프로판 토치"
    },
    "mod_burn_desc": {
        "ru": "Поджигающие снаряды", "en": "Incendiary projectiles", "es": "Proyectiles incendiarios", "pt": "Projéteis incendiários",
        "tr": "Yanıcı mermiler", "vi": "Đạn bắt lửa", "de": "Brandgeschosse", "fr": "Projectiles incendiaires",
        "it": "Proiettili incendiari", "ja": "着火弾・炎上付与", "zh": "燃烧弹药", "ko": "발화 투사체"
    },
    "mod_shock": {
        "ru": "Аккумулятор", "en": "Car Battery Capacitor", "es": "Batería de coche", "pt": "Bateria de carro",
        "tr": "Araç Aküsü Şoku", "vi": "Ắc quy tích điện", "de": "Autobatterie-Kondensator", "fr": "Condensateur de batterie",
        "it": "Condensatore batteria auto", "ja": "カーバッテリー蓄電器", "zh": "车载蓄电池", "ko": "자동차 배터리"
    },
    "mod_shock_desc": {
        "ru": "Электрошок атакующего при блоке", "en": "Shocks attackers on block", "es": "Descarga al atacante al bloquear", "pt": "Dá choque em quem ataca no bloqueio",
        "tr": "Bloklandığında saldırgana elektrik şoku", "vi": "Giật điện kẻ tấn công khi đỡ", "de": "Schockt Angreifer beim Blocken", "fr": "Électrocute l'attaquant au blocage",
        "it": "Elettrifica chi attacca in parata", "ja": "ガード成功時に攻撃者を感電", "zh": "格挡时电击攻击者", "ko": "방어 성공 시 공격자 감전"
    },

    # Armors
    "a_rags": {
        "ru": "Лохмотья раба", "en": "Slave Rags", "es": "Harapos de esclavo", "pt": "Farrapos de escravo",
        "tr": "Köle Paçavraları", "vi": "Giẻ rách nô lệ", "de": "Sklavenfetzen", "fr": "Haillons d'esclave",
        "it": "Stracci da schiavo", "ja": "奴隷のボロ布", "zh": "奴隶破布", "ko": "노예의 누더기"
    },
    "a_vest": {
        "ru": "Жилет из покрышек", "en": "Tire Armor Vest", "es": "Chaleco de neumáticos", "pt": "Colete de pneus",
        "tr": "Lastik Yelek", "vi": "Áo giáp lốp xe", "de": "Reifenweste", "fr": "Gilet en pneus",
        "it": "Giubbotto di pneumatici", "ja": "タイヤアーマー", "zh": "轮胎护甲背心", "ko": "타이어 조끼"
    },
    "a_plate": {
        "ru": "Листовая сталь", "en": "Sheet Metal Cuirass", "es": "Coraza de chapa metálica", "pt": "Armadura de chapa",
        "tr": "Çelik Zırh", "vi": "Giáp thép tấm", "de": "Blechpanzer", "fr": "Cuirasse en tôle",
        "it": "Corazza di lamiera", "ja": "鋼板プレートメイル", "zh": "铁板胸甲", "ko": "강철판 갑옷"
    },
    "a_cyber": {
        "ru": "Кибер-варвар", "en": "Cyber Raider Armor", "es": "Armadura ciberbárbara", "pt": "Armadura ciberbárbara",
        "tr": "Siber Yağmacı Zırhı", "vi": "Giáp chiến binh mạng", "de": "Cyber-Plünderer-Rüstung", "fr": "Armure cyber-barbare",
        "it": "Armatura cyber-predone", "ja": "サイバーウォーリア", "zh": "赛博掠夺者", "ko": "사이버 레이더"
    },

    # Arenas & Challenges
    "arena_1": {
        "ru": "Яма Металлолома", "en": "Scrap Pit", "es": "Foso de chatarra", "pt": "Fosso de sucata",
        "tr": "Hurda Çukuru", "vi": "Hố phế liệu", "de": "Schrottgrube", "fr": "Fosse à ferraille",
        "it": "Fossa dei rottami", "ja": "スクラップピット", "zh": "废料矿坑", "ko": "고철 구덩이"
    },
    "arena_2": {
        "ru": "Песчаный Каркас", "en": "Sand Skeleton", "es": "Esqueleto de arena", "pt": "Esqueleto de areia",
        "tr": "Kum İskeleti", "vi": "Khung xương cát", "de": "Sandskelett", "fr": "Squelette de sable",
        "it": "Scheletro di sabbia", "ja": "サンドスケルトン", "zh": "沙漠废墟", "ko": "모래 뼈대"
    },
    "arena_3": {
        "ru": "Реакторная Сечь", "en": "Reactor Colosseum", "es": "Coliseo del reactor", "pt": "Coliseu do reator",
        "tr": "Reaktör Meydanı", "vi": "Đấu trường lò phản ứng", "de": "Reaktorkolosseum", "fr": "Colisée du réacteur",
        "it": "Colosseo del reattore", "ja": "リアクターコロシアム", "zh": "反应堆斗兽场", "ko": "원자로 투기장"
    },
    "ch_darts": {
        "ru": "10 бегунов — только дротики", "en": "10 Runners — Darts Only", "es": "10 corredores: solo dardos", "pt": "10 corredores: apenas dardos",
        "tr": "10 Koşucu: Sadece Dart", "vi": "10 Kẻ chạy: Chỉ dùng phi tiêu", "de": "10 Läufer — Nur Wurfpfeile", "fr": "10 Coureurs — Fléchettes uniquement",
        "it": "10 Corridori — Solo dardi", "ja": "10体のランナー — 投げ矢のみ", "zh": "10个跑者 — 仅用飞镖", "ko": "달리는 적 10명 — 다트 전용"
    },
    "ch_darts_desc": {
        "ru": "Ближний бой отключён. Убей 10 бегунов дротиками.", "en": "Melee disabled. Kill 10 runners with darts.",
        "es": "Cuerpo a cuerpo desactivado. Elimina a 10 corredores con dardos.", "pt": "Corpo a corpo desativado. Elimine 10 corredores com dardos.",
        "tr": "Yakın dövüş devre dışı. 10 koşucuyu dartla alt et.", "vi": "Cận chiến bị tắt. Tiêu diệt 10 kẻ chạy bằng phi tiêu.",
        "de": "Nahkampf deaktiviert. Töte 10 Läufer mit Wurfpfeilen.", "fr": "Mêlée désactivée. Tuez 10 coureurs aux fléchettes.",
        "it": "Mischia disattivata. Uccidi 10 corridori con i dardi.", "ja": "近接無効。投げ矢で10体のランナーを倒せ。",
        "zh": "禁用近战。用飞镖消灭10个跑者。", "ko": "근접 공격 비활성화. 다트로 달리는 적 10명을 처치하세요."
    },
    "ch_survive": {
        "ru": "Выжить 60 сек", "en": "Survive 60s", "es": "Sobrevive 60 s", "pt": "Sobreviva 60s",
        "tr": "60 sn Hayatta Kal", "vi": "Sống sót 60 giây", "de": "60s überleben", "fr": "Survivre 60 s",
        "it": "Sopravvivi 60s", "ja": "60秒間生き残れ", "zh": "生存60秒", "ko": "60초 생존"
    },
    "ch_survive_desc": {
        "ru": "Только блок и рывок. Продержись 60 секунд.", "en": "Block and dash only. Last for 60 seconds.",
        "es": "Solo bloqueo y esquiva. Resiste 60 segundos.", "pt": "Apenas bloqueio e esquiva. Resista por 60 segundos.",
        "tr": "Sadece blok ve atılma. 60 saniye dayan.", "vi": "Chỉ đỡ và lướt. Chống chịu trong 60 giây.",
        "de": "Nur Block und Spurt. Halte 60 Sekunden durch.", "fr": "Blocage et esquive uniquement. Tenez 60 secondes.",
        "it": "Solo parata e scatto. Resisti per 60 secondi.", "ja": "ガードとダッシュのみ。60秒間耐え抜け。",
        "zh": "仅可格挡和冲刺。坚守60秒。", "ko": "방어와 대시만 가능. 60초 동안 버티세요."
    },

    # Bosses & Presets
    "name_vulcan": {
        "ru": "Вулкан", "en": "Vulcan", "es": "Vulcano", "pt": "Vulcano",
        "tr": "Vulcan", "vi": "Vulcan", "de": "Vulcan", "fr": "Vulcan",
        "it": "Vulcano", "ja": "バルカン", "zh": "伏尔甘", "ko": "불칸"
    },
    "name_cassius": {
        "ru": "Кассий", "en": "Cassius", "es": "Casio", "pt": "Cássio",
        "tr": "Cassius", "vi": "Cassius", "de": "Cassius", "fr": "Cassius",
        "it": "Cassio", "ja": "カッシウス", "zh": "卡修斯", "ko": "카시우스"
    },
    "name_shaitan": {
        "ru": "Шайтан", "en": "Shaitan", "es": "Shaitán", "pt": "Shaitan",
        "tr": "Şeytan", "vi": "Shaitan", "de": "Shaitan", "fr": "Shaitan",
        "it": "Shaitan", "ja": "シャイタン", "zh": "夏坦", "ko": "샤이탄"
    },
    "boss_butcher": {
        "ru": "Мясник Свалки", "en": "Junkyard Butcher", "es": "Carnicero del desguace", "pt": "Açougueiro do ferro-velho",
        "tr": "Hurdalık Kasabı", "vi": "Đồ tể bãi rác", "de": "Schrottplatz-Schlächter", "fr": "Boucher de la décharge",
        "it": "Macellaio della discarica", "ja": "ジャンクヤードの解体魔", "zh": "垃圾场屠夫", "ko": "고철 폐기장의 도살자"
    },
    "boss_queen": {
        "ru": "Королева Дюн", "en": "Dune Queen", "es": "Reina de las dunas", "pt": "Rainha das dunas",
        "tr": "Kumul Kraliçesi", "vi": "Nữ hoàng đụn cát", "de": "Dünenkönigin", "fr": "Reine des dunes",
        "it": "Regina delle dune", "ja": "砂丘の女王", "zh": "沙丘女王", "ko": "사구의 여왕"
    },
    "boss_reactor": {
        "ru": "Реактор-Кулак", "en": "Reactor-Fist", "es": "Puño-Reactor", "pt": "Punho-Reator",
        "tr": "Reaktör Yumruk", "vi": "Nắm đấm lò phản ứng", "de": "Reaktorfaust", "fr": "Poing-Réacteur",
        "it": "Pugno Reattore", "ja": "リアクターフィスト", "zh": "反应堆之拳", "ko": "리액터 피스트"
    },
    "name_runner": {
        "ru": "Бегун", "en": "Runner", "es": "Corredor", "pt": "Corredor",
        "tr": "Koşucu", "vi": "Kẻ chạy", "de": "Läufer", "fr": "Coureur",
        "it": "Corridore", "ja": "ランナー", "zh": "奔跑者", "ko": "러너"
    },
    "name_raider": {
        "ru": "Рейдер", "en": "Raider", "es": "Saqueador", "pt": "Saqueador",
        "tr": "Yağmacı", "vi": "Kẻ cướp", "de": "Plünderer", "fr": "Pillard",
        "it": "Predone", "ja": "レイダー", "zh": "掠夺者", "ko": "레이더"
    },

    # Rounds & HUD
    "hud_enemies": {
        "ru": "Врагов: %d", "en": "Enemies: %d", "es": "Enemigos: %d", "pt": "Inimigos: %d",
        "tr": "Düşman: %d", "vi": "Kẻ thù: %d", "de": "Feinde: %d", "fr": "Ennemis : %d",
        "it": "Nemici: %d", "ja": "敵数: %d", "zh": "敌人: %d", "ko": "남은 적: %d"
    },
    "hud_wave": {
        "ru": "Волна %d/%d", "en": "Wave %d/%d", "es": "Oleada %d/%d", "pt": "Onda %d/%d",
        "tr": "Dalga %d/%d", "vi": "Đợt %d/%d", "de": "Welle %d/%d", "fr": "Vague %d/%d",
        "it": "Ondata %d/%d", "ja": "ウェーブ %d/%d", "zh": "波次 %d/%d", "ko": "웨이브 %d/%d"
    },
    "hud_boss": {
        "ru": "БОСС: %s", "en": "BOSS: %s", "es": "JEFE: %s", "pt": "CHEFE: %s",
        "tr": "PATRON: %s", "vi": "TRÙM: %s", "de": "BOSS: %s", "fr": "BOSS : %s",
        "it": "BOSS: %s", "ja": "ボス: %s", "zh": "首领: %s", "ko": "보스: %s"
    },
    "hud_round_1": {
        "ru": "Раунд 1", "en": "Round 1", "es": "Ronda 1", "pt": "Rodada 1",
        "tr": "Raund 1", "vi": "Vòng 1", "de": "Runde 1", "fr": "Manche 1",
        "it": "Round 1", "ja": "ラウンド1", "zh": "第1回合", "ko": "라운드 1"
    },
    "hud_round_2": {
        "ru": "Раунд 2", "en": "Round 2", "es": "Ronda 2", "pt": "Rodada 2",
        "tr": "Raund 2", "vi": "Vòng 2", "de": "Runde 2", "fr": "Manche 2",
        "it": "Round 2", "ja": "ラウンド2", "zh": "第2回合", "ko": "라운드 2"
    },
    "hud_round_3": {
        "ru": "Раунд 3", "en": "Round 3", "es": "Ronda 3", "pt": "Rodada 3",
        "tr": "Raund 3", "vi": "Vòng 3", "de": "Runde 3", "fr": "Manche 3",
        "it": "Round 3", "ja": "ラウンド3", "zh": "第3回合", "ko": "라운드 3"
    },
    "hud_horde": {
        "ru": "Разрядка: толпа", "en": "Horde Climax", "es": "Clímax: horda", "pt": "Clímax: horda",
        "tr": "Doruk: kalabalık", "vi": "Cao trào: đại đàn", "de": "Horde-Höhepunkt", "fr": "Climax : horde",
        "it": "Climax: orda", "ja": "激闘：大群", "zh": "决战：敌群", "ko": "클라이맥스: 호드"
    },
    "hud_brawl": {
        "ru": "Побоище", "en": "Free-for-All", "es": "Todos contra todos", "pt": "Todos contra todos",
        "tr": "Meydan Savaşı", "vi": "Hỗn chiến", "de": "Jeder gegen jeden", "fr": "Mêlée générale",
        "it": "Tutti contro tutti", "ja": "大乱闘", "zh": "大乱斗", "ko": "대난투"
    },
    "toast_match_win": {
        "ru": "Победа!  •  лом +%d", "en": "Victory!  •  scrap +%d", "es": "¡Victoria!  •  chatarra +%d", "pt": "Vitória!  •  sucata +%d",
        "tr": "Zafer!  •  hurda +%d", "vi": "Chiến thắng!  •  phế liệu +%d", "de": "Sieg!  •  Schrott +%d", "fr": "Victoire !  •  ferraille +%d",
        "it": "Vittoria!  •  rottami +%d", "ja": "勝利！  •  スクラップ +%d", "zh": "胜利！  •  废料 +%d", "ko": "승리!  •  고철 +%d"
    },
    "toast_match_defeat": {
        "ru": "Поражение...  •  лом +%d", "en": "Defeat...  •  scrap +%d", "es": "Derrota...  •  chatarra +%d", "pt": "Derrota...  •  sucata +%d",
        "tr": "Yenilgi...  •  hurda +%d", "vi": "Thất bại...  •  phế liệu +%d", "de": "Niederlage...  •  Schrott +%d", "fr": "Défaite...  •  ferraille +%d",
        "it": "Sconfitta...  •  rottami +%d", "ja": "敗北...  •  スクラップ +%d", "zh": "失败...  •  废料 +%d", "ko": "패배...  •  고철 +%d"
    },
    "trophy": {
        "ru": "Трофей: %s", "en": "Trophy: %s", "es": "Trofeo: %s", "pt": "Troféu: %s",
        "tr": "Kupa: %s", "vi": "Chiến lợi phẩm: %s", "de": "Trophäe: %s", "fr": "Trophée : %s",
        "it": "Trofeo: %s", "ja": "トロフィー: %s", "zh": "战利品：%s", "ko": "트로피: %s"
    },
    "kills_stat": {
        "ru": "Убийств: %d", "en": "Kills: %d", "es": "Bajas: %d", "pt": "Abates: %d",
        "tr": "Öldürme: %d", "vi": "Hạ gục: %d", "de": "Abschüsse: %d", "fr": "Éliminations : %d",
        "it": "Uccisioni: %d", "ja": "撃破数: %d", "zh": "击杀: %d", "ko": "처치: %d"
    },
    "knocks_stat": {
        "ru": "• нокауты: %d", "en": "• knockouts: %d", "es": "• noqueos: %d", "pt": "• nocautes: %d",
        "tr": "• nakavt: %d", "vi": "• hạ đo ván: %d", "de": "• K.o.s: %d", "fr": "• K.-O. : %d",
        "it": "• K.O.: %d", "ja": "• ノックアウト: %d", "zh": "• 击倒: %d", "ko": "• 녹다운: %d"
    },
    "sec_unit": {
        "ru": "сек", "en": "s", "es": "s", "pt": "s",
        "tr": "sn", "vi": "s", "de": "s", "fr": "s",
        "it": "s", "ja": "秒", "zh": "秒", "ko": "초"
    },
    "language": {
        "ru": "Язык", "en": "Language", "es": "Idioma", "pt": "Idioma",
        "tr": "Dil", "vi": "Ngôn ngữ", "de": "Sprache", "fr": "Langue",
        "it": "Lingua", "ja": "言語", "zh": "语言", "ko": "언어"
    }
}

print(f"Total keys: {len(translations)}")
