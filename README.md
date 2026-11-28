# Startup_week_LMC

Static showcase website built with [Astro](https://astro.build) and TypeScript, packaged with Nix and deployed to GitHub Pages.

Live site: https://benjylem.github.io/Startup_week_LMC/

## Develop

The flake lives in `nix/`. Address it with `path:` so the whole repository is its source:

```nu
nix develop $"path:(pwd)?dir=nix"
pnpm install
pnpm dev
```

Inside a git checkout, `nix develop ./nix` is enough.

## Build and check

```nu
nix build $"path:(pwd)?dir=nix#default"
nix run $"path:(pwd)?dir=nix"
nix flake check $"path:(pwd)?dir=nix"
```

`nix build` produces the site in `./result` (served from `/`); `nix run` serves it on port 8080 (`PORT` to change).

## Deploy

Every push to `main` runs `.github/workflows/deploy.yml` and publishes to GitHub Pages. `.github/workflows/ci.yml` runs the Nix checks on pull requests.

After changing dependencies in `package.json`, rebuild with Nix once and replace the `hash` of `fetchPnpmDeps` in `nix/flake.nix` with the one Nix reports.

## Custom domain

Add `public/CNAME` containing the domain, then set `SITE_URL=https://your.domain` and `BASE_PATH=/` as `env` on the `withastro/action` step in `deploy.yml`.
