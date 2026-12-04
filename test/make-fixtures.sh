#!/usr/bin/env bash
# Builds a test store from the starter: two apps (one with two versions),
# signed with a throwaway key, with listing text that tries to inject HTML,
# script and Liquid. The pages must show that text, not run it.
#
#   test/make-fixtures.sh <folder>
#
# FORGE names the forge binary (default: forge on PATH).
set -euo pipefail

forge="${FORGE:-forge}"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dest="$1"
rm -rf "$dest"
mkdir -p "$dest"
dest="$(cd "$dest" && pwd)"
cp -R "$root/starter/." "$dest/site"
src="$dest/src"
mkdir -p "$src"
# Packing never reads the user's own Forge settings.
export FORGE_HOME="$dest/forge-home"

hostile='Says <script>alert("tagline")</script> {{ site.time }} {% raw %}'

"$forge" app keygen -o "$dest/test-key" >/dev/null
pub="$(cat "$dest/test-key.pub")"
cat > "$dest/site/trusted-publishers.yaml" <<YAML
publishers:
  - name: Test Publisher
    app_ids: ["com.example."]
    ed25519: ["$pub"]
YAML

make_app() {
  local id="$1" name="$2" version="$3" sign="$4"
  local dir="$src/$id-$version"
  "$forge" app init "$dir" --id "$id" --name "$name" --publisher "Example <b>Corp</b>" >/dev/null
  # Listing text that must stay inert.
  python3 - "$dir/rustic-app.yaml" "$dir/listing/description.md" "$version" "$hostile" <<'PY'
import sys
manifest, description, version, hostile = sys.argv[1:5]
text = open(manifest).read()
text = text.replace("version: 0.1.0", "version: " + version, 1)
text = text.replace("tagline: A friendly assistant for everyday questions.", "tagline: '" + hostile.replace("'", "''") + "'", 1)
text = text.replace("listing:\n", "listing:\n  release_notes: |\n    Fixed **bugs**. <img src=x onerror=alert(1)> [click](javascript:alert(2))\n", 1)
open(manifest, "w").write(text)
open(description, "a").write("\n\n<script>alert('description')</script>\n\n{% include evil.html %} {{ site.github }}\n\n[bad link](javascript:alert(3))\n")
PY
  "$forge" app pack "$dir" --no-lock -o "$dest/site/packages/" >/dev/null
  if [ "$sign" = "yes" ]; then
    "$forge" app sign "$dest/site/packages/$id-$version.rustic" --key "$dest/test-key.key" >/dev/null
  fi
}

make_app com.example.helper "Helper" 1.0.0 yes
make_app com.example.helper "Helper" 1.1.0 yes
make_app org.other.unsigned "Unsigned demo" 0.2.0 no
cat >> "$dest/site/store.yaml" <<'YAML'
yanked:
  com.example.helper@1.0.0: Loses messages on restart.
YAML
echo "Test store in $dest/site"
