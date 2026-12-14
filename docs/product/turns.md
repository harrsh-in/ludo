# Turn timing

## Confirmed

The roll window lasts 20 seconds. If no roll is made, the player misses that turn. A successful roll starts a new 40-second move window. Missing that window forfeits the move. The player may act sooner. These windows apply to all players. A bot may act immediately.

## Timing contract · adopted (D20)

Use authoritative acceptance time. Open a phase and its deadline atomically. For online games use server time. For offline games use a local clock that measures elapsed time. Send the deadline and server time so a phone can estimate the countdown. Display the remaining time rounded up. Animations never gate state updates.

| Time since turn began | Example |
|---|---|
| 0 s | Roll opens. Deadline is 20 s. |
| 4 s | Roll accepted. Move now expires at 44 s. |
| 18 s | Alternative roll time. Move would expire at 58 s. |
| 20 s with no roll | Record one roll timeout. No move window. |
| 44 s after rolling at 4 s | If no move was accepted, record a move timeout. Keep pieces unchanged. |

```mermaid
stateDiagram-v2
  [*] --> Roll: turn opens, deadline +20 s
  Roll --> Move: roll accepted, deadline = acceptance +40 s
  Roll --> Ended: roll deadline reached
  Move --> Ended: move accepted
  Move --> Ended: move deadline reached, pieces unchanged
  Ended --> [*]: next turn, or another roll after a six (R2)
```

With no legal move after a roll of 1–5 the turn passes (R7). A six always gives another roll unless it is the third in a row (R2). A missed move window ends the turn and loses a pending extra roll (R8). Each missed window counts toward quitting (Q1, Q2). Rule IDs are in [rules](rules.md).

Acceptance must be strictly before the deadline. A valid duplicate returns its original result even after expiry. A stale or illegal attempt cannot restart a clock. A delayed timeout must verify the current turn and phase before applying. Reconnection must not reset the deadline.

## Race outcomes · online

One transition path per match processes player actions, bot actions and expiry in order. Acceptance time is compared with the stored deadline. Arrival order alone never decides.

| Race | Outcome |
|---|---|
| Roll arrives after the deadline but before the expiry job runs | Reject as late. Apply the roll timeout in the same transition. |
| Expiry job and a valid roll are processed together | The first committed transition wins. The other sees a newer revision and becomes a no-op or rejection. |
| Roll committed, reply lost, retry after the deadline | Return the recorded roll. The move deadline stays 40 s after the original acceptance. |
| Move carries a revision from before a timeout | Reject as stale. The client fetches a snapshot. |
| Player reconnects during a move window | Snapshot carries the existing deadline. No reset. |
| Phone clock is wrong | Countdown uses the server time offset. Only server acceptance counts. |
| Server unavailable across a deadline | After recovery the current phase gets a fresh full window. Deadlines that passed during the outage apply no timeout and add no missed chance. |

Offline games use the same windows on a local elapsed-time clock and never pause (Q rules in [rules](rules.md)). Time the phone spends asleep counts, and a device clock set backwards never rewinds the match. After a long absence each passed window expires at its own deadline, in order.
