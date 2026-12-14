# Data retention
- Cleanup job runs every 24 h.
- Deletes rooms, matches, action receipts and resume grants that ended or expired more than 24 h ago.
- Also deletes unfinished games with no human activity for 24 h. Any human roll, move, join or resume keeps a game. Timeouts and bot turns do not count.
- 12 h or 6 h horizon also acceptable to the owner if engineering prefers.
- No match history kept.
- One PostgreSQL backup kept; each new backup replaces the previous one.
