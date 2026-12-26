# Эффекты PixelFX

В версии [0.2.0](versions/0.2.0.md) использовались четыре эффекта из [PixelFX](https://github.com/patch-gg/pixelfx/tree/5294518ce7c72e48b6100a744596e0acf57f2826). Формы бактерий и амёбы нарисованы для проекта. Лицензия MIT и имена авторов сохранены в [PixelFX-MIT.txt](licenses/PixelFX-MIT.txt).

| Исходный эффект | Применение в «Микромире» |
| --- | --- |
| `water/bubbles` | Потоки пузырей в нескольких точках капли |
| `water/ripples` | Поглощение, появление мини-боссов и удар амёбы |
| `nature/acid-splash` | Брызги при активации кислотных пятен |
| `impacts/hit-spark` | Попадания по игроку и противникам |

Исходник экспортера `tools/export-pixelfx.mjs` и кадры `src/client/PixelFxClips.luau` сохранены в архиве `build/0.2.0-source.zip`. В 0.3.0 вместо этих клипов используются частицы сцепления и предупреждения, связанные с формой конкретной атаки.

Код частиц, пузырей и капель адаптирован upstream из Sprite Fusion VFX, Copyright (c) 2026 Hugo Duprez, MIT. [Уведомления PixelFX](https://github.com/patch-gg/pixelfx/blob/5294518ce7c72e48b6100a744596e0acf57f2826/NOTICE.md)
