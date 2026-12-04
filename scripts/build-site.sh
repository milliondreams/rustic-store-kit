#!/usr/bin/env bash
# Builds a store site: copies the site into a work folder, adds the theme's
# files the site doesn't override, runs `forge store export`, then Jekyll.
#
#   scripts/build-site.sh <site folder> <output folder>
#
# Environment:
#   FORGE          the forge binary (default: forge on PATH)
#   WORK_DIR       the work folder (default: a new temporary folder). Reuse
#                  one to keep downloaded packages between builds: the site
#                  is rebuilt in its build/ folder every time, and downloads
#                  are kept in its cache/ folder.
#   SITE_URL       the site's full URL, such as https://example.github.io/store/,
#                  so pages can show the address to add in Rustic Studio
#   STORE_TRUST    trusted publishers file for `forge store export --trust`
#                  (default: trusted-publishers.yaml in the site, if present)
#   STORE_REQUIRE  none, signed or verified (default: none)
#   STORE_DOMAIN_CHECK  set to true to check publishers' domains
#   JEKYLL_ARGS    extra arguments for `jekyll build`
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "usage: $0 <site folder> <output folder>" >&2
  exit 2
fi

theme="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
site="$(cd "$1" && pwd)"
mkdir -p "$2"
out="$(cd "$2" && pwd)"
forge="${FORGE:-forge}"
work="${WORK_DIR:-}"
if [ -z "$work" ]; then
  work="$(mktemp -d)"
  trap 'rm -rf "$work"' EXIT
fi
mkdir -p "$work"
work="$(cd "$work" && pwd)"

if [ ! -f "$site/store.yaml" ]; then
  echo "error: $site has no store.yaml" >&2
  exit 1
fi
case "$out" in
  "$site"|"$work"|"$work"/*) echo "error: the output folder can't be the site or work folder, or inside the work folder" >&2; exit 1 ;;
esac

# A fresh copy of the site every time, so files removed from the site are
# gone from the store too. Only the export's download cache carries over.
build="$work/build"
rm -rf "$build"
mkdir -p "$build"
if [ -d "$work/cache" ]; then
  mv "$work/cache" "$build/.rustic-store-cache"
fi
save_cache() {
  if [ -d "$build/.rustic-store-cache" ]; then
    rm -rf "$work/cache"
    mv "$build/.rustic-store-cache" "$work/cache"
  fi
}

# The site's files, then the theme's where the site has none.
(cd "$site" && tar --exclude ./.git --exclude ./_site --exclude ./.jekyll-cache \
  --exclude ./.rustic-store-cache --exclude ./.rustic-store-generated -cf - .) | (cd "$build" && tar -xf -)
for dir in _layouts _includes _sass assets/css assets/js; do
  [ -d "$theme/$dir" ] || continue
  (cd "$theme/$dir" && find . -type f) | while IFS= read -r file; do
    target="$build/$dir/${file#./}"
    if [ ! -e "$site/$dir/${file#./}" ]; then
      mkdir -p "$(dirname "$target")"
      cp "$theme/$dir/$file" "$target"
    fi
  done
done

export_args=(store export --config "$build/store.yaml" --out "$build" --require "${STORE_REQUIRE:-none}")
trust="${STORE_TRUST:-}"
if [ -z "$trust" ] && [ -f "$site/trusted-publishers.yaml" ]; then
  trust="$site/trusted-publishers.yaml"
fi
if [ -n "$trust" ]; then
  export_args+=(--trust "$trust")
fi
if [ "${STORE_DOMAIN_CHECK:-}" = "true" ]; then
  export_args+=(--domain-check)
fi
"$forge" "${export_args[@]}" || { save_cache; exit 1; }
save_cache

configs="$theme/_config.theme.yml"
if [ -f "$build/_config.yml" ]; then
  configs="$configs,$build/_config.yml"
fi
if [ -n "${SITE_URL:-}" ]; then
  # url and baseurl from the full URL: https://host/path/ -> https://host and /path
  url="$(printf '%s' "$SITE_URL" | sed -E 's#^(https?://[^/]+).*#\1#')"
  baseurl="$(printf '%s' "$SITE_URL" | sed -E 's#^https?://[^/]+##; s#/+$##')"
  printf 'url: "%s"\nbaseurl: "%s"\n' "$url" "$baseurl" > "$build/_config.site-url.yml"
  configs="$configs,$build/_config.site-url.yml"
fi

# shellcheck disable=SC2086
BUNDLE_GEMFILE="$theme/Gemfile" bundle exec jekyll build --source "$build" --destination "$out" --config "$configs" ${JEKYLL_ARGS:-}
