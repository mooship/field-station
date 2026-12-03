---
name: upgrade-gatus
description: Upgrade the pinned Gatus image to a newer release. Use when a new Gatus version is out, or when Dependabot opens an image PR.
---

# Upgrade Gatus

1. Find the latest stable release: `gh api 'repos/TwiN/gatus/releases?per_page=6' --jq '.[] | select(.prerelease==false) | "\(.tag_name) \(.published_at)"'`.
2. **Age rule: skip any release published less than 7 days ago.** Take the newest release that is at least 7 days old. If that is the version already pinned, stop.
3. Read the release notes between the two versions for breaking config or UI changes (the theme depends on Gatus's HSL variables and the `endpoint` card markup).
4. `docker pull ghcr.io/twin/gatus:<tag>`, read the digest with `docker image inspect --format '{{index .RepoDigests 0}}'`, and update `image:` in `compose.yaml` to `<tag>@sha256:<digest>`.
5. `docker compose up -d --force-recreate gatus`, check the logs, and open the dashboard in light and dark mode: the theme, favicons on the cards and the header logo must all still work.
6. Branch, commit (`chore(deps): gatus <tag>`), PR, merge when green.
