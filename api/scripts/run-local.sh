#!/usr/bin/env bash
# Runs a command against the local Docker services. The secrets hold the host names of the server, which do not exist on this computer.
set -eu

export DATABASE_URL="${DATABASE_URL/@postgres:/@127.0.0.1:}"
export REDIS_URL="${REDIS_URL/@redis:/@127.0.0.1:}"

exec "$@"

