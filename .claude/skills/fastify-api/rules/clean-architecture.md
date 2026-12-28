---
title: Clean Architecture
---

# Clean architecture

Layers in this repo: route → service → database (drizzle). Dependencies point inward only.

- Route: HTTP only. Parse input, call service, build response. No SQL.
- Service (`*.service.ts`): business rules. No `request` or `reply` objects. Takes plain arguments and dependencies (`database`).
- Database: queries through drizzle in `src/db/`. Services own transactions.
- Shared helpers in `lib/`. Cross-cutting pieces (database, auth guard) are plugins that decorate the instance.

## Rules

- Inject dependencies explicitly as function arguments. Do not import a global connection inside a service.
- A service must be testable without starting Fastify.
- Do not import route files from services.
- Domain errors are `AppError`. Services throw them. Routes do not catch just to rethrow.
- Put code in the module that owns it. Move to `lib/` only when two modules need it.
