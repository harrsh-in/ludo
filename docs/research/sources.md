# Primary references

All pages below were fetched on 14 December 2026 unless marked otherwise. They support engineering recommendations. Product decisions come from the owner. Nothing here is a legal compliance assessment.

## Claude Code

| Source | Findings | Uncertain |
|---|---|---|
| [Memory](https://code.claude.com/docs/en/memory) | `.claude/rules/**/*.md` load recursively. `paths` is the only frontmatter key read. A scoped rule loads when Claude reads or edits a matching file. | None relevant |
| [Settings](https://code.claude.com/docs/en/settings) | Local settings override project settings. `permissions.allow` waits for folder trust. `enabledPlugins` maps `plugin@marketplace` to a boolean. | None relevant |
| [Skills](https://code.claude.com/docs/en/skills) | `.claude/skills/<name>/SKILL.md`. Frontmatter is optional and `name` defaults to the folder. Description plus `when_to_use` is truncated at 1,536 characters in the listing. | No strict name length rule. This project keeps lowercase hyphenated names. |
| [Hooks](https://code.claude.com/docs/en/hooks) | `Write\|Edit` is an exact tool-name list. Timeout is in seconds. Exit 2 on PostToolUse shows stderr to Claude. Exit 2 on Stop continues the session. Stop input carries `stop_hook_active`. Edits made through Bash do not trigger PostToolUse. | Whether `tool_input.file_path` is always absolute. The checker accepts both forms. |
| [Plugin install](https://code.claude.com/docs/en/plugins/install) and [CLI](https://code.claude.com/docs/en/plugins/cli-reference) | Project scope writes `enabledPlugins` to `.claude/settings.json`. The download is per clone. Uninstall needs `--scope project`. | Whether teammates see an install prompt beyond the `/plugin` error line |

## Flutter and Android

| Source | Findings | Uncertain |
|---|---|---|
| [Flutter accessibility](https://docs.flutter.dev/ui/accessibility) and [testing](https://docs.flutter.dev/ui/accessibility/accessibility-testing) | 48 × 48 dp minimum tap target on Android. Contrast 4.5:1 for small text and 3:1 for large text. Widget tests can assert `androidTapTargetGuideline`, `labeledTapTargetGuideline` and `textContrastGuideline`. Test TalkBack manually. | Guideline checks likely miss custom-painted board cells without semantics nodes |
| [UI performance](https://docs.flutter.dev/perf/ui-performance), [memory view](https://docs.flutter.dev/tools/devtools/memory) and [app size](https://docs.flutter.dev/perf/app-size) | Profile on a physical device in profile mode, on the slowest reasonable device. The memory view separates Dart heap, native and RSS. Use `--analyze-size`, then Play Console for real download size. | No startup-time page confirmed |
| [Play Games platform authentication](https://developer.android.com/games/pgs/platform-authentication), [server access](https://developer.android.com/games/pgs/android/server-access) and [Recall](https://developer.android.com/games/pgs/recall) | v2 signs in automatically and needs no sign-in button. Must not be the primary identity. Verify players on the server through an auth code. Do not store the client-reported player ID. Recall is the recommended restore option without a robust identity backend. | Flutter plugin support for server auth codes |
| [App Links](https://developer.android.com/training/app-links) and [verification](https://developer.android.com/training/app-links/verify-android-applinks) | `assetlinks.json` over HTTPS without redirects. Use the Play App Signing fingerprint. Unverified links open the browser on Android 12+. Asset changes can take up to 7 days to reach Android 15+ devices. | Fallback page behaviour when the app is missing is inferred |
| [Anek Latin in google/fonts](https://github.com/google/fonts/tree/main/ofl/aneklatin), read 14 December 2026 | Ek Type family under the SIL Open Font License 1.1. One variable file with `wght` and `wdth` axes and a `tnum` feature, about 400 KB. Sibling families cover Devanagari, Bengali, Tamil and other Indian scripts. | Glyph coverage of sibling scripts not checked until translation work |

## Notifications

| Source | Findings | Uncertain |
|---|---|---|
| [FCM message priority](https://firebase.google.com/docs/cloud-messaging/android/message-priority) | User-visible notifications sent as `RemoteNotification` with AndroidConfigV2 are delivered without intended delay, bypassing Doze. Normal priority can wait for Doze to end. | Real delivery delay against a 20 s window |
| [Notification permission](https://developer.android.com/develop/ui/views/notifications/notification-permission) | Android 13 (API 33) and higher requires the `POST_NOTIFICATIONS` runtime permission. Users can deny or dismiss the dialog. | None relevant |

## Advertising and age

| Source | Findings | Uncertain |
|---|---|---|
| [AdMob banner guidance](https://support.google.com/admob/answer/6128877) | Banners close to interactive elements cause accidental clicks. Avoid banners on game screens with continuous interaction. | No numeric spacing given |
| [Flutter banners](https://developers.google.com/admob/flutter/banner) and [targeting](https://developers.google.com/admob/flutter/targeting) | Large anchored adaptive banners are 50–150 dp tall, up to 20% of screen height. Child and under-age tags are replaced by an age-restricted treatment setting. | Whether a 13+ audience must use teen treatment |
| [Play target audience](https://support.google.com/googleplay/android-developer/answer/9867159) and [Families](https://support.google.com/googleplay/android-developer/answer/9893335) | Age groups include 13–15 and 16–17, which may include children in some locales. Under-13 audiences trigger Families requirements. | Final audience declaration is an owner decision |
| [Play Age Signals](https://developer.android.com/google/play/age-signals/overview) | Beta API. Data may not be used for ads or analytics. Play does not mandate it. | US state law dates conflict across sources |

## Transport and storage

| Source | Findings | Uncertain |
|---|---|---|
| [SQLite use cases](https://www.sqlite.org/whentouse.html) and [WAL](https://www.sqlite.org/wal.html) | Suits low to medium traffic on one host. One writer at a time. WAL needs the same host, not a network filesystem. | None relevant |
| [@fastify/websocket](https://github.com/fastify/fastify-websocket) | Fastify organisation plugin built on `ws`. Register before routes. Attach handlers synchronously. | Release cadence not shown |
| [dart:io WebSocket](https://api.dart.dev/dart-io/WebSocket-class.html) | Built-in client with `pingInterval` | Not available on Flutter web |
| [Socket.IO recovery](https://socket.io/docs/v4/connection-state-recovery/) and [delivery](https://socket.io/docs/v4/delivery-guarantees/) | Fetch failed on 14 December 2026 (connection reset). Earlier starter use only. | All claims unverified in this pass |

## Game rules

| Source | Findings | Uncertain |
|---|---|---|
| [Ludo on Wikipedia](https://en.wikipedia.org/wiki/Ludo) | Rules section: six to enter, three sixes pass the turn, capture sends home, exact roll to finish, blocks, first home wins and others play on. Indian star safe squares listed under variants. Capture and home bonuses listed as variations. | Silent on passing a block and on no-legal-move with tokens in play. The fetched page carried unrelated injected text, which was ignored. |

## Tooling candidates

| Source | Findings |
|---|---|
| [Official skill creator](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/skill-creator) | Reviewed from the locally cached official marketplace. See [tooling](tooling.md). |
| [Superpowers](https://github.com/obra/superpowers) | Not re-reviewed. Deferred: no documented gap. |
