# Спрайты и звуки

## Амёба и дочерние клетки в 0.5.0

В [AmoebaSprites.luau](../src/client/AmoebaSprites.luau) находятся два поколения дочерних клеток, три формы Амёбы, ложноножки, радужка, глазки, клыки и косы. [ColonyVisual.luau](../src/client/ColonyVisual.luau) собирает из них позы, деление и обе трансформации. [AmoebaEffects.luau](../src/client/AmoebaEffects.luau) использует общую с сервером геометрию [AmoebaAttack.luau](../src/shared/AmoebaAttack.luau). Для дочерних клеток повторно использованы шип Шипоноса и открытое ядро. Спрайты и анимации созданы в проекте, сторонних ассетов, лицензий и Roblox ID нет.

## Мини-боссы в 0.5.0

В [MiniSprites.luau](../src/client/MiniSprites.luau) хранятся панцирь Шипоноса, шип, череп, челюсть и крюки Костяной Пасти, купол Желчника и пасть Мора. [MiniVisual.luau](../src/client/MiniVisual.luau) управляет позами и отростками. [MiniEffects.luau](../src/client/MiniEffects.luau) рисует предупреждения и удары по тем же траекториям, которые сервер использует для попаданий. [MiniCanvas.luau](../src/client/MiniCanvas.luau) повторно использует графические элементы. На десятом этапе спрайты дочерней клетки и открытого ядра были взяты из собственного [PixelArt.luau](../src/client/PixelArt.luau). Все рисунки оригинальные, внешние лицензии и идентификаторы Roblox не требуются.

## Красные хищники в 0.5.0

Корпуса `lancer`, `reaper`, `vortex`, плавники, серп и обе формы ядра нарисованы в [PixelArt.luau](../src/client/PixelArt.luau). Движение и эффекты собраны в [HunterVisual.luau](../src/client/HunterVisual.luau). Для рисунка и попаданий используются траектории из [HunterAttack.luau](../src/shared/HunterAttack.luau). Все элементы созданы в проекте, сторонние лицензии и Roblox ID для них не нужны.

## Мелкая добыча в 0.5.0

Спрайты `swimmer`, `glider` и `twitcher` нарисованы в [PixelArt.luau](../src/client/PixelArt.luau). Движение и отростки собираются в [PreyVisual.luau](../src/client/PreyVisual.luau), траектории атак — в [PreyDefense.luau](../src/shared/PreyDefense.luau). Все три рисунка и анимации созданы в проекте. Сторонних лицензий и загрузок по Roblox ID для них нет.

## В сборке 0.3.0

Из [Pixel Grove](https://github.com/goemon-labs/pixel-grove/tree/b7d638b137163b42a16da3ccf7abc97b45161e80) использованы ветвистый коралл `branchcoral` (#1825) и морские водоросли `seaweed` (#1819), оба в стиле 16-bit. В проект включены три кадра коралла и четыре кадра водорослей, перекрашенные под районы карты. [Лицензия CC0](licenses/PixelGrove-CC0.txt)

Для подбора доступны [визуальный каталог](https://goemon-labs.github.io/pixel-grove/) и [индекс `llms.txt`](https://github.com/goemon-labs/pixel-grove/blob/b7d638b137163b42a16da3ccf7abc97b45161e80/llms.txt). Для повторного экспорта укажи копию репозитория на том же коммите с файлами `collection/1821-16bit.js` и `collection/1811-16bit.js` и запусти `node tools/export-pixel-grove.mjs`. Кадры лежат в `src/client/GroveSprites.luau`.

[Эффекты PixelFX из 0.2.0](pixelfx.md) доступны в архиве той версии. В 0.3.0 сцепление, превращение и предупреждения об атаках рисуются в игре и связаны с серверным состоянием боя.

## Кандидаты для фона

- Водоросли, кораллы и отдельные анимированные морские организмы с лицензией CC0. [FreeGameSprites Underwater Reef](https://freegamesprites.com/en/packs/underwater)
- Один анимированный водный тайл 16×16 с лицензией CC0. Подходит для пробы лёгкой фактуры воды. [Animated Ocean Tile](https://opengameart.org/content/animated-ocean-tile)

## Кандидаты для звука

| Набор | Где попробовать | Лицензия |
| --- | --- | --- |
| [512 Sound Effects](https://opengameart.org/content/512-sound-effects-8-bit-style) | Короткое подтверждение сцепления, поглощение и сигналы начала атаки | CC0 |
| [Kenney Interface Sounds](https://kenney.nl/assets/interface-sounds) | Выбор навыка, старт и подтверждения в интерфейсе | CC0 |
| [Kenney Impact Sounds](https://kenney.nl/assets/impact-sounds) | Глухой удар ложноножки и смена формы, если подойдёт тембр | CC0 |

В 0.4.0 скачан оригинальный ZIP SubspaceAudio из OpenGameArt. Из него выделены [пять коротких WAV](../assets/audio/retro/README.md) для поглощения, сцепления, удара, деления и эволюции. У этих файлов проверены формат и источник CC0. Подтверждённой копии набора на GitLab при поиске не нашлось. Для подключения файлов нужны ID загруженных звуков. [Импорт аудио в Roblox](https://create.roblox.com/docs/audio/assets)
