# Infrastructure
- Monorepo: Turborepo + pnpm. apps/mobile (Flutter), apps/server (Fastify), packages/rules (shared JSON rule fixtures).
- Backend: Fastify in TypeScript.
- Server runs locally until the whole game is developed; VPS deployment comes just before release.
- Database: PostgreSQL in Docker (local during development, the owner's VPS in production). PostgreSQL is the authoritative store.
- Redis allowed only if a measured need appears; never the authoritative store for match state or receipts.
- No constant polling. Join/Roll/Move over HTTPS with action IDs. One WebSocket per open game screen pushes each committed snapshot.
- Firebase Cloud Messaging sends turn notifications to backgrounded online players. Notifications never change deadlines.
