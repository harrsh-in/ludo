#!/usr/bin/env bash
# Interactive menu for project tasks: Docker (local Postgres and Redis), migrations, studio, reset, deploy.
# Runs one task, then exits. All Docker commands go through here. Destructive steps ask first.
# The tasks come from ../../app-infra/app-tasks.sh, which all apps share: that folder must lie next to this repository.
set -u

cd "$(dirname "$0")/../api"
source ../../app-infra/app-tasks.sh

app=ludo

# Asks the public addresses, so through Cloudflare and nginx.
check_sites() {
  curl -fsS -o /dev/null https://api-ludo.harrsh.com/health &&
    curl -fsS -o /dev/null https://ludo.harrsh.com/ &&
    echo "The API and the web pages answer."
}

run_menu
