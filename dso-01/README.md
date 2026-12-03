# DSO-01: GitHub Org Repo Rules & CODEOWNERS

## Overview
This ticket implements the **DevSecOps (DSO) repository standards** required for the Fixwell project. It focuses on:

- Defining organization‑level repository rules (branch protection, required reviews, signed commits, etc.).
- Creating and maintaining a `CODEOWNERS` file that maps owners to directories.
- Updating the PR template and CI workflow to enforce these standards.

## Goals
- Ensure all PRs to the main branch require at least two real reviews.
- Enforce signed commits and disallow force‑pushes or branch deletions.
- Protect the `main` branch with required status checks (CI pipeline).
- Document the process for future builders and defenders.

## Tasks
1. **Review existing repo rules** (if any) and identify gaps.
2. **Create/update `.github/CODEOWNERS`** to assign ownership of the `dso/` directory to `@builder-team`.
3. **Add/adjust PR template** (`.github/pull_request_template.md`) to remind contributors of the required checks.
4. **Update GitHub Actions workflow** (`.github/workflows/dso-01.yml`) to enforce branch protection rules (e.g., required approvals, status checks).
5. **Write a short guide** (this README) describing the process for future tickets.

## Acceptance Criteria
- The `main` branch is protected with required reviews (≥ 2) and status checks.
- The `CODEOWNERS` file correctly maps `@builder-team` to `dso/**`.
- The PR template reminds contributors to run the CI pipeline and sign commits.
- All changes are committed on the `dso-01-fixwell-devsecops` branch and pass the CI pipeline.

## Related Tickets
- **DSO‑03** (reusable security workflow) – ensures the same standards are applied across repos.
- **DSO‑04** (Terraform pipeline) – ensures the pipeline respects the new rules.

## Notes
- The `CODEOWNERS` file should be **committed** and **pushed** to the default branch.
- The PR template should reference the ticket (e.g., `Closes #DSO-01`) to automatically close the ticket when merged.

---  

*Last updated: 2025‑09‑27*  
*Owner: @enofei (Enofe)*