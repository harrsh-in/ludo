---
title: Plugins and Encapsulation
---

# Plugins and encapsulation

Each `register()` makes a child scope. Decorators, hooks and error handlers added inside stay inside, unless the plugin is wrapped with `fastify-plugin`.

## Which one to use

- Plain plugin (scoped): routes for one area, area-only hooks and guards.
- `fastify-plugin` (shared, not installed yet): decorators or hooks that sibling and parent code must see (database, auth).

```ts
import fp from 'fastify-plugin';

export const drizzlePlugin = fp(
  (fastify, connections, done) => {
    fastify.decorate('database', connections.database);
    fastify.addHook('onClose', async () => {
      await connections.pool.end();
    });
    done();
  },
  { name: 'drizzle', dependencies: [] },
);
```

- Set `name` so other plugins can list it in `dependencies`.
- Plugins with `done` callback: call `done()` once. Async plugin: no `done`.
- Pass options as the second argument of `register`. Do not read globals.

## Rules

- Register shared plugins (database, auth) before the routes that use them.
- Put guards in a scoped plugin, then register routes inside it. Routes outside stay open.
- Do not wrap route plugins with `fastify-plugin`. It leaks hooks to other routes.
- Do not decorate the same name twice. Check `fastify.hasDecorator('x')` in shared plugins.
- Use `prefix` on `register` for route groups. Do not repeat the prefix in each route.
- No autoload here. Register each plugin by hand in `buildApp`.
