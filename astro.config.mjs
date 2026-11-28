import { defineConfig } from "astro/config";

const site = process.env.SITE_URL ?? "https://benjylem.github.io";
const base = process.env.BASE_PATH ?? "/Startup_week_LMC";

export default defineConfig({
  site,
  base,
  trailingSlash: "ignore",
});
