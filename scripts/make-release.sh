#!/usr/bin/env bash
# make-release.sh — собрать артефакты GitHub-релиза из помеченного тега.
#
# Артефакты (в dist/):
#   - dotfiles-<версия>.tar.gz  — чистый архив репозитория (без .git)
#                                 для ручной установки;
#   - dotfiles-installer.sh     — само-распаковывающийся установщик: имя
#                                 БЕЗ версии, чтобы one-liner из README
#                                 (releases/latest/download/...) работал
#                                 для каждого нового релиза.
#
# Использование:
#   1. закоммитить и запушить изменения;
#   2. git tag v1.0.0 && git push origin v1.0.0;
#   3. ./scripts/make-release.sh v1.0.0;
#   4. создать релиз на GitHub с этими артефактами (страница Release или API).
#
# Написано с помощью Claude Code (модель: unsloth/Qwen4-35B-A3B-GGUF, UD-Q4_K_M)
set -euo pipefail

REPO="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
VERSION="${1:?Использование: make-release.sh <версия> (например v1.0.0)}"
OUT="$REPO/dist"

if ! git -C "$REPO" rev-parse -q --verify "refs/tags/$VERSION" >/dev/null; then
    echo "!! Тег $VERSION не найден." >&2
    echo "   Сначала: git tag $VERSION && git push origin $VERSION" >&2
    exit 1
fi

mkdir -p "$OUT"
TARBALL="$OUT/dotfiles-$VERSION.tar.gz"
INSTALLER="$OUT/dotfiles-installer.sh"

echo "==> Собираю $TARBALL"
git -C "$REPO" archive --format=tar.gz --prefix="dotfiles-${VERSION#v}/" \
    -o "$TARBALL" "refs/tags/$VERSION"

echo "==> Собираю $INSTALLER"
{
    cat <<'HEADER'
#!/usr/bin/env bash
# dotfiles-installer.sh — само-распаковывающийся установщик dotfiles.
#
# Распаковывает репозиторий в ~/.local/share/dotfiles (или в
# $DOTFILES_INSTALL_DIR) и запускает install.sh. Эту папку НЕ удалять:
# install.sh ставит симлинки на неё (~/.config/*, ~/.local/bin, шрифты).
#
# Запуск:            bash dotfiles-installer.sh
# Только распаковка: bash dotfiles-installer.sh --extract-only
# Остальные аргументы (например --with-discord) пробрасываются в install.sh.
#
# Архив репозитория приложен ниже строки __DOTFILES_PAYLOAD__ (base64, gzip).
# Файл не редактировать — правка сломает полезную нагрузку.
# Не запускать через curl | bash: только скачать файл и запустить.
#
# Написано с помощью Claude Code (модель: unsloth/Qwen4-35B-A3B-GGUF, UD-Q4_K_M)
set -euo pipefail

TARGET="${DOTFILES_INSTALL_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/dotfiles}"
EXTRACT_ONLY=0
if [ "${1:-}" = "--extract-only" ]; then
    EXTRACT_ONLY=1
fi

echo "==> Распаковываю в $TARGET"
mkdir -p "$TARGET"
sed -n '/^__DOTFILES_PAYLOAD__$/,$p' "$0" | tail -n +2 | base64 -d | tar -xz -C "$TARGET"

if [ "$EXTRACT_ONLY" -eq 1 ]; then
    echo "==> Готово (только распаковка): $TARGET"
    exit 0
fi

echo "==> Запускаю install.sh"
cd "$TARGET"
exec ./install.sh "$@"
__DOTFILES_PAYLOAD__
HEADER
    git -C "$REPO" archive --format=tar.gz "refs/tags/$VERSION" | base64
} > "$INSTALLER"
chmod +x "$INSTALLER"

echo "==> Готово:"
ls -lh "$TARBALL" "$INSTALLER"