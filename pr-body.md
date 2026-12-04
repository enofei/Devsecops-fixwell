# PR Body for DSO-01 Consolidation

## Summary

This PR consolidates all 4 workflows into a single `dso-01.yml` template for documentation/Terraform-focused repositories.

## What changed

- Removed: `self-scan.yml`, `dependency-check.yml`, `code-scan.yml` (individual workflows)
- Kept: `dso-01.yml` (consolidated template with all scanning capabilities)

## Why Option A was chosen

- Repo is documentation-focused, not application source code
- CodeQL reports 'no source code found' for Python/JS (acceptable for this repo type)
- Single workflow = simpler maintenance
- Sandbox repo `enofei/devsecops-sandbox` has individual workflows for testing

## Scanners included in consolidated dso-01.yml

- Terraform fmt/init/validate/plan + Gitleaks secrets detection
- yamllint, markdownlint for repository hygiene
- TruffleHog git history secret detection
- Checkov Terraform policy scan
- Semgrep pattern scanning
- CodeQL adjusted for docs-only repo

## Triggers

- Push to `dso-01-clean`
- Pull requests to `main`

## Related

- Sandbox repo: enofei/devsecops-sandbox (3 individual workflows for testing)
- DSO-01 complete: All workflows, CODEOWNERS, documentation updated
- Ready for: DSO-02 (OIDC AWS authentication)