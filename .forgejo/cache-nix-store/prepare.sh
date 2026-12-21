set -eu

export LC_ALL=C

group_open=""
close_group() {
  if [ -n "$group_open" ]; then
    echo "::endgroup::"
    group_open=""
  fi
}
trap close_group EXIT

begin_group() {
  echo "::group::$1"
  group_open=1
}

if [ ! -f /tmp/nix-store-before ]; then
  : > /tmp/nix-store-before
fi

gc_max_store_size=${1:-}
if [ -n "$gc_max_store_size" ]; then
  case "$gc_max_store_size" in
    *[!0-9KMG]*)
      echo "Invalid gc-max-store-size: $gc_max_store_size" >&2
      ;;
    *)
      case "$gc_max_store_size" in
        *K) gc_size=${gc_max_store_size%K}; gc_mult=1024 ;;
        *M) gc_size=${gc_max_store_size%M}; gc_mult=1048576 ;;
        *G) gc_size=${gc_max_store_size%G}; gc_mult=1073741824 ;;
        *) gc_size=$gc_max_store_size; gc_mult=1 ;;
      esac
      case "$gc_size" in
        ''|*[!0-9]*)
          echo "Invalid gc-max-store-size: $gc_max_store_size" >&2
          ;;
        *)
          gc_size=$(printf '%s' "$gc_size" | sed 's/^0*//')
          [ -n "$gc_size" ] || gc_size=0
          gc_max_bytes=$((gc_size * gc_mult))
          nix_json_args=""
          nix_major_minor=$(nix --version | sed -n 's/^[^0-9]*\([0-9][0-9]*\)\.\([0-9][0-9]*\).*/\1 \2/p')
          set -- "$nix_major_minor"
          if [ "$#" -eq 2 ] && { [ "$1" -gt 2 ] || { [ "$1" -eq 2 ] && [ "$2" -ge 33 ]; }; }; then
            nix_json_args="--json-format 2"
          fi
          store_size=$(nix path-info --json "$nix_json_args" --all | jq 'if type == "object" and has("info") then .info else . end | map(.narSize) | add // 0')
          if [ "$store_size" -gt "$gc_max_bytes" ]; then
            begin_group "Collect Nix store garbage"
            nix store gc --max $((store_size - gc_max_bytes))
            close_group
          fi
          ;;
      esac
      ;;
  esac
fi

nix path-info --all | sort > /tmp/nix-store-after
comm -13 /tmp/nix-store-before /tmp/nix-store-after > /tmp/nix-store-new
rm -rf /tmp/nix-cache
mkdir -p /tmp/nix-cache
: > /tmp/nix-cache/db.txt
if [ -s /tmp/nix-store-new ]; then
  begin_group "Prepare Nix store archive"
  sed 's|^/nix/store/||' /tmp/nix-store-new > /tmp/nix-store-new-basenames
  tar -C /nix/store -cf /tmp/nix-cache/store.tar -T /tmp/nix-store-new-basenames
  xargs -r nix-store --dump-db < /tmp/nix-store-new > /tmp/nix-cache/db.txt
  close_group
fi
