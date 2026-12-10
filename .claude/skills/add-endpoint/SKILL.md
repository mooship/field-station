---
name: add-endpoint
description: Add, change or remove a monitored site in config/endpoints.yaml, with its favicon on the dashboard card. Use when a project should be watched, renamed, or retired.
---

# Add an endpoint

1. The project must serve `GET /health` first. If it does not, use `add-health-endpoint` and wait for the deploy: a monitor on a missing route shows the site as down.
2. Check the live URL: `curl -si https://<host>/health` must show 200 and `{"status":"ok"}`.
3. Add the entry to `config/endpoints.yaml` with `<<: *defaults`. Use a short `name` and a `group`; the name is also the key the theme matches on.
4. Favicon: fetch the site's own icon into a scratch directory, check it is an SVG or PNG with no scripts, and copy it to `theme/icons/<slug>.svg|png`. Keep it small (under about 8 KB; resize a PNG to 32 px).
5. In `theme/theme.css` add `.endpoint:has(h3 span[title="<name>"]) { --fav: url("{{icon:<slug>}}"); }` beside the others.
6. `node scripts/build-theme.mjs`, then `docker compose up -d --force-recreate gatus`, check `docker compose logs gatus` for errors and look at the dashboard.
7. Remove an endpoint by deleting its entry, its icon and its theme line. History for a removed endpoint stays in `data/` and is harmless.
8. Land it with the `land-pr` skill (commit `feat: monitor <name>`).
