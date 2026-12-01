# AGENTS.md

A composite GitHub Action that runs [axe](https://github.com/dequelabs/axe-core-npm/tree/develop/packages/cli) accessibility checks on one URL, or on every URL in a sitemap, and fails when axe finds violations. `README.md` documents its inputs and limits.

## Files

- `action.yml`: the action's inputs and steps. It installs xq (for sitemaps) and axe, then runs `run-axe.sh`.
- `run-axe.sh`: builds the URL list from `url` or the sitemap, and runs axe on it.
- `package.json` and `package-lock.json`: the exact `@axe-core/cli` version and its dependencies, installed with `npm ci` into `$RUNNER_TEMP`. `CHROMEDRIVER_SKIP_DOWNLOAD` skips the npm chromedriver, so axe uses the runner's chromedriver, which matches its Chrome.
- `tests/fixture/`: a small static site for the tests, with a sitemap and a sitemap index:
  - `index.html` (priority 1.0) passes;
  - `missing-alt.html` (priority 0.4) fails axe's `image-alt` rule;
  - `missing-lang.html` (no priority, so 0.5 with `minimum_priority`) fails `html-has-lang`.
- `tests/container.sh`: runs the install and `run-axe.sh` against the fixture in a Debian container with Chromium.
- `.github/workflows/`:
  - `ci.yml`: "Lint actions" (actionlint, zizmor and shellcheck), and "Test", which serves the fixture on the runner and runs the action with `uses: ./`.
  - `conventional-commits.yml`: checks the PR title.
  - `release-please.yml`: releases and moves the major version tag.
  - `release-milestone.yml`: ties each release PR to its milestone.

## Conventions

- Pass inputs to scripts through `env:`, never as `${{ inputs.* }}` inside `run:`, which allows script injection. Validate anything that goes into a query, as `run-axe.sh` does with `minimum_priority`.
- Pin every action to a full commit SHA with its version in a comment (`uses: owner/action@<sha> # vX.Y.Z`). Renovate keeps the actions, the actionlint image and the npm packages up to date.
- Give each workflow `permissions: {}` and each job only the permissions it needs, with a comment saying why.
- Commit messages and PR titles follow [Conventional Commits](https://www.conventionalcommits.org/). The PR title check enforces it, and release-please builds the changelog and version from it: `feat` and `fix` (including Renovate's `fix(deps)`) make a release, while `ci`, `docs` and `chore` don't.
- release-please tags each release `vX.Y.Z` and moves the major tag (`v1`) to it, since workflows use the action as `@v1`.
- When an input or behavior changes, update `README.md` and add a test step to `ci.yml`.

## Checks

Run these from the repository root before opening a PR:

```sh
actionlint -verbose
zizmor --offline --persona auditor .github/workflows/*.yml action.yml
shellcheck run-axe.sh tests/container.sh
bash tests/container.sh
```

`tests/container.sh` needs Docker, and checks that the passing page passes, the broken pages fail, `minimum_priority` picks the right pages and prints the no-priority notice, and bad inputs fail. CI runs the action itself on GitHub's runner with the same fixture, but checks only each step's outcome, not the notice.
