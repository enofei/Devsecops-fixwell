# DSO-01: GitHub Org Repo Rules & CODEOWNERS

## Overview
This ticket implements the **DevSecOps (DSO) repository standards** required for the Fixwell project. It focuses on:
- Defining organization-level repository rules (branch protection, required reviews, signed commits, etc.).
- Creating and maintaining a `CODEOWNERS` file that maps owners to directories.
- Updating the PR template and CI workflows to enforce these standards.

## Goals
- Ensure all PRs to the main branch require at least one real review from the code owner (@enofei).
- Enforce signed commits and disallow force-pushes or branch deletions.
- Protect the `main` branch with required status checks (CI pipeline).
- Document the process for future builders and defenders.

## Tasks
1. **Review existing repo rules** (if any) and identify gaps.
2. **Create/update `.github/CODEOWNERS`** to assign ownership to `@enofei`.
3. **Add/adjust PR template** (`.github/pull_request_template.md`) to remind contributors of the required checks.
4. **Update GitHub Actions workflows** to enforce security scanning standards:
   - `.github/workflows/dso-01.yml` – Terraform lint/plan + Gitleaks secrets
   - `.github/workflows/self-scan.yml` – Trivy FS + Yamllint + Markdownlint + TruffleHog
   - `.github/workflows/dependency-check.yml` – Checkov + Dependency-Check + Trivy Image
   - `.github/workflows/code-scan.yml` – Semgrep + CodeQL
5. **Write a short guide** (`Handbook.md`) describing the process for future tickets.

## Acceptance Criteria
- The `main` branch is protected with required reviews (≥ 1) and status checks.
- The `CODEOWNERS` file correctly maps `@enofei` as code owner.
- The PR template reminds contributors to run all 4 CI workflows and sign commits.
- All changes are committed on the `dso-01-clean` branch and pass the CI pipeline.

## Related Tickets
- **DSO-02** (OIDC AWS Authentication) – replaces static credentials with OIDC federation
- **DSO-03** (reusable security workflow) – ensures the same standards are applied across repos.
- **DSO-04** (Terraform pipeline) – ensures the pipeline respects the new rules.

## Notes
- The `CODEOWNERS` file should be **committed** and **pushed** to the default branch.
- The PR template should reference the ticket (e.g., `Closes #DSO-01`) to automatically close the ticket when merged.
- `Handbook.md` is the primary documentation file for the project.
- `docs/*.md` files are gitignored and not tracked in the repository.

*Last updated: 2026-12-04*
*Owner: @enofei (Enofe)*