---
title: CORS and Security
---

# CORS and security

No CORS plugin is used: no browser calls the API.

## Rules

- An HTML answer sets its own `content-security-policy` and `x-content-type-options`.
- Answers that hold a token or a code use `cache-control: no-store`.
- Rate limiting: use `@fastify/rate-limit` in the plugin of the routes (`src/modules/health/health.routes.ts`).
- Trust `request.ip` only when `trustProxy` is set correctly.
- Never put secrets in query strings.
