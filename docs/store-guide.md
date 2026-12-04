# Run an app store from a git repository

This guide is for people who run a Rustic app store: a static website,
built from a git repository and published with GitHub Pages, that lists
`.rustic` app packages for Rustic Studio.

- [What a store is](#what-a-store-is)
- [How Studio uses a store](#how-studio-uses-a-store)
- [Create a store](#create-a-store)
- [Repository settings](#repository-settings)
- [store.yaml](#storeyaml)
- [Trusted publishers and requirements](#trusted-publishers-and-requirements)
- [The action](#the-action)
- [How the workflow builds and publishes](#how-the-workflow-builds-and-publishes)
- [Add apps and new versions](#add-apps-and-new-versions)
- [Withdraw a version](#withdraw-a-version)
- [Use a custom domain](#use-a-custom-domain)
- [Change how it looks](#change-how-it-looks)
- [Preview a store locally](#preview-a-store-locally)
- [Add the store in Studio](#add-the-store-in-studio)
- [Security model](#security-model)
- [Troubleshooting](#troubleshooting)

## What a store is

A store is a repository (or a folder in one) that holds:

- `store.yaml`: the store's name and where its packages come from;
- optionally, the packages themselves, under `packages/`;
- optionally, `trusted-publishers.yaml`, pages such as `about.md`, and theme
  overrides;
- a workflow that builds the site and publishes it.

On every build, the kit's action does two things:

1. It runs `forge store export`. Forge reads `store.yaml`, collects every
   package it lists, reads each one, checks its signatures, works out what
   it needs and can reach, and writes:
   - `rustic-store.json`, the catalog Studio reads;
   - `packages/<id>-<version>.rustic`, copies of the packages (unless
     `host_packages: false`);
   - `assets/apps/<id>/`, each app's icon and screenshots;
   - `_apps/<id>.md` and `_data/store.json`, the data for the pages.
2. It runs Jekyll with this kit's theme. The result is a home page with a
   searchable list of apps, and a page per app at `apps/<id>/` showing what
   the app needs (keys and sign-ins), what its agents can reach (network and
   files), the software it ships (from its SBOM), its signature, and its
   versions with release notes.

The built site goes to GitHub Pages. Its address, such as
`https://<owner>.github.io/<repo>/`, is what people add in Studio.

## How Studio uses a store

Studio's Forge does the work; Studio shows it.

- **Adding.** In Studio, open **Admin Console → App stores**, choose
  **Add store** and paste the store's address. Forge accepts the site's
  address or the catalog's: an address that doesn't end in `.json` gets
  `rustic-store.json` appended. So `https://example.github.io/store/` reads
  `https://example.github.io/store/rustic-store.json`.
- **Reading.** Forge fetches the catalog over HTTPS from a public address
  only. It follows at most three redirects, and only on the same host. The
  catalog may be at most 5 MiB.
- **Refreshing.** Forge fetches the catalog when the store is added, when
  someone presses **Refresh** on the App stores page, and in the background
  every 6 hours by default. It sends the last `ETag`, so an unchanged
  catalog costs one request. A failed refresh keeps the last good catalog
  and shows the error on the App stores page. Operators can change the
  interval with `FORGE_APP_STORE_REFRESH` (a Go duration such as `1h`; `0`
  refreshes only on request).
- **Installing.** The apps appear in Studio's App Store. When someone
  installs a version, Forge downloads the package from the catalog's URL,
  checks its size and SHA-256 against the catalog, checks that its id and
  version match, and then reviews it as any install: it checks the
  signatures against its own trust store and the app trust mode. See
  [Security model](#security-model).
- **Withdrawn versions.** Forge refuses to install a version the store
  marks yanked, and tells people who run it why it was withdrawn. Updates
  skip yanked versions, and versions whose `engines.forge` range doesn't
  accept the running Forge.

Rustic Studio adds Rustic AI's store, `https://apps.rustic.ai/`, by
default (through `FORGE_DEFAULT_STORES`). People can remove it on the same
page.

## Create a store

You need a GitHub repository with Pages available, and at least one
`.rustic` package or a repository whose releases carry them.

1. Create a new repository.
2. Copy everything in this kit's [`starter/`](../starter/) folder into it,
   including the hidden files: `.github/workflows/store.yml`, `.gitignore`
   and `packages/.gitkeep`.

   ```bash
   git clone https://github.com/rustic-ai/rustic-store-kit.git
   cp -R rustic-store-kit/starter/. my-store/
   ```

3. Pin the action in `.github/workflows/store.yml` to a commit of
   `rustic-ai/rustic-store-kit` (see [Pin the action](#pin-the-action)).
   The starter has `rustic-ai/rustic-store-kit@v1`, but the kit has no
   `v1` tag yet, so that line must be changed before the workflow can run.
4. Edit `store.yaml`: set `name` and `description`, and list where your
   packages come from (see [store.yaml](#storeyaml)).
5. Add packages: copy `.rustic` files into `packages/`, or replace the
   `path` source with a `github_releases` source.
6. Edit `about.md` to say who runs the store and how to report a problem.
7. Set up the repository as described in
   [Repository settings](#repository-settings).
8. Commit and push to `main`. The `store` workflow builds the site and
   deploys it. The deploy job's summary shows the site's URL.
9. Open the site. The home page shows the address to add in Studio.

The starter's files:

| File | Purpose |
|---|---|
| `store.yaml` | The store's name and package sources. Read by `forge store export`. |
| `_config.yml` | Jekyll settings: `lang` and the header links (`store_nav`). |
| `index.md` | The home page. Its body appears between the header and the app list. |
| `about.md` | An About page, linked from the header. |
| `packages/` | Packages kept in the repository. |
| `.github/workflows/store.yml` | Builds and deploys the site. |
| `.gitignore` | Ignores local build output. |

## Repository settings

### Pages

In **Settings → Pages**, set **Source** to **GitHub Actions**. The workflow
deploys with `actions/deploy-pages`; there is no `gh-pages` branch.

### The `github-pages` environment

The deploy job runs in the `github-pages` environment, which GitHub creates
for Pages. Its deployment rules decide which refs may deploy. By default
only the default branch can. If the store workflow runs from other refs,
allow them in **Settings → Environments → github-pages**. For example,
Rustic AI's store is deployed by its release run at a `v*` tag, so its
environment allows `main` and `v*` tags.

### Actions permissions

If the repository or its organization limits which actions may run
(**Settings → Actions → General**), allow:

- actions created by GitHub (`actions/checkout`, `actions/configure-pages`,
  `actions/upload-pages-artifact`, `actions/deploy-pages`);
- `ruby/setup-ruby`, which the kit's action uses;
- `rustic-ai/rustic-store-kit`.

The starter pins every action to a full commit SHA, and the kit's action
pins `ruby/setup-ruby` to one, so the setting that requires SHA pins can be
on.

The workflow sets `permissions: {}` at the top and gives each job only what
it needs: `contents: read` to build, and `pages: write` plus
`id-token: write` to deploy. The default workflow token permissions don't
matter.

### Pin the action

Pin `rustic-ai/rustic-store-kit` to a full commit SHA, as the other actions
are, and write what it is in a comment:

```yaml
- uses: rustic-ai/rustic-store-kit@82ad4d4866a14bf94a35c5d12926db14bb17395d # main, 2026-12-04, Forge 0.9.1+
  with:
    site-url: ${{ steps.pages.outputs.base_url }}
```

Move the pin through a reviewed pull request when you want a newer theme
or action. Read the kit's history between the two commits first; if you
copied any of the kit's layouts or includes, bring your copies up to date.
See [RELEASING.md](../RELEASING.md) for how the kit is released.

## store.yaml

`forge store export` reads `store.yaml` strictly: an unknown key fails the
build. Paths in it are relative to the file.

A full example:

```yaml
schema: 1
name: Example apps
description: Apps made by Example for Rustic Studio.
homepage: https://example.com
icon: assets/store-icon.png
url: https://example.github.io/store/

packages:
  - path: packages/*.rustic
  - github_releases: example/apps
  - url: https://downloads.example.com/com.example.notes-1.0.0.rustic

yanked:
  com.example.notes@1.0.0: Loses notes on restart; update to 1.0.1.

host_packages: true
```

### Fields

| Field | Required | Meaning |
|---|---|---|
| `schema` | Yes | Always `1`. |
| `name` | Yes | The store's name. Shown on the site and in Studio. |
| `description` | No | One line about the store. Shown on the home page and in Studio. |
| `homepage` | No | A link. The site's footer links to it; it is also in the catalog. |
| `icon` | No | A path in the site, such as `assets/store-icon.png`. Used in the site's header, as its favicon, and by Studio. The file must be in your repository; the export doesn't check that it exists. |
| `url` | No | Where the site is served. Must be an `http` or `https` URL. It is written to `_data/store.json`; the theme's pages use the action's `site-url` input instead. |
| `packages` | No | Where packages come from: a list of sources, described below. Without it the store is empty. |
| `yanked` | No | Withdrawn versions: `<app id>@<version>: <reason>`. |
| `unlisted` | No | Apps to leave out: `<app id>: <reason>`. Needs Forge 0.9.2 or later. |
| `host_packages` | No | `true` (the default) copies packages into the site. `false` links to where each came from. |

### Package sources

Each entry under `packages` sets exactly one of `path`, `github_releases`
or `url`.

**`path`**: files in the repository. A file or a glob, relative to
`store.yaml`. The glob is a single-level pattern (`*`, `?`, `[...]`); `**`
is not supported. A pattern that matches nothing prints a warning.

```yaml
packages:
  - path: packages/*.rustic
```

**`github_releases`**: every `.rustic` asset of every release of a GitHub
repository, given as `owner/repo`.

```yaml
packages:
  - github_releases: example/apps
```

- Draft releases are skipped. Pre-releases are included.
- Up to 1,000 releases are read (10 pages of 100).
- Assets larger than 64 MiB are skipped with a warning.
- Each version's release date on the site is the release's publish date.
- The release list is read from the GitHub API with `GITHUB_TOKEN` when it
  is set (the action sets it to the job's token), which raises the rate
  limit. The assets themselves are downloaded without the token, so the
  releases must be public.
- `FORGE_GITHUB_API_URL` changes the API address, for GitHub Enterprise
  Server. The action doesn't set it; set it in the workflow's `env` if you
  need it.

**`url`**: one package at an `https` URL.

```yaml
packages:
  - url: https://downloads.example.com/com.example.notes-1.0.0.rustic
```

Downloads (`url` and `github_releases`) must be `https` on a public
address, with at most five redirects.

Several sources may give the same app version. If the files are identical,
the first one is used. If they differ, the export fails: a version must
never change once it is published.

### yanked

A withdrawn version stays in the store, with its reason, so people who
installed it can see why it was withdrawn. Studio won't install it.

```yaml
yanked:
  com.example.notes@1.0.0: Loses notes on restart; update to 1.0.1.
```

The key must be a valid app id and version. An empty reason is shown as
"withdrawn by the store". A key that matches no package prints a warning
but doesn't fail the build.

### unlisted

Leaves an app out of the store completely: none of its versions are
listed, from any source. Its packages aren't even opened, so a broken or
unsigned package of an unlisted app can't fail the build. People who
installed it keep it, but get no updates from this store.

```yaml
unlisted:
  com.example.experiment: For testing only.
```

`unlisted` is in Forge after 0.9.1; it needs Forge 0.9.2 or later. With an
older Forge, `store.yaml` fails to parse. The action uses the latest Forge
release unless you set `forge-version`, so it works once 0.9.2 is
released.

### host_packages

With `host_packages: true` (the default), the site serves a copy of each
package at `packages/<id>-<version>.rustic`, and the catalog links to it.

With `host_packages: false`, the site holds no packages, and the catalog
and pages link to where each package came from: the release asset or the
`url`. This keeps the site small. It needs `url` or `github_releases`
sources; a `path` source fails the build, because there is nothing to link
to.

## Trusted publishers and requirements

These are not `store.yaml` fields. They are a file and the action's inputs.

### trusted-publishers.yaml

The export checks every package's signatures. To have the pages say
"Verified: <publisher>", give it a trust store in Forge's format. Put it
next to `store.yaml` as `trusted-publishers.yaml`, or name another file
with the action's `trust` input. It is never published.

```yaml
publishers:
  - name: Example
    # App ids this publisher may sign. A trailing dot (or ".*") means this
    # prefix and everything below it; anything else is an exact id.
    app_ids: ["com.example."]
    # Ed25519 public keys (base64), from `forge app keygen`.
    ed25519: ["MCowBQYDK2VwAyEA..."]
    # Sigstore (keyless) identities.
    sigstore:
      - issuer: https://token.actions.githubusercontent.com
        subject: 'https://github.com/example/apps/.github/workflows/release.yml@refs/tags/*'
        source_repository: https://github.com/example/apps
        source_ref: 'refs/tags/v*'
```

In `subject` and `source_ref`, `*` matches any run of characters except
`/`, and `**` matches anything. `source_repository` must match exactly.
Set it for CI identities: the subject names only the workflow file, which a
reusable workflow shares with every repository that calls it.

Without a trust store, the pages show who signed each package but call no
publisher verified.

A store that lists apps for Studio users will usually want the same trust
store Studio ships, so the store calls the same publishers verified as
Studio does. Rustic AI's store passes `host/trusted-publishers.yaml` from
its repository.

### What the pages show

Each version gets one of these, as the export saw it:

| Status | Shown as |
|---|---|
| `verified` | "Verified: <publisher>" |
| `unverified` | "Signed by <signer>; the publisher isn't verified" |
| `unsigned` | "Unsigned" |

A package with an invalid signature always fails the build.

### Requiring signatures

The action's `require` input makes the build fail on a package that falls
short, instead of listing it:

| `require` | Fails on |
|---|---|
| `none` (default) | invalid signatures only |
| `signed` | unsigned packages, and signatures that can't be checked |
| `verified` | anything not signed by a publisher in the trust store (or, with `domain-check`, verified by its publisher's domain) |

`domain-check: 'true'` also checks each publisher's
`/.well-known/rustic-publisher.json` on their domain.

To sign packages, publishers use Forge:

```bash
forge app keygen -o release-key           # writes release-key.key and release-key.pub
forge app sign com.example.notes-1.0.0.rustic --key release-key.key
forge app sign com.example.notes-1.0.0.rustic --sigstore    # keyless
forge app verify com.example.notes-1.0.0.rustic --trust trusted-publishers.yaml --require verified
```

## The action

```yaml
- uses: rustic-ai/rustic-store-kit@<commit>
  with:
    site: .
    destination: _site
    site-url: ${{ steps.pages.outputs.base_url }}
    trust: ''
    require: none
    domain-check: 'false'
    forge-version: ''
    ruby-version: '3.4'
```

| Input | Default | Meaning |
|---|---|---|
| `site` | `.` | The folder that holds `store.yaml`, relative to the workspace. |
| `destination` | `_site` | Where to write the built site. |
| `site-url` | empty | The site's full URL, usually `actions/configure-pages`' `base_url` output. Pages show it as the address to add in Studio, and links use its path. |
| `trust` | empty | A trusted publishers file. Empty means `trusted-publishers.yaml` in the site folder, if there is one. |
| `require` | `none` | `none`, `signed` or `verified`. |
| `domain-check` | `'false'` | `'true'` also checks publishers' domains. |
| `forge-version` | empty | The Forge release to use, such as `0.9.1`. Empty means the latest release. |
| `ruby-version` | `'3.4'` | The Ruby used for Jekyll. |

Output: `forge-version`, the Forge release it used.

What it does:

1. **Install Forge** (`scripts/install-forge.sh`). It downloads the Linux
   x86_64 archive of the Forge release, checks it against the release's
   `checksums.txt`, and checks its build attestation with
   `gh attestation verify`, which must name Forge's release workflow
   (`rustic-ai/forge/.github/workflows/forge-release.yml`). It refuses
   Forge older than 0.9.1, the first release with `forge store export`.
   It needs the job's token for the GitHub API; the action passes it.
2. **Set up Ruby** with `ruby/setup-ruby` and install the theme's gems
   from the kit's own `Gemfile.lock`. Your repository needs no Gemfile.
3. **Build** (`scripts/build-site.sh`). It copies your site folder into a
   fresh work folder, adds every theme file you haven't overridden, runs
   `forge store export`, then `jekyll build` with the kit's
   `_config.theme.yml`, your `_config.yml`, and `url` and `baseurl` taken
   from `site-url`.

The action runs on `ubuntu-latest` (Linux x86_64) runners only, because of
the Forge archive it installs.

## How the workflow builds and publishes

The starter's `.github/workflows/store.yml` has two jobs:

- **build** checks out the repository, runs `actions/configure-pages` to
  get the site's URL, runs the kit's action, and uploads `_site` with
  `actions/upload-pages-artifact`.
- **deploy** publishes the artifact with `actions/deploy-pages` in the
  `github-pages` environment.

It runs:

- on every push to `main`;
- by hand (**Actions → store → Run workflow**);
- every six hours (`17 */6 * * *`), so new releases of a
  `github_releases` source appear without a push.

Only one run deploys at a time (`concurrency: pages`); a newer one waits.

Every build starts from scratch: a fresh copy of your site, a fresh
export, a fresh Jekyll build. A package you delete from `packages/` is gone
from the next build.

### A store in the repository it lists

A store can be a folder, such as `store/`, in the repository whose
releases it lists. Rustic AI's store works this way: `store/` in
[rustic-ai/rustic-apps](https://github.com/rustic-ai/rustic-apps), with
the workflow `.github/workflows/store.yml`. Its setup:

- `store/store.yaml` lists `github_releases: rustic-ai/rustic-apps` with
  `host_packages: false`;
- the action gets `site: store`, `trust: host/trusted-publishers.yaml` and
  `require: verified`;
- the store workflow has `on: workflow_call`, and the release workflow
  calls it as its last job, so a release shows up at once and a store that
  fails to build fails the release:

  ```yaml
  # in release.yml
  store:
    needs: release
    uses: ./.github/workflows/store.yml
    permissions:
      contents: read
      pages: write
      id-token: write
  ```

- it also runs on pushes to `main` that change `store/**`, and by hand;
- its checkout uses `ref: ${{ github.event.repository.default_branch }}`,
  so it always builds `main`'s `store/`, even when the release run at a tag
  calls it;
- its `github-pages` environment allows `v*` tags as well as `main`,
  because the release run at the tag deploys it.

Calling the store workflow directly is more reliable than waiting for an
event: events caused by a workflow's `GITHUB_TOKEN`, such as a release it
creates, don't start other workflows.

## Add apps and new versions

**From the repository** (`path` source):

1. Copy the new `.rustic` file into `packages/`. Its name doesn't matter
   to the export; the app id and version come from the package.
2. Open a pull request, merge it, and the push to `main` rebuilds the
   store.

**From releases** (`github_releases` source):

1. Publish a GitHub release with the `.rustic` file as an asset.
2. The next scheduled run picks it up, within six hours. Run the workflow
   by hand to publish it at once, or call it from the release workflow.

Every version must have its own version number. Never replace a published
package with a different file of the same id and version: Studio checks
each download against the catalog's SHA-256, and people who installed the
old file have a different package under the same name. When two sources
give different files for the same version, the build fails.

A new app needs nothing more than its package. The app's name, listing,
icon, screenshots, publisher and release notes all come from the package.

## Withdraw a version

Add it under `yanked` in `store.yaml` and merge the change:

```yaml
yanked:
  com.example.notes@1.0.0: Loses notes on restart; update to 1.0.1.
```

After the next build, and once each Studio refreshes the store (up to six
hours, or at once with **Refresh**):

- the version stays on the site, marked "Withdrawn" with the reason;
- Studio won't install it, and updates skip it;
- people running it see the reason.

The package itself is not deleted. To take an app out of the store
entirely, list it under `unlisted` (Forge 0.9.2 or later), or remove its
packages from the sources.

## Use a custom domain

1. In **Settings → Pages → Custom domain**, enter the domain, such as
   `apps.example.com`, and turn on **Enforce HTTPS** once GitHub has a
   certificate.
2. At your DNS provider, add a `CNAME` record from that name to
   `<owner>.github.io`.
3. Set `url` in `store.yaml` to the new address.

With the Pages source set to GitHub Actions, you don't need a `CNAME`
file in the repository. `actions/configure-pages` then returns the custom
domain as `base_url`, so pages show the new address.

GitHub redirects the old `github.io` address to the custom domain, but
Forge follows catalog redirects only on the same host. Give people the
custom domain address. A Studio that added the old address keeps its last
catalog and shows a refresh error until the store is removed and added
again with the new address.

## Change how it looks

At build time the theme's files are copied into your site only where your
site has no file of the same path. So any theme file can be replaced by
adding a file with the same path to your repository.

| To change | Do this |
|---|---|
| Colours, radius, fonts | Create `_sass/store-variables.scss` and set any variable from the top of the theme's `_sass/rustic-store.scss`, such as `$accent: #0f766e;`. |
| Extra CSS | Create `assets/css/store.scss` with empty front matter, `@import "rustic-store";`, then your rules (or `@import` your own partial from `_sass/`). |
| Tags in every page's `<head>` | Create `_includes/head-custom.html`. |
| Header links | Edit `store_nav` in `_config.yml`. |
| Text above the app list | Write it in the body of `index.md`. |
| A layout or part of a page | Copy the file from the kit's `_layouts/` or `_includes/` and edit it. |
| More pages | Add Markdown files with `layout: default`, as `about.md` does. |

The theme's variables are `$accent`, `$text`, `$muted`, `$surface`,
`$page`, `$border`, `$verified`, `$warning`, `$danger`, `$radius`, `$font`
and `$mono`.

The layouts are `default` (every page), `home` (the app list) and `app`
(an app's page). The includes are `add-store`, `app-card`, `access`,
`requirements`, `software`, `trust`, `trust-short`, `versions` and
`head-custom`.

Rustic AI's store is a worked example. It sets the variables to Studio's
theme, adds `_sass/studio.scss` through its own `assets/css/store.scss`,
loads fonts in `_includes/head-custom.html`, and replaces
`_includes/app-card.html` and `_layouts/app.html`.

Things to keep in mind:

- **A copied file doesn't get updates.** When you move the kit pin, compare
  your copies with the kit's new versions.
- **Package text is untrusted.** Anyone can publish a package. Print every
  package field with `| escape`. Only `description_html` and
  `release_notes_html` are printed as HTML: Forge renders them from
  Markdown without raw HTML or `javascript:` links. App pages are built
  with Liquid turned off, so `{{ }}` in a package shows as text.
- **Don't replace the theme's lists in `_config.yml`.** Your `_config.yml`
  is read after the theme's `_config.theme.yml`, and Jekyll replaces a list
  rather than merging it. Setting `exclude`, `keep_files`, `defaults` or
  `collections` drops the theme's values. For example, your own `exclude`
  publishes `store.yaml` and `trusted-publishers.yaml`. If you must set one,
  copy the theme's entries into it.

## Preview a store locally

You need:

- a checkout of this kit;
- Ruby with Bundler, and the theme's gems (`bundle install` in the kit);
- a `forge` binary for your machine, 0.9.1 or later, from
  [Forge's releases](https://github.com/rustic-ai/forge/releases);
- Python 3, to serve the files.

Build your store with the kit's build script and serve the result:

```bash
cd rustic-store-kit
bundle install
FORGE=/path/to/forge WORK_DIR=/tmp/my-store-work \
  scripts/build-site.sh ../my-store /tmp/my-store-site
python3 -m http.server 4000 --bind 127.0.0.1 --directory /tmp/my-store-site
```

Open http://127.0.0.1:4000/.

- Leave `SITE_URL` unset for a local preview: links then start at `/`, and
  the page shows the store's address relative to the page. With
  `SITE_URL=https://example.github.io/store/`, links start at `/store/`.
- `WORK_DIR` keeps downloaded packages between builds, in its `cache/`
  folder. Keep it outside your store's folder; the output folder can't be
  inside it.
- The script reads the same settings as the action, from the environment:
  `STORE_TRUST`, `STORE_REQUIRE`, `STORE_DOMAIN_CHECK` (set to `true`),
  `SITE_URL`, and `JEKYLL_ARGS` for extra `jekyll build` arguments. Set
  `GITHUB_TOKEN` if a `github_releases` source hits GitHub's rate limit.

## Add the store in Studio

1. Open **Admin Console → App stores**.
2. Choose **Add store**.
3. Paste the address shown on the store's home page, under "Add this store
   to Rustic Studio", and choose **Add**.

Forge fetches the catalog at once. The store's apps then appear in the App
Store, where people review and install them. Studio checks for new apps
every six hours by default, and whenever someone presses **Refresh** on
the store.

## Security model

The store is not a trust root. It decides which packages are listed and
where they are downloaded from. It cannot make a package trusted.

What is checked, and by whom:

| Check | Who | When |
|---|---|---|
| The Forge binary matches its release's checksums and was built by Forge's release workflow | The kit's action | Every build |
| Each package can be read as a valid `.rustic` package | `forge store export` | Every build |
| Signatures: an invalid signature fails the build; `require` can refuse unsigned or unverified packages | `forge store export` | Every build |
| "Verified: <publisher>" on the pages, against the store's trust store | `forge store export` | Every build; informational only |
| The download matches the catalog's size and SHA-256, and the package's id and version match the catalog | Studio's Forge | Every install |
| Signatures against Studio's own trust store, the signer pinned at first install, and the app trust mode | Studio's Forge | Every install |
| Withdrawn versions are refused | Studio's Forge | Every install |
| The store and its downloads are on public HTTPS addresses | Studio's Forge | Every fetch |

So:

- A "Verified" label on a store's page says what the store's build saw,
  with the store's trust store. Studio doesn't read it. It checks the
  package's signatures again with its own trust store.
- A malicious store can list an unsigned package that claims to be from a
  known publisher. Studio shows it as unsigned or unverified, and Forge's
  `signed` or `trusted` app trust mode refuses it. Forge always refuses an
  invalid signature.
- If the store's site is changed, the catalog's SHA-256 changes with the
  package, so the checksum alone doesn't protect against a compromised
  store. Signatures do.
- Text from packages is shown escaped on the site. See
  [Change how it looks](#change-how-it-looks).

Protect the store's repository as you would any release pipeline: require
reviews on `main`, pin every action to a commit, and keep the workflow's
permissions as the starter has them.

## Troubleshooting

**The workflow fails at `uses: rustic-ai/rustic-store-kit@v1`.**
The kit has no `v1` tag. Pin it to a commit SHA, as
[Pin the action](#pin-the-action) shows.

**"The action ... is not allowed".**
Allow `ruby/setup-ruby` and `rustic-ai/rustic-store-kit` in
**Settings → Actions → General**, or at the organization.

**The deploy job fails with a branch or environment protection error.**
The ref the workflow ran on isn't allowed to deploy to `github-pages`. Add
it in **Settings → Environments → github-pages**.

**"Forge X is older than 0.9.1".**
`forge-version` names a Forge without `forge store export`. Use 0.9.1 or
later, or leave it empty.

**`store.yaml: yaml: unmarshal errors: ... field <name> not found`.**
An unknown key, often a typo. If the key is `unlisted`, the Forge in use is
older than 0.9.2.

**"packages[N] must set exactly one of path, github_releases and url".**
Each list entry needs exactly one key. Start each source with its own `-`.

**"yanked key ... must be <app id>@<version>".**
Check the id and the `@`, and quote the key if YAML misreads it.

**"... are both <id> <version> but differ; a version must not change once
published".**
Two sources give different files for one version. Remove one, or give the
new package a new version.

**"has no URL to link to; host_packages: false needs url or github_releases
sources".**
A `path` source can't be linked to. Use `host_packages: true`, or publish
the file as a release asset.

**"the package's signature is invalid" or "--require verified: ...".**
Re-sign the package, add the publisher to the trust store, or lower
`require`.

**Pages call no publisher verified, though you set `trust`.**
A trust store file that doesn't exist is read as empty, without an error.
Check the path: it is relative to the repository root, not to the site
folder.

**"warning: packages path ... matches no files".**
The glob is relative to `store.yaml`. With the starter, the warning is
expected until you add a package.

**Listing releases fails with 403 or a rate-limit error.**
The action passes the job's token; when running the script yourself, set
`GITHUB_TOKEN`.

**A new release doesn't show up.**
Scheduled runs come every six hours, and Studio refreshes every six hours
too. Run the workflow by hand, then press **Refresh** in Studio. Draft
releases and assets that don't end in `.rustic` are skipped.

**Studio says the store can't be added.**
Check that `<address>/rustic-store.json` opens in a browser over HTTPS,
without redirecting to another host. Studio refuses `http`, private
addresses, and catalogs over 5 MiB. (An operator can allow private
addresses and `http`, for a store on a company network, by setting
`FORGE_APP_STORE_ALLOW_LOCAL=1` for Forge.)

**Links on the site point to the wrong path.**
Pass `site-url` to the action (the starter passes `configure-pages`'
`base_url`). Without it, links assume the site is served at `/`.

**`store.yaml` or `trusted-publishers.yaml` appear in the published site.**
Your `_config.yml` sets `exclude`. Copy the theme's entries into it (see
[Change how it looks](#change-how-it-looks)).
