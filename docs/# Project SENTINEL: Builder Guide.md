# Project SENTINEL: Builder Guide

Nov 22, 2026 · owner: Enofe (me)

## Your mission

The Builder makes Fixwell's AWS account safe to use, controls where traffic can go, and builds the only road code can take to production. By Demo Day the platform must run live on a $0.00 AWS bill, with every resource in Terraform and every change reviewed.

You own three tracks:

- **CLD (Cloud Platform):** who can sign in, what they can do, what it costs, and the Terraform foundation everything else sits on.
- **NET (Network Engineering):** the VPC, subnets, security groups, private access and the admin path. The network is the second wall behind identity.
- **DSO (DevSecOps):** repository rules, GitHub-to-AWS OIDC and the Terraform pipeline, so nothing is applied from a laptop and no keys are stored anywhere.

Your **cross-track ticket** is GRC-04, the weekly Prowler CIS scan. It sits on the Defender's side so that you touch both halves of the project. The Defender does the same with DSO-03.

Every control you build stops a specific failure: a stolen cloud key running crypto-miners on Fixwell's bill, SSH open to the world, a public bucket, or a leaked pipeline credential. If you cannot say which failure a ticket prevents, stop and ask.

## Core path by gate

You have 14 of the 25 CORE tickets. Do them in this order; a gate does not move, so close any gap before starting new work.

| Gate | Ticket | What you do | Level | Needs | Done when |
| --- | --- | --- | --- | --- | --- |
| 1 | CLD-01 | Lock the root user: MFA, no access keys, alternate contacts | L1 | none | Prowler root-account checks pass |
| 1 | CLD-03 | Budgets, Free Tier alerts, Cost Anomaly Detection, $1 budget action | L1 | CLD-01 | A test alert reaches email and chat |
| 1 | CLD-02 | IAM Identity Center: one permission set per track, plus the intern permission boundary | L2 | CLD-01 | No IAM users with keys; the boundary blocks a test NAT Gateway create |
| 2 | DSO-01 | Org .github repo: PR template, CODEOWNERS, SECURITY.md, rulesets | L1 | none | A direct push to main is blocked on every repo |
| 2 | CLD-04 | Terraform remote state: S3 with native locking, versioning, encryption, TLS-only policy | L2 | CLD-02 | A plain-HTTP request to the bucket is denied |
| 2 | DSO-02 | GitHub OIDC to AWS: per-repo roles scoped to branch and environment | L2 | CLD-02 | Zero AWS keys stored in GitHub |
| 2 | DSO-04 | Terraform pipeline: plan comment on PR, apply on merge behind environment approval | L2 | DSO-02, CLD-04 | Nobody runs terraform apply from a laptop |
| 2 | CLD-06 | Fixwell serverless stack module: API Gateway, Lambda, DynamoDB, S3, Cognito | L2 | CLD-04, APP-01 | Deployed from CI only; one IAM role per function |
| 3 | NET-01 | IP plan and segmentation ADR: public, private and isolated subnets across 2 AZs | L1 | none | ADR merged and reviewed by CLD |
| 3 | NET-02 | VPC in Terraform: route tables, no NAT, S3 and DynamoDB gateway endpoints | L2 | NET-01, CLD-04 | A private subnet reaches S3 with no internet route |
| 4 | NET-03 | Security groups and NACLs: default deny, SG-to-SG rules, no open port 22 | L2 | NET-02 | Checkov clean; connection tests prove only allowed paths are open |
| 4 | NET-04 | Ops box access via SSM Session Manager, SSH closed | L1 | NET-03 | A shell session works with port 22 closed; sessions are logged |
| 4 | NET-06 | VPC Flow Logs (REJECT records only) to CloudWatch Logs, 7-day retention | L1 | NET-02 | A saved query lists the top rejected sources |
| Demo Day | GRC-04 | Weekly Prowler CIS AWS scan in GitHub Actions, score trended | L2 | DSO-02 | Score chart in the repo README |

## Ticket-by-ticket playbook

For every ticket, run the standard loop: three-line plan, branch named `<ticket-id>-short-name`, small signed commits, prove it works (including the negative case), PR with threat, proof and blast radius, then a 30-minute break-it test by your teammate.

### CLD: cloud platform

