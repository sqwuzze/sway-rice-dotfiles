# Changelog

Все значимые изменения в этом проекте документируются в этом файле.

Формат основан на [Keep a Changelog](https://keepachangelog.com/ru/1.1.0/),
проект следует [семантическому версионированию](https://semver.org/lang/ru/).

## [Unreleased]

## [1.3.0] - 2026-12-28

### Added

- `install-mint.sh` — apt-установщик того же райза для Linux Mint / Ubuntu /
  Debian: пакеты через apt (имена Ubuntu: `mako-notifier`, `python3-gi`,
  `xwayland` и т.д.) с поштучным фолбэком; JetBrainsMono Nerd Font для иконок
  waybar; bootstrap fisher + `fisher update`; автообход waybar < 0.15
  (`scripts/waybar-legacy.sh`); blacklist nouveau при наличии NVIDIA-чипа
  (гибридные ноутбуки); opencode официальным инсталлятором; Vesktop по
  желанию. `install.sh` (Arch/CachyOS) не тронут. MINOR — новая
  функциональность.

### Changed

- README: сжат и приведён к одному виду — убраны дубли (про «только
  Arch/CachyOS», про waybar 0.15+/`waybar-legacy.sh`, про `model.sh` и
  поворот монитора повторялись в трёх разделах каждый), исправлены
  нестыковки: единицы измерения в строке про память, `--extract-only` —
  флаг инсталлятора одной командой, а не `install.sh`.

### Fixed

- Батарея (`battery.sh`): иконки были emoji (🔋/🔌), которых нет в
  JetBrainsMono Nerd Font — на waybar они отрисовывались □. Заменены на
  глифы Nerd Font (коды проверены по cmap шрифта): батарея / с «!» (заряд
  ≤ 20%) / с молнией (заряжается) / с «?» (неизвестный статус); статус в
  tooltip переведён на русский. Попутно исправлен escape `$'\uf0080'`:
  bash читает в нём только четыре hex-цифры, теперь `$'\U000f0080'`.
- waybar `config`: у `custom/battery` стоял `tooltip: false`, из-за чего
  tooltip из скрипта никогда не показывался — флаг убран.

## [1.2.2] - 2026-12-23

### Fixed

- Кнопка «▣»: анимация выгрузки не показывалась — состояние `unloading`
  ставилось **после** блокирующего вызова `model.sh unload` (сервер
  отвечал за ~0.7 с, кадров анимации не оставалось). Теперь состояние
  ставится до запроса — как в ветке загрузки; при отказе (например,
  409 — модель занята генерацией) состояние сразу возвращается в `idle`.

### Added

- `CHANGELOG.md` — этот файл: история изменений с v1.0.0.
- README: раздел «Версионирование» (SemVer-политика).

## [1.2.1] - 2026-12-23

### Added

- Кнопка «▣»: анимации загрузки/выгрузки через обёртку
  `opencode-button.sh` — спиннер «|/-\», янтарный (загрузка) и
  приглушённо-красный (выгрузка), тултип состояния, файлы состояний в
  `$XDG_RUNTIME_DIR/opencode-button`; `$mod+o` тоже через обёртку.
  Если стоит `model.sh.stub` — работает без анимаций.

## [1.2.0] - 2026-12-23

### Added

- Установщик: флаг `--with-discord`; автопоиск Vesktop
  (pacman → paru/yay → flatpak); фикс NVIDIA только при наличии карты;
  определение systemd (`/run/systemd/system`) с подсказками для
  runit/openrc/s6; автообход старого waybar (<0.15) через
  `scripts/waybar-legacy.sh`; финальная проверка конфига `sway -C`.
- Тест установщика в песочнице bwrap (`scripts/test-install.sh`).

### Fixed

- fisher: проверка через `type -q fisher`; бэкап и восстановление
  `fish_plugins` при офлайне.

### Changed

- README и доки — под обновлённый установщик.

## [1.1.1] - 2026-12-23

### Added

- `model.sh.stub` — заглушка кнопки «▣» для установок без локального
  `model.sh`: `install.sh` ставит её автоматически — кнопка показывает
  «не настроен» и не падает (без анимаций).

### Changed

- README: установка и другие дистрибутивы наверх; добавлены «▣» и
  `$mod+o`.
- CI: shellcheck для стаба.

## [1.1.0] - 2026-12-23

### Added

- Кнопка «▣» OpenCode на верхней панели: статус локальной модели через
  API, ЛКМ — загрузить модель и запустить OpenCode, ПКМ — выгрузить;
  `$mod+o` → `model.sh`; `install.sh`: opencode v2.

### Fixed

- `media.sh`: падение `prop()` (второй `.unpack()` на уже развёрнутом
  Variant) и пустые иконки play/pause (потерянные PUA-глифы).

### Changed

- waybar: подсказки убраны со всех кнопок, кроме звука и OpenCode;
  «▣» левее громкости, жирный шрифт; убран дубль «|» (батареи нет на
  десктопе).

## [1.0.9] - 2026-12-20

### Added

- `settings-menu`: переключатель автоблокировки экрана.

## [1.0.8] - 2026-12-18

### Changed

- Waydroid: fullscreen; fontconfig: Segoe UI → Selawik.

## [1.0.7] - 2026-12-14

### Added

- README: скриншот рабочего стола (`docs/images/desktop.png`).

## [1.0.6] - 2026-12-14

### Added

- Блокировка экрана: swayidle + swaylock (`idle.sh`; отключается файлом
  `~/.config/sway/no-idle.conf`).
- waybar: модуль батареи (`battery.sh`, скрывается на десктопе) и
  заголовок активного окна.
- `docs/keybindings.md` — таблица хоткеев.

## [1.0.5] - 2026-12-14

### Changed

- Переименование репозитория (sway-cachyos-rice → sway-rice-dotfiles):
  обновлены все ссылки.

## [1.0.4] - 2026-12-14

### Changed

- README: совет обращаться к ИИ-ассистенту для установки на другие
  дистрибутивы.

## [1.0.3] - 2026-12-14

### Changed

- Шрифты: voidstrap → Selawik; удалён неиспользуемый Inter.

## [1.0.2] - 2026-12-14

### Added

- `docs/install-other-distros.md` — инструкция для новичков по установке
  на другие дистрибутивы.

## [1.0.1] - 2026-12-14

### Changed

- Мониторы: убраны привязки к конкретным моделям — авто-режим + локальный
  `config.local`.

## [1.0.0] - 2026-12-14

Первый релиз.

### Added

- Рабочий стол Wayland (sway): конфиг, хоткеи, автозапуск.
- Панели waybar (верхняя и нижняя).
- fish: powerline-промпт + fastfetch.
- Установщик `install.sh` (Arch/CachyOS).
- Фикс NVIDIA: `scripts/fix-sway-nvidia.sh`, `SWAY_UNSUPPORTED_GPU`.
- Сборка релизов: `scripts/make-release.sh` (gzip-полезная нагрузка
  инсталлятора — файл вдвое меньше).

[Unreleased]: https://github.com/sqwuzze/sway-rice-dotfiles/compare/v1.2.2...HEAD
[1.2.2]: https://github.com/sqwuzze/sway-rice-dotfiles/releases/tag/v1.2.2
[1.2.1]: https://github.com/sqwuzze/sway-rice-dotfiles/releases/tag/v1.2.1
[1.2.0]: https://github.com/sqwuzze/sway-rice-dotfiles/releases/tag/v1.2.0
[1.1.1]: https://github.com/sqwuzze/sway-rice-dotfiles/releases/tag/v1.1.1
[1.1.0]: https://github.com/sqwuzze/sway-rice-dotfiles/releases/tag/v1.1.0
[1.0.9]: https://github.com/sqwuzze/sway-rice-dotfiles/releases/tag/v1.0.9
[1.0.8]: https://github.com/sqwuzze/sway-rice-dotfiles/releases/tag/v1.0.8
[1.0.7]: https://github.com/sqwuzze/sway-rice-dotfiles/releases/tag/v1.0.7
[1.0.6]: https://github.com/sqwuzze/sway-rice-dotfiles/releases/tag/v1.0.6
[1.0.5]: https://github.com/sqwuzze/sway-rice-dotfiles/releases/tag/v1.0.5
[1.0.4]: https://github.com/sqwuzze/sway-rice-dotfiles/releases/tag/v1.0.4
[1.0.3]: https://github.com/sqwuzze/sway-rice-dotfiles/releases/tag/v1.0.3
[1.0.2]: https://github.com/sqwuzze/sway-rice-dotfiles/releases/tag/v1.0.2
[1.0.1]: https://github.com/sqwuzze/sway-rice-dotfiles/releases/tag/v1.0.1
[1.0.0]: https://github.com/sqwuzze/sway-rice-dotfiles/releases/tag/v1.0.0

---

> CHANGELOG составлен с помощью Claude Code/OpenCode (см. «Об авторстве» в README).
