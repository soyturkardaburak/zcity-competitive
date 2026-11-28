#!/usr/bin/env bash
# Installs the official Garry's Mod dedicated server and copies this modified Z-City build.
# Does not store Steam credentials and does not open firewall ports.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SERVER_DIR="${SERVER_DIR:-$ROOT/server}"
STEAMCMD_DIR="${STEAMCMD_DIR:-$(dirname "$0")/steamcmd}"
STEAM_PATH="${STEAM_PATH:-}"

if [[ -z "$STEAM_PATH" && -d "$HOME/.steam/steam" ]]; then
    STEAM_PATH="$HOME/.steam/steam"
elif [[ -z "$STEAM_PATH" && -d "$HOME/.local/share/Steam" ]]; then
    STEAM_PATH="$HOME/.local/share/Steam"
fi

mkdir -p "$STEAMCMD_DIR" "$SERVER_DIR"
if [[ ! -x "$STEAMCMD_DIR/steamcmd.sh" ]]; then
    curl -fsSL "https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz" -o "$STEAMCMD_DIR/steamcmd_linux.tar.gz"
    tar -xzf "$STEAMCMD_DIR/steamcmd_linux.tar.gz" -C "$STEAMCMD_DIR"
fi

"$STEAMCMD_DIR/steamcmd.sh" +force_install_dir "$SERVER_DIR" +login anonymous +app_update 4020 validate +quit

ADDON="$SERVER_DIR/garrysmod/addons/zcity"
rm -rf "$ADDON"
mkdir -p "$ADDON"
tar -C "$ROOT" \
    --exclude .git \
    --exclude server \
    --exclude garrysmod_ds \
    --exclude zccomp_runtime \
    --exclude data \
    --exclude scripts/windows/steamcmd \
    --exclude scripts/linux/steamcmd \
    -cf - . | tar -C "$ADDON" -xf -

mkdir -p "$SERVER_DIR/garrysmod/cfg"
cp "$ROOT/configs/server_dev.cfg" "$SERVER_DIR/garrysmod/cfg/server_dev.cfg"
cp "$ROOT/configs/server_prod.example.cfg" "$SERVER_DIR/garrysmod/cfg/server_prod.example.cfg"

cat > "$SERVER_DIR/INSTALL_NOTES.txt" <<EOF
Steam path: ${STEAM_PATH:-not detected}
Server path: $SERVER_DIR
Do not mount workshop 3657285193.
Content workshop items: 3657897364 and 3257937532.
Development start: bash scripts/linux/start_server.sh
Production start uses configs copied from server_prod.example.cfg and sv_lan 0 only when you choose that.
EOF

echo "Installed. Detected Steam path: ${STEAM_PATH:-not found}"
echo "Development launch: bash scripts/linux/start_server.sh"