- **CLD-01 Root lock.** Enable MFA with an authenticator app (no SMS, it is billed per message), delete any root access keys, set alternate contacts. Prove it with the Prowler root-account checks.
- **CLD-03 Budgets.** Alert at the first cent and attach a deny-all policy to the interns' group at $1. A budget you have not seen fire does not count, so trigger a test alert and confirm it lands in email and chat.
- **CLD-02 Identity.** No IAM users and no access keys: everyone signs in through Identity Center, with one permission set per track. Read AWS's policy evaluation logic page first, and test every policy in the IAM policy simulator before applying it. A permission boundary only limits; it never grants. The boundary must block banned services, allow EC2 only as t3.micro or t4g.micro, and keep everything in us-east-1.
- **CLD-04 Terraform state.** S3 bucket with native locking, versioning, encryption and a policy that denies plain HTTP. Show the denied request as proof. Never commit `.tfstate` files.
- **CLD-06 App stack module.** Build the serverless stack from the APP-01 spec, with one IAM role per function so a hacked function exposes one table, not all of them. Deploy from CI only, and tag every resource Owner, Track, Env and TTL.

### DSO: DevSecOps

- **DSO-01 Repo rules.** Rulesets on every repo: changes land only by pull request with CODEOWNERS approval, the shared security workflow and tests must pass, commits are signed, force-pushes and branch deletion are blocked, and approvals are dismissed on new commits. Try a direct push to main and keep the rejection as proof.
- **DSO-02 OIDC.** GitHub signs a token per run and AWS hands back credentials that expire within an hour. Always set a `sub` condition naming one repo and one branch or environment. Without it, any repository on GitHub could assume your role.
- **DSO-04 Terraform pipeline.** Plan posted as a PR comment, apply on merge only after environment approval. Pin every third-party action to a full commit SHA from day one. Nobody runs `terraform apply` from a laptop.

### NET: network

- **NET-01 IP plan.** Draw the network on paper first, then write the ADR using the handbook template. Weigh the options and record the trade-offs: public, private and isolated subnets across 2 AZs inside 10.20.0.0/16.
- **NET-02 VPC.** No NAT gateway. Use the free S3 and DynamoDB gateway endpoints. Only the ops box sits in a public subnet; the admin Lambda has no internet route. You should be able to explain every route in every route table.
- **NET-03 Security groups and NACLs.** Default deny, SG-to-SG rules, no open port 22. Write the allowed flows as a table first and make your groups match it line for line. Security groups are stateful and do the real work; NACLs are stateless, so allow both directions. Prove paths with `nc -vz host port` from the ops box, testing both what should work and what should not.
- **NET-04 SSM access.** Get a shell through Session Manager with SSH closed, and confirm sessions are logged. The instance stops at 22:00 WAT every night, so anything important must survive a restart.
- **NET-06 Flow logs.** REJECT records only, sent to CloudWatch Logs with 7-day retention. Save a Logs Insights query that lists the top rejected sources.

### GRC-04: your cross-track ticket

- Run the Prowler CIS AWS scan weekly in GitHub Actions, authenticated through the DSO-02 OIDC role, and chart the score in the repo README. Record your first score as the baseline now, so your portfolio shows a real before-and-after number.

## Dependencies and hand-offs

Dependencies are real. If you are waiting on the Defender, say so at standup the same day and pick up something else: a review, a doc, an extension ticket with no blockers, or pairing on the blocking ticket.

| Direction | Hand-off | Why it matters |
| --- | --- | --- |
| Defender to you | APP-01 (API spec) unlocks CLD-06 | You cannot build the stack module without the spec |
| You to Defender | CLD-06 unlocks APP-02 (Cognito auth) | The Defender's sign-in work needs your deployed stack |
| You to Defender | DSO-01 (repo rules) unlocks DSO-03 | The Defender's shared security workflow needs your rulesets in place |
| Within your own work | DSO-02 (OIDC) unlocks GRC-04 | Your Prowler scan runs through the OIDC role |
| You to Defender | CLD-03 (budgets) unlocks SOC-02 and GRC-08 | Alert routing and the weekly cost review depend on it |
| You to Defender | CLD-04 (state) unlocks SOC-01 | The CloudTrail ticket builds on your Terraform foundation |

You and the Defender review each other's pull requests constantly. At least two real reviews a week are part of your Collaboration score.

## Rules you must never break

As the Builder, most of the budget and secret-handling risk runs through your hands.

