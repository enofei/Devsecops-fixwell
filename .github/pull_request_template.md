<!--
  IMPORTANT: This file defines the PR template used for all tickets in this repository.
  Keep it short, clear, and focused on the security and review process.
-->

## Description
<!-- This PR addresses DSO-01 and will trigger the "Terraform Security CI" workflow.
     Briefly describe the purpose and link to the ticket it addresses. -->

## Checklist
- [ ] **Codeowner review**: Ensure you (or the assigned code owner) have reviewed the PR. minimum 1 review required (CODEOWNERS @enofei, @adebisidammyy-sketch).
- [ ] **Signed commits**: All commits are signed (GPG) and reference the ticket ID.
- [ ] **CI pipeline**: All CI checks (lint, plan, security scans) must pass.
- [ ] **30‑minute break‑it test**: A teammate has performed a break‑it test within the allotted time.
- [ ] **Documentation**: Updated any relevant docs (README, architecture, etc.) if needed.

## Checklist for Reviewers
- [ ] Verify that the PR follows the **DevSecOps workflow** (3‑line plan, branch naming, small commits).
- [ ] Confirm that the **security scans** (Gitleaks, Semgrep, Trivy, Checkov) have no new findings.
- [ ] Verify that the **PR description** includes a clear description of the change and the associated ticket.
- [ ] Verify that the **CODEOWNERS** file is up‑to‑date and that 1 reviewer (code owner) has approved.

## Checklist for PR Author
- [ ] Run `terraform fmt` and `terraform validate` locally.
- [ ] Run `terraform plan` and ensure the plan is safe.
- [ ] Run local security scans (`gitleaks`, `checkov`, `semgrep`, `trivy`) and ensure they pass.
- [ ] Ensure the PR title follows the pattern `dso-01-<short‑description>`.
- [ ] Tag the PR with the ticket ID (e.g., `Closes DSO-01`).
- [ ] Verify the `Terraform Security CI` workflow runs successfully (check the "Checks" tab).

<!-- If you are adding new files, list them below (use checkboxes). -->
<!-- - [ ] New file: path/to/file.md -->