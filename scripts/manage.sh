#!/usr/bin/env bash
# Interactive menu for project tasks: Docker (local Postgres and Redis), migrations, studio, reset, deploy.
# Runs one task, then exits. All Docker commands live here. Destructive steps ask first.
# Secrets come from Infisical: the environment "dev" for this computer, "prod" for the server.
set -u

cd "$(dirname "$0")/../api"

export INFISICAL_ENV=dev

confirm() {
  local answer
  read -r -p "$1 [y/N] " answer
  [[ "$answer" == [yY] ]]
}

compose_file=docker-compose.local.yml

# Runs docker compose with the variables from Infisical.
compose() {
  infisical run --env="$INFISICAL_ENV" --silent --log-level=warn -- \
    docker compose -f "$compose_file" "$@"
}

# Points the compose commands at the server with the SSH name $1, with its secrets.
use_server() {
  export INFISICAL_ENV=prod
  compose_file=docker-compose.yml
  export DOCKER_HOST="ssh://$1"
}

# Asks for the SSH name and points the compose commands at that server. Sets "server" of the caller.
ask_server() {
  read -r -p "SSH name of the server: " server
  [ -n "$server" ] || return 1
  use_server "$server"
}

# Starts the API again with the values Infisical has now. A plain restart of the container keeps the old ones. Builds nothing and applies no migration.
restart_api() {
  local server
  ask_server || { echo "Cancelled."; return 0; }
  confirm "This restarts the API on '$server' with the secrets of '$INFISICAL_ENV'. Continue?" || return 0
  compose up -d --wait --no-build --no-deps api
}

# Puts the web pages and the nginx files on the server $1. Other sites use that nginx too, so it reloads only if it accepts the files, and gets the old ones back if not.
publish_sites() {
  rsync -rtz --delete --exclude .DS_Store ../web/public/ "$1:/var/www/ludo/" &&
    rsync -rtz --delete --exclude .DS_Store nginx/ "$1:/etc/nginx/ludo.new/" &&
    ssh "$1" '
      cd /etc/nginx && rm -rf ludo.old || exit 1
      if [ -d ludo ]; then mv ludo ludo.old; fi
      mv ludo.new ludo && ln -sfn ../ludo/ludo.conf sites-enabled/ludo
      nginx -t && exec systemctl reload nginx
      rm -rf ludo
      mv ludo.old ludo || rm sites-enabled/ludo
      exit 1'
}

# Asks the public addresses, so through Cloudflare and nginx.
check_sites() {
  curl -fsS -o /dev/null https://api-ludo.harrsh.com/health &&
    curl -fsS -o /dev/null https://ludo.harrsh.com/ &&
    echo "The API and the web pages answer."
}

# The whole deploy: builds and starts everything on the server, over SSH, publishes the web pages and checks both sites. Stops at the first step that fails, so without a backup and the migrations the old version keeps running.
deploy() {
  local server
  ask_server || { echo "Cancelled."; return 0; }
  confirm "This backs up the database on '$server', applies the migrations, starts the code of this folder and publishes its web pages, with the secrets of '$INFISICAL_ENV'. Continue?" || return 0
  compose build &&
    compose up -d --wait postgres redis &&
    compose run --rm backup backup &&
    compose run --rm api node dist/apply-migrations.js &&
    compose up -d --wait --remove-orphans &&
    publish_sites "$server" &&
    check_sites
}

# The name must be typed, so a reset cannot be confirmed by habit.
read_database_name() {
  read -r -p "Type the database name to confirm: " database_name
  [ -n "$database_name" ]
}

generate_migration() {
  local migration_name
  read -r -p "Migration name (optional, for example add_actions): " migration_name
  if [ -n "$migration_name" ]; then
    pnpm run migration:generate --name "$migration_name"
  else
    pnpm run migration:generate
  fi
}

drop_schema() {
  confirm "This deletes ALL tables and data in '$INFISICAL_ENV'. Continue?" || return 0
  read_database_name || { echo "Cancelled."; return 0; }
  pnpm run db:drop --confirm-drop "$database_name"
}

reset_database() {
  confirm "Reset drops ALL data in '$INFISICAL_ENV', then applies every migration. Continue?" || return 0
  read_database_name || { echo "Cancelled."; return 0; }
  pnpm run db:drop --confirm-drop "$database_name" && pnpm run migration:apply
}

options=(
  "Start Docker services (Postgres, Redis)"
  "Stop Docker services"
  "Docker status"
  "Docker logs"
  "Generate migration"
  "Apply migrations"
  "Open Drizzle Studio"
  "Reset database (drop all, then apply)"
  "Drop all tables"
  "Deploy to the server"
  "Restart the API with new settings"
  "Quit"
)

PS3=$'\nChoose a task: '
select option in "${options[@]}"; do
  case "$option" in
    "Start Docker services (Postgres, Redis)") compose up -d --wait ;;
    "Stop Docker services") compose down ;;
    "Docker status") compose ps ;;
    "Docker logs") compose logs --tail=100 ;;
    "Generate migration") generate_migration ;;
    "Apply migrations") pnpm run migration:apply ;;
    "Open Drizzle Studio") pnpm run db:studio ;;
    "Reset database (drop all, then apply)") reset_database ;;
    "Drop all tables") drop_schema ;;
    "Deploy to the server") deploy ;;
    "Restart the API with new settings") restart_api ;;
    "Quit") ;;
    *) echo "Pick a number from the list."; continue ;;
  esac
  break
done



