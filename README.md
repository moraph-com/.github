# Moraph — organization profile and GitHub defaults

Organization profile for Moraph, with default issue templates and pull request template for every [moraph-com](https://github.com/moraph-com) repository without its own.

## Overview

The special `.github` repository of the [moraph-com](https://github.com/moraph-com) organization. GitHub reads it in two ways:

- `profile/README.md` is shown on the organization's page at https://github.com/moraph-com. Edit it to change that page.
- Files under `.github/` and `SECURITY.md` are the **defaults** for every repository in the organization that has no files of its own: issue templates, the pull request template and the security policy.

## Features

- Organization profile (`profile/README.md`), with the organization's mark.
- Default issue templates, each setting an organization issue type (Initiative > Epic > Feature / Task / Bug):
  - **Bug** (type Bug), **Work item** and **Decision needed** (type Task): Markdown templates.
  - **Feature request** (type Feature), **Epic** and **Initiative**: issue forms (YAML).
- Issue chooser links (`config.yml`): Moraph website (https://www.moraph.com); Get in touch (https://www.moraph.com/contact); Report a security vulnerability (https://trust.moraph.com); Service status (https://status.moraph.com). Blank issues are allowed.
- Default pull request template (`.github/pull_request_template.md`).
- Organization security policy (`SECURITY.md`), the default for every repository without its own.
- Pull request checks (`.github/workflows/ci.yml`): one rejects commits carrying AI co-author or "Generated with" lines; another (`issue-templates`) fails when an issue form or template is broken, since GitHub silently drops a broken one from the chooser.
- Shared labels (`.github/labels.json`: `needs-triage`, `needs-info`, `blocked`, `security`, …) and `scripts/sync-labels.sh`, which creates any that are missing in every non-archived moraph-com repository (`--check` only reports).

## Tech stack

Markdown, Markdown issue templates and GitHub issue-form YAML, a JSON label manifest, one GitHub Actions workflow (two jobs) and one Bash script (`gh`, `jq`). No build or runtime.

## Repository structure

```
profile/README.md                           the organization profile shown on github.com/moraph-com
profile/moraph-mark.svg                     the organization's mark, used by the profile
.github/ISSUE_TEMPLATE/bug.md               Bug template (type Bug)
.github/ISSUE_TEMPLATE/config.yml           issue chooser: blank issues allowed; contact links
.github/ISSUE_TEMPLATE/decision-needed.md   Decision needed template (type Task)
.github/ISSUE_TEMPLATE/epic.yml             Epic form (type Epic)
.github/ISSUE_TEMPLATE/feature.yml          Feature request form (type Feature)
.github/ISSUE_TEMPLATE/initiative.yml       Initiative form (type Initiative)
.github/ISSUE_TEMPLATE/work-item.md         Work item template (type Task)
.github/labels.json                         shared labels for every repository (name, colour, description)
.github/pull_request_template.md            default pull request template
.github/workflows/ci.yml                    pull request checks: no AI credit lines in commits; issue forms and templates parse
README.md                                   this file
SECURITY.md                                 organization security policy (the default for every repository)
scripts/sync-labels.sh                      create the shared labels in every repository (--check: report only)
```

## Getting started

Prerequisites: write access to `moraph-com/.github` and the GitHub CLI (`gh`) or a browser.

```sh
gh repo clone moraph-com/.github
cd .github
# edit profile/README.md or a file under .github/, then open a pull request
```

There is nothing to install or build. No environment variables or secrets.

## Deployment

Changes take effect as soon as they reach `main`: the profile on https://github.com/moraph-com updates at once, and the default templates apply to every repository without its own. This repository must stay **public** for GitHub to use it and show the profile. A repository with its own `.github/ISSUE_TEMPLATE/` folder or pull request template uses those instead.

## Related repositories

- [All moraph-com repositories](https://github.com/orgs/moraph-com/repositories) (the profile describes them).
- `moraph-com/.github-private` (private): the members-only organization profile.

## Security

Please do not report a vulnerability in a public issue. Report it privately:

- Email **security@moraph.com**, the contact published in [www.moraph.com/.well-known/security.txt](https://www.moraph.com/.well-known/security.txt).
- Moraph's disclosure policy: [trust.moraph.com/vulnerability-reporting](https://trust.moraph.com/vulnerability-reporting).

The full policy is [SECURITY.md](SECURITY.md).

## License / ownership

Proprietary — © Moraph LLC. All rights reserved.
