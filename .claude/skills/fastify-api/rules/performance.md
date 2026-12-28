---
title: Performance
---

# Performance

- Do not block the event loop. No sync file or crypto calls, no big loops in handlers. Move CPU work off the hot path and limit concurrency.
- Stream large responses (`reply.send(stream)`). Do not buffer big files in memory.
- Set limits: `bodyLimit`, `requestTimeout`, database pool size.
- Run independent queries in parallel with `Promise.all`, but not inside a transaction: it has one connection. Do not loop queries one by one (N+1). Batch.
- Select only needed columns. Paginate lists.- Reuse connections (pools). Create them once at startup.
- Measure before tuning.
