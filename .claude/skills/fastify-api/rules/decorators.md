---
title: Decorators and TypeScript types
---

# Decorators

Use `decorate`, `decorateRequest`, `decorateReply`. Never assign extra properties with `as any`.

The database is not a decorator, it is an argument.

```ts
fastify.decorateRequest('userId', '');
fastify.addHook('onRequest', async (request) => {
  request.setDecorator('userId', await loadUserId(request));
});
```

## Types

Declare every decorator in a `declare module 'fastify'` block.

```ts
declare module 'fastify' {
  interface FastifyRequest {
    userId: string;
  }
}
```

## Rules

- Declare request/reply decorators before use. Never put a shared object as the initial value (it is shared across requests).
- For per-request values, call `decorateRequest` once with an empty value of the type (`''` for a string) and set it in a hook with `setDecorator`. Getters need `{ getter() {} }`.
- Instance decorators are scoped like plugins.
- Check `hasDecorator` / `hasRequestDecorator` when a plugin may load twice.
- Keep types in one place per plugin. Do not repeat the same augmentation in two files.
- Prefer `unknown` plus narrowing to `any`. Use `FastifyRequest`, `FastifyReply`, `FastifyInstance` types from `fastify`.
