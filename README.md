# Ludo

A Ludo game for Android, for 1 to 4 people, with bots for the empty seats. It is played on one phone, or [online with friends](docs/ONLINE.md).

## Docs

- [Game rules](docs/LUDO_RULES.md)
- [UI spec](docs/LUDO_UI_SPEC.md)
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
- For the server only: `ORIGIN_CERTIFICATE`, `ORIGIN_KEY` and `PLAY_INTEGRITY_SERVICE_ACCOUNT` ([server release steps](docs/api-release.md)).
- The `app-infra` folder must lie next to this repository: `scripts/manage.sh`, the local Postgres and the Postgres of the server come from it.
- Run the API: start Docker with `bash scripts/manage.sh`, then `cd api && pnpm dev`.

## Commands

- `bash scripts/dev.sh`: run the app on a connected phone as a release build. Add `--hot` for a debug build with hot reload.
- `bash scripts/check.sh`: fix, format and test the app and the API.
- `bash scripts/manage.sh`: menu for the local Postgres and Redis, migrations and reset of the API, and the deploy to the server. Asks before it deletes or deploys anything.
- `cd mobile && dart run tool/make_sounds.dart`: write the made game sounds again (the die's roll and the tune are [recordings](#sounds)).
- `npx serve web/public`: open the web pages on this computer, <http://localhost:3000>.

## Online play on this computer

1. `bash scripts/manage.sh`, "Start Docker services".
2. `cd api && pnpm run migration:apply && pnpm dev`. The API listens on port 8000.
3. With a phone on USB: `bash scripts/dev.sh --local-api`.

## Load test

It plays many games at once and reports answer times, CPU and memory. It runs against this computer only. The API runs in Docker, as on the server, so the fake players can have an address each. It runs with `NODE_ENV=test`, as the fake players have no proof of Google Play. Do steps 1 and 2 above first, then from the root:

```bash
docker build -t ludo-api:load api
infisical run --env=dev --silent -- docker run -d --name ludo-load-api --network ludo-local-data --memory 512m --memory-swap 512m --cpus 1 -e NODE_ENV=test -e HOST=0.0.0.0 -e DATABASE_URL -e REDIS_URL -p 127.0.0.1:8011:8000 ludo-api:load
(cd api && pnpm run load-test --matches=500 --seconds=90)
docker rm -f ludo-load-api
```

## Sounds

The sounds are our own, written by `mobile/tool/make_sounds.dart`, except two recordings from Pixabay, in `mobile/assets/sounds/`. Their [Pixabay Content License](https://pixabay.com/en/service/license/) allows use in an app, but not sharing a sound on its own.

- `roll.wav`, the die: 3.17 s to 3.73 s of `freesound_community-diceeee-99427.mp3`, then a copy of one of its knocks as the landing, 0.79 s in all, mono 22050 Hz. The game plays it faster or slower to fit each throw.
- `music.wav`, the tune: `ncone-gentle-melody-loop-643935.mp3` as a 16 bit 44.1 kHz stereo WAV with the silence cut off both ends, as an MP3 leaves a gap in every loop.

## License

[AGPL-3.0](LICENSE)
