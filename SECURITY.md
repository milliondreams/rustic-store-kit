# Security

Every store's build runs this repository's action, scripts and theme, and
the pages it builds show text from app packages that anyone can publish. A
flaw here can reach every store and the people who visit it.

## Reporting a vulnerability

Report it privately through GitHub: **Security → Report a vulnerability**
on this repository. Please don't open a public issue. Include the store or
package that shows the problem if you can.

## Using this action safely

- Pin `rustic-ai/rustic-store-kit` to a full commit SHA in your workflow,
  as the starter does, and update the pin through review.
- Version tags (`v*`) are protected: only administrators can create them,
  and nobody can move or delete one.
- The action installs the Forge release you ask for, or the latest one, and
  checks it against the release's checksums and build provenance before
  running it.

## How this repository is protected

- `main` takes changes only through pull requests approved by a code owner
  (`.github/CODEOWNERS`) after their last push, with every review thread
  resolved; no force pushes or deletion, and nobody can bypass it.
- Actions: only GitHub's own actions and `ruby/setup-ruby` may run, pinned to
  a full commit SHA. Workflows get a read-only token and can't approve pull
  requests. Workflows from outside contributors wait for a maintainer.
  Dependabot proposes updates to the pins and gems.
- Secret scanning with push protection, Dependabot alerts and security
  updates, private vulnerability reporting, and immutable releases.