**Zero cost.** The bill stays at $0.00 for the whole program, and any unexpected charge is handled like a security incident. Everything runs in us-east-1, every resource carries the tags Owner, Track, Env and TTL, and more than two running EC2 instances is flagged as a cost incident. All EC2 stops at 22:00 WAT, so design for restarts.

| Don't use | Use instead |
| --- | --- |
| NAT Gateway | S3 and DynamoDB gateway endpoints (or a t4g.micro NAT instance) |
| EKS control plane | kind or k3s on your laptop |
| Interface VPC endpoints | Gateway endpoints (free) |
| Site-to-Site or Client VPN | WireGuard on the free ops box |
| Route 53 hosted zones | Default \*.cloudfront.net and API Gateway URLs |
| Secrets Manager | SSM Parameter Store SecureString, standard tier |
| Customer-managed KMS keys | AWS-managed keys (aws/s3, aws/dynamodb, aws/ssm) |
| SMS for MFA | Authenticator-app (TOTP) MFA |
| AWS Config, Macie, OpenSearch, Detective | Prowler, Steampipe, CloudWatch Logs Insights |
| RDS beyond the free tier | DynamoDB (25 GB always free) |
| CloudWatch Synthetics canaries | A scheduled GitHub Actions health check |

Before you create anything, ask: is it on the allowed list and free-tier eligible, does it charge while idle, is it in Terraform with all four tags, what is its TTL, does it need a public IP, and is it safe if the night shutdown stops it?

If a cost alert fires, stop, post in the cost channel, tell the on-call intern and the mentor, and follow the cost-spike runbook. Never wait and see, and never quietly delete something to hide it.

**No secrets in Git.** The repos are public, so a key that touches a commit counts as leaked even if you delete it a minute later. Never commit access keys, `.env` files, `*.tfstate`, real `*.tfvars`, account IDs, full ARNs, private keys or real personal data. Use SSM Parameter Store for secrets and GitHub environment variables for IDs. If you do commit one, deactivate or rotate it first, then tell the on-call intern and the mentor straight away. Reporting fast is never penalized.

**Read the Terraform plan like a contract.** Nobody runs `terraform apply` from a laptop. Stop and ask when a plan shows:

- a destroy-and-recreate (-/+) on anything holding data: a table, a bucket, the state bucket
- `"Action": "*"` or `"Resource": "*"` in an IAM policy
- `0.0.0.0/0` in any ingress rule
- a resource missing Owner, Track, Env or TTL
- anything outside us-east-1 or on the banned list
- more resources changing than the PR description explains

## Gate defense prep

A gate defense is a conversation, not an exam. You give a 10-minute walkthrough of your merged work, then answer three questions you have not seen. Two misses keep the gate closed until a re-defense, usually within two days. A strong answer explains the reasoning and the trade-off, not just the setting. "I don't know, but here's how I'd find out" is acceptable once.

**What the mentor checks for your work**

| Gate | What must be true |
| --- | --- |
| 1 | Root has MFA and no access keys; everyone signs in through Identity Center; budget alerts proven to fire |
| 2 | First API runs in prod, deployed only by the pipeline; direct pushes to main blocked; no AWS keys stored in GitHub |
| 3 | VPC and gateway endpoints are in Terraform |
| 4 | Security groups are default-deny and SSH is closed |
| Demo Day | Posture scan has run and its top findings are fixed |

**Questions to expect**

- CLD: What does the permission boundary stop that the role's own policy doesn't? Someone deletes the Terraform state file: what happens, and how do you recover?
- NET: Why a gateway endpoint instead of a NAT instance for DynamoDB? Port 22 is closed, so how do you still get a shell, and where is that recorded?
- DSO: How does a pipeline run get into AWS with no stored keys? Why pin actions to a commit SHA instead of a version tag?

**Self-check: explain these out loud, without notes**

- What each component in the architecture does, and its biggest risk
- How a request is authenticated, then authorized
- What happens, step by step, when an alert fires
- Why nothing is applied from a laptop
- How AWS evaluates allow and deny across policies
- The OIDC trust policy, every condition in it
- Every route table, and why each route exists
- Stateful versus stateless filtering, with an example

You also give a 5-minute tech-back at each weekly demo, with a diagram you drew yourself. Using an AI assistant is fine for explaining a condition line by line or drafting a first version you then read, test and rewrite. Pasting generated Terraform you have not read, trusting an untested IAM policy, or pasting real logs, keys or account IDs into a chat tool will hurt you.

