#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl -p jq -p nix
# shellcheck shell=bash
set -euo pipefail

REPO_URL="https://github.com/gotson/komga"

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)
REPO_DIR=$(cd -- "$SCRIPT_DIR/../.." &>/dev/null && pwd)
PKG_FILE="$SCRIPT_DIR/default.nix"
PKG_NAME="komga"

OLD_VERSION=$(sed -n 's/.*version = "\([^"]*\)";.*/\1/p' "$PKG_FILE" | head -1)
NEW_VERSION=$(curl -fsSL "${REPO_URL}/releases.atom" | sed -n 's#.*releases/tag/\([^"<]*\).*#\1#p' | head -1)

if [ "$NEW_VERSION" = "$OLD_VERSION" ]; then
	exit 0
fi

NEW_HASH=$(nix store prefetch-file --json --unpack "${REPO_URL}/archive/refs/tags/${NEW_VERSION}.tar.gz" | jq -r .hash)

sed -i "s/version = \"$OLD_VERSION\";/version = \"$NEW_VERSION\";/" "$PKG_FILE"

awk -v hash="$NEW_HASH" '
  /src = fetchFromGitHub {/ { in_src = 1 }
  in_src && /hash = "[^"]*"/ { sub(/hash = "[^"]*"/, "hash = \"" hash "\""); in_src = 0 }
  { print }
' "$PKG_FILE" >"$PKG_FILE.tmp" && mv "$PKG_FILE.tmp" "$PKG_FILE"

SYSTEM=$(nix eval --impure --raw --expr builtins.currentSystem)

update_npm_hash() {
	local file="$1" attr="$2"
	sed -i 's|hash = "sha256-[^"]*";|hash = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";|' "$file"

	local got
	got=$(
		nix build --impure --no-link --print-out-paths \
			--expr "let f = builtins.getFlake (toString ${REPO_DIR}); in f.legacyPackages.${SYSTEM}.komga.${attr}" 2>&1 |
			sed -n 's/^ *got: *\(sha256-[A-Za-z0-9+/=]*\)$/\1/p' | tail -1
	) || true

	if [ -z "$got" ]; then
		echo "Failed to determine npm deps hash for $attr" >&2
		exit 1
	fi

	sed -i "s|hash = \"sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=\";|hash = \"$got\";|" "$file"
}

update_npm_hash "$SCRIPT_DIR/webui.nix" webui
update_npm_hash "$SCRIPT_DIR/next-ui.nix" next-ui

UPDATE_SCRIPT=$(
	nix build --impure --no-link --print-out-paths \
		--expr "let f = builtins.getFlake (toString ${REPO_DIR}); in f.legacyPackages.${SYSTEM}.komga.mitmCache.updateScript"
)
"$UPDATE_SCRIPT"

echo "$PKG_NAME: $OLD_VERSION -> $NEW_VERSION"
