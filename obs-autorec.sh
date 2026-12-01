#!/bin/bash$
CONFIG="${OBS_AUTOREC_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/obs-autorec/config}"

if [ ! -r "$CONFIG" ]; then
  echo "obs-autorec: arquivo de configuração não encontrado: $CONFIG" >&2
  echo "Copie config.example para esse caminho e edite." >&2
  exit 1
fi

source "$CONFIG"

: "${OBS_URL:?defina OBS_URL no arquivo de configuração}"
: "${APPIDS:?defina APPIDS no arquivo de configuração}"
INTERVAL="${INTERVAL:-5}"

rec=0
while sleep "$INTERVAL"; do
  if pgrep -f "reaper SteamLaunch AppId=($APPIDS) " >/dev/null; then
    if [ "$rec" = 0 ] && obs-cmd --websocket "$OBS_URL" recording start; then
      rec=1
    fi
  else
    if [ "$rec" = 1 ] && obs-cmd --websocket "$OBS_URL" recording stop; then
      rec=0
    fi
  fi
done