## Extension tickets

Extension tickets are for when your core tickets are finished. Core must be done in this run; extensions add depth.

| Ticket | What | Level | Needs | Gate |
| --- | --- | --- | --- | --- |
| CLD-05 | Tag enforcement and night-shutdown Lambdas | L2 | CLD-04 | 2 |
| CLD-07 | IAM Access Analyzer external-access findings: triage and fix | L2 | CLD-06 | 3 |
| CLD-08 | Disaster-recovery drill: rebuild everything from Terraform in under 45 minutes | L3 | All CLD | Demo Day |
| NET-05 | WireGuard admin VPN on the ops box | L3 | NET-04 | 4 |
| NET-07 | CloudFront with Origin Access Control, TLS 1.2, security headers | L2 | CLD-06 | Demo Day |
| NET-08 | External and internal attack-surface scan with nmap; fix findings | L2 | NET-03 | 4 |
| NET-09 | Laptop "branch office" (Containerlab and FRR) linked over WireGuard with BGP | L3 | NET-05 | Demo Day |
| DSO-05 | Supply chain: Syft SBOM, Cosign keyless signing, Dependabot | L3 | DSO-03 | 3 |
| DSO-06 | Policy as code with Conftest: no public S3, encryption on, tags required | L3 | DSO-04 | 3 |
| DSO-07 | OWASP ZAP baseline scan against dev after each deploy | L2 | APP-03 | 3 |
| DSO-08 | OpenSSF Scorecard of 7 or higher on the public repos | L2 | DSO-05 | Demo Day |

Suggestion: pick extensions that deepen something you will be asked to defend. CLD-05 and DSO-06 reinforce the cost and Terraform rules, and NET-08 gives you before-and-after evidence for your network work.

## Deliverables, scoring and portfolio

You are scored out of 100 at Demo Day, and everything counted is visible in the GitHub organization: your PRs, reviews, docs and incident notes.

**Required deliverables**

- [ ] At least 8 merged tickets, including your cross-track ticket (GRC-04)
- [ ] Every gate defense passed (re-defenses count)
- [ ] One ADR (NET-01 gives you a natural one) and one runbook
- [ ] One workflow of your own, used at least twice (suggested topics for the Builder: giving a new person AWS access, opening a new network path, adding a repo to the pipeline)
- [ ] On-call shifts, with at least one postmortem
- [ ] At least two tech-backs at the weekly demo
- [ ] A 10-minute Demo Day demo
- [ ] A portfolio README
- [ ] A public write-up of your best piece of work, with no sensitive details

**Rubric**

| Area | Weight | Meets (pass) | Exceeds |
| --- | --- | --- | --- |
| Technical delivery | 30% | Tickets meet their Done-when checks; all infrastructure is in code | Builds reusable modules or workflows the other intern adopts |
| Security quality | 25% | Least privilege, no secrets in Git, CI gates pass, gate defenses passed | Finds and fixes issues beyond the ticket, and adds tests or detections for them |
| Operations and response | 15% | Acknowledges alerts within 15 minutes; follows runbooks | Leads a drill response; improves a runbook after a postmortem |
| Documentation | 15% | Clear PRs; ADR, runbook and workflow complete | Docs good enough for a new intern to onboard alone |
| Collaboration and review | 15% | Two or more real reviews a week; good help requests | Catches a real bug or security flaw in review or in a break-it test |

Bands: 85 and above is a distinction, 70 to 84 is a pass, and below 70 needs a follow-up plan. A gate defense that is never re-passed caps you at pass. Causing real AWS spend, or exposing a real secret and not reporting it, caps Security quality at Meets. Reporting it fast is never penalized.

**Portfolio README.** Put it in your own GitHub profile repository so it outlasts the program. Use the handbook structure:

- Title and role: Builder (Cloud, Network, DevSecOps), with AWS, Terraform and GitHub Actions
- What I built and defended: two or three sentences plus the architecture diagram
- My five best pull requests: PR, what it does, the threat it stops, what I learned
- Incidents and drills: time to detect, time to contain, what I changed afterwards
- Numbers
- What I'd do differently: honest and specific, since interviewers read this first

Start collecting numbers now because they are hard to reconstruct later: your first and latest Prowler score, AWS spend ($0.00), PRs reviewed, and drill response times. Keep the wording realistic and grounded, with figures you can show in the repo.
