---
title: Logging
---

# Logging

Logger is one pino instance from `src/lib/logger.ts`, passed into `buildApp`.

## Rules

- In a handler use `request.log`. Elsewhere use the injected logger. Do not create new pino instances.
- Use child loggers for context: `logger.child({ module: 'orders' })`.
- Log objects first, message second: `log.info({ orderId }, 'Order saved')`. Errors under key `error`.
- Levels: `error` needs action, `warn` odd but handled, `info` normal events, `debug` dev only.
- Never log secrets, tokens, passwords, cookies, or full request bodies. The logger has no `redact` option: its error serializers in `src/lib/logger.ts` remove what a user typed.
- No `console.log` in API code.
- pino-pretty only in development. Production writes JSON.
