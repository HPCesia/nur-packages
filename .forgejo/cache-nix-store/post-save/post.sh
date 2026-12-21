set -eu

if [ -f /tmp/nix-cache-hit ]; then
  exit 0
fi

if [ ! -f /tmp/nix-store-before ]; then
  : > /tmp/nix-store-before
fi

gc_max_store_size=$(cat /tmp/nix-gc-max-store-size 2>/dev/null || true)
exec sh "$GITHUB_ACTION_PATH/../prepare.sh" "$gc_max_store_size"
