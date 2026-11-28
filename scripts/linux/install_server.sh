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

# Queued +login +app_update commands can exit 7 with "Missing configuration"
# because app info is not ready yet. The script waits for each command.
INSTALL_SCRIPT="$STEAMCMD_DIR/install_4020.txt"
cat > "$INSTALL_SCRIPT" <<EOF
@ShutdownOnFailedCommand 1
@NoPromptForPassword 1
force_install_dir "$SERVER_DIR"
login anonymous
app_info_update 1
app_update 4020 validate
quit
EOF

installed=0
for attempt in 1 2 3 4; do
    echo "Installing Garry's Mod dedicated server (app 4020) into $SERVER_DIR (attempt $attempt of 4)"
    if "$STEAMCMD_DIR/steamcmd.sh" +runscript "$INSTALL_SCRIPT"; then
        installed=1
        break
    fi
    echo "SteamCMD failed before the server files were installed. Refreshing the app info cache and retrying."
    rm -rf "$STEAMCMD_DIR/appcache"
    sleep 5
done
if [[ "$installed" -ne 1 ]]; then
    echo "SteamCMD app_update 4020 failed. See $STEAMCMD_DIR/logs/console_log.txt" >&2
    exit 1
fi

ADDON="$SERVER_DIR/garrysmod/addons/zcity"
GAMEMODE="$SERVER_DIR/garrysmod/gamemodes/zcity"
rm -rf "$ADDON" "$GAMEMODE"
mkdir -p "$ADDON" "$GAMEMODE"
cp -a "$ROOT/gamemodes/zcity/." "$GAMEMODE/"
tar -C "$ROOT" \
    --exclude .git \
    --exclude server \
    --exclude garrysmod_ds \
    --exclude zccomp_runtime \
    --exclude data \
    --exclude gamemodes \
    --exclude scripts/windows/steamcmd \
    --exclude scripts/linux/steamcmd \
    -cf - . | tar -C "$ADDON" -xf -

download_workshop() {
    local id="$1"
    local name="$2"
    echo "Downloading workshop item $id"
    "$STEAMCMD_DIR/steamcmd.sh" +force_install_dir "$SERVER_DIR" +login anonymous +workshop_download_item 4000 "$id" +quit || true
    local source="$SERVER_DIR/steamapps/workshop/content/4000/$id"
    local gma
    gma="$(find "$source" -name '*.gma' -print -quit 2>/dev/null || true)"
    if [[ -n "$gma" ]]; then
        cp "$gma" "$SERVER_DIR/garrysmod/addons/${name}.gma"
        echo "Mounted ${name}.gma"
    else
        echo "Workshop item $id did not produce a .gma. Clients can still download it when sv_lan is 0."
    fi
}
download_workshop 3657897364 zcity_content
download_workshop 3257937532 zcity_distac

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
