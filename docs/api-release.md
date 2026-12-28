# Release of the server

How to put the API (`api/`) and the web pages (`web/`) on the server. Do part 1 once, in order. Do part 2 for every release.

Other work: [running the server](server.md) and [the Android app](release.md). v1 of the game does not use the API.

The API listens on `127.0.0.1:8011` of the server. Before the first deploy, check that nothing else uses this port.

## How it works

- You run one script on your computer. It builds and starts everything on the server over SSH, and puts the web pages and the nginx files there.
- The server needs Docker with Compose, nginx, rsync, and an SSH login that may use Docker, write to `/var/www` and `/etc/nginx`, and reload nginx. No code of this repository has to be there.
- The secrets come from Infisical on your computer.
- Requests go from Cloudflare to nginx on the server. It passes them on to the API, and serves the web pages itself from `/var/www/ludo`. Nobody but Cloudflare gets an answer.

## 1. Once, before the first release

### Step 1: Cloudflare

In the dashboard of `harrsh.com`. The settings below, except DNS and the certificate, count for every site of the domain.

- [ ] DNS: `A` records for `ludo` and `api-ludo` with the address of the server, "Proxied" on.
- [ ] SSL/TLS mode: "Full (strict)".
- [x] SSL/TLS > Origin Server > Create Certificate, for `ludo.harrsh.com` and `api-ludo.harrsh.com`.
- [x] SSL/TLS > Origin Server > Authenticated Origin Pulls: on.
- [ ] "Always Use HTTPS": on.
- [ ] Bot Fight Mode: off. It can block the app.

### Step 2: secrets

Local work reads the Infisical environment `dev`, the server only `prod`.

- [ ] Make a new Infisical project for this app and link it with `infisical init` in the root of this repository.
- [ ] Make the environment `dev` as a copy of `prod`. Local commands fail without it. Keep the database and Redis passwords the same as long as the local Docker volume exists, as Postgres keeps the one it was made with.
- [ ] Make a private R2 bucket for the backups, and a token that can read and write only that bucket.
- [ ] Fill these in `prod`:

| Name                                               | Value                                                                                            |
| -------------------------------------------------- | ------------------------------------------------------------------------------------------------ |
| `POSTGRES_PASSWORD`, `REDIS_PASSWORD`              | New ones, each from `openssl rand -hex 32`                                                       |
| `DATABASE_URL`, `REDIS_URL`                        | With the new passwords and the hosts `postgres` and `redis`, not `127.0.0.1`                     |
| `ORIGIN_CERTIFICATE`, `ORIGIN_KEY`                 | The certificate and key from step 1. Cloudflare shows the key only once                          |
| `RESTIC_REPOSITORY`                                | `s3:https://<account>.r2.cloudflarestorage.com/<bucket>`                                         |
| `RESTIC_PASSWORD`                                  | From `openssl rand -hex 32`. Keep a copy in a password manager: without it no backup can be read |
| `BACKUP_ACCESS_KEY_ID`, `BACKUP_SECRET_ACCESS_KEY` | The R2 token                                                                                     |

For Play Games sign in also `PLAY_GAMES_CLIENT_ID` and `PLAY_GAMES_CLIENT_SECRET`, of the game server credential in Play Console. Without them people play as guests.

`POSTGRES_USER` and `POSTGRES_DB` are needed too. The optional ones are in the [README](../README.md#setup), and their defaults are fine.

### Step 3: nginx

Run these from the root of this repository. `<server>` is the SSH name of the server.

- [x] Copy the certificate and the key from Infisical to the server:

```bash
infisical run --env=prod --silent --log-level=warn -- sh -c 'printf "%s\n" "$ORIGIN_CERTIFICATE"' | ssh <server> 'cat > /etc/ssl/cloudflare/ludo.harrsh.com.pem'
infisical run --env=prod --silent --log-level=warn -- sh -c 'printf "%s\n" "$ORIGIN_KEY"' | ssh <server> 'umask 077 && cat > /etc/ssl/cloudflare/ludo.harrsh.com.key'
```

The deploy installs the sites (`api/nginx/`) into `/etc/nginx/ludo` and switches them on. If nginx finds an error, the old files come back and the other sites keep running.

A new server also needs `authenticated_origin_pull_ca.pem` in `/etc/ssl/cloudflare/` ([Cloudflare](https://developers.cloudflare.com/ssl/origin-configuration/authenticated-origin-pull/set-up/global/)), and its addresses in `/etc/nginx/snippets/cloudflare-real-ip.conf`.

### Step 4: firewall

- [ ] Allow only SSH and the web ports. Allow SSH before you turn the firewall on, or you lock yourself out.

### Step 5: deploy and test

- [ ] Do part 2.
- [ ] Do the full test at the end of this page.
- [ ] Look at the first backup and test a restore ([server.md](server.md#backups)).

### Step 6: get a message when something fails

- [ ] Decide who gets the messages.
- [ ] An uptime service calls `https://api-ludo.harrsh.com/health` every minute.
- [ ] A message for log lines with `"level":"error"` or `"level":"fatal"`.
- [ ] Decide where logs are kept and for how long, as they hold IP addresses.

## 2. Every release

1. Run the checks. Every step must pass:

   ```bash
   bash scripts/check.sh
   (cd api && pnpm audit --prod)
   ```

2. Look for updates with `pnpm outdated` in `api/`. For new images, change the version and digest in `api/docker-compose.yml` and `api/Dockerfile`. A new main version of Postgres also needs a data upgrade.
3. Deploy. Choose "Deploy to the server" and type the SSH name of the server:

   ```bash
   bash scripts/manage.sh
   ```

   It builds, makes a backup, applies the migrations, starts the new version, publishes the web pages with the nginx files, and checks that both sites answer. It stops at the first step that fails.

4. Open <https://api-ludo.harrsh.com/health>. It must answer 200, which means that the API, Postgres and Redis work.
5. Open <https://ludo.harrsh.com>.

## Full test

Do it after the first deploy, and after a change to sign-in, nginx or the network.

| Step                                                 | Expected                             |
| ---------------------------------------------------- | ------------------------------------ |
| `curl -k https://<address of the server>`            | An error, no page                    |
| Connect to the Postgres and Redis ports from outside | Refused                              |
| Open the address with `http://`                      | It moves to `https://` or is refused |
| Call `/health` 31 times within a minute              | The last one is 429                  |

## Sources

- Cloudflare: [origin pulls](https://developers.cloudflare.com/ssl/origin-configuration/authenticated-origin-pull/set-up/global/), [Bot Fight Mode](https://developers.cloudflare.com/bots/get-started/bot-fight-mode/)
- Fastify: [`trustProxy`](https://fastify.dev/docs/latest/Reference/Server/#trustproxy)





