# Match authority and recovery · proposal

Use one Fastify service initially. A Flutter client displays online state and submits intent. The server owns dice, legal moves, deadlines and bot decisions. Offline Flutter runs a local rules engine and computer opponent without a server. Keep a transport-independent rules specification with versioned fixtures in both languages. Never trust an online client's suggested die or resulting board.

## Join and resume

- Generate a unique six-digit room code among active rooms. Preserve leading zeros. Expire codes, limit guesses, and return a generic unavailable response for invalid invitations.
- Share an HTTPS invitation through the platform share sheet, including WhatsApp. Encode the same link as QR. Verify the domain for Android App Links. Provide a code fallback for missing apps, denied camera access and unsupported links. Do not put player credentials in invitations.
- Resolve the invitation to a room, validate capacity and membership atomically, then issue a seat-bound resume credential. Names are display labels. Do not use them as keys. Protect resume credentials in platform storage. Redact logs.
- A reconnect proves existing seat ownership. A room code alone cannot recover a seat. Refresh from authoritative state after a network switch, process death or failed event recovery. Keep the game independent of the creator's connection.
- Separate connected, disconnected, quit and bot seats. Transport events never imply resignation. Only five missed chances in a row or a confirmed Leave make a quitter ([rules](../product/rules.md)).

## Suggested protocol

| Message | Minimum meaning |
|---|---|
| Join | Invitation plus proposed nickname and a retry identifier |
| Resume | Existing seat proof and last observed match version |
| Roll or Move | Unique action ID, match, turn, phase, expected version and optional piece ID. Derive actor from the authenticated session. |
| Result | Action ID, accepted or rejected outcome and authoritative version |
| Snapshot | Version, rules version, seat summaries, pieces, turn, phase, current die if any, deadline, server time and completion state |

Transport (D05): Join, Roll and Move go over HTTPS. While a game screen is open, one WebSocket receives each committed snapshot. No polling.

### Turn notifications (D15)

- Send when a roll window opens for a human seat whose phone has no live socket and has a registered token.
- At most one notification per turn. Never for offline games or bot seats.
- Use a user-visible notification so Android delivers it without intended delay.
- Tapping it opens the room and fetches a snapshot. The deadline stays as stored.
- Delivery is not guaranteed. A late or missing notification never extends a window or changes an outcome.
- Measure delivery delay on test devices against the 20 s roll window.

Serialize changes per match. Authenticate before deduplication. Reuse the recorded response for the same actor and action payload. Reject identifier reuse with different payloads. In a single transaction validate current phase and deadline, record the outcome and store the next snapshot. Acknowledge only after commit. A timeout competes through the same transition path. Never roll twice after losing a reply.

```mermaid
sequenceDiagram
  participant C as Phone
  participant S as Server
  participant D as Store
  C->>S: Roll(action A, revision 7)
  S->>D: commit die 5, receipt A, revision 8
  S--xC: reply lost
  C->>S: reconnect, then Roll(action A, revision 7) again
  S->>D: find receipt A
  S-->>C: recorded die 5, revision 8, move deadline unchanged
```

If a client receives a stale version, ignore it. On a gap, fetch a snapshot. Block speculative rolls while offline. Reconcile a pending action before retrying with its original ID. Back off reconnects with jitter. No per-second countdown broadcasts.

After server restart restore unfinished matches and their deadlines. Give each overdue phase one fresh full window from recovery. Outage time adds no missed chances. Keep timers as wake-up hints. Do not fast-forward an unbounded series of absent turns. Test crash-before-commit and crash-after-commit separately.

Timeout races follow [turn timing](../product/turns.md#race-outcomes--online).

## Bot parity

- Online bots run on the server and submit actions through the same transition path, receipts and deadlines as a human seat. Actor is the bot seat, never the room creator.
- Offline bots use the local engine with the same rules version and fixtures.
- A bot sees the current die and public board only. Dice are drawn when a roll is accepted, never in advance.
- A bot seat is chosen explicitly before a game. A disconnected human seat stays human. Strategy, pacing and the single level are in [rules](../product/rules.md#bots).

## Critical failure cases

| Failure | Required behaviour | Test |
|---|---|---|
| Process crash before commit | No roll exists. A retry with the same action ID produces one roll. | N3 |
| Process crash after commit, before reply | Retry returns the recorded roll. | N3 |
| Store unavailable | Reject actions with a retryable error. Never acknowledge uncommitted state. Clients show “Reconnecting…”. | N6 |
| Restart with overdue deadlines | Each overdue phase gets one fresh full window. No timeout or missed chance from the outage. | N7 |
| Concurrent last-seat joins | At most one seat allocated. | J1 |
| Invitation domain or verification broken | Code entry still joins. | J2 |
| Play Games unavailable | Guest play continues. | I1 |
| Ad SDK fails or is absent | Play continues with no layout shift. | A1, A2 |

## Open engineering questions

Transport, store and rule-fixture evidence is in [investigations](../research/investigations.md). Require measurements before introducing Redis, distributed coordination or a durable event stream.
