---
title: Error Handling
---

# Error handling

`src/lib/errors.ts` has `AppError` (`code`, message, status) and `handleError`, the central error handler set in `buildApp`. `parseInput` (`src/lib/parse-input.ts`) checks a body or a query with a zod schema.

## Rules

- Throw `AppError` for expected failures. Message must be safe to show to a user.
- Do not send error responses by hand in handlers. Throw and let the handler format it.
- Async handler: throw or return. Never call `reply.send` and also return a different value.
- Unknown errors: log with `request.log.error({ error })`, return a generic 500. Never leak stack traces or SQL in production.
- Status code must match meaning: 400 bad input, 401 not signed in, 403 not allowed, 404 missing, 409 conflict, 429 too many, 5xx server fault.
- Validation errors from `parseInput` become `VALIDATION_ERROR` with 400.
- A scoped `setErrorHandler` inside a plugin overrides the parent for that scope only. Use it sparingly.
- Handle database errors in one place, not per route.
- `onError` hook is for logging side effects only. It cannot change the response.
