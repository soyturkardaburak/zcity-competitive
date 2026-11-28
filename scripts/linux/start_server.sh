#!/usr/bin/env bash
# Launches a LAN-only development server. Pass PUBLIC=1 only when you intend to host publicly.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SERVER_DIR="${SERVER_DIR:-$ROOT/server}"
MAP="${MAP:-gm_construct}"
MAXPLAYERS="${MAXPLAYERS:-16}"
PORT="${PORT:-27015}"
TICKRATE="${TICKRATE:-66}"
PUBLIC="${PUBLIC:-0}"

if [[ ! -x "$SERVER_DIR/srcds_run" ]]; then
    echo "srcds_run was not found. Run scripts/linux/install_server.sh first." >&2
    exit 1
fi

if [[ "$PUBLIC" == "1" ]]; then
    LAN=0
    EXEC="${EXEC:-server_prod.cfg}"
    echo "Public mode requested. Confirm server_prod.cfg exists and contains no committed secrets."
else
    LAN=1
    EXEC="${EXEC:-server_dev.cfg}"
    echo "LAN-only server on UDP $PORT. This script does not change the firewall."
fi

echo "From Garry's Mod: connect <this-host>:$PORT"
cd "$SERVER_DIR"
exec ./srcds_run -console -game garrysmod -tickrate "$TICKRATE" -port "$PORT" \
    +gamemode zcity +map "$MAP" +maxplayers "$MAXPLAYERS" +sv_lan "$LAN" +exec "$EXEC"
