# Ludo

An offline Ludo game for Android, for 1 to 4 people, with bots for the empty seats. The game is built and is being prepared for Google Play. [Online multiplayer](docs/ONLINE.md) (v2) is being built.

## Docs

- [Game rules](docs/LUDO_RULES.md)
- [UI spec](docs/LUDO_UI_SPEC.md)
- [Build brief](docs/build-brief.md)
- [App release](docs/release.md), [server release](docs/api-release.md), [running the server](docs/server.md)
- [Play Store page](docs/store/listing.md)

## Folders

- `mobile/`: the Flutter app (`com.harrsh.ludo`). Riverpod, go_router.
- `api/`: Fastify, PostgreSQL, Redis, Drizzle. The server of online play: profiles, lobbies and live games. The offline game does not use it.
- `web/`: the pages of <https://ludo.harrsh.com>. Plain HTML and CSS.
- `scripts/`: the commands below.

## Setup

- App: Flutter with Dart 3.14.3 or newer, the Android SDK and Java 25. Then `cd mobile && flutter pub get`.
- API: Node 26 or newer and pnpm. Then `cd api && pnpm install`. Docker and the Infisical CLI are needed for the local Postgres and Redis and for the secrets.
- Link your own Infisical project with `infisical init`. API secrets, in `dev` for this computer and in `prod` for the server: `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB`, `DATABASE_URL`, `REDIS_PASSWORD`, `REDIS_URL`.
- For Play Games sign in (without both, people play as guests): `PLAY_GAMES_CLIENT_ID`, `PLAY_GAMES_CLIENT_SECRET` ([online play](docs/ONLINE.md)).
- Optional: `DATABASE_POOL_MAX` (10), `DATABASE_STATEMENT_TIMEOUT_MS` (30000), `REDIS_MAXMEMORY` (`192mb`, always below the 256 MB of the container), `REDIS_STARTUP_RETRY_WINDOW_MS` (30000), `LOG_LEVEL` (`info`).
- For the server only: `ORIGIN_CERTIFICATE`, `ORIGIN_KEY`, `RESTIC_REPOSITORY`, `RESTIC_PASSWORD`, `BACKUP_ACCESS_KEY_ID`, `BACKUP_SECRET_ACCESS_KEY` ([server release steps](docs/api-release.md)).
- Run the API: start Docker with `bash scripts/manage.sh`, then `cd api && pnpm dev`.

## Commands

- `bash scripts/dev.sh`: run the app on a connected phone as a release build. Add `--hot` for a debug build with hot reload.
- `bash scripts/check.sh`: fix, format and test the app and the API.
- `bash scripts/manage.sh`: menu for the local Postgres and Redis, migrations and reset of the API, and the deploy to the server. Asks before it deletes or deploys anything.
- `cd mobile && dart run tool/make_sounds.dart`: write the made game sounds again (the die's roll is a recording).
- `npx serve web/public`: open the web pages on this computer, <http://localhost:3000>.

## License

[AGPL-3.0](LICENSE)
