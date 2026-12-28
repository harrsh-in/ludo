---
title: Route Best Practices
---

# Routes

- One file per area: `modules/<domain>/*.routes.ts`. Routes parse input, call a service, return the response.
- Group with `register(plugin, { prefix })`. Do not repeat prefixes.
- Handlers are `async` and return the value (or `reply.send` then `return reply`). Do not mix with `done`.
- Validate input with zod schemas and `parseInput`. No Fastify `schema:` option here.
- Per-route settings go in `config` and are read from `request.routeOptions.config`.
- Guard protected routes with one scoped auth plugin. Do not check auth inside each handler.
- Use correct methods: GET read, POST create, PUT/PATCH update, DELETE remove. Never change data in GET.
- Keep handlers thin. Business logic goes to services.
- Name routes by resource, plural, no verbs in the path when the method says it.
