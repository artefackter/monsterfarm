Импорт в Roblox — новые монстры и склеп (14 ноября 2026)

Что здесь
- Crypt_V2.glb — art/crypt-optimized-v1/Crypt-optimized.glb с цветами вершин в sRGB (Roblox показывает COLOR_0 как есть).
- monsters/*.glb — 72 монстра (12 семейств x 6 образов). Исходники: art/granny-slender-optimized-v1 (Гренни, Дед,
  Слендермен, Слендерина, Мама Слендерины), longmaw-optimized-v1 и mimic-optimized-v1 (*_Idle), hooded-stranger-optimized-v1,
  srp-optimized-v1 (новые паразиты; Nefor -> Punk, Killer -> Assassin).
- monsters/*.json — опорные точки групп (pivots), габариты и число треугольников, в координатах glTF.
- assets.csv — id загруженных ассетов: модели (Key = имя в ReplicatedStorage.ArtModels) и портреты (modal_monster_*).
- qa_sheet.png — проверочный лист: группы конечностей раскрашены.

Как сделано (tools/)
- rigidify.py (Blender): скиннинговую модель ставит в позу Idle (кадр 0; без анимаций — исходная поза), режет меш по
  самой сильной кости вершины на группы игры Body, Head, ArmL, ArmR, LegL, LegR, TendrilL, TendrilR, переводит цвета в
  sRGB и пишет статичный GLB. Многоногие: передняя пара — «руки», задняя — «ноги», средние — тело. Шея входит в голову.
- srgb_static.py (Blender): то же для статичной модели без разрезания (склеп).
- normalize_v5.lua (Studio, Edit): переносит импорт в ArtModels — плоско, опора на земле, лицом в -Z, цвет детали белый,
  атрибуты Attach и Joint_<группа>.
Загрузка через Open Cloud (Studio MCP open_cloud_invoke), затем insert_asset и normalize_v5.lua.

Кладбище (2026-11-15)
- Cemetery_Round.glb — круглая фиолетовая земля кладбища (ArtModels.Cemetery_Round, ассет 103234943750401): плитки,
  сиреневые камни по краю без камней у входа, косточки и травинки. Цвета взяты из старой модели W_Graveyard, в игре
  деталь подкрашивается тем же оттенком (173,145,204). Генератор: tools/cemetery_round.py (Blender), Cemetery_Round.json
  — центр габаритов в координатах glTF для normalize_v5.lua.
- Cemetery_Square.glb (2026-11-27) — та же земля квадратом 44 x 44 для квадратного двора кладбища на ферме
  (ArtModels.Cemetery_Square, ассет 98188979157729): те же плитки, камни по краю, косточки и травинки, вход с той же
  стороны. Генератор: tools/cemetery_square.py, Cemetery_Square.json — центр габаритов для normalize_v5.lua. Если
  модели в плейсе нет, во дворе лежит круглая земля (PlotService).

Дорога (2026-11-15)
- biomes/*.glb — 34 декоративные модели локаций из art/biome-models-optimized-v1/models с цветами вершин, переведёнными
  в sRGB (tools/biome_srgb.py). В Studio лежат в ReplicatedStorage.ArtModels под теми же именами (AC_, AV_, BM_, BR_,
  PT_, SH_), развёрнуты лицом в -Z, опора как в catalog.json; светящиеся части (Light, Flame, OreGlow) — Neon.
  Id ассетов в assets.csv.
- monsters/<Семейство>.glb (Granny, Longmaw, Dredge и др., 12 шт.) — базовые формы без образов для дороги, нарезаны
  тем же rigidify.py из базовых моделей паков (granny-slender/hooded-stranger/longmaw/mimic-optimized-v1,
  srp-monsters-v2, srp-dredge-v1). В ArtModels под именами семейств.

Облегчённые монстры (2026-11-15, телефоны грелись)
- monsters-lite/*.glb — те же 84 модели (72 образа + 12 базовых форм), упрощённые tools/decimate_monsters.py (Blender,
  Decimate Collapse): в среднем 6 909 -> 3 517 треугольников. Мелкие детали (до 150 треугольников) и текстурное лицо
  Незнакомца не трогаются; часть, которая теряет больше 14% площади или 5% габарита (тонкие ноги Длиннорота),
  упрощается мягче. Цвета вершин и имена частей прежние. decimate_report.json — треугольники до и после.
- monsters-lite/*.json — JSON конвертации с габаритами упрощённого меша (опорные точки те же).
- Загружены заново и заменили модели в ArtModels под теми же именами; новые id — в assets.csv.

Оружие, монстры и дорога (2026-11-18)
- guns/*.glb — 5 новых стволов (Gun<Id>) и 33 скина (Skin_<Оружие>_<Скин>) из art/weapon-models-01*, weapon-case-0N;
  tools/prep_guns.py переводит цвета вершин в sRGB прямо в файле (геометрия и текстуры без изменений), guns.json —
  центр габаритов для переноса в ArtModels. Точки хвата и дула новых стволов — src/shared/WeaponArtAnchors.lua.
- monsters-v2/*.glb, monsters-v2-lite/*.glb — 5 новых семейств (6 образов + агрессивная форма): нарезка rigidify.py
  (кисти без руки — «руки» Парящего оскала; remap Head->Body), облегчение decimate_monsters.py (цель 3500).
- Набор дорог art/road-expansion-kit-v1 загружен как есть (45 моделей, ArtModels под своими именами SC_, TC_, PZ_, ZO_,
  IR_, DS_); вторая деталь модели (<Имя>2) — светящаяся часть.

Семь семейств 2026-11-23 (локации 7-12)
tools/build_monsters_v3.py собирает их в Blender прямо в игровом виде (kit.py: по мешу на группу конечностей,
цвета в вершинах, GLB + JSON с опорами и границами) в monsters-v3/: <Family>_Aggressive и <Family>Farmer..King
для Shackler, Mannequin, Doughboy, Twinfang, Riftling, Hollownaut, Starmite. Дальше как у monsters-v2: загрузка
Open Cloud, вставка в ServerStorage.ArtImportV5, normalize_v5.lua -> ReplicatedStorage.ArtModels.
  blender -b --python tools/build_monsters_v3.py -- [Family ...] [--preview=<папка для листов-превью>]
Портреты этих семейств: tools/monster_icons_v3.py -> monster-icons-v3/<Id>.png (512x512, рендер самих моделей
с контуром), загружены как Image, id в src/shared/Icons.lua (modal_monster_<Id>).
Иконки интерфейса: tools/ui_icon_plot.py -> ui-icons/plot.png (кнопка «Участок», 2026-11-24) - собрана тем же
набором (kit.py) и снята тем же рендером-наклейкой (monster_icons_v3.shoot), загружена как Image, id в
src/shared/Icons.lua (plot).
Иконка питомца: tools/pet_icon_cat.py -> pet-icons/FacepalmCat.png (котик Фейспалм, 2026-11-24) - собран по тем же
числам, что его блочная модель в src/shared/PetModel.lua, id в src/shared/Icons.lua (modal_pet_FacepalmCat).

Мерцание чешуи Дреджа (2026-11-28)
- tools/unflicker.py — убирает мерцание: находит грани разных деталей, лежащие в одной плоскости друг на друге и
  смотрящие в одну сторону (видеокарта рисует то одну, то другую), и приподнимает грань меньшей детали на 0,02 стада
  вместе с её углом. GLB правится на месте, меняются только координаты вершин: цвета, нормали, имена — байт в байт.
      python tools/unflicker.py monsters-lite/Dredge*.glb [--eps 0.012] [--dry]
- Исправлены 7 моделей Дреджа в monsters-lite и monsters (в теле было по 192-252 таких треугольника - чешуя хвоста,
  в голове 16-58; стало 0, почти совпадающих в пределах 12 мм осталось 3-24 мелких). Загружены заново, в ArtModels
  подменены только сетки (MeshPart:ApplyMesh) - сами модели, их опорные точки и атрибуты прежние. Новые id в assets.csv.
- В тот же вечер (владелец: «Да, исправь») так же исправлены все остальные семейства: monsters-lite (76 моделей),
  monsters-v2-lite (33), monsters-v3 (33) и их полные исходники monsters, monsters-v2. Три прохода: обычный допуск,
  --eps 0.012 (почти совпадающие грани, 4-12 мм), снова обычный. Точных наложений в 168 моделях игры не осталось;
  почти совпадающих - около 80 треугольников в 20 файлах. Инструмент двигает грань в ту сторону от плоскости, где она
  уже была: лежавшее чуть под поверхностью уходит глубже, а не всплывает.
- tools/flicker_check.py - сравнивает вид модели до и после (Blender, пять ракурсов, свои цвета вершин) и считает долю
  заметно отличающихся пикселей. По всем наборам: не больше 0,45% у всех, кроме Дреджей (до 1% - сами полосы чешуи).
      blender -b --python tools/flicker_check.py -- <папка со старыми> <папка с новыми> [--sheet <папка листов>]
- 142 модели загружены заново, в ArtModels подменены только сетки (ApplyMesh, по шесть моделей за вызов: тридцать
  сразу подвешивают Studio). Новые id в assets.csv.
