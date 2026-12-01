# Run axe on a site or its sitemap

A composite GitHub Action that checks a page, or every page in a site's sitemap, for accessibility problems with [axe](https://github.com/dequelabs/axe-core-npm/tree/develop/packages/cli), and fails the step when axe finds any.

By default it checks the WCAG 2.0 and 2.1 level A and AA rules (`wcag2a,wcag2aa,wcag21a,wcag21aa`). Automated checks find only some accessibility problems, so they don't replace testing by hand.

## Usage

Check one page, such as the homepage:

```yaml
jobs:
  axe:
    runs-on: ubuntu-latest
    permissions: {} # The action doesn't use the GitHub token.
    steps:
      - uses: davereid/axe-sitemap-action@v1
        with:
          url: https://www.example.com/
```

Check every page in the sitemap. A sitemap index works too: the action reads each sitemap it lists.

```yaml
      - uses: davereid/axe-sitemap-action@v1
        with:
          sitemap_url: https://www.example.com/sitemap.xml
```

Check only the sitemap's pages with a `<priority>` of 0.8 or more, which keeps the run short on a large site:

```yaml
      - uses: davereid/axe-sitemap-action@v1
        with:
          sitemap_url: https://www.example.com/sitemap.xml
          minimum_priority: '0.8'
```

Pass more options to axe, such as rules to skip, a wait after each page loads, or a JSON report:

```yaml
      - uses: davereid/axe-sitemap-action@v1
        with:
          url: https://www.example.com/
          axe_arguments: --disable color-contrast --load-delay 1000 --save axe-results.json
```

Run `npx @axe-core/cli --help` for the full list of options.

## Inputs

| Input | Description | Default |
| --- | --- | --- |
| `url` | The URL to check when `sitemap_url` is empty, such as the site's homepage. | |
| `sitemap_url` | The URL of a sitemap or sitemap index. Every URL it lists is checked, and `url` is ignored. | |
| `minimum_priority` | Only check sitemap URLs with this `<priority>` or more, from 0.0 to 1.0. A URL without a priority counts as 0.5, the [sitemap protocol](https://www.sitemaps.org/protocol.html)'s default, and a notice says how many there were. | |
| `tags` | The [axe rule tags](https://github.com/dequelabs/axe-core/blob/develop/doc/API.md#axecore-tags) to check, comma separated. Empty runs every rule, including best practices. | `wcag2a,wcag2aa,wcag21a,wcag21aa` |
| `axe_arguments` | More arguments for the axe command. They're split on spaces, with no quoting, so a value can't contain a space. | |

Set either `url` or `sitemap_url`. The step fails when axe finds a problem, when a sitemap can't be downloaded, or when it lists no URLs to check.

## Permissions

None: the action doesn't use the GitHub token, so the job can set `permissions: {}`. A job that also checks out the repository needs `contents: read`.

## Requirements and limits

- It needs Chrome and chromedriver on the `PATH`, and Node.js 22.12 or later. GitHub's x64 Ubuntu runners have all three; with an older Node.js, run [actions/setup-node](https://github.com/actions/setup-node) first.
- For a sitemap it installs Ubuntu's `xq` package with `apt-get`, unless `xq` is already installed, so the runner needs `sudo`.
- It reads one level of sitemap index, not an index of indexes, and not gzipped sitemap files (`sitemap.xml.gz`).
- axe checks every URL in one run, one page at a time, so a large sitemap takes a while. Use `minimum_priority` to check fewer pages.

## Updating axe

The action installs [@axe-core/cli](https://www.npmjs.com/package/@axe-core/cli) and its dependencies with `npm ci`, at the exact versions in `package.json` and `package-lock.json`.

Renovate opens a `fix(deps):` pull request for each new version a week after its release, and CI runs the action against the test site in `tests/fixture`. Before merging, check the new version's Node.js requirement (`engines` in its `package.json`) against the Node.js on GitHub's Ubuntu runners, and update this README if it changed.

To update it by hand, run `npm install --save-exact @axe-core/cli@<version>` with `CHROMEDRIVER_SKIP_DOWNLOAD=true` set, commit both files, and title the pull request `fix(deps): update @axe-core/cli to <version>`.

A new axe version can add rules, so a site that passed before may fail after the update.

## License

[GPL-3.0](LICENSE)
