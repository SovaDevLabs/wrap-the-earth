# Wrap the Earth · Вокруг Земли

A one-finger arcade and puzzle game for Ubuntu Touch. Set out from Earth and explore eight planets. Pick two challenges at each stop to unlock the next planet, or go back for a perfect score of 72 stars.

[OpenStore](https://open-store.io/app/wraptheearth.sovadev/) · [Downloads](https://github.com/SovaDevLabs/wrap-the-earth/releases) · [Report a problem](https://github.com/SovaDevLabs/wrap-the-earth/issues)

## Expedition

- **Orbit** — Tap to change lanes. Line up with crystals and avoid asteroids. Each hit removes one heart and updates the life counter. A blue shield absorbs the first hit if equipped. Each life left at the finish is worth one star. Later courses change direction and pack more switches into each lap.
- **Gravity** — Pull the probe back and release it. Watch the dotted path bend around the planet, then use your previous flight to refine the next one. Reach the middle of the gold ring within three launches for three stars.
- **Constellation** — Tap or drag from star to star. Trace every link exactly once. Undo a move or use a hint to find a way out of a dead end. A clean solution earns three stars.

Each planet offers all three activities. Earn coins and experience for finishing missions and improving your best results. The **Modules** shop offers an impact shield, a longer trajectory forecast and a scanner that flags dead ends. Buy each once with earned coins and toggle it freely.

The **Daily route** lets you try three missions even on planets you have yet to unlock. Complete all three with at least six stars in total for 60 extra coins and 50 XP once per local day. Daily stars are separate from expedition records.

## Classic

Drag up to stretch the string. Slide down to shorten it, then release to wrap it around the planet. Aim for exactly one turn. The magnifier marks the missing or overlapping segment.

- **Planets** opens eight worlds. Each has five levels with a tolerance that falls from ±5% to ±1%. Play them in any order. Your best accuracy on each stage is stored locally.
- **Streak** starts with three lives. Every three hits increase your multiplier up to ×5. Five consecutive hits restore a missing life. Every three rounds the target narrows by a percentage point, down to ±1%. Resume a paused run from the Streak button.
- **Upgrades** uses coins earned in play. New ranks unlock extra lives, combo shields and bonus coins. A shield protects the multiplier on a miss, but you still lose a life. The spool opens six string colors.
- Switch language or sound in settings. The game works offline without an account, ads or real-money purchases.

## Экспедиция

На каждой из восьми планет три задания. Пройдите любые два, чтобы открыть следующую планету. За каждое задание можно получить до трёх звёзд, а за всю экспедицию — 72.

- **Орбита**. Касанием меняйте орбиту, собирайте кристаллы и уворачивайтесь от астероидов. При ударе исчезает сердечко. Если включён синий щит, первый удар снимает только его. Каждая оставшаяся на финише жизнь приносит звезду. Дальше темп растёт, а на некоторых планетах меняется направление полёта.
- **Гравитация**. Оттяните зонд и отпустите. Пунктир покажет, как притяжение планеты искривит траекторию. Чтобы получить три звезды, попадите в центр кольца за три попытки или быстрее.
- **Созвездие**. Нажимайте на звёзды или ведите по ним пальцем. Пройдите каждую линию ровно один раз. В тупике можно отменить ход или взять подсказку. Решение без ошибок и подсказок приносит три звезды.

За прохождение и улучшение результатов вы получаете опыт и монеты. В «Модулях» купите щит от первого удара, радар с более длинным прогнозом полёта или сканер, который предупредит о тупике. Купленные модули можно включать и выключать бесплатно.

«Маршрут дня» позволяет заглянуть и на закрытые планеты. Выполните все три задания и наберите в сумме хотя бы шесть звёзд, чтобы раз в день получить ещё 60 монет и 50 очков опыта. Звёзды за маршрут учитываются отдельно.

## Классика

Проведите пальцем вверх и отпустите. Цель — один оборот. Если нить получилась слишком длинной, перед отпусканием проведите пальцем немного вниз. Лупа покажет зазор или нахлёст.

В «Планетах» доступны восемь планет по пять уровней. В «Серии» за каждые три попадания подряд растёт множитель очков, а за пять возвращается одна потерянная жизнь. Допуск постепенно сужается до ±1%. Чтобы вернуться к прерванной игре, нажмите «Серия».

За опыт растёт ранг. Тратьте монеты на запасные жизни, щиты комбо, бонусы к наградам и цвета нити. Щит сохраняет комбо, но при промахе жизнь всё равно теряется. В меню «•••» можно поменять язык и отключить звук.

## Build and test

The click contains Qt Quick 2.12, JavaScript and media assets. It relies on system Qt 5, Qt Multimedia and Qt Labs Settings. The architecture-independent package targets arm64, amd64 and armhf on Ubuntu Touch with the 20.04 framework or compatible runtimes. Only audio is requested.

Run from the repository root in an environment with the Ubuntu Touch click tools.

```sh
click build app
click-review wraptheearth.sovadev_*_all.click
```

For desktop development, open `app/qml/Main.qml` with Qt 5 qmlscene. Tests use Node.js and Python with PyQt5 5.15. The Qt tests run offscreen and isolate saved preferences. The Orbit test counts rendered hearts, including after a shield is spent.

```sh
for file in tests/*.test.js; do node "$file" || exit 1; done
for file in tests/*.py; do python3 "$file" || exit 1; done
```

Expedition loads one mission at a time. Gravity uses the same fixed-step simulation for flight and prediction. Orbit evaluates crossings even if frames are skipped. Constellation checks the remaining graph before suggesting a move.

In Classic, the moving end follows the tangent while the arc consumes exactly its share of the string. The planet image is drawn separately from the animated arc. Screens for planets and upgrades are loaded on demand. Saved preferences, records and the current run stay on the device.

## Credits and license

Independent implementation by SovaDev. Original code, launcher artwork and sound effects are distributed under the [MIT license](LICENSE). Regenerate sounds with `python3 tools/make_sounds.py app/assets`. The launcher source is in [tools/Icon.svg](tools/Icon.svg).

Planet images are credited separately in [CREDITS.txt](app/assets/CREDITS.txt), including NASA Earth Observatory, NASA SVS, NASA/JPL, USGS and contributors. Planet sizes and Saturn’s outer rings are stylized for play. No endorsement is implied.
