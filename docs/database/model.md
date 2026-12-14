# Persistence boundaries · conceptual proposal

The owner chose PostgreSQL in Docker on their VPS (D05). It is the only authoritative store for online state and receipts. No ORM or schema has been approved. Add Redis only for a measured need, never as the authority. Evaluate local storage separately for offline play.

| Record | Logical key | Responsibility |
|---|---|---|
| Player | Opaque player ID | Guest account. Device credential digest only. |
| Platform link | Provider and verified subject | Optional binding to player after explicit account policy |
| Room | Room ID | Active code, invitation expiry, capacity, lifecycle |
| Match | Match ID | Room, rules version, state revision, current phase, deadline and last human activity time |
| Seat | Match and seat number | One human reference or a bot specification, never both. Nickname for this game, missed-chance count and quit flag. Optional notification token for a human seat. |
| Snapshot | Match and revision | Pieces, current die, turn, completion and recoverable phase |
| Action receipt | Match, actor and action ID | Request fingerprint, authoritative result and resulting revision |
| Resume grant | Credential digest | Seat binding, expiry and revocation status |

The smallest recoverable model is the Match row plus Action receipts. See [investigations](../research/investigations.md#2-smallest-persistence-that-recovers-a-committed-roll). A room may host multiple sequential matches if rematches are approved. A match has one canonical current state. A separate snapshot table is optional. Avoid duplicating mutable state across tables. Store the accepted roll before acknowledging it. Commit the receipt and canonical state together with a revision check. Index active room code, outstanding deadlines and valid seat lookups. Never enforce nickname uniqueness globally.

## Lifecycle · proposal

```mermaid
stateDiagram-v2
  [*] --> Open: room created, code issued
  Open --> Active: match starts
  Open --> Expired: invitation expiry
  Active --> Finished: places settled, or every human finished or quit
  Open --> Purged: 24 h without human activity
  Active --> Purged: 24 h without human activity
  Finished --> Purged: 24 h after end
  Expired --> Purged: 24 h after expiry
```

- A code is reusable only after its room leaves Open or Active.
- Resume grants are revoked when the match ends.
- Receipts are kept at least until the match ends and the client retry horizon passes.
- A cleanup every 24 h deletes rooms, matches, receipts and resume grants that ended or expired more than 24 h ago (D12). No match history.
- It also deletes Open or Active rooms whose last human activity is older than 24 h. Human activity means a human roll, move, join or resume. Timeouts and bot turns do not count.
- Keep one PostgreSQL backup. Each new backup replaces the previous one. Run it after the cleanup so deleted games leave backups within a day.
- Quitting and game end follow [rules](../product/rules.md). A quitter keeps no resume grant.

## Identity and privacy

Google Play Games Services platform authentication can coexist with a guest in-game identity. Its guidance says it must not be the primary identity system. Players start as guests. Linking is optional and user-initiated (D19). Link only through a server auth code that the server exchanges and verifies with Google. Never trust or store a client-reported platform ID. A failed sign-in must leave the current guest game intact. Resolve conflicting identities through explicit policy. Defer iOS provider choice.

| Data | Purpose | Visible to | Lifetime |
|---|---|---|---|
| Nickname | Seat label, entered on every join | Players in the same room | Deleted with the match |
| FCM device token | Turn notifications | Server and Firebase | Stored on the seat, deleted with the match |
| Opaque player ID and device credential | Resume and receipts | Server and that device | Until deletion request or account policy |
| Verified platform subject | Optional link | Server only | Until unlinked |
| Room code and invitation link | Joining | Anyone holding it | Until room leaves Open or Active |
| Match state and receipts | Authority and replay | Room players see public state | Deleted 24 h after end, expiry or last human activity |
| Offline game | Local play | That device only | On device |

Keep local offline games on-device by default. Do not upload contacts, camera frames or QR contents for analytics. Exclude raw tokens, invitation URLs and nicknames from diagnostic logs. Separate ad SDK data from match records. Define retention, deletion, backups and restore checks before launch. Keep idempotency receipts through the agreed retry horizon. No indefinite match archive by default.

Review current age, consent, store declarations, regional privacy, audience targeting and ad SDK requirements before release. The audience includes minors. Do not assume a 13+ label settles these obligations. As of the access date in [sources](../research/sources.md), Play treats 13–15 and 16–17 as possibly including children in some locales. AdMob replaced the child and under-age tags with an age-restricted treatment setting. The Play Age Signals API is in beta and its data may not be used for ads or analytics. State age-law obligations need separate review. The owner will declare the Play target audience after a pre-release policy review and plans for AdMob teen treatment (D13). This is not a compliance assessment.
