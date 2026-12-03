# Field Station

A Gatus uptime dashboard in a container, monitoring the `/health` endpoint of my web projects. Single maintainer, private to a tailnet, public repo. Claude Code is the only tool used here, so this file is the single source of instructions.

## Layout

- `compose.yaml`: the container, pinned by version and digest. Loopback port 3001 only.
- `config/endpoints.yaml`: what is monitored. Hand-edited.
- `config/ui.yaml`: generated from `theme/` by `scripts/build-theme.mjs`. Never edit by hand.
- `theme/`: `theme.css`, `brand.svg`, `icons/` (one favicon per monitored site).
- `.claude/skills/`: the procedures; load the one that matches the task. `.claude/agents/`: `implementer` and `fresh-eyes-reviewer`, both `sonnet`.

## Commands

```bash
node scripts/build-theme.mjs --check   # must pass; run without --check after editing theme/
docker compose config -q               # validate compose.yaml
docker compose up -d && docker compose logs --tail 50 gatus   # run and look for config errors
```

## The `/health` contract

A web project is monitored only if `GET /health` returns 200 with JSON `{"status":"ok"}`, `Cache-Control: no-store`, and nothing else: no database, secrets, version or user data. Liveness only. The skill `add-health-endpoint` is the standard recipe for adding it to a project.

## Rules

- **No secrets, ever.** This repo is public. No tokens, webhook URLs, passwords or private hostnames in any file, commit message or PR. Alert credentials, if added later, come from environment variables (`${NAME}` in Gatus config) kept out of git (`.env` is ignored); only names go in `.env.example`.
- **Dependency age.** Never upgrade the Gatus image, a GitHub Action or any dependency to a release published less than 7 days ago. Dependabot is configured with a 7-day cooldown; do not work around it. Pin the image by digest and actions by commit SHA.
- **Data is state.** `data/` holds the check history. Never delete or commit it without asking.
- **Theme.** CSS goes through Gatus's HSL variables with the `:root:root` specificity trick, because Gatus loads its own stylesheet after `custom.css`. No `$` in `theme.css` (Gatus substitutes environment variables). Data URIs do not work for favicon links; the logo and card icons are fine.
- **Verify visually.** After a theme change, load the dashboard in light and dark mode and look at it before calling it done.
- **Commits and PRs.** Conventional Commits. Work on a branch, open a PR, let CI pass, squash-merge. No assistant attribution in PR text. Issues and PRs are public: plain facts, neutral voice, no personal details.

## Autonomy

Work end to end without asking: change config or theme, run the checks, open the PR and merge it when every required check is green. Stop and ask only for the human-only steps: anything that publishes, changes who may publish, approves a deployment, touches credentials, or deletes `data/`.

## Models

`haiku` for mechanical checks, `sonnet` by default (implementation, reviews), `opus` only for a hard, consequential question after `sonnet` has failed. Set the model on every `Agent` call; leaving it out inherits the session's model.
