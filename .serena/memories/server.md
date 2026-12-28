# Server, web and secrets

- The server is for online play (`docs/ONLINE.md`). The offline game does not use it.
- Addresses: `https://ludo.harrsh.com` for the web pages and `https://api-ludo.harrsh.com` for the API (user choice). The web pages are live, and the user set up DNS, the Infisical `prod` secrets, the backup bucket and the firewall. `PLAY_GAMES_*` are set in `prod`. The API is not deployed yet: the first deploy stopped at the backup, as R2 refused the backup keys.
- The SSH name of the server is `harrsh-vps`. A change of a web page alone needs no full deploy: copy the file with rsync to `/var/www/ludo/`.
- The server is shared with other sites of the user, Nudge included, so ports and nginx files must not clash. The API of Ludo uses port 8011.
- Web pages are plain HTML and CSS with no JavaScript.
- A deploy is started by hand from `scripts/manage.sh`. There is no CI/CD.
- Secrets come from Infisical: `dev` for this computer, `prod` for the server. Ludo has its own Infisical project, named `ludo` and set up, not the one of Nudge.
- Run API commands inside `api/`, as migrations are found from the working directory.
- TypeScript stays below 6.1 while typescript-eslint does not support newer.
