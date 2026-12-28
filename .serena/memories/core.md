# Ludo

Ludo game for Android. v1, the offline game, is published on Google Play (1.0.0). v2 adds online play: built, not released yet. Release steps left are in `docs/release.md` and `docs/api-release.md`. Folders: `mobile/` (the game), `api/` (server of online play), `web/` (web pages).

- Online play, its decisions, contract and shared rule cases: `docs/ONLINE.md`
- What the game does and looks like: `docs/LUDO_RULES.md`, `docs/LUDO_UI_SPEC.md`
- Scope, build order, open points: `docs/build-brief.md`
- Project, git and names: `mem:decisions`
- Technical decisions of the app: `mem:mobile`
- Server, web and secrets: `mem:server`
- Look rules that hold besides the UI spec: `mem:ui`
- Release notes: `docs/store/release-notes/`, one file for each version, same layout as in `../nudge` (user choice)
- Play Store page: `docs/store/listing.md`; its images and the app icon are written by `mobile/tool/store_images_test.dart`
- Release steps: `docs/release.md` for the app and Play Games, `docs/api-release.md` for the server. Daily work on the server, live matches and measured capacity: `docs/server.md`
