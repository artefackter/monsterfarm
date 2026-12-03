Новые питомцы (2026-11-29)
==========================

models/   - модели от владельца, как пришли (13 штук, одна сетка на питомца, раскраска по вершинам).
icons/    - нарисованные иконки (ui512 - для интерфейса, small256 - мелкие).
roblox/   - модели для загрузки в Roblox: цвета вершин переписаны в sRGB (Roblox показывает их как есть),
            инструмент art/roblox-import-v1/tools/srgb_static.py. Только девять, которые стоят в игре.

В игре девять: HonkTwins, TendrilHound, RulerGiraffe, FishCabin, BurgerKnight, ZipShark, SpiderGran, WingedMolar,
RibbonMimic. Модели лежат готовыми в плейсе, ReplicatedStorage.PetModels (Pet<Имя>, одна деталь Body: стоит на
земле над началом координат, смотрит в -Z - приходят они лицом в +Z; цвет детали белый, материал SmoothPlastic,
без столкновений). Подготовлены один раз в режиме Edit. Рисуются в 1,3 раза крупнее (PetConfig.Art.Scale).
Иконки - Icons.modal_pet_<Имя> (загружены из icons/ui512). Id моделей и иконок - в art/roblox-import-v1/assets.csv.

Четыре в игру НЕ поставлены: каждая - узнаваемый персонаж чужой игры или автора под другим именем
  SnapChest      - синий монстр с красными губами и жёлтыми кистями (Huggy Wuggy, Poppy Playtime)
  CoilCat        - чёрный кот с оскалом и в белых перчатках (Cartoon Cat, Trevor Henderson)
  PocketCrew     - космонавтики с визором, один в другом (Among Us)
  CrownKnuckles  - синий в короне, с глазом-пуговицей и слюной (Blue, Rainbow Friends)
Их файлы загружены в Roblox ещё до этого решения и лежат там неиспользуемыми (удалить можно только из
Creator Dashboard):
  SnapChest      модель 109268299145432, иконка 107308717054971
  CoilCat        модель 85914330887810, иконка 116783799143106
  PocketCrew     модель 133552412537733, иконка 138478403166874
  CrownKnuckles  модель 131468022042092, иконка 96199098697138
Чтобы добавить вид, когда он перерисован: модель в ReplicatedStorage.PetModels, строки в PetConfig (Order, Weights -
в сумме 100, Priority, Power, Effect, Show), иконка в Icons, имя и строка "что делает" в Locale.
