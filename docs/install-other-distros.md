# Установка на другие дистрибутивы — инструкция для новичков

> Документ написан с помощью Claude Code (модель: unsloth/Qwen4-35B-A3B-GGUF, UD-Q4_K_M).

`install.sh` работает **только на Arch/CachyOS** (проверяет `pacman` и выходит
с ошибкой). На других дистрибутивах порядок тот же, но всё вручную. Ниже —
шаги по порядку: **репозиторий → пакеты → шрифт → конфиги → сервисы →
NVIDIA (если нужно) → первый запуск**.

**Ничего из этого не тестировалось** вне Arch/CachyOS (см. дисклеймер в
README). Имена пакетов могут отличаться в вашей версии системы: если пакет из
команды «не найден» — уберите его из команды, установите остальное, а точное
имя потом поищите через `apt search <имя>` / `dnf search <имя>` /
`zypper search <имя>`.

---

## Шаг 0 — получить репозиторий

```bash
git clone https://github.com/sqwuzze/sway-rice-dotfiles ~/dotfiles
cd ~/dotfiles
```

Если git не установлен: `sudo apt install git` / `sudo dnf install git` /
`sudo zypper install git`. Альтернатива без git — скачать ZIP с главной
страницы репозитория (кнопка *Code → Download ZIP*) и распаковать в `~/dotfiles`.

---

## Шаг 1 — пакеты

### Ubuntu / Debian / Linux Mint

```bash
sudo apt update
sudo apt install \
    sway waybar mako wofi fuzzel foot \
    wl-clipboard cliphist grim slurp \
    brightnessctl wlr-randr wdisplays \
    swaylock swayidle \
    pipewire pipewire-alsa pipewire-pulse wireplumber \
    networkmanager network-manager-gnome bluez \
    xdg-desktop-portal xdg-desktop-portal-wlr xwayland \
    python3-gi \
    fonts-noto fonts-noto-cjk fonts-noto-color-emoji \
    nautilus btop pulsemixer git unzip zip \
    fish fastfetch
```

Пояснения к блоку:

- `sway` — сам рабочий стол; `waybar` — панели; `mako` — уведомления;
  `wofi`/`fuzzel` — лаунчеры; `foot` — терминал;
- `wl-clipboard` + `cliphist` — буфер обмена и его история (`$mod+Shift+v`);
  `grim` + `slurp` — скриншоты (`Print`);
- `swaylock` + `swayidle` — блокировка экрана и сон: автоблокировка через
  5 минут простоя (`$mod+Shift+x` — блокировка вручную). Отключить
  автоблокировку: `touch ~/.config/sway/no-idle.conf`;
- `wlr-randr`, `wdisplays`, `brightnessctl` — режимы/поворот монитора и
  подсветка (центр настроек `$mod+F2`);
- стек `pipewire*` — звук; `networkmanager` + `network-manager-gnome` — иконка
  сети на панели (именно `network-manager-gnome` даёт `nm-applet`);
- `xdg-desktop-portal*` + `xwayland` — шеринг экрана и старые X-приложения;
- `python3-gi` — нужен медиа-модулю waybar (работает через D-Bus, playerctl
  не требуется);
- `fish` + `fastfetch` — оболочка с зелёным промптом и «логотипом» при
  старте. В `install.sh` их нет, потому что на CachyOS они уже стоят — вам
  их нужно поставить явно;
- на старых Ubuntu/Debian каких-то пакетов может не быть (например,
  `cliphist`, `wdisplays`, `fuzzel`) — ищите через `apt search`. Без них
  рабочий стол работает, но часть горячих клавиш будет молча ничего делать;
- **swaynag** — окна подтверждения («Выключить?», `$mod+Shift+e`, кнопки
  питания waybar). На Arch он входит в пакет `sway`. Проверьте
  `command -v swaynag`; если нет — поищите пакет (`apt search swaynag`).
  Без swaynag выход из sway и кнопки питания не сработают.

### Fedora

```bash
sudo dnf install \
    sway waybar mako wofi fuzzel foot \
    wl-clipboard cliphist grim slurp \
    brightnessctl wlr-randr wdisplays \
    swaylock swayidle \
    pipewire pipewire-alsa pipewire-pulse wireplumber \
    NetworkManager network-manager-applet bluez \
    xdg-desktop-portal xdg-desktop-portal-wlr xorg-x11-server-Xwayland \
    python3-gobject \
    google-noto-sans-fonts \
    nautilus btop git unzip zip \
    fish fastfetch
```

Пояснения:

- CJK- и emoji-шрифты: точные имена зависят от версии Fedora —
  `dnf search noto` (что-то вида `google-noto-sans-cjk-fonts`,
  `google-noto-emoji-color-fonts`);
