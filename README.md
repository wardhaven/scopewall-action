**English** | [日本語](i18n/README.ja.md) | [Español](i18n/README.es.md) | [Português (Brasil)](i18n/README.pt-BR.md) | [Deutsch](i18n/README.de.md) | [Français](i18n/README.fr.md) | [한국어](i18n/README.ko.md) | [繁體中文](i18n/README.zh-Hant.md) | [简体中文](i18n/README.zh-Hans.md) | [Italiano](i18n/README.it.md)

# Scopewall check for public repositories

This repository holds the reusable GitHub Actions workflows that check a public repository's
application with [Scopewall](https://github.com/wardhaven), free of charge. Scopewall keeps every
security test in your repository as code: `scopewall.yaml` declares how each endpoint must behave,
and the workflow verifies it with real HTTP requests against your running app on every pull request.

This repository contains workflow files and this README only. Scopewall itself is proprietary
software from CloudBCP Inc., part of the Wardhaven security suite.

## Usage

1. Write `scopewall.yaml` with `sw init` and check it with `sw lint` (both in the free CLI).
2. Run `sw init --ci`. It writes two short workflow files:
   `.github/workflows/scopewall.yml` and `.github/workflows/scopewall-report.yml`.
3. Push to your public repository. Every pull request and every push to `main` is checked.

The first file calls the check like this:

```yaml
jobs:
  scopewall:
    permissions:
      contents: read
      id-token: write
      pull-requests: write
      security-events: write
    uses: wardhaven/scopewall-action/.github/workflows/check.yml@v0
    with:
      spec: scopewall.yaml
      dockerfile: Dockerfile
      port: 8080
```

Always call a tag (`@v0` or `@v0.1.0-alpha.1`); a branch or a commit SHA is refused.

## Inputs

| Input | Default | Meaning |
| --- | --- | --- |
| `spec` | `scopewall.yaml` | Path of the spec file. |
| `dockerfile` | `Dockerfile` | Path of the Dockerfile that builds your app. |
| `context` | `.` | Docker build context. |
| `port` | `8080` | Port your app listens on in its container. |
| `health_path` | `/` | Path that answers once the app is ready. |
| `safety` | `safe` | Highest safety level to run: `safe`, `intrusive` or `destructive`. |

All paths are relative to the repository root. No other input, step, environment variable or
secret can be passed.

## How it works

- The app is built only from your Dockerfile, with no build arguments and no secrets.
- The job gets a short-lived GitHub OIDC token and exchanges it for the Scopewall engine. Only
  public repositories, GitHub-hosted runners and this workflow at a tag are accepted.
- The app runs on a closed network: it can reach nothing outside, and only the checker can reach
  it. Its logs are not uploaded.
- The job summary and the pull request comment show counts only, because they are public. The
  findings themselves are uploaded as SARIF to code scanning. The repository's list of alerts needs
  write access; on a pull request, GitHub shows a new alert on a changed line to anyone who can read
  the repository, which in a public repository is everyone.
- CloudBCP receives only the claims of the OIDC token, never your code or your results.
- Pull requests from forks are checked in two stages: the image is built without any token, and
  the check runs afterwards from your default branch (`scopewall-report.yml`).

Features that need secrets, such as browser logins, are not available in this free workflow. For
private repositories, local runs and any other CI, use a paid Scopewall license.

## Contact

CloudBCP Inc. — info@cloud-bcp.com
