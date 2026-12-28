# dotfiles

![CI](https://github.com/sqwuzze/sway-rice-dotfiles/actions/workflows/ci.yml/badge.svg)

Рабочий стол на **sway** (Wayland): конфиги sway, waybar, fish, mako, wofi,
fuzzel, шрифты, скрипты и установщик.

![Рабочий стол: sway, две панели waybar (верхняя и нижняя)](docs/images/desktop.png)

Среднее потребление памяти в простое: ram 1.1 ГБ | vram 0.1 ГБ.

> **⚠️ Коротко, прежде чем ставить:** это вайбкод (конфиги собраны с помощью
> ИИ), `install.sh` — только для Arch/CachyOS, никаких гарантий.
> Полностью — в разделе «Прочитай перед установкой» ниже.

---

## 🚀 Установка

**Способ 1 — одной командой (без git):** скопируйте и запустите

```bash
curl -fsSL -o dotfiles-installer.sh https://github.com/sqwuzze/sway-rice-dotfiles/releases/latest/download/dotfiles-installer.sh && bash dotfiles-installer.sh
```

Инсталлятор сам скачает-распакует репозиторий в `~/.local/share/dotfiles`
(**эту папку не удалять** — на неё симлинки конфиги) и запустит `install.sh`.
Файл инсталлятора также лежит в [последнем релизе](https://github.com/sqwuzze/sway-rice-dotfiles/releases/latest)
(кнопка *Assets*); посмотреть содержимое без установки: `--extract-only`.

**Способ 2 — git:**

```bash
git clone https://github.com/sqwuzze/sway-rice-dotfiles ~/dotfiles
cd ~/dotfiles && ./install.sh
```

**Способ 3 — архив релиза:** скачайте `dotfiles-<версия>.tar.gz` из
[релизов](https://github.com/sqwuzze/sway-rice-dotfiles/releases), распакуйте и
запустите `./install.sh` в получившейся папке.

**Способ 4 — Linux Mint / Ubuntu / Debian:** apt-установщик того же райза
(`install-mint.sh`): пакеты через apt с поштучным фолбэком, JetBrainsMono
Nerd Font для иконок waybar, bootstrap fisher, обход waybar < 0.15 через
`scripts/waybar-legacy.sh`, blacklist nouveau на гибридах с NVIDIA, opencode
официальным инсталлятором, Vesktop — по желанию (на 4 ГБ лучше без Electron):

```bash
git clone https://github.com/sqwuzze/sway-rice-dotfiles ~/dotfiles
cd ~/dotfiles && ./install-mint.sh
```

Способы 1-3 рассчитаны на Arch/CachyOS (`pacman`); на не-Arch системах —
`install-mint.sh` (best-effort, см. дисклеймер). После установки: перезайти
в сессию (или запустить `sway` из tty).

Что делает `install.sh` (флаг `--with-discord` — поставить и Discord):

1. ставит пакеты через `pacman` (sway, waybar, mako, wofi, foot, swaybg,
   wl-clipboard, cliphist, grim/slurp, PipeWire, NetworkManager, порталы,
   шрифты, fisher, fastfetch и т.д.);
2. бэкапит существующие `~/.config/<имя>` в `*.bak-<дата>` и ставит симлинки
   на файлы из репозитория;
3. копирует fish-конфиг пофайлово и обновляет fisher-плагины (при офлайне
   предупреждает и восстанавливает);
4. линкует `bin/settings-menu` в `~/.local/bin` и шрифт Selawik в
   `~/.local/share/fonts`;
5. включает `NetworkManager`, `bluetooth` и пользовательские юниты PipeWire
   (на не-systemd системах печатает команды под runit/openrc/s6);
6. если нет локального `model.sh` (скрипт кнопки «▣»), ставит заглушку —
   модуль не падает (см. сноску в «Горячих клавишах»);
7. если waybar старше 0.15 — разворачивает drawer-группы панелей в обычные
   модули (`scripts/waybar-legacy.sh`), чтобы панели запускались;
8. ставит opencode v2, Vesktop (pacman → paru/yay → flatpak) и фикс sway для
   проприетарного NVIDIA (только если карта NVIDIA есть);
9. в конце проверяет конфиг sway (`sway -C`) и печатает дальнейшие шаги.

| Приложение | Как ставится |
|---|---|
| Vesktop | автоматически: `install.sh` пробует pacman, потом paru/yay (`vesktop-bin`), потом flatpak |
| Discord  | только по флагу `./install.sh --with-discord` (тяжёлый); иначе вручную: `paru -S discord` или flatpak |
| OBS, Steam, остальное | по вкусу (вручную) |

Кнопки в waybar вызывают `vesktop` и `nautilus` — без них кнопка просто
ничего не сделает (не ошибка).

---

## Установка на другие дистрибутивы

`install.sh` работает **только на Arch/CachyOS**: он проверяет наличие
`pacman` и выходит с ошибкой, если того нет. На других дистрибутивах порядок
тот же, но вручную: **пакеты → шрифт → конфиги → сервисы → первый запуск**.

**Полная инструкция для новичков** — команды-блоки для Ubuntu/Debian, Fedora,
openSUSE, установка Nerd Font, фикс NVIDIA и первый запуск из tty — в файле
**[docs/install-other-distros.md](docs/install-other-distros.md)**.
**Ничего из этого не тестировалось** (см. «Прочитай перед установкой»).

Главный подводный камень: в конфигах используются drawer-группы — нужен
**waybar 0.15+** (в Ubuntu 24.04, например, waybar 0.9.24, и панель может не
запуститься). На других дистрибутивах обходной путь `scripts/waybar-legacy.sh`
запускается вручную (нужны только bash и python3) — см. тот же документ.

---

## ⚠️ Прочитай перед установкой

**Это вайбкод.** Все конфиги в этом репозитории собраны и отредактированы
с помощью Claude Code/OpenCode и локальной модели unsloth/Qwen4-35B-A3B-GGUF (UD-Q4_K_M),
а не написаны вручную по строке. Поэтому где-то могут быть решения, которые
автор в момент коммита до конца не понимал.

**Тестировалось только на двух дистрибутивах: Ubuntu и CachyOS.**
На другом железе и в других дистрибутивах — как повезёт: никаких гарантий,
что что-то из этого заведётся.

**Нужна помощь с установкой на свой дистрибутив?** Обратись к ИИ-ассистенту
(Claude Code, ChatGPT и т.п.) и дай ему: ссылку на репозиторий
(`https://github.com/sqwuzze/sway-rice-dotfiles`), точную версию дистрибутива
(вывод `cat /etc/os-release`) и полное объяснение задачи. Этот README и
`docs/install-other-distros.md` — базовый ориентир.

**Автор ни за что не ручается.** Запуск `install.sh` или копирование конфигов
вручную — **на свой страх и риск**:

- установщик перезаписывает существующие конфиги в `~/.config` (старые
  версии сохраняются в `*.bak-дата`, но рассчитывай только на них);
- автор не отвечает за сломанные сессии, потерянные данные и любые другие
  последствия установки;
- прочитай конфиги до установки — и сделай свою резервную копию;
- никаких гарантий, явных или подразумеваемых, нет.

### Об авторстве (AI-разметка)

Там, где текст писал ИИ, в файле стоит пометка вида:
`Написано с помощью Claude Code (модель: unsloth/Qwen4-35B-A3B-GGUF, UD-Q4_K_M)`.
Метки сейчас в: `.config/fish/*`, `README.md`, `docs/*`, `install.sh`,
`scripts/*`, блоках `.config/sway/config`, `.config/sway/idle.sh`,
`bin/settings-menu`, `.config/waybar/battery.sh`, `.editorconfig`.
Остальные файлы автор собирал сам, тоже с помощью ИИ; на все распространяется
дисклеймер выше.

---

## ⌨️ Горячие клавиши

**$mod** — клавиша Super/Win. Полная таблица (включая клики мыши по панелям
и спецклавиши) — **[docs/keybindings.md](docs/keybindings.md)**.

| Клавиши | Действие |
|---|---|
| `$mod+Return` | Терминал (foot) |
| `$mod+d` | Лаунчер программ (wofi) |
| `$mod+F2` | Центр настроек (монитор, громкость и т.д.) |
| `$mod+Shift+x` | Заблокировать экран (swaylock) |
| `$mod+Shift+c` / `$mod+Shift+e` | Перечитать конфиг / выход из sway |
| `$mod+1`…`$mod+0` | Воркспейсы 1–10 (с `Shift` — перенести окно) |
| `$mod+h/j/k/l` | Фокус (с `Shift` — переместить окно) |
| `$mod+f` / `$mod+Shift+space` | Полноэкранный режим / плавающий режим |
| `$mod+o`* | Загрузить модель и запустить OpenCode* |
| `Print` | Скриншот в буфер обмена |
| `$mod+Shift+v` | История буфера обмена |
| `$mod+r` | Режим изменения размера |

\* `$mod+o` и кнопка «▣» на панели работают через обёртку
`opencode-button.sh` и локальный скрипт `model.sh` (Unsloth API, ключ и
параметры модели) — последний в репозиторий не входит; пока модель
загружается/выгружается, кнопка анимируется. Если `model.sh` нет,
`install.sh` ставит заглушку (`model.sh.stub`): кнопка показывает приглушённый
«▣», по клику объясняет, что не настроена, и не падает.

---

## Что внутри

| Путь | Что это |
|---|---|
| `.config/sway/config` | конфиг sway: хоткеи (таблица выше), воркспейсы 1–10, отступы/рамки, автозапуск (waybar, mako, nm-applet, история буфера, блокировка экрана); привязок к мониторам нет — режимы/поворот задаются на живой сессии (`$mod+F2`) или в локальном `config.local` (см. «Кастомизация») |
| `.config/sway/screenshot.sh`, `clipboard.sh` | скриншот всего экрана в буфер обмена (grim + wl-copy) и история буфера (wofi-dmenu + cliphist) |
| `.config/sway/idle.sh` | блокировка экрана и сон: swayidle (блокировка через 5 мин, мониторы гаснут через 10 мин); отключается файлом `~/.config/sway/no-idle.conf` |
| `.config/sway/wallpaper.png` | обои (ставятся через `output * bg`) |
| `.config/waybar/config`, `style.css` | две панели: верхняя (часы, раскладка, воркспейсы, медиа, батарея*, громкость, кнопка «▣» OpenCode, заголовок окна по центру, drawer с питанием) и нижняя (тасклист, RAM/VRAM, трей в drawer). *Модуль батареи на десктопе скрывается (`exec-if`) |
| `.config/waybar/media.sh` | индикатор медиа через MPRIS (D-Bus, python Gio) — playerctl не нужен |
| `.config/waybar/battery.sh` | модуль батареи: JSON (иконка + заряд, tooltip, класс цвета). Иконки — глифы JetBrainsMono Nerd Font, не emoji (в шрифте их нет) |
| `.config/waybar/ram.sh`, `vram.sh`, `spinner.sh` | модули RAM, VRAM (через `nvidia-smi`) и спиннер нижней панели |
| `.config/waybar/opencode-button.sh` | обёртка кнопки «▣»: потоковый статус для waybar (кадры) + анимации загрузки/выгрузки (состояние в `$XDG_RUNTIME_DIR`) |
| `.config/waybar/model.sh.stub` | заглушка кнопки «▣» на случай отсутствия локального `model.sh` |
| `.config/fish/` | конфиг fish: зелёный powerline-промпт CachyOS + fastfetch при старте |
| `.config/fish/colors.fish` | палитра промпта — четыре цвета из логотипа CachyOS |
| `.config/fish/functions/fish_prompt.fish` | сам промпт: две строки, powerline-сегменты, значок CachyOS |
| `.config/fish/functions/unimatrix.fish` | пасхалка: «матричный дождь» (команда ставится отдельно) |
| `.config/fish/fish_plugins` | плагины через fisher (`nvm.fish`, `fisher`) |
| `.config/mako/config` | уведомления |
| `.config/wofi/`, `.config/fuzzel/` | лаунчеры |
| `.config/fontconfig/conf.d/60-selawik-segoe.conf` | подмена Segoe UI на Selawik (правило fontconfig) |
| `fonts/selawik/` | Selawik (все начертания) — открытый аналог Segoe UI |
| `bin/settings-menu` | TUI-центр настроек: монитор (режим, герцовка, поворот), громкость и т.д. |
| `docs/screenshare-flip-fix.md` | фикс перевёрнутого экрана при шеринге на повёрнутом мониторе |
| `docs/install-other-distros.md` | инструкция для дистрибутивов кроме Arch/CachyOS |
| `docs/keybindings.md` | полная таблица горячих клавиш |
| `docs/images/desktop.png` | скриншот рабочего стола для этого README |
| `install.sh` | установщик (см. выше) |
| `scripts/fix-sway-nvidia.sh` | добавляет `SWAY_UNSUPPORTED_GPU=true` в `/etc/environment`, чтобы sway 1.12+ не ругался на проприетарный драйвер NVIDIA; идемпотентен |
| `scripts/make-release.sh` | сборка артефактов релиза из тега: tar.gz + само-распаковывающийся installer |

---

## Обновление

```bash
cd ~/dotfiles && git pull
# проверить конфиг sway, не применяя его:
sway -C -c ~/.config/sway/config; echo "exit: $?"   # 0 = конфиг валиден
# перечитать конфиг sway: $mod+Shift+c; перезапустить waybar: pkill waybar
```

`sway -C` — официальный валидатор конфига. На NVIDIA даже у валидного конфига
печатается ERROR-строка «Proprietary Nvidia drivers are in use» — смотрим на
**код возврата**, а не на строки. Если валидатор ругается — сначала поправь
конфиг, потом reload.

После изменений fish-конфигов: снова запусти `./install.sh` (он копирует файлы)
или скопируй вручную, затем `exec fish` или новое окно терминала.

---

## Кастомизация

- **Цвета промпта** — `.config/fish/colors.fish`: четыре переменные
  (hex без `#`), вся палитра от туда.
- **Строение промпта** — `.config/fish/functions/fish_prompt.fish`.
- **Панели** — `.config/waybar/config` (JSON): модули, drawer-группы,
  разделители; внешний вид — `style.css`.
- **Хоткеи** — `.config/sway/config`, блок «Key bindings» (полная таблица —
  `docs/keybindings.md`).
- **Блокировка экрана** — автозапуск через `.config/sway/idle.sh`
  (swayidle + swaylock). Отключить автоматику: `touch ~/.config/sway/no-idle.conf`
  и `$mod+Shift+c`. Ручная блокировка работает всегда: `$mod+Shift+x`.
- **Монитор** — привязок к конкретным моделям в репозитории нет: sway сам
  берёт предпочтительный режим каждого выхода. Режим/частоту/поворот меняй
  на живой сессии — `$mod+F2` → «Монитор» (или `wlr-randr` вручную). Чтобы
  настройка держалась после перезагрузки, создай `~/.config/sway/config.local`
  (подключается в конце конфига sway, в git не попадает):

  ```
  output <имя> mode 1920x1080@120Hz
  exec_always wlr-randr --output <имя> --transform 180
  ```

  Имена выходов — `swaymsg -t get_outputs` или `wlr-randr`.
- **Пути** — нигде нет hardcoded-путей вида `/home/<имя>`: всё через `$HOME`
  и `~`, после клонирования ничего править не нужно.
- **fish — это копия, а не симлинк**: в `~/.config/fish` живут плагины
  fisher/nvm и история шелла, подменять весь каталог нельзя.

---

## Известные нюансы

- **Поворот монитора** — для физически перевёрнутого монитора настройка
  держится в `~/.config/sway/config.local` (после перезагрузки) или через
  `$mod+F2` → «Монитор» (до перезагрузки); см. «Кастомизация».
- **Шеринг экрана на повёрнутом дисплее**: wlr-screencopy не переносит
  поворот, Electron игнорирует `SPA_META_VideoTransform` — при шеринге
  картинка будет перевёрнута. Подробно: `docs/screenshare-flip-fix.md`.
- **NVIDIA**: проприетарный драйвер официально не поддерживается sway. Если
  система ругается — разово `sway --unsupported-gpu`, а навсегда —
  `scripts/fix-sway-nvidia.sh`. Модуль `vram.sh` использует `nvidia-smi`
  (пакет `nvidia-utils`).
- **Окружение systemd** импортируется инлайн в конфиге sway
  (`import-environment` + `dbus-update-activation-environment`) — нужно для
  порталов и шеринга экрана.
- **waybar 0.15+**: drawer-группы и кастомные модули используются как в
  репозитории; при смене версии конфиг может потребовать правок.

---

## Если что-то не работает (краткая диагностика)

| Симптом | Что проверить |
|---|---|
| sway не стартует из tty | на NVIDIA: `sway --unsupported-gpu`; смотреть вывод в терминале |
| `sway -C` ругается, а sway при этом работает | валидатор может быть строже рантайма; почини конфиг, чтобы валидатор проходил |
| waybar не запускается / панель пустая | запустить `waybar` в терминале — напечатает ошибку; drawer-модули требуют waybar 0.15+ |
| вместо иконок □ и вопросики | не установлен JetBrains Mono Nerd Font (как поставить — `docs/install-other-distros.md`, шаг 2) |
| `$mod+Shift+v` не открывает историю буфера | установлены ли `wl-clipboard`/`cliphist`; работает ли автозапуск `wl-paste --watch cliphist store` |
| `Print` не делает скриншот | установлен ли `grim`; есть ли `~/.config/sway/screenshot.sh` и бит +x |
| `$mod+Shift+x` не блокирует экран | установлен ли `swaylock`; для автоблокировки нужны `swayidle` и отсутствие `~/.config/sway/no-idle.conf` |
| fastfetch не появляется | он только в интерактивном fish: `if status is-interactive` в `config.fish` |
| промпт сломался после обновления | снова запустить `./install.sh` — fish-файлы копируются пофайлово |
| поворот/частота монитора не применились | проверить `wlr-randr`; постоянные настройки — в `config.local`, живые — `$mod+F2` |
| кнопки Vesktop/Проводник молчат | это нормально без `vesktop`/`nautilus` — см. «Установка» |
| кнопка «▣» тусклая / «model.sh не настроен» | это нормально без локального `model.sh` — стоит заглушка (см. сноску в «Горячих клавишах») |

---

## Где тестировалось

- **CachyOS** (Arch-based) — основной стенд: sway 1.12, waybar 0.15+,
  NVIDIA RTX 5070 Ti.
- **Ubuntu** — историческая родина конфигов; текущий `install.sh` — только
  pacman, для остальных дистрибутивов см. «Установка на другие дистрибутивы».

Другие дистрибутивы и железо **не тестировались**. См. «Прочитай перед установкой».

---

## Версионирование

Проект следует [семантическому версионированию](https://semver.org/lang/ru/):
MAJOR — ломающие изменения, MINOR — обратно совместимая функциональность,
PATCH — исправления ошибок. Номера версий — git-теги `v*`, у каждого тега —
GitHub-релиз с артефактами (`dotfiles-<версия>.tar.gz` и
`dotfiles-installer.sh`; см. `scripts/make-release.sh`). Полная история —
[CHANGELOG.md](CHANGELOG.md).

---

## Лицензия

MIT — см. [LICENSE](LICENSE).

---

> README написан с помощью Claude Code (модель: unsloth/Qwen4-35B-A3B-GGUF, UD-Q4_K_M).
