# Contributing to rustic-store-kit

This file is about working on the kit itself: the theme, the action and
the starter. To run a store, read [docs/store-guide.md](docs/store-guide.md).

Every store's build runs this repository's action, scripts and theme. A
change here runs in other people's workflows and renders text from
packages anyone can publish. Keep changes small, and keep existing stores
working.

## Setup

You need:

- **Ruby with Bundler.** There is no `.ruby-version`. The action uses Ruby
  `3.4` by default (its `ruby-version` input), and `Gemfile.lock` was
  written by Bundler 4.1.0. The `Gemfile` asks for `jekyll ~> 4.4` and
  `webrick ~> 1.9`. Newer Ruby works too; `make check` passes on Ruby 4.0.
- **A `forge` binary** with `forge store export`: Forge 0.9.1 or later, for
  your machine, from [Forge's releases](https://github.com/rustic-ai/forge/releases)
  or built from source. The fixtures also use `forge app keygen`,
  `forge app init`, `forge app pack` and `forge app sign`.
- **Python 3**, for the fixture script, the site check and `make preview`.
- **shellcheck**, to check the scripts as CI does.

There is no Node.js tooling. The one script, `assets/js/search.js`, is
served as is.

Install the gems once:

```bash
bundle install
```

## Layout

```
action.yml               the composite action stores call
scripts/install-forge.sh installs and checks a Forge release (the action, CI)
scripts/build-site.sh    copies a site, merges in the theme, runs forge store export, then Jekyll
_config.theme.yml        Jekyll defaults; a store's _config.yml is read after it
_layouts/                default, home, app
_includes/               add-store, app-card, access, requirements, software,
                         trust, trust-short, versions, head-custom
_sass/                   rustic-store.scss (the styles), store-variables.scss (empty, for stores to replace)
assets/css/store.scss    the stylesheet entry point
assets/js/search.js      search and category filters, Copy button
starter/                 what a new store copies
test/make-fixtures.sh    builds a test store from the starter
test/check-site.py       checks a built test store
Makefile                 local targets
Gemfile, Gemfile.lock    the gems the action and the Makefile use
.github/workflows/test.yml  CI
.github/dependabot.yml   weekly updates for action pins (/ and /starter) and gems
.github/CODEOWNERS       reviewers for every change
docs/store-guide.md      the guide for store owners
```

`.preview/` (the Makefile's default work folder), `_site/`, `.bundle/` and
`vendor/` are ignored.

## Make targets

Every target takes `FORGE` (the forge binary, default `forge` on `PATH`)
and `WORK` (the work folder, default `.preview`).

| Target | What it does |
|---|---|
| `make fixtures` | Builds the test store in `$(WORK)` with `test/make-fixtures.sh`. |
| `make build` | `fixtures`, then builds the site into `$(WORK)/_site` with `scripts/build-site.sh`, using `$(WORK)/work` as the work folder. `fixtures` deletes `$(WORK)` first, so every build starts clean. |
| `make check` | `build`, then runs `test/check-site.py` on the site. |
| `make preview` | `build`, then serves the site at http://127.0.0.1:4000/ (`PORT` changes the port). |
| `make clean` | Removes `$(WORK)`. |

```bash
make check FORGE=/path/to/forge
make preview FORGE=/path/to/forge PORT=4001
make clean
```

CI also runs shellcheck:

```bash
shellcheck scripts/*.sh test/*.sh
```

## The fixture tests

`test/make-fixtures.sh <folder>` makes a test store from `starter/`:

- a throwaway Ed25519 key, and a `trusted-publishers.yaml` that trusts it
  for `com.example.`;
- `com.example.helper` 1.0.0 and 1.1.0, signed;
- `org.other.unsigned` 0.2.0, unsigned;
- `com.example.helper@1.0.0` yanked;
- listing text that tries to inject HTML, script, `javascript:` links and
  Liquid, in the tagline, publisher, description and release notes.

It sets `FORGE_HOME` inside the folder, so your own Forge settings are
never read.

`test/check-site.py <site>` then checks that:

- the catalog lists both apps, with helper's versions newest first and
  1.0.0 yanked;
- the pages exist, and contain none of the injected markup unescaped;
- the Liquid in the tagline and description comes out as text;
- the helper page says "Verified: Test Publisher", shows the yank reason,
  and shows the escaped tagline and publisher;
- the unsigned app's page says "Unsigned";
- the package, stylesheet, script and icon are published;
- `store.yaml`, `trusted-publishers.yaml`, `.rustic-store-generated` and
  `_apps` are not.

The `test` workflow (`.github/workflows/test.yml`) runs on every pull
request and push to `main`. Its `site` job installs Forge with
`scripts/install-forge.sh`, makes the fixtures, builds them with the
action from the checkout (`uses: ./`) and runs the check. Its `scripts`
job runs shellcheck.

When you add something to the pages that shows package text, add hostile
text for it to `make-fixtures.sh` and a check to `check-site.py`.

## Changing things without breaking stores

Stores pin the action to a commit and move the pin when they choose. Treat
everything a store can see as an interface.

**The action (`action.yml`)**

- Don't rename or remove inputs or outputs, or change what a default does.
  Add new inputs with a default that keeps today's behaviour.
- `scripts/install-forge.sh` refuses Forge older than `MIN_FORGE_VERSION`
  (now 0.9.1). Raise it only when the kit needs a newer Forge, and say so
  in the action's description and the guide.
- The action uses the latest Forge release unless a store sets
  `forge-version`. A new Forge release therefore reaches every store
  without a change here. Check new Forge releases against `make check`.
- Keep `ruby/setup-ruby` pinned to a full commit SHA. Dependabot proposes
  updates.

**The theme**

- Stores override theme files by path, and some copy whole layouts and
  includes. Renaming or removing a file in `_layouts/`, `_includes/`,
  `_sass/`, `assets/css/` or `assets/js/`, or changing the parameters an
  include takes, breaks those copies. Prefer adding files to changing the
  contract of existing ones.
- Keep the Sass variables in `_sass/rustic-store.scss` and their
  `!default`, and keep `@import "store-variables";` first, so a store's
  `_sass/store-variables.scss` still applies.
- The pages read the data `forge store export` writes (`_data/store.json`
  and the front matter of `_apps/<id>.md`). A field the theme starts to
  use must exist in the Forge versions the action accepts.
- Print every field that comes from a package with `| escape`. Only
  `description_html` and `release_notes_html` are printed raw, because
  Forge renders them from Markdown without raw HTML. Keep
  `render_with_liquid: false` for the `apps` collection in
  `_config.theme.yml`.
- Keys in `_config.theme.yml` can be replaced by a store's `_config.yml`,
  and Jekyll replaces lists rather than merging them.

**The starter**

- Changes to `starter/` reach only stores created afterwards. If a change
  matters to existing stores (a workflow fix, a new setting), say so in
  the pull request and in the guide, so store owners can copy it.
- Keep every action in `starter/.github/workflows/store.yml` pinned to a
  full commit SHA.

**Docs**

- Update `README.md` and `docs/store-guide.md` with any change a store
  owner would notice.

## Commits and pull requests

- `main` takes changes only through pull requests. Each needs approval
  from a code owner (`.github/CODEOWNERS`) after the last push, with every
  review thread resolved. The `test` workflow must pass.
- Commit subjects are short, imperative and in sentence case, without a
  type prefix, for example "Rebuild the site from scratch when the work
  folder is reused". The body says why the change is needed and what it
  changes for stores.
- One logical change per commit.
- Workflows from outside contributors wait for a maintainer's approval.

## Security

Don't report vulnerabilities in public issues. Use **Security → Report a
vulnerability** on GitHub, as [SECURITY.md](SECURITY.md) describes, and
include the store or package that shows the problem if you can.
