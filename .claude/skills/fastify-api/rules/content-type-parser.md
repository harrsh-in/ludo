---
title: Content Type Parsers
---

# Content type parsers

Fastify parses JSON and plain text by default. Add a parser only for another type, or for raw bodies (for example auth handler needs the original body).

```ts
fastify.addContentTypeParser(
  'application/x-custom',
  { parseAs: 'buffer', bodyLimit: 1_048_576 },
  (request, body, done) => {
    try {
      done(null, parse(body));
    } catch (err) {
      done(Object.assign(err as Error, { statusCode: 400 }));
    }
  },
);
```

## Rules

- Always set `bodyLimit` on custom parsers. Keep it small.
- Parse errors must carry `statusCode: 400`. Otherwise the client sees 500.
- Parsers are scoped. Add inside the plugin that needs it. Do not make it global.
- To replace the JSON parser, use `removeContentTypeParser` first, in that scope only.
- Per-route limit: `{ bodyLimit: 10_000 }` in route options.
- Never `eval` or trust the parsed value. Validate it with a zod schema after.
