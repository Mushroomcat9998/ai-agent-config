#!/usr/bin/env bash
# Plain (non-Playwright) Chrome with a loopback CDP port, for pages behind Cloudflare/Turnstile.
# Navigation goes through Chrome's own /json/new so no automation flags are set; REA then
# attaches passively with inspect_web_page.
# Usage: chrome-cdp.sh start [URL] | open URL | list | stop        (env: PORT=9333, PROFILE=dir)
set -euo pipefail
PORT=${PORT:-9333}
PROFILE=${PROFILE:-${TMPDIR:-/tmp}/web-recon-chrome-$PORT}
EP="http://127.0.0.1:$PORT"
case "${1:-}" in
  start)
    mkdir -p "$PROFILE"
    nohup google-chrome --remote-debugging-port="$PORT" --remote-debugging-address=127.0.0.1 \
      --user-data-dir="$PROFILE" --no-first-run --no-default-browser-check "${2:-about:blank}" >/dev/null 2>&1 &
    for _ in $(seq 20); do curl -sf "$EP/json/version" >/dev/null && { echo "cdp=$EP profile=$PROFILE"; exit 0; }; sleep 0.5; done
    echo "chrome did not expose $EP" >&2; exit 1 ;;
  open) curl -sf -X PUT "$EP/json/new?$2" | python3 -c 'import json,sys;t=json.load(sys.stdin);print(t["id"])' ;;
  list) curl -sf "$EP/json/list" | python3 -c 'import json,sys;[print(t["id"],t["title"][:60],t["url"][:100],sep="\t") for t in json.load(sys.stdin) if t["type"]=="page"]' ;;
  stop) pkill -f -- "--remote-debugging-port=$PORT" || true; rm -rf "$PROFILE" ;;
  *) sed -n '2,6p' "$0"; exit 2 ;;
esac
