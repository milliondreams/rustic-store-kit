# rustic-store-kit

Build an app store for [Rustic Studio](https://github.com/rustic-ai) from a
list of `.rustic` packages, and publish it with GitHub Pages.

The kit has three parts:

- a **Jekyll theme**: a searchable list of apps, and a page for each one
  with what it needs, what it can reach, its software, its signature and
  its versions;
- a **GitHub Action** (`action.yml`) that runs
  [`forge store export`](https://github.com/rustic-ai/forge) on a store's
  `store.yaml` and builds the site with the theme;
- a **starter** ([`starter/`](starter/)) to copy into a new store
  repository.

A store is a small repository with a `store.yaml`. On every build, Forge
reads `store.yaml`, collects the packages it lists, checks their
signatures, and writes the store's catalog (`rustic-store.json`), the
packages, their icons and screenshots, and the data for the pages. Jekyll
then builds the site.

People add the store to Rustic Studio by its address (Admin Console → App
stores → Add store). Studio reads `<store address>/rustic-store.json` and
shows the apps in its App Store, where they can be reviewed and installed.
Studio checks each package's signature itself when it is installed; the
store's pages only describe what the export saw.

## Quick start

1. Copy the files in [`starter/`](starter/) into a new repository,
   including `.github/workflows/store.yml`.
2. In `store.yml`, pin `rustic-ai/rustic-store-kit` to a full commit SHA.
   (The starter says `@v1`, but the kit has no tags yet.)
3. Edit `store.yaml`: the store's name, and where the packages come from.
4. In the repository's settings, under Pages, set the source to
   **GitHub Actions**. If the repository limits which actions may run,
   allow `ruby/setup-ruby` and `rustic-ai/rustic-store-kit`.
5. Push to `main`. The `store` workflow builds and publishes the site, and
   runs again every six hours to pick up new releases.

```yaml
# store.yaml
schema: 1
name: My apps
description: Apps for Rustic Studio.
packages:
  - path: packages/*.rustic
```

Rustic AI's store, `store/` in
[rustic-ai/rustic-apps](https://github.com/rustic-ai/rustic-apps), is built
with this kit and published at <https://apps.rustic.ai/>.

## Documentation

- [docs/store-guide.md](docs/store-guide.md): running a store. Repository
  settings, every `store.yaml` field, trusted publishers, the action's
  inputs, adding and withdrawing versions, custom domains, changing the
  look, local previews, adding the store in Studio, the security model and
  troubleshooting.
- [CONTRIBUTING.md](CONTRIBUTING.md): working on the kit. Setup, `make`
  targets, the fixture tests, and how to change the theme, action and
  starter without breaking stores.
- [RELEASING.md](RELEASING.md): how stores pin the kit and pick up new
  versions.
- [SECURITY.md](SECURITY.md): reporting a vulnerability, and how this
  repository is protected.

## Requirements

The action runs on GitHub's Linux x86_64 runners (`ubuntu-latest`). It
installs Forge 0.9.1 or later (the latest release unless you set
`forge-version`), checked against the release's checksums and build
attestation, and Ruby for Jekyll.

## Licence

Apache 2.0.
