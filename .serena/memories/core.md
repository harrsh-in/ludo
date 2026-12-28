# Ludo

Ludo game for Android. v1, the offline game, is built, with Settings, sounds, our own icon and the Play Store text and images; its release on Google Play is next. v2, online play, is being built in phases. Folders: `mobile/` (the game), `api/` (server of online play), `web/` (web pages).

- Online play, its decisions, contract and shared rule cases: `docs/ONLINE.md`
- What the game does and looks like: `docs/LUDO_RULES.md`, `docs/LUDO_UI_SPEC.md`
- Scope, build order, open points: `docs/build-brief.md`
- Project, git and names: `mem:decisions`
- Technical decisions of the app: `mem:mobile`
- Server, web and secrets: `mem:server`
- Look rules that hold besides the UI spec: `mem:ui`
- Release notes: `docs/store/release-notes/`, one file for each version, same layout as in `../nudge` (user choice)
- Play Store page: `docs/store/listing.md`; its images and the app icon are written by `mobile/tool/store_images_test.dart`
- Release steps: `docs/release.md` for the app, `docs/api-release.md` for the server. Daily work on the server: `docs/server.md`
