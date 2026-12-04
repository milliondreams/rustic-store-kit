#!/usr/bin/env bash
# Installs a Forge release on a Linux x86_64 GitHub Actions runner and checks
# it: the archive must match the release's checksums.txt and carry a build
# attestation from Forge's release workflow.
#
#   scripts/install-forge.sh [version]
#
# Without a version, the latest release. Needs GH_TOKEN (github.token) for
# the GitHub API and `gh attestation verify`. Writes FORGE=<path> to
# $GITHUB_ENV and version=<version> to $GITHUB_OUTPUT when they are set.
set -euo pipefail

# The first Forge release with `forge store export`.
MIN_FORGE_VERSION="${MIN_FORGE_VERSION:-0.10.0}"

version="${1:-}"
if [ -n "$version" ]; then
  version="${version#v}"
  source="pinned"
else
  version="$(gh api repos/rustic-ai/forge/releases/latest --jq .tag_name)"
  version="${version#v}"
  source="the latest release"
fi
if ! printf '%s\n' "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'; then
  echo "::error::'${version}' is not a Forge release version"
  exit 1
fi
oldest="$(printf '%s\n%s\n' "$MIN_FORGE_VERSION" "$version" | sort -V | head -n 1)"
if [ "$oldest" != "$MIN_FORGE_VERSION" ]; then
  echo "::error::Forge ${version} is older than ${MIN_FORGE_VERSION}, the first release with forge store export"
  exit 1
fi

dir="${RUNNER_TEMP:-$(mktemp -d)}/forge-${version}"
tarball="forge_${version}_Linux_x86_64.tar.gz"
base="https://github.com/rustic-ai/forge/releases/download/v${version}"
mkdir -p "$dir/bin"
cd "$dir"
curl -fsSLO "$base/$tarball"
curl -fsSLO "$base/checksums.txt"
grep -q " ${tarball}\$" checksums.txt || { echo "::error::${tarball} is not in checksums.txt"; exit 1; }
sha256sum -c --ignore-missing checksums.txt
# checksums.txt comes from the same release, so it only proves the download
# is complete; the attestation proves Forge's release workflow built it.
gh attestation verify "$tarball" --repo rustic-ai/forge \
  --signer-workflow rustic-ai/forge/.github/workflows/forge-release.yml
tar -xzf "$tarball" -C "$dir/bin" forge

echo "Forge ${version} (${source})"
if [ -n "${GITHUB_ENV:-}" ]; then
  echo "FORGE=$dir/bin/forge" >> "$GITHUB_ENV"
fi
if [ -n "${GITHUB_OUTPUT:-}" ]; then
  echo "version=${version}" >> "$GITHUB_OUTPUT"
fi
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  echo "Forge ${version} (${source})" >> "$GITHUB_STEP_SUMMARY"
fi
