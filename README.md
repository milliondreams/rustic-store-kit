# rustic-store-kit

Build an app store for [Rustic Studio](https://github.com/rustic-ai) from a
list of `.rustic` packages, and publish it with GitHub Pages.

A store is a small repository with a `store.yaml`. On every build:

1. [`forge store export`](https://github.com/rustic-ai/forge) reads
   `store.yaml`, collects the packages it lists, checks each one as an
   install would, and writes the store's catalog (`rustic-store.json`), the
   packages, their icons and screenshots, and the data for the pages.
2. Jekyll builds the site with this theme: a searchable list of apps and a
   page for each one, with what it needs, what it can reach, its software,
   its signature and its versions.

People add the store to Rustic Studio by its address (Admin Console → App
stores → Add store). Studio reads `rustic-store.json` and shows the apps in
its App Store, where they can be reviewed and installed. Studio checks each
package's signature itself when it is installed; the store's pages only
describe what the export saw.

## Create a store

1. Create a repository from the [`starter`](starter/) folder: copy its files,
   including `.github/workflows/store.yml`.
2. Edit `store.yaml`: the store's name, and where the packages come from.
3. In the repository's settings, under Pages, set the source to
   **GitHub Actions**.
4. Push. The `store` workflow builds and publishes the site, and runs again
   every six hours to pick up new releases.

A store can also live in a folder of the repository whose releases it lists:
pass the folder as the action's `site` input, and run the workflow after the
release workflow with `workflow_run` so each release shows up at once.
Rustic AI's store, `store/` in
[rustic-ai/rustic-apps](https://github.com/rustic-ai/rustic-apps), works
this way.

The site's address, such as `https://<owner>.github.io/<repo>/`, is the
address to add in Rustic Studio.

### Repository settings

The workflow pins every action to a commit. If the repository (or its
organization) limits which actions may run, allow:

- the GitHub actions it uses (`actions/*`);
- `ruby/setup-ruby`, which the build action uses;
- `rustic-ai/rustic-store-kit`.

Pin `rustic-ai/rustic-store-kit` to a commit in `store.yml`, as the other
actions are, and update it when you want a newer theme.

## store.yaml

```yaml
schema: 1
name: Rustic AI apps
description: Apps made by Rustic AI.
homepage: https://rustic.ai
icon: assets/store-icon.png      # a file in this repository
url: https://rustic-ai.github.io/rustic-apps/

packages:
  - github_releases: rustic-ai/rustic-apps   # every .rustic asset of every release
  - path: packages/*.rustic                  # files in this repository
  - url: https://example.com/app-1.0.0.rustic

yanked:
  ai.rustic.demo@1.0.0: Loses messages on restart; update to 1.0.1.

host_packages: true
```

| Key | Meaning |
|---|---|
| `schema` | Always `1`. |
| `name` | The store's name, shown on the site and in Studio. Required. |
| `description`, `homepage`, `icon`, `url` | Shown on the site and in Studio. |
| `packages` | Where packages come from. Each entry has exactly one of `path` (a glob relative to `store.yaml`), `github_releases` (`owner/repo`) or `url` (`https`). |
| `yanked` | Versions that shouldn't be installed any more, as `<app id>@<version>: <reason>`. They stay listed, so people who installed them see the reason. |
| `host_packages` | `true` (the default) copies packages into the site. `false` links to where each came from, which needs `url` or `github_releases` sources. |

A version must never change once published: if two sources give different
packages for the same app id and version, the export fails.

### Who verified a publisher

Put a `trusted-publishers.yaml` next to `store.yaml` (the same format as
Forge's) and pages say "Verified: <publisher>" for packages signed by a
publisher it lists. Without it, pages show who signed each package but call
no publisher verified. To refuse unsigned or unverified packages, set the
action's `require` input to `signed` or `verified`.

## Change how it looks

Every theme file can be replaced by a file with the same path in your
repository:

- colours and sizes: create `_sass/store-variables.scss` and set any of the
  variables at the top of [`_sass/rustic-store.scss`](_sass/rustic-store.scss),
  such as `$accent: #0f766e;`;
- extra tags in every page's `<head>`: `_includes/head-custom.html`;
- the header links: `store_nav` in `_config.yml`;
- a page's layout: copy the file from [`_layouts`](_layouts/) or
  [`_includes`](_includes/) and edit it;
- more pages: add Markdown files with `layout: default`, as `about.md` does.

Text from packages (names, descriptions, release notes) is printed escaped.
Descriptions and release notes are Markdown, which Forge renders to HTML
without raw HTML or `javascript:` links; app pages don't run Liquid. Keep
it that way in your own layouts: print package fields with `| escape`, and
only `description_html` and `release_notes_html` without it.

## The action

```yaml
- uses: rustic-ai/rustic-store-kit@<commit>
  with:
    site: .                         # the folder with store.yaml
    destination: _site
    site-url: ${{ steps.pages.outputs.base_url }}
    trust: ''                       # default: trusted-publishers.yaml if present
    require: none                   # none, signed or verified
    domain-check: 'false'           # also check publishers' domains
    forge-version: ''               # default: the latest Forge release
```

It installs the Forge release (checked against the release's checksums and
its build attestation), Ruby and the theme's gems, then runs
[`scripts/build-site.sh`](scripts/build-site.sh). It needs Forge 0.10.0 or
later, the first release with `forge store export`.

## Work on the theme

With Ruby, Bundler and a `forge` binary:

```bash
bundle install
make preview FORGE=/path/to/forge
```

`make preview` builds a test store (two apps signed with a throwaway key,
with listing text that tries to inject HTML, script and Liquid) and serves
it at http://127.0.0.1:4000/. `make check` builds it and checks that the
pages show that text instead of running it; the `test` workflow does the
same with the action.

## Licence

Apache 2.0.