- `pulsemixer` в официальных репозиториях Fedora нет: либо одиночный
  Python-файл с [GitHub](https://github.com/GeorgeFilipkin/pulsemixer), либо
  пропустите — waybar работает, только правый клик по громкости
  (`foot -e pulsemixer`) ничего не откроет;
- `swaynag` — см. пояснение выше: `command -v swaynag`, если нет —
  `dnf search swaynag`;
- на старых Fedora части пакетов может не быть — `dnf search <имя>`.

### openSUSE (Tumbleweed / Leap)

Честно: экосистема sway не полностью покрыта официальными репозиториями
openSUSE. Базовые пакеты, скорее всего, есть; остальное ищите на
software.opensuse.org (OBS):

```bash
sudo zypper search sway waybar mako wofi fuzzel foot cliphist grim slurp \
    wl-clipboard wlr-randr pipewire wireplumber networkmanager
# установленное и найденное — ставьте точными именами:
sudo zypper install <имя1> <имя2> ...
```

Шаги 2–6 (шрифт, конфиги, сервисы, NVIDIA, запуск) — одинаковы для всех
дистрибутивов. Поддержки и тестирования на openSUSE нет.

### Прочие дистрибутивы (Gentoo, NixOS, Void, Alpine, …)

Принцип тот же: список `PKGS` в `install.sh` — справочник имён (во многих
дистрибутивах названия совпадают с Arch-овскими). Конфиги копируются вручную
(шаг 3), сервисы — через `systemctl` (шаг 4), если в дистрибутиве systemd.
NixOS со своей декларативной моделью пакетов — отдельная история, за пределы
этой инструкции она не выходит. Используете — на свой страх и риск.

---

## Шаг 2 — шрифт JetBrains Mono Nerd Font (иконки панелей)

Без него иконки waybar отображаются как □ и ?. В репозиториях Ubuntu/Debian/
Fedora этого шрифта нет (на Arch — пакет `ttf-jetbrains-mono-nerd`),
поэтому ставим вручную — одинаково на любом дистрибутиве:

```bash
mkdir -p ~/.local/share/fonts
cd /tmp
curl -LO https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz
tar -xf JetBrainsMono.tar.xz -C ~/.local/share/fonts
rm JetBrainsMono.tar.xz
fc-cache -f ~/.local/share/fonts
```

Шрифт Selawik из репозитория подключится на шаге 3 — его скачивать не
нужно, он уже в `fonts/`.

---

## Шаг 3 — конфиги

Ровно то, что делает `install.sh`, только вручную. Симлинки удобнее (правки
в `~/dotfiles` сразу видны системе), но подойдёт и обычное копирование —
замените `ln -sfn` на `cp -r` (для fish и так используется копия):

```bash
cd ~/dotfiles

# конфиги: бэкап существующих + симлинки каталогов
for cfg in sway waybar mako wofi fuzzel fontconfig; do
    if [ -e ~/.config/$cfg ] && [ ! -L ~/.config/$cfg ]; then
        mv ~/.config/$cfg ~/.config/$cfg.bak-$(date +%Y%m%d-%H%M%S)
    fi
    ln -sfn ~/dotfiles/.config/$cfg ~/.config/$cfg
done

# fish — пофайлово: в ~/.config/fish живут плагины fisher/nvm
# и история шелла, подменять весь каталог нельзя
mkdir -p ~/.config/fish/functions
for f in config.fish colors.fish fish_plugins functions/fish_prompt.fish functions/unimatrix.fish; do
    install -Dm644 ~/dotfiles/.config/fish/$f ~/.config/fish/$f
done

# скрипт настроек и шрифты
mkdir -p ~/.local/bin ~/.local/share/fonts
ln -sfn ~/dotfiles/bin/settings-menu ~/.local/bin/settings-menu
ln -sfn ~/dotfiles/fonts/selawik ~/.local/share/fonts/selawik
fc-cache -f ~/.local/share/fonts
```

Что здесь происходит:

1. **первый цикл** — для каждого каталога конфига: если в `~/.config` уже есть
   своя версия (и это не симлинк) — она сохраняется рядом с суффиксом
   `.bak-дата`, на её место ставится симлинк на репозиторий;
2. **второй цикл** — fish-конфиги копируются обычными файлами (комментарий
   в блоке объясняет, почему пофайлово);
3. **третий блок** — `settings-menu` становится доступен как команда откуда
   угодно, шрифт Selawik подключается к системным.

---

## Шаг 4 — сервисы

```bash
sudo systemctl enable --now NetworkManager bluetooth
systemctl --user enable --now pipewire pipewire-pulse wireplumber
```

На десктопных дистрибутивах они обычно уже включены — команда идемпотентна,
повторный запуск не вредит. Если в дистрибутиве нет systemd (Alpine, Void с
runit, Gentoo с OpenRC) — пропустите шаг и включайте сеть/звук инструментами
своего дистрибутива.

---

## Шаг 5 — NVIDIA (если проприетарный драйвер)

sway 1.12+ при драйвере `nvidia-drm` показывает ошибку «Proprietary GPU
drivers are not supported». Сам рабочий стол при этом работает нормально;
ошибку можно отключить навсегда. Из папки репозитория (один раз спросит
пароль sudo):

```bash
./scripts/fix-sway-nvidia.sh
```

Скрипт идемпотентно добавляет `SWAY_UNSUPPORTED_GPU=true` в
`/etc/environment` — файл читает PAM, так что работает на любом дистрибутиве
с PAM (Ubuntu, Debian, Fedora, openSUSE, …). После — выйдите из сессии и
войдите снова (или перезагрузитесь).

Замечания:

- на sway **старше 1.12** (например, Ubuntu 24.04 со sway 1.9) ошибки нет
  вообще — шаг можно пропустить;
- разовая альтернатива без правки системы — запуск `sway --unsupported-gpu`;
- скрипт не трогает ядро и модули: убедитесь, что у вас включён
  `nvidia-drm.modeset=1` (на современных дистрибутивах с проприетарным
  драйвером он включён по умолчанию).

---

## Шаг 6 — первый запуск

1. Сохраните всё и перейдите в консоль: **Ctrl+Alt+F2** (или F3–F6).
   Войдите именем пользователя и паролем.
2. Введите `sway` и нажмите Enter. Если что-то не так — sway напечатает
   ошибку прямо в этот терминал: обычно она говорит, чего именно не хватает.
3. Должно появиться: обои, верхняя панель (часы, воркспейсы, громкость,
   кнопка питания), нижняя панель (тасклист, RAM/VRAM, трей).
4. Проверьте горячие клавиши (**$mod** — это клавиша Super/Win):
   - `$mod+Return` — терминал (foot);
   - `$mod+d` — лаунчер программ (wofi);
   - `$mod+F2` — центр настроек (монитор, громкость и т.д.);
   - `$mod+Shift+x` — блокировка экрана (swaylock);
   - `$mod+Shift+v` — история буфера обмена;
   - `Print` — скриншот;
   - `$mod+Shift+e` — выход из sway (нужен swaynag, см. шаг 1).
5. Монитор: sway сам берёт предпочтительный режим каждого выхода —
   привязок к конкретным моделям в конфигах нет. Если режим/частота/поворот
   неподходящие: на живой сессии — `$mod+F2` → «Монитор» (до перезагрузки),
   постоянно — создайте `~/.config/sway/config.local` (пример — в README,
   раздел «Кастомизация»; файл не попадает в git).

Автозапуск sway при включении компьютера — отдельная тема (дисплей-менеджер:
greetd и т.п.), в эту инструкцию не входит.

---

## Что может не работать на «старых» дистрибутивах

- **waybar старше 0.15** (например, в Ubuntu 24.04 — 0.9.24): в конфигах
  используются drawer-группы (`group/power-drawer`, `group/tray-drawer`) —
  старый waybar их не понимает, и панель, скорее всего, не запустится.
  Проверить: запустите `waybar` в терминале и прочитайте ошибку. Варианты:
    1. поставить свежий waybar (собрать из исходников или взять более
       новый дистрибутив);
    2. запустить обходной путь из репозитория — `./scripts/waybar-legacy.sh`
       (нужны только bash и python3). Скрипт разворачивает drawer-группы в
       обычные списки модулей, пишет упрощённый конфиг в
       `~/.config/waybar/config.legacy` (оригинальный конфиг не трогает) и
       идемпотентно дописывает в `~/.config/sway/config.local` перебивку
       запуска — sway стартует со старым waybar на упрощённом конфиге.
       Тот же скрипт `install.sh` на Arch/CachyOS запускает сам, если
       waybar старше 0.15. Откат (после обновления waybar до 0.15+): убери
       строки с `config.legacy` из `~/.config/sway/config.local` и удали
       `~/.config/waybar/config.legacy`;
    3. вручную: в `~/.config/waybar/config` убрать `"group/power-drawer"`
       из `modules-right` верхней панели и добавить его модули напрямую:
       `"custom/settings"`, `"custom/shutdown"`, `"custom/reboot"`,
       `"custom/logout"`; для нижней панели убрать `"group/tray-drawer"`
       и добавить `"tray"`. Описания этих модулей уже есть в том же файле —
       добавить нужно только упоминания в списках.
- **отсутствующие пакеты** на старых системах (`cliphist`, `wdisplays`,
  `fuzzel` в старых Debian/Ubuntu и т.п.) — `apt search`/`dnf search`; без
  них рабочий стол работает, отдельные горячие клавиши молчат.
- **звук/Bluetooth**: на всех современных дистрибутивах пакеты PipeWire и
  BlueZ есть; на старых — проверяйте имена через поиск пакетного менеджера.
- **иконки □ и ?** — не установлен JetBrains Mono Nerd Font (шаг 2).
- **NixOS/Gentoo/Alpine и прочие** — всё вручную, поддержки нет: см.
  дисклеймер в README.

---

## Если что-то пошло не так

- запустите `sway` из консоли и прочитайте вывод — ошибка обычно прямо
  говорит, чего не хватает;
- таблица «Если что-то не работает (краткая диагностика)» в README;
- проверить конфиг sway, не применяя его:
  `sway -C -c ~/.config/sway/config; echo $?` — `0` значит «конфиг валиден».