# Product contract · v1.x

A familiar game of Ludo for Indian families and friends aged 13–80. Someone opening an invitation should understand how to join and whose turn it is without reading a tutorial.

## Confirmed

| ID | Requirement | Verification |
|---|---|---|
| P1 | Flutter, Android first and iOS later. Fastify backend. | Architecture review and Android device matrix |
| P2 | Private online rooms for friends and family. Four seats per game: 2–4 humans online with bots filling empty seats. Offline: one human and three bots, or pass-and-play with 2–4 humans on one phone and bots in the empty seats. | G1–G5 |
| P3 | Guest account first. Nickname entered on every join. Optional Google Play Games link later on Android. | I1–I3 |
| P4 | Six-digit code, WhatsApp-shareable invitation link and QR code. | J1–J4 |
| P5 | A player has 20 seconds to roll and a separate 40 seconds to move after rolling. A missed deadline forfeits that opportunity. | T1–T7 |
| P6 | Simple controls, low memory, tolerance of spikes and mid-game departures. | N1–N7, U1–U6 |
| P7 | Free with bottom advertisements on lobby and results screens only. No banner during a live match. Keep the interface uncluttered. | A1–A4 |
| P8 | English initially. Allow future translations. | U2 |
| P9 | No leaderboard throughout v1.x. | S1 |
| P10 | Delete games 24 h after they end or expire, through a cleanup every 24 h. Also delete unfinished games with no player activity for 24 h. Any activity keeps a game. No match history. 12 h or 6 h is also acceptable. Keep one database backup; each new backup replaces the previous one. | PV2, PV3 |
| P12 | Common Ludo rules with Indian star safe squares, one rule set everywhere. See [rules](rules.md). | GR1–GR9 |
| P13 | Five missed chances in a row or a confirmed Leave make a quitter. Disconnects never do. | QT1–QT4 |
| P11 | Live updates without constant polling. Firebase Cloud Messaging turn notifications when the app is in the background. | NT1–NT3 |
| P14 | Offline play ships first, before any online feature: one player against three computers and pass-and-play on one phone, with no login, ads or network. An offline game is not saved; closing the app ends it. | G2, G5, G6 |

## Proposed first-use flow

Home offers **Play against computer**, **Play on this phone** (pass-and-play) and **Play with friends**. Friends opens Create or Join. A valid invite opens the room preview directly. Ask for a nickname on every join. Use “Join game” for the final action. Show the room code as two groups of three digits with Copy and Share. Keep reconnect prominent when there is an active match.

No public matchmaking, chat, purchases or progression are assumed. A filled computer seat and an absent human seat are different states. See [rules](rules.md) and [open decisions](open.md).
