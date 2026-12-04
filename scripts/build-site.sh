#!/usr/bin/env bash
# Builds a store site: copies the site into a work folder, adds the theme's
# files the site doesn't override, runs `forge store export`, then Jekyll.
#
#   scripts/build-site.sh <site folder> <output folder>
#
# Environment:
#   FORGE          the forge binary (default: forge on PATH)
#   WORK_DIR       the work folder (default: a new temporary folder). Reuse
#                  one to keep downloaded packages between builds.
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
  "$site"|"$work") echo "error: the output folder can't be the site or work folder" >&2; exit 1 ;;
esac

# The site's files, then the theme's where the site has none. Generated files
# from an earlier export in the work folder stay, so stale ones get removed.
(cd "$site" && tar --exclude ./.git --exclude ./_site --exclude ./.jekyll-cache -cf - .) | (cd "$work" && tar -xf -)
for dir in _layouts _includes _sass assets/css assets/js; do
  [ -d "$theme/$dir" ] || continue
  (cd "$theme/$dir" && find . -type f) | while IFS= read -r file; do
    target="$work/$dir/${file#./}"
    if [ ! -e "$site/$dir/${file#./}" ]; then
      mkdir -p "$(dirname "$target")"
      cp "$theme/$dir/$file" "$target"
    fi
  done
done

export_args=(store export --config "$work/store.yaml" --out "$work" --require "${STORE_REQUIRE:-none}")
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
"$forge" "${export_args[@]}"

configs="$theme/_config.theme.yml"
if [ -f "$work/_config.yml" ]; then
  configs="$configs,$work/_config.yml"
fi
if [ -n "${SITE_URL:-}" ]; then
  # url and baseurl from the full URL: https://host/path/ -> https://host and /path
  url="$(printf '%s' "$SITE_URL" | sed -E 's#^(https?://[^/]+).*#\1#')"
  baseurl="$(printf '%s' "$SITE_URL" | sed -E 's#^https?://[^/]+##; s#/+$##')"
  printf 'url: "%s"\nbaseurl: "%s"\n' "$url" "$baseurl" > "$work/_config.site-url.yml"
  configs="$configs,$work/_config.site-url.yml"
fi

# shellcheck disable=SC2086
BUNDLE_GEMFILE="$theme/Gemfile" bundle exec jekyll build --source "$work" --destination "$out" --config "$configs" ${JEKYLL_ARGS:-}
