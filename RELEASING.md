# Releasing rustic-store-kit

## Where things stand

The kit has **no releases and no tags yet**. Nothing about releasing is
automated: there is no release workflow, no changelog and no version
number in the repository.

Stores use the kit by pinning the action to a commit of `main`:

```yaml
- uses: rustic-ai/rustic-store-kit@82ad4d4866a14bf94a35c5d12926db14bb17395d # main, 2026-12-04, Forge 0.9.1+
```

That is how Rustic AI's store (`.github/workflows/store.yml` in
rustic-ai/rustic-apps) uses it today. A store gets a new theme, action or
script only when its owner moves that pin.

Two things in the repository point to tags that don't exist yet:

- `starter/.github/workflows/store.yml` uses `rustic-ai/rustic-store-kit@v1`.
  Until a `v1` tag exists, a store made from the starter must replace it
  with a commit SHA, as the guide says.
- `SECURITY.md` says version tags (`v*`) are protected: only
  administrators can create them, and nobody can move or delete one. A
  floating major tag such as `v1`, moved to each new release, is therefore
  not possible. Each tag names one commit for good.

## What a store depends on

A store's build depends on three things, which change separately:

| What | How the store picks it | Changes when |
|---|---|---|
| The kit (action, scripts, theme) | The commit its workflow pins | The store owner moves the pin |
| Forge | The action's `forge-version` input, or the latest Forge release when it is empty | A Forge release, unless the store sets `forge-version` |
| Ruby and the gems | The action's `ruby-version` input (default `3.4`) and the kit's `Gemfile.lock` | With the kit pin |

The action refuses Forge older than `MIN_FORGE_VERSION` in
`scripts/install-forge.sh`, now 0.9.1, the first Forge release with
`forge store export`. Stores that leave `forge-version` empty get each new
Forge release on their next build, with no change to the kit or the store.

## The process to follow

This is the process implied by how stores pin the kit and by the
repository's protections. It is not automated.

### 1. Land the changes on `main`

- Every change goes through a pull request, approved by a code owner, with
  the `test` workflow green.
- If a change needs a newer Forge, raise `MIN_FORGE_VERSION` in
  `scripts/install-forge.sh` and the version named in `action.yml`'s
  `forge-version` description, `README.md` and `docs/store-guide.md`, in
  the same pull request. Do this only once that Forge release exists: the
  `test` workflow installs the latest release.
- If a change needs store owners to do something (copy a new starter
  file, update a copied layout, allow a new action), say so in the pull
  request description.

### 2. Check `main`

- The `test` workflow passed on the `main` commit you mean to release.
- `make check` passes locally against the oldest Forge the action accepts
  (`MIN_FORGE_VERSION`) and against the latest Forge release. CI only
  tests the latest.

### 3. Tag it (optional until stores rely on tags)

When the kit starts tagging, an administrator tags the commit with a full
version, such as `v1.0.0`, and creates a GitHub release from it. The
release notes list what changed for stores, the minimum Forge version, and
anything store owners must do. Tags and releases can't be moved or
replaced afterwards (protected tags, immutable releases), so a mistake is
fixed with a new version.

If a `v1` tag is created for the starter's `uses: ...@v1` line, it will
stay on that one commit. Prefer changing the starter to a commit SHA pin
with the version in a comment.

### 4. Tell stores

Stores update by moving their pin, through review:

```yaml
- uses: rustic-ai/rustic-store-kit@<full commit SHA> # v1.0.0 (or: main, <date>), Forge 0.9.1+
```

Before moving the pin, a store owner should:

1. Read the commits (or release notes) between the old and new pin.
2. Compare any layouts or includes they copied with the kit's new
   versions, and bring them up to date.
3. Run the store workflow by hand, or preview locally, and check the site.

Rustic AI's store is updated this way, in rustic-ai/rustic-apps.

Until the kit has tags, expect to move the kit pin by hand.

## Forge releases

Forge is released from rustic-ai/forge, not here. The action downloads
`forge_<version>_Linux_x86_64.tar.gz` and `checksums.txt` from the Forge
release, and checks the archive's build attestation from
`rustic-ai/forge/.github/workflows/forge-release.yml`. A Forge release
without that archive, checksum or attestation fails every store build that
uses it, so check a new Forge release against `make check` when it comes
out. A store can hold a known-good Forge with the `forge-version` input.
