# Wrap the Earth · Вокруг Земли

A one-finger game for Ubuntu Touch. Pull a string upwards, release it and watch it wrap around a planet. Aim for exactly one turn. Drag down before releasing to shorten the string. The magnifier marks the missing or overlapping segment.

[OpenStore](https://open-store.io/app/wraptheearth.sovadev/) · [Downloads](https://github.com/SovaDevLabs/wrap-the-earth/releases) · [Report a problem](https://github.com/SovaDevLabs/wrap-the-earth/issues)

## Play

- **Planets** opens eight worlds. Each has five levels with a tolerance that falls from ±5% to ±1%. Play them in any order. Your best accuracy on each stage is stored locally.
- **Streak** starts with three lives. Every three hits increase your multiplier up to ×5. Five consecutive hits restore a missing life. Every three rounds the target narrows by a percentage point, down to ±1%. Resume a paused run from the Streak button.
- **Upgrades** uses coins earned in play. New ranks unlock extra lives, combo shields and bonus coins. A shield protects the multiplier on a miss, but you still lose a life. The spool opens six string colors.
- Tap **•••** to change the language or sound. No sign-in, ads, network access or purchases. All currency is earned in the game.

## Как играть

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

For desktop development, open `app/qml/Main.qml` with Qt 5 qmlscene. Tests use Node.js and Python with PyQt5 5.15. The touch test runs offscreen with its own preferences.

```sh
node tests/rules.test.js
node tests/arcade.test.js
python3 tests/touch.py
```

The moving end follows the tangent while the arc consumes exactly its share of the string. The planet image is drawn separately from the animated arc. Screens for planets and upgrades are loaded on demand. Saved preferences, records and the current run stay on the device.

## Credits and license

Independent implementation by SovaDev. Original code, launcher artwork and sound effects are distributed under the [MIT license](LICENSE). Regenerate sounds with `python3 tools/make_sounds.py app/assets`. The launcher source is in [tools/Icon.svg](tools/Icon.svg).

Planet images are credited separately in [CREDITS.txt](app/assets/CREDITS.txt), including NASA Earth Observatory, NASA SVS, NASA/JPL, USGS and contributors. Planet sizes and Saturn’s outer rings are stylized for play. No endorsement is implied.
