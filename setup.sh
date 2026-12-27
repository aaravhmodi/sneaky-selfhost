#!/bin/sh
# Run on the machine that will host it. Safe to run again: it keeps the existing password, keys and data.
set -eu
cd "$(dirname "$0")"
umask 077
if [ ! -f .env ]; then
  # without Tailscale the app is only reachable from this machine
  ip=
  [ -n "${LOCAL:-}" ] || ip=$(tailscale ip -4 2>/dev/null | head -n 1) || ip=   # LOCAL=1: this computer only
  printf 'TAILSCALE_IP=%s\nPORT=%s\nSNEAKY_USER=%s\nPASSWORD=%s\n' \
    "${ip:-127.0.0.1}" "${PORT:-8096}" "${SNEAKY_USER:-me}" "$(openssl rand -hex 12)" > .env
fi
mkdir -p data/synapse data/bridge
set -a; . ./.env; set +a   # DB passwords (when Postgres is used) reach configure.py below
[ -n "${SNEAKY_USER:-}" ] || { echo "Add SNEAKY_USER=<the username you log in with> to .env, then run this again." >&2; exit 1; }
if [ -n "${SYNAPSE_DB_PASSWORD:-}${BRIDGE_DB_PASSWORD:-}" ] && [ -z "${COMPOSE_FILE:-}" ]; then
  echo "COMPOSE_FILE=compose.yaml:compose.postgres.yaml" >> .env
  export COMPOSE_FILE=compose.yaml:compose.postgres.yaml
fi

[ -f data/synapse/homeserver.yaml ] ||
  docker compose run --rm -e SYNAPSE_SERVER_NAME=localhost -e SYNAPSE_REPORT_STATS=no synapse generate
# first bridge run writes an example config and exits
[ -f data/bridge/config.yaml ] || docker compose run --rm -T --no-deps bridge || true

configure() {
  # the bridge writes its files as root; hand them to the user who patches them
  docker compose run --rm -T --no-deps --entrypoint chown bridge -R 1000:1000 /data
  docker compose run --rm -T --no-deps --user 1000:1000 -e SNEAKY_USER -e SYNAPSE_DB_PASSWORD -e BRIDGE_DB_PASSWORD -v "$PWD/data/bridge:/bridge" \
    -v "$PWD/configure.py:/configure.py:ro" --entrypoint python synapse /configure.py
}
configure
# second bridge run writes registration.yaml and exits
[ -f data/bridge/registration.yaml ] || docker compose run --rm -T --no-deps bridge || true
configure

docker compose up -d --force-recreate   # configs may have changed
until docker compose exec -T synapse curl -fs http://localhost:8008/health >/dev/null; do sleep 2; done
docker compose exec -T synapse register_new_matrix_user -u "$SNEAKY_USER" -p "$PASSWORD" --no-admin \
  --exists-ok -c /data/homeserver.yaml http://localhost:8008
docker compose ps
echo "Open http://$TAILSCALE_IP:${PORT:-8096} and log in as $SNEAKY_USER (password in .env)."
echo "For phones, add HTTPS: see 'Use it from your phone' in the README."
