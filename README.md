# Startup_week_LMC

Static showcase website built with [Astro](https://astro.build) and TypeScript, packaged with Nix and deployed to GitHub Pages.

Live site: https://benjylem.github.io/Startup_week_LMC/

## Develop

The flake lives in `nix/` so that Nix copies only that folder into the store, not ignored files such as `node_modules`. Run all commands from the repository root.

```nu
nix develop ./nix
pnpm install
pnpm dev
```

## Build and check

The site sources sit outside the flake, so building them needs `--impure`: the flake then reads the current directory and copies only an allowlist of files (`package.json`, `pnpm-lock.yaml`, `astro.config.mjs`, `tsconfig.json`, `src`, `public`).

```nu
nix build ./nix --impure
nix run ./nix --impure
nix flake check ./nix --impure
```

`nix build` produces the site in `./result` (served from `/`); `nix run` serves it on port 8080 (`PORT` to change). In CI the checkout is a git repository, so the same commands work without `--impure`.

## Deploy

Every push to `main` runs `.github/workflows/deploy.yml` and publishes to GitHub Pages. `.github/workflows/ci.yml` runs the Nix checks on pull requests.

After changing dependencies in `package.json` or `pnpm-lock.yaml`, refresh the `fetchPnpmDeps` hash in `nix/flake.nix` from the repository root:

```nu
nix run ./nix#update-hash
```

## Custom domain

Add `public/CNAME` containing the domain, then set `SITE_URL=https://your.domain` and `BASE_PATH=/` as `env` on the `withastro/action` step in `deploy.yml`.
