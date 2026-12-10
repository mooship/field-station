---
name: restyle
description: Change the dashboard's look (colours, type, logo, wording, card icons). Use for any change under theme/ or the ui wording.
---

# Restyle the dashboard

- Edit `theme/theme.css`, `theme/brand.svg` or the wording in `scripts/build-theme.mjs`. Then `node scripts/build-theme.mjs`; never edit `config/ui.yaml`.
- Colours go through the HSL variables in the `:root:root` and `:root:root.dark` blocks. Use `:root:root` before any selector that must beat Gatus's own stylesheet, which loads after `custom.css`.
- No `$` in the CSS. No `data:` favicon (Gatus drops it from `<link>`); the header logo and CSS backgrounds accept data URIs.
- `brand.svg` has one fixed set of colours: the header is dark timber in both modes.
- Restart to apply: `docker compose up -d --force-recreate gatus`, then `node scripts/check-theme-selectors.mjs` (CI runs it too: every class in a selector must exist in Gatus).
- A card icon needs an entry in `config/endpoints.yaml` and a `span[title=...]` line in `theme.css` with the same name; the build fails when they disagree.
- Verify in a real browser at 1280 px and a narrow width, light and dark (`emulate` the colour scheme), and read the text contrast. Look at the page before reporting it done.
- Voice: plain and short. No twee copy.
