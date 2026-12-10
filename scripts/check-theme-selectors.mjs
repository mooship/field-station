#!/usr/bin/env node
// Fails when theme.css names a class that the running Gatus no longer ships, so an upgrade that
// renames Tailwind classes cannot silently break the look. Usage: check-theme-selectors.mjs [base-url]
// It proves the class names exist, not that the markup is unchanged: still look at the page.
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const base = process.argv[2] ?? "http://127.0.0.1:3001";
const root = join(dirname(fileURLToPath(import.meta.url)), "..");

// Selector text only, with comments and [attribute="values"] removed so hostnames are not classes.
const selectors = [...readFileSync(join(root, "theme", "theme.css"), "utf8")
  .replace(/\/\*[\s\S]*?\*\//g, "")
  .matchAll(/([^{}]+)\{/g)].map((m) => m[1].trim()).filter((s) => !s.startsWith("@"));
const classes = new Set(selectors.flatMap((s) =>
  [...s.replace(/\[[^\]]*\]/g, "").matchAll(/\.((?:[A-Za-z_][\w-]*)(?:\\\.\d+)?)/g)].map((m) => m[1].replace(/\\/g, ""))));

const get = async (path) => {
  const res = await fetch(new URL(path, base));
  if (!res.ok) throw new Error(`${path}: HTTP ${res.status}`);
  return res.text();
};
const page = await get("/");
const assets = [...page.matchAll(/(?:src|href)="(\/(?:js|css)\/[^"]+)"/g)].map((m) => m[1]).filter((p) => !p.endsWith("custom.css"));
const shipped = (await Promise.all(assets.map(get))).join("\n");

const missing = [...classes].filter((c) => !shipped.includes(c));
if (missing.length) {
  console.error(`theme.css uses classes Gatus does not ship: ${missing.join(", ")}`);
  process.exit(1);
}
console.log(`${classes.size} theme classes found in ${assets.length} Gatus assets.`);
