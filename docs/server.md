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

## Live matches

The logs hold random ids of matches and profiles, never a name or a code. Matches started and ended, and sockets opened and closed, with the close code of [ONLINE.md](ONLINE.md#rules-of-the-socket):

```bash
docker logs --since=1h ludo-api 2>&1 | grep -E '"msg":"(A match|A socket)'
```

How many matches there are now:

```bash
docker exec ludo-postgres sh -c 'psql -U "$POSTGRES_USER" "$POSTGRES_DB" -c "select status, count(*) from matches group by status"'
```

## Delete a profile on request

For a person who writes in ([delete-profile page](https://ludo.harrsh.com/delete-profile)). It signs in as that profile and deletes it through the API, so a running game gets a bot. Find the profile with "Open the database" below, and check with the person that it is theirs:

```sql
select p.id, p.name, p.created_at, max(s.last_used_at) from players p join sessions s on s.player_id = p.id where p.name = '<name>' group by p.id;
```

Then on the server, with the `id` of that profile. The answer is 204:

```bash
key=$(openssl rand -hex 32)
docker exec ludo-postgres sh -c "psql -U \"\$POSTGRES_USER\" \"\$POSTGRES_DB\" -c \"insert into sessions (token_hash, player_id) values (encode(sha256('$key'), 'hex'), '<id>')\""
curl -i -X DELETE https://api-ludo.harrsh.com/players/me -H "Authorization: Bearer $key" -H 'X-Ludo-Protocol: 1'
```

## Capacity

Measured with the [load test](../README.md#load-test) on 28 December 2026 on a developer computer, not on the server. The API ran in Docker with 1 CPU and 512 MB, and Postgres with 1 CPU. Each game had 2 people, who tapped about a second after their turn came, and 2 bots.

| Games at once | API CPU | API memory | Answer time, 95 of 100 taps | Errors |
| ------------- | ------- | ---------- | --------------------------- | ------ |
| 500           | 31%     | 79 MB      | 4 ms                        | 0      |
| 1500          | 73%     | 127 MB     | 12 ms                       | 0      |
| 2500          | 99%     | 178 MB     | 312 ms                      | 0      |

CPU is the limit: near 2000 games at once the one CPU is full. Real phones add the time of the network.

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
