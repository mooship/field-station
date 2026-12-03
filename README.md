# Field Station

My personal uptime dashboard: [Gatus](https://github.com/TwiN/gatus) in a container, watching the `/health` endpoint of each of my web projects. Private to my tailnet, so it has no login.

Everything is configuration as code. What is monitored is `config/endpoints.yaml`; the look is `theme/`.

## Run it

Needs a container runtime ([OrbStack](https://orbstack.dev) on macOS) with `docker compose`.

```bash
docker compose up -d      # start, and keep running (restart: always)
docker compose logs -f    # watch it work
docker compose down       # stop
```

The dashboard listens on `127.0.0.1:3001` only. To reach it from other devices on a Tailscale tailnet (HTTPS must be enabled for the tailnet):

```bash
tailscale serve --bg --https=443 3001
```

Run OrbStack at login (`orbctl config set app.start_at_login true`) so the container comes back after a restart.

## Change what is monitored

Edit `config/endpoints.yaml`, then `docker compose restart gatus`. Every endpoint checks for a 200, `status` equal to `ok` in the JSON body, and a response under two seconds. A web project only belongs here once it serves `GET /health`; the contract is in [CLAUDE.md](CLAUDE.md).

## Change the look

`theme/theme.css` and `theme/brand.svg` are the sources. Gatus takes its theme from a YAML string, so a small script generates `config/ui.yaml`:

```bash
node scripts/build-theme.mjs          # regenerate config/ui.yaml
node scripts/build-theme.mjs --check  # CI: fail if it is out of date
```

Site favicons on the cards are small files in `theme/icons/`, embedded as data URIs.

## Move it to another machine

Copy the repo and run `docker compose up -d`. History is the SQLite file in `data/`; copy that folder too to keep it.

## Upgrading

The image is pinned by version and digest in `compose.yaml`. Dependabot proposes upgrades only for releases at least seven days old. See `.claude/skills/upgrade-gatus`.

## Licence

[0BSD](LICENSE): do what you like.
