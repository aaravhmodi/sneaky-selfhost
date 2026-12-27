#!/bin/sh
# Run Sneaky on this computer only (http://localhost:8096). Needs Docker Desktop.
cd "$(dirname "$0")" || exit 1
docker info >/dev/null 2>&1 || { echo "Install and open Docker Desktop first, then start Sneaky again."; exit 1; }
if [ -f data/.ready ]; then
  docker compose up -d || exit 1
else
  echo "First start: downloading and setting up. This can take several minutes."
  LOCAL=1 sh setup.sh || exit 1
  touch data/.ready
fi
. ./.env
url="http://localhost:${PORT:-8096}"
echo "Sneaky is running at $url"
echo "Username: $SNEAKY_USER   Password: $PASSWORD"
echo "When you are done, double-click stop.command."
sleep 3
{ command -v open >/dev/null && open "$url"; } || { command -v xdg-open >/dev/null && xdg-open "$url"; }
