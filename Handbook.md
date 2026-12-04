git push -u origin dso-01-clean

# Fixwell DevSecOps Handbook

[![Build Status]][action-badge] [![License: MIT]][license-badge] [![Docs](https://img.shields.io/badge/docs-available-green)](docs)

## Purpose
This repository contains the infrastructure‑as‑code, CI/CD pipelines, and documentation that enforce the DevSecOps standards for the Fixwell project. It is the home of **DSO‑01** (GitHub organization repo rules) and related tickets.

## Scope
- **In‑scope:** DSO‑01, DSO‑03, DSO‑04, related Terraform modules, GitHub Actions, security scanning tools.
- **Out‑of‑scope:** Application code (APP track), end‑user UI, marketing assets.

## Architecture Diagram
![High‑level architecture](docs/architecture.png)

## Prerequisites
- AWS account with Free Tier enabled
- Terraform ≥ 1.5
- Git ≥ 2.30
- AWS CLI configured with the `builder` IAM role
- Access to the **Sentinel‑fixwell** GitHub organization

## Setup & Local Development
```bash
# 1️⃣ Clone the repo
git clone https://github.com/Sentinel-fixwell/Devsecops-handbook.git
cd Devsecops-handbook

# 2️⃣ Create a feature branch for DSO‑01
git checkout -b dso-01-fixwell-devsecops

# 3️⃣ Initialise Terraform
terraform init
```

## Workflow (Ticket‑by‑Ticket Loop)
1. **Pick a ticket** – ensure all “Needs” are merged.  
2. **Three‑line plan** – post on the issue.  
3. **Branch** – `git switch -c dso-01-<short‑name>`.  
4. **Small, signed commits** – run `terraform fmt`, `terraform validate`, `terraform plan`.  
5. **PR** – include threat, proof, blast radius; keep < 400 lines.  
6. **CI gates** – Gitleaks → Semgrep → Trivy → Checkov → PR comment with plan.  
7. **30‑minute break‑it test** – teammate attempts to bypass a control; logs go in the PR.  
8. **Merge** – squash‑merge after approvals.  
9. **Verify** – run post‑merge checks (e.g., `aws cloudtrail validate`, `aws s3api head-bucket`).  

## CI/CD Pipeline (GitHub Actions)
- **Workflow file:** `.github/workflows/dso-01.yml`  
- **Stages:** lint → fmt/validate → plan → security scans → PR comment → auto‑merge on approval.  

## Security Scans
| Tool | Purpose | Command |
|------|---------|---------|
| Gitleaks | Detect leaked secrets | `gitleaks detect --source=.` |
| Semgrep | Insecure patterns | `semgrep --config=semgrep.yaml .` |
| Trivy | Container & infra vulns | `trivy fs .` |
| Checkov | Terraform policy compliance | `checkov -d .` |
| Prowler (optional) | CIS benchmark audit | `prowler -c cis‑benchmark.json` |

## Break‑It Test (30 min)
A teammate is given 30 minutes to try to bypass a security control (e.g., attempt IDOR, inject a malicious payload). Findings are logged in the PR.

## Contributing
- Fork the repo → create a branch → make signed commits → open a PR.  
- At least **two** real reviews (not just “LGTM”).  
- All CI checks must pass before merging.  

## License
MIT License – see `LICENSE` file.

## Contact
Maintainer: **Enofe** (GitHub: @enofei)
