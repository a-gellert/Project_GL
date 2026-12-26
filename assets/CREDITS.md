# Сторонние материалы

Всё, что не сделано в этом проекте. Авторы анимаций, значков и шрифтов названы и в самой игре: Настройки, строка внизу.

## Анимации — CC0 1.0

| Набор | Автор | Где используется |
|---|---|---|
| KayKit Character Pack: Adventurers 1.0 (kaykit_adventurers_knight.glb) | Kay Lousberg, www.kaylousberg.com | источник анимаций, tools/blender/src_kaykit/ |
| KayKit Character Pack: Skeletons 1.0 (kaykit_skeletons_warrior.glb) | Kay Lousberg, www.kaylousberg.com | скелет и часть клипов бойца |

Тексты лицензий лежат рядом с файлами. Из наборов взяты только скелет и анимации (переработаны
tools/blender/gl_anims.py), часть клипов сделана заново.

## Значки интерфейса — CC BY 3.0, https://game-icons.net

Lorc, Delapouite, Sbed, Skoll, Guard13007, Irongamer, DarkZaitzev, Carl Olsen. Какой значок чей — в
`tools/ui_src/icons/_sources.txt`, лицензия — в `tools/ui_src/icons/LICENSE.txt`. Значки перекрашены и обведены.
Лицензия требует указывать авторов: строку в настройках игры не убирать.

## Шрифты — SIL OFL 1.1

| Шрифт | Где используется | Лицензия |
|---|---|---|
| Oswald | весь текст | assets/fonts/OFL-Oswald.txt |
| Russo One | логотип | tools/ui_src/OFL-RussoOne.txt |

## Звуки и музыка — CC0 1.0, https://opengameart.org

Файлы в `assets/audio` собраны скриптом `tools/gen_sounds.py`: обрезаны, смешаны и сжаты. Какой файл из чего — в самом скрипте.

| Запись (opengameart.org/content/…) | Автор | Где слышно |
|---|---|---|
| lone-scavenger | vitalezzz | музыка лагеря |
| tribal | Of Far Different Nature | музыка боя |
| march-of-manganda | Eldritch Grim | музыка второй арены |
| 100-cc0-sfx | rubberduck | удары, интерфейс |
| 20-sword-sound-effects-attacks-and-clashes | StarNinjas | клинки |
| swishes-sound-pack | artisticdude | взмахи |
| rpg-sound-pack | artisticdude | монеты, вещи |
| 3-melee-sounds | remaxim | попадания |
| crowd-shoutingspeaking-ambience | StarNinjas | гул трибун |
| oooooooooooooo | Nocturnal_Vanguard | толпа |
| their-coming-generic-horn-sound | StumpyStrust | рог |
| applause-in-a-large-hall-or-church | eXpl0it3r | аплодисменты |

## Сделано здесь

Модели, материалы и картинки предметов — `tools/blender/gl_*.py`. Кнопки, рамки и логотип — `tools/gen_ui.js`.
Картинки частиц — `tools/gen_ui.js`, сами частицы — `tools/gen_fx.py`. Обложки и снимки — `tools/gen_store.js`.
