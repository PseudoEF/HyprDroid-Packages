# HyprDroid-Packages

Публичный репозиторий официальных модулей HyprDroid. [Подписанный каталог ревизии 2](https://github.com/PseudoEF/HyprDroid-Packages/releases/tag/catalog-v2) содержит модули API v1 и v2. Для старого Core доступен [совместимый каталог v1](https://github.com/PseudoEF/HyprDroid-Packages/releases/tag/catalog-v1).

```sh
python3 tools/package.py build modules/hello-tile dist
python3 -m zipfile -t dist/hello-tile-1.0.0.hyp
```

[Публикация и формат](docs/PUBLISH.md)

## Official modules

| Module | Package ID | Version | Plugin API | Features | Permissions | Install |
| --- | --- | --- | --- | --- | --- | --- |
| [Hello Tile](https://github.com/PseudoEF/HyprDroid-Packages/releases/tag/hello-tile-v1.0.0) | `hello-tile` | 1.0.0 | 1 | Counter, Increment, Reset | `ui.tile` | `hypr install hello-tile` |
| [Clock Tile](https://github.com/PseudoEF/HyprDroid-Packages/releases/tag/clock-tile-v1.0.0) | `clock-tile` | 1.1.0 | 2 | Local date/time, 12/24-hour format, timer | `ui.tile`, `system.time`, `state.local` | `hypr install clock-tile` |
| [Battery Tile](https://github.com/PseudoEF/HyprDroid-Packages/releases/tag/battery-tile-v1.0.0) | `battery-tile` | 1.1.0 | 2 | Charge, charging status, progress, Refresh | `ui.tile`, `system.battery` | `hypr install battery-tile` |
| Pomodoro Tile | `pomodoro-tile` | 1.1.0 | 2 | Focus/break timer, progress, daily sessions | `ui.tile`, `system.time`, `state.local` | `hypr install pomodoro-tile` |
| Todo Tile | `todo-tile` | 1.1.0 | 2 | Four short tasks, done switches, Clear done | `ui.tile`, `state.local` | `hypr install todo-tile` |
| Countdown Tile | `countdown-tile` | 1.1.0 | 2 | Days until or since a date, editable title | `ui.tile`, `system.time`, `state.local` | `hypr install countdown-tile` |
| Counter Tile | `counter-tile` | 1.1.0 | 2 | Habit counter, goal, daily reset | `ui.tile`, `system.time`, `state.local` | `hypr install counter-tile` |
| DroidFetch Tile | `droidfetch-tile` | 1.1.0 | 2 | Android, device, uptime, battery | `ui.tile`, `system.device`, `system.battery` | `hypr install droidfetch-tile` |
| Stopwatch Tile | `stopwatch-tile` | 1.0.0 | 2 | Start, pause, laps, reset | `ui.tile`, `state.local`, `system.time` | `hypr install stopwatch-tile` |
| Calculator Tile | `calculator-tile` | 1.0.0 | 2 | + − × ÷, sign, decimal, backspace | `ui.tile`, `state.local` | `hypr install calculator-tile` |
| Note Tile | `note-tile` | 1.0.0 | 2 | One short note, edited in place | `ui.tile`, `state.local` | `hypr install note-tile` |
| World Clock Tile | `worldclock-tile` | 1.0.0 | 2 | Three places, UTC offsets, day marks | `ui.tile`, `state.local`, `system.time` | `hypr install worldclock-tile` |
| Weather Tile | `weather-tile` | 1.0.0 | 2 | Temperature and conditions (Open-Meteo via HyprDroid) | `ui.tile`, `system.weather` | `hypr install weather-tile` |
| Media Tile | `media-tile` | 1.1.0 | 2 | Now playing, album art, visualizer, previous, play/pause, next | `ui.tile`, `system.media` | `hypr install media-tile` |

Pomodoro, Todo, Countdown, Counter and DroidFetch are not published yet: they need a HyprDroid build that pins their digests and a signed catalogue revision.

Run `hypr repo update` before installing. Add the installed module with `hypr tile add <id>`.
`hypr remove <id>` stops a module but keeps state for retained tiles.
Reinstall the same trusted module to restore those tiles. Permanently remove a tile with
`hypr tile remove <tile-id>` to clear its state.

Plugin API v2 supplies a validated declarative tree, typed events, a bounded per-tile
state store, foreground timers and permission-filtered Core snapshots. Lua scripts have
no direct Android API, filesystem or network access, and no Lua standard library:
modules use only the language core plus `ui`, `state`, `system` and `timer`.
