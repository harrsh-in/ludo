---
title: Hooks and Lifecycle
---

# Hooks and lifecycle

Request order: `onRequest` → `preParsing` → `preValidation` → `preHandler` → handler → `preSerialization` → `onSend` → `onResponse`. Also: `onError`, `onTimeout`, `onRequestAbort`. App hooks: `onRoute`, `onRegister`, `onReady`, `onListen`, `onClose`.

## Pick the right hook

- `onRequest`: host/origin checks, auth guards. Body is not parsed yet.
- `preValidation` / `preHandler`: body is parsed. Load data the handler needs.
- `onSend`: change headers or payload (security headers, no-store).
- `onResponse`: logging, metrics. Reply is already sent.
- `onReady`: check connections before accepting traffic.
- `onClose`: close pools and clients (database).

## Async vs callback

- Async hook: do not take `done`. Return or throw. Never mix `async` with `done`.
- Callback hook: call `done()` once. Pass an error to `done(err)` to stop the request.

```ts
fastify.addHook('onRequest', async (request) => {
  if (!isAllowed(request)) throw new AppError('FORBIDDEN', 'Not allowed.', 403);
});

fastify.addHook('onRequest', (request, _reply, done) => {
  done(
    isAllowed(request)
      ? undefined
      : new AppError('FORBIDDEN', 'Not allowed.', 403),
  );
});
```

## Short-circuit

In an async hook, `return reply.send(...)` ends the request. Do not also throw.

## Scope

- A hook added with `fastify.addHook` applies to the current plugin and its children only.
- Hook in a plugin wrapped with `fastify-plugin` applies to the parent too. Avoid this for guards.
- Route-level hooks: `fastify.get('/x', { onRequest: [guard] }, handler)`.
- Order: hooks run in the order they are added.

## Rules

- Do not do slow work in `onRequest`. Every request pays for it.
- Do not read `request.body` before `preValidation`.
- Do not forget `onClose` for anything opened in `onReady` or a plugin.
- Use `request.routeOptions.config` for per-route flags read inside hooks.
