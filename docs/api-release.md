# Release of the server

How to put the API (`api/`) and the web pages (`web/`) on the server. For a new release see [Every release](#every-release). [A new server](#a-new-server) is only for a server that is built again.

Other work: [running the server](server.md) and [the Android app](release.md). When the app needs something new from the server, release the server first. The offline game does not use it.

The API listens on `127.0.0.1:8011` of the server.

## How it works

- You run one script on your computer. It builds and starts everything on the server over SSH, and puts the web pages and the nginx files there.
- The server needs Docker with Compose, nginx, rsync, and an SSH login that may use Docker, write to `/var/www` and `/etc/nginx`, and reload nginx. No code of this repository has to be there.
- Postgres and its backup are shared with other apps. They are set up in the `app-infra` folder, which must lie next to this repository. The deploy starts them when they are not running.
- The secrets come from Infisical on your computer.
- Requests go from Cloudflare to nginx on the server. It passes them on to the API, and serves the web pages itself from `/var/www/ludo`. Nobody but Cloudflare gets an answer.

## A new server

Do these steps once, in order. Check first that nothing else uses port 8011.

### Step 1: Cloudflare

In the dashboard of `harrsh.com`. The settings below, except DNS and the certificate, count for every site of the domain.

- DNS: `A` records for `ludo` and `api-ludo` with the address of the server, "Proxied" on.
- SSL/TLS mode: "Full (strict)".
- SSL/TLS > Origin Server > Create Certificate, for `ludo.harrsh.com` and `api-ludo.harrsh.com`.
- SSL/TLS > Origin Server > Authenticated Origin Pulls: on.
- "Always Use HTTPS": on.
- Bot Fight Mode: off. It can block the app.
- Network > WebSockets: on. Live games use it.

### Step 2: secrets

Local work reads the Infisical environment `dev`, the server only `prod`.

- The Infisical project of this app is linked with `infisical init` in the root of this repository.
- The environment `dev` has the same names as `prod`. Local commands fail without it. Keep its database password the same as long as the local Docker volume exists, as Postgres keeps the one it was made with.
- The shared Postgres and the backups have their own secrets, once for all apps: see the README of `app-infra`.
- `prod` holds:

| Name                                  | Value                                                                        |
| ------------------------------------- | ---------------------------------------------------------------------------- |
| `POSTGRES_USER`, `POSTGRES_DB`        | `ludo`: the user and database of this app in the shared Postgres             |
| `POSTGRES_PASSWORD`, `REDIS_PASSWORD` | New ones, each from `openssl rand -hex 32`                                   |
| `DATABASE_URL`, `REDIS_URL`           | With the new passwords and the hosts `postgres` and `redis`, not `127.0.0.1` |
| `ORIGIN_CERTIFICATE`, `ORIGIN_KEY`    | The certificate and key from step 1. Cloudflare shows the key only once      |

- `PLAY_INTEGRITY_SERVICE_ACCOUNT`: the JSON key of the service account ([app release](release.md#what-is-set-up)). The API does not start without it.
- For Play Games sign in also `PLAY_GAMES_CLIENT_ID` and `PLAY_GAMES_CLIENT_SECRET`, of the game server credential in Play Console. Without them people play as guests.

The optional ones are in the [README](../README.md#setup), and their defaults are fine.

### Step 3: nginx

Run these from the root of this repository. `<server>` is the SSH name of the server.

- Copy the certificate and the key from Infisical to the server:

```bash
infisical run --env=prod --silent --log-level=warn -- sh -c 'printf "%s\n" "$ORIGIN_CERTIFICATE"' | ssh <server> 'cat > /etc/ssl/cloudflare/ludo.harrsh.com.pem'
infisical run --env=prod --silent --log-level=warn -- sh -c 'printf "%s\n" "$ORIGIN_KEY"' | ssh <server> 'umask 077 && cat > /etc/ssl/cloudflare/ludo.harrsh.com.key'
```

The deploy installs the sites (`api/nginx/`) into `/etc/nginx/ludo` and switches them on. If nginx finds an error, the old files come back and the other sites keep running.

A new server also needs `authenticated_origin_pull_ca.pem` in `/etc/ssl/cloudflare/` ([Cloudflare](https://developers.cloudflare.com/ssl/origin-configuration/authenticated-origin-pull/set-up/global/)), and its addresses in `/etc/nginx/snippets/cloudflare-real-ip.conf`.

### Step 4: firewall

Allow only SSH and the web ports. Allow SSH before you turn the firewall on, or you lock yourself out.

### Step 5: deploy and test

- Do [Every release](#every-release).
- Do the [full test](#full-test).
- Look at the first backup and test a restore (the README of `app-infra`).

### Step 6: get a message when something fails

- An uptime service calls `https://api-ludo.harrsh.com/health` every minute.
- A message for log lines with `"level":"error"` or `"level":"fatal"`.
- The logs hold IP addresses. The privacy page says the oldest are deleted to make room for new ones: Docker keeps 30 MB of the API's, and nginx needs log rotation on the server. A change of this goes into `web/public/privacy.html` and `delete-profile.html`.

## Every release

1. Run the checks. Every step must pass:

   ```bash
   bash scripts/check.sh
   (cd api && pnpm audit --prod)
   ```

2. Look for updates with `pnpm outdated` in `api/`. For new images, change the version and digest in `api/docker-compose.yml` and `api/Dockerfile`, and for Postgres as the README of `app-infra` tells.
3. Deploy. Choose "Deploy to the server" and type the SSH name of the server:

   ```bash
   bash scripts/manage.sh
   ```

   It builds, makes a backup, applies the migrations, starts the new version, publishes the web pages with the nginx files, and checks that both sites answer. It stops at the first step that fails.

4. Open <https://api-ludo.harrsh.com/health>. It must answer 200, which means that the API, Postgres and Redis work.
5. Check that a script gets no profile. Both must answer 403 `INTEGRITY_FAILED`. A 503 means that Google cannot be asked: look at the logs.

   ```bash
   for token in '' fake; do
     curl -i -X POST https://api-ludo.harrsh.com/players -H 'X-Ludo-Protocol: 1' -H 'Content-Type: application/json' -H "x-integrity-token: $token" -d '{"name":"Kabir"}'
     curl -i -X DELETE https://api-ludo.harrsh.com/players/me -H 'X-Ludo-Protocol: 1' -H "x-integrity-token: $token"
   done
   ```

6. Open <https://ludo.harrsh.com>.

## Full test

Do it on a new server, and after a change to sign-in, nginx or the network. `<code>` is the code of a lobby, or any 6 digits for the page alone.

| Step                                                 | Expected                             |
| ---------------------------------------------------- | ------------------------------------ |
| `curl -k https://<address of the server>`            | An error, no page                    |
| Connect to the Postgres and Redis ports from outside | Refused                              |
| Open the address with `http://`                      | It moves to `https://` or is refused |
| Call `/health` 31 times within a minute              | The last one is 429                  |

The socket, with the app from Google Play (Internal testing) on two phones, as the live server refuses a sign up from other builds:

| Step                                                       | Expected                                              |
| ---------------------------------------------------------- | ----------------------------------------------------- |
| Create a game on one, share it, join on the other, play    | Both show the same board at the same time             |
| Airplane mode on one for 10 seconds                        | "Reconnecting...", then the game goes on              |
| Close the app on one for a minute, then open it and return | The game is as the other one sees it                  |
| Run `docker restart ludo-api` on the server during a game  | Both connect again, and a die already rolled stays    |

The link:

| Step                                                                | Expected                                           |
| ------------------------------------------------------------------- | -------------------------------------------------- |
| `curl -i https://ludo.harrsh.com/.well-known/assetlinks.json`       | 200, `content-type: application/json`, no redirect |
| `curl https://ludo.harrsh.com/join/<code>`                          | The page with that code                            |
| Tap a link on a phone without the app                               | The page with the code and the Google Play button  |
| Tap a link on a phone with the app from Google Play                 | Ludo opens Play Online with the code filled in     |
| `adb shell pm get-app-links com.harrsh.ludo` with that phone on USB | `ludo.harrsh.com: verified`                        |
| Open <https://ludo.harrsh.com/delete-profile>                       | The page                                           |

## Sources

- Cloudflare: [origin pulls](https://developers.cloudflare.com/ssl/origin-configuration/authenticated-origin-pull/set-up/global/), [Bot Fight Mode](https://developers.cloudflare.com/bots/get-started/bot-fight-mode/)
- Fastify: [`trustProxy`](https://fastify.dev/docs/latest/Reference/Server/#trustproxy)
