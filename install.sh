#!/usr/bin/env bash
set -euo pipefail

PROJECT_NAME="Neon Precinct"
PROJECT_SLUG="neon-precinct"
APP_DIR="$PWD/app"
DIST_DIR="$APP_DIR/dist"
BIN_DIR="$HOME/.local/bin"
DESKTOP_DIR="$HOME/.local/share/applications"
ICON_DIR="$HOME/.local/share/icons"

if [ ! -f "$APP_DIR/package.json" ]; then
  echo "Не найден $APP_DIR/package.json"
  echo "Запускай install.sh из корня репозитория."
  exit 1
fi

echo "==> Ставлю системные зависимости"
sudo apt-get update
sudo apt-get install -y \
  curl wget ca-certificates python3 imagemagick xz-utils file \
  libgtk-3-0 libnotify4 libnss3 libxss1 libxtst6 xdg-utils libatspi2.0-0 \
  libdrm2 libgbm1 libasound2t64 || sudo apt-get install -y \
  curl wget ca-certificates python3 imagemagick xz-utils file \
  libgtk-3-0 libnotify4 libnss3 libxss1 libxtst6 xdg-utils libatspi2.0-0 \
  libdrm2 libgbm1 libasound2

echo "==> Ставлю Node.js LTS, если не установлен"
if ! command -v node >/dev/null 2>&1; then
  curl -fsSL https://deb.nodesource.com/setup_lts.x | sudo -E bash -
  sudo apt-get install -y nodejs
fi

mkdir -p "$BIN_DIR" "$DESKTOP_DIR" "$ICON_DIR"

echo "==> Устанавливаю npm-зависимости"
cd "$APP_DIR"
npm install

echo "==> Собираю Linux-версию"
npm run build-linux

APP_RUNNER="$(find "$DIST_DIR" -type f \( -name "Neon Precinct" -o -name "neon-precinct" \) | grep 'linux' | head -n 1 || true)"
APPIMAGE_FILE="$(find "$DIST_DIR" -maxdepth 2 -type f -name '*.AppImage' | head -n 1 || true)"

if [ -z "$APP_RUNNER" ]; then
  echo "Не найден исполняемый файл после сборки."
  exit 1
fi

chmod +x "$APP_RUNNER"
[ -n "$APPIMAGE_FILE" ] && chmod +x "$APPIMAGE_FILE"

if [ -f "$APP_DIR/build/icon.png" ]; then
  cp "$APP_DIR/build/icon.png" "$ICON_DIR/$PROJECT_SLUG.png"
fi

cat > "$BIN_DIR/$PROJECT_SLUG" <<SH
#!/usr/bin/env bash
exec "$APP_RUNNER" "\$@"
SH
chmod +x "$BIN_DIR/$PROJECT_SLUG"

cat > "$DESKTOP_DIR/$PROJECT_SLUG.desktop" <<DESK
[Desktop Entry]
Version=1.0
Type=Application
Name=$PROJECT_NAME
Comment=Локальная Linux-версия игры $PROJECT_NAME
Exec=$BIN_DIR/$PROJECT_SLUG
Icon=$ICON_DIR/$PROJECT_SLUG.png
Terminal=false
Categories=Game;
StartupNotify=true
DESK
chmod +x "$DESKTOP_DIR/$PROJECT_SLUG.desktop"

echo
echo "=============================================="
echo "Установка завершена"
echo "Команда запуска: $PROJECT_SLUG"
echo "Desktop-ярлык: $DESKTOP_DIR/$PROJECT_SLUG.desktop"
if [ -n "$APPIMAGE_FILE" ]; then
  echo "AppImage: $APPIMAGE_FILE"
fi
echo "=============================================="
