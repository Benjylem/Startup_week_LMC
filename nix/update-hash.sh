flake_file=nix/flake.nix
placeholder="sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="

if [ ! -f "$flake_file" ]; then
  echo "run this from the repository root (nix/flake.nix not found)" >&2
  exit 1
fi

current=$(grep -o 'hash = "sha256-[^"]*"' "$flake_file" | head -n 1 | cut -d'"' -f2)
if [ -z "$current" ]; then
  echo "no pnpm deps hash found in $flake_file" >&2
  exit 1
fi

sed -i.bak "s|$current|$placeholder|" "$flake_file"
rm -f "$flake_file.bak"

log=$(mktemp)
trap 'rm -f "$log"' EXIT

if nix build "path:$PWD?dir=nix#default.pnpmDeps" --no-link 2>"$log"; then
  echo "unexpected: build succeeded with a placeholder hash" >&2
  sed -i.bak "s|$placeholder|$current|" "$flake_file"
  rm -f "$flake_file.bak"
  exit 1
fi

new=$(grep -o 'got: *sha256-[^ ]*' "$log" | head -n 1 | sed 's/got: *//')
if [ -z "$new" ]; then
  sed -i.bak "s|$placeholder|$current|" "$flake_file"
  rm -f "$flake_file.bak"
  cat "$log" >&2
  echo "could not read the new hash from the build output; flake.nix restored" >&2
  exit 1
fi

sed -i.bak "s|$placeholder|$new|" "$flake_file"
rm -f "$flake_file.bak"

if [ "$new" = "$current" ]; then
  echo "hash unchanged: $current"
else
  echo "hash updated: $current -> $new"
fi
