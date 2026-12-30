#!/bin/sh
# Render the worker config from environment, then start:
#   rt-core on 127.0.0.1:10000  - internal only
#   caddy   on :$PORT           - the public front door
# Required env: UUID.
# Optional env: WS_PATH (default /ray), PORT (default 3000), LOG_LEVEL (default warn).
set -eu

if [ -z "${UUID:-}" ]; then
  echo "FATAL: UUID env var is required" >&2
  exit 1
fi
if ! printf '%s' "$UUID" | grep -Eq '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'; then
  echo "FATAL: UUID env var is not a valid UUID: ${UUID}" >&2
  exit 1
fi

WS_PATH="${WS_PATH:-/ray}"
case "$WS_PATH" in
  /*) ;;
  *) WS_PATH="/$WS_PATH" ;;
esac
WS_PATH=$(printf '%s' "$WS_PATH" | tr -cd 'A-Za-z0-9/._-')
[ -z "$WS_PATH" ] && WS_PATH="/ray"
PORT="${PORT:-3000}"
LOG_LEVEL="${LOG_LEVEL:-warn}"
SUB_PATH="/${UUID}"
export WS_PATH PORT SUB_PATH

mkdir -p /run/rt
CFG_B64='ewogICJsb2ciOiB7ICJsZXZlbCI6ICJfX0xPR0xFVkVMX18iLCAidGltZXN0YW1wIjogdHJ1ZSB9LAogICJpbmJvdW5kcyI6IFsKICAgIHsKICAgICAgInR5cGUiOiAidmxlc3MiLAogICAgICAidGFnIjogImluMCIsCiAgICAgICJsaXN0ZW4iOiAiMTI3LjAuMC4xIiwKICAgICAgImxpc3Rlbl9wb3J0IjogMTAwMDAsCiAgICAgICJ0Y3BfZmFzdF9vcGVuIjogdHJ1ZSwKICAgICAgInVzZXJzIjogWyB7ICJ1dWlkIjogIl9fVVVJRF9fIiB9IF0sCiAgICAgICJ0cmFuc3BvcnQiOiB7ICJ0eXBlIjogIndzIiwgInBhdGgiOiAiX19XU19QQVRIX18iLCAiZWFybHlfZGF0YV9oZWFkZXJfbmFtZSI6ICJTZWMtV2ViU29ja2V0LVByb3RvY29sIiB9CiAgICB9CiAgXSwKICAib3V0Ym91bmRzIjogWyB7ICJ0eXBlIjogImRpcmVjdCIsICJ0YWciOiAib3V0MCIsICJ0Y3BfZmFzdF9vcGVuIjogdHJ1ZSB9IF0KfQo='
printf '%s' "$CFG_B64" | base64 -d \
  | sed -e "s|__UUID__|${UUID}|g" -e "s|__WS_PATH__|${WS_PATH}|g" -e "s|__LOGLEVEL__|${LOG_LEVEL}|g" \
  > /run/rt/config.json

# Private entry page under the secret suffix (a plain static page that
# assembles the import link in the browser from the current host).
mkdir -p "/srv/site${SUB_PATH}"
sed -e "s/__UUID__/${UUID}/g" -e "s|__WS_PATH__|${WS_PATH}|g" \
  /app/sub-template.html > "/srv/site${SUB_PATH}/index.html"

echo "starting web server on :${PORT} (worker bound to loopback)"
/usr/local/bin/rt-core run -c /run/rt/config.json &
RT_PID=$!
trap 'kill $RT_PID 2>/dev/null || true' TERM INT EXIT
exec caddy run --config /etc/caddy/Caddyfile --adapter caddyfile
