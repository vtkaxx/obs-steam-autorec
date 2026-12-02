#!/bin/bash

CONFIG="${OBS_AUTOREC_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/obs-autorec/config}"

if [ ! -r "$CONFIG" ]; then
  echo "obs-autorec: arquivo de configura    o n  o encontrado: $CONFIG" >&2
  echo "Copie config.example para esse caminho e edite." >&2
  exit 1
fi

# shellcheck source=/dev/null
source "$CONFIG"

: "${OBS_URL:?defina OBS_URL no arquivo de configura    o}"
: "${APPIDS:?defina APPIDS no arquivo de configura    o}"
INTERVAL="${INTERVAL:-5}"

rec=0
while sleep "$INTERVAL"; do
  if pgrep -f "reaper SteamLaunch AppId=($APPIDS) " >/dev/null; then
    if [ "$rec" = 0 ]; then
      out=$(obs-cmd --websocket "$OBS_URL" recording start 2>&1); status=$?
      echo "$out"
      if [ "$status" -eq 0 ] || grep -q "OutputRunning" <<<"$out"; then
        rec=1
      fi
      fi
  else
    if [ "$rec" = 1 ]; then
      out=$(obs-cmd --websocket "$OBS_URL" recording stop 2>&1); status=$?
      echo "$out"
      if [ "$status" -eq 0 ] || grep -q "OutputNotRunning" <<<"$out"; then
        rec=0
      fi
    fi
  fi
done
