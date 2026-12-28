# Running the server

Work on the server after it is live. The steps for a release are in [api-release.md](api-release.md).

Sign in with SSH first, then run the commands on the server.

## Rules

- Never add `ports:` to `postgres` or `redis`. The port of `api` always starts with `127.0.0.1:`, as Docker opens any other port past the firewall.
- Never set `trustProxy` in `api/src/app.ts` to `true`. An attacker could then invent an address for each request and pass the rate limits.

## Logs

```bash
docker logs --tail=100 ludo-api
```

## Open the database

```bash
docker exec -it ludo-postgres sh -c 'psql -U "$POSTGRES_USER" "$POSTGRES_DB"'
docker exec -it ludo-redis redis-cli
```

For a desktop program, make a tunnel. Run both commands on your computer. The first one prints the address for the second one:

```bash
ssh <server> "docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' ludo-postgres"
ssh -N -L 5433:<address>:5432 <server>
```

## Backups

The `backup` service saves Postgres once a day and deletes a backup after 30 days. Redis needs no backup.

Look at them once a week, as nothing sends a message when one fails:

```bash
docker exec ludo-backup restic snapshots
docker logs --tail=20 ludo-backup
```

Test a restore. It uses a separate database and does not touch the real one:

```bash
docker exec ludo-backup sh -c 'createdb restored && restic dump latest ludo.dump | pg_restore --exit-on-error --no-owner -d restored'
docker exec ludo-backup psql -d restored -c '\dt'
docker exec ludo-backup dropdb restored
```
