#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl jq
# shellcheck shell=bash

set -e

dirname="$(dirname "$0")"
currentVersion=$(jq -r .version "$dirname/sources.json")

owner=Floorp-Projects
repo=Floorp

release=$(curl -fsSL "https://api.github.com/repos/$owner/$repo/releases/latest")

latestTag=$(jq -r ".tag_name // empty" <<<"$release")
if [[ -z "$latestTag" ]]; then
    echo "Could not query the latest $owner/$repo release: $(jq -r '.message // "unknown error"' <<<"$release")" >&2
    exit 1
fi
latestVersion="${latestTag#v}"

if [[ "$currentVersion" == "$latestVersion" ]]; then
    echo "Floorp is up-to-date: ${currentVersion}"
    exit 0
fi

jq '
  {
    version: .tag_name[1:],
    sources: (
      .assets
      | map(
          select(.name | (endswith(".tar.xz") or endswith(".dmg")))
            | {url: .browser_download_url, sha256: (.digest | split(":").[1])}
        )
      | map(
          if .url | contains("linux-aarch64") then
            {key: "aarch64-linux", value: .}
          elif .url | contains("linux-x86_64") then
            {key: "x86_64-linux", value: .}
          elif .url | contains("macOS-universal") then
            {key: "aarch64-darwin", value: .}
          else null end
        )
      | from_entries
    )
  }
' <<<"$release" > "$dirname/sources.json"
