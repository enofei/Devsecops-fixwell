# Project SENTINEL Intern Handbook

## 01 Welcome to Fixwell
You are not doing exercises. You are the security team of a company that has customers, money and personal data, and your job is to keep all three safe while the product keeps shipping.

The company Fixwell is an on-demand home-services marketplace. A customer opens the app, books a vetted plumber, electrician or cleaner, and pays online. Artisans sign up, upload a government ID to get verified, and receive jobs. Fixwell is fictional, but it is shaped like Handi's real platform, so the problems you solve here are the problems real teams solve.

What Fixwell holds:
- Names, phone numbers and home addresses of customers
- Government ID documents of artisans
- Booking history: who was in whose home, and when
- Payment events from a payment provider
- What goes wrong if security fails
  - A stranger reads someone's home address and booking times
  - Artisan ID documents leak and enable identity fraud
  - Fake "payment succeeded" messages give away free jobs
  - A stolen cloud key runs crypto‑miners on Fixwell's bill

Why this matters:
Every control you build in this project exists to stop one of the failures above. When you can't say which failure a piece of work prevents, stop and ask. That question is the core skill of security engineering, and you'll be asked it at every gate.

## 02 How the project works
The work is split into six tracks and 48 tickets. Each ticket is a small, finished piece of work with a clear test for "done". Tickets feed milestones, and each milestone has a gate you must pass before moving on.

Six tracks, like a real security organization:
- **CLD (Cloud Platform)** – the AWS account itself: who can sign in, what they can do, what it costs, and the Terraform foundations everything else is built on.
- **NET (Network Engineering)** – where traffic can and can't go: the VPC, subnets, firewalls, private access, VPN and the edge that faces the internet.
- **DSO (DevSecOps)** – the pipeline: how code gets from a laptop to production, and the automated security checks it must pass on the way.
- **APP (Application Security)** – Fixwell's own code: sign‑in, permissions, input handling, file uploads and payments.
- **SOC (Security Operations)** – logs, detections, alerts, incident response: seeing and stopping attacks.
- **GRC (Governance, Risk, Compliance)** – knowing what could go wrong, deciding what to do about it, and proving the controls really exist.

Roles:
- **Builder** owns CLD, NET and DSO.
- **Defender** owns APP, SOC and GRC.
- Each of you also takes one ticket from the other side, so nobody finishes without touching both halves: the Defender builds the shared security workflow (DSO‑03) and the Builder runs the posture scan (GRC‑04). You review each other's pull requests all the time.

Anatomy of a ticket:
- **NET‑03 CORE L2 Gate 4 Security groups and NACLs: default deny, SG‑to‑SG rules, no open port 22**
- **Level L1 starter (1–2 days), L2 core (2–4 days), L3 stretch (3–5 days).**
- **Core / Ext Core tickets must be done in this run. Extension tickets are for when the core is finished.**

Gate:
- The milestone this ticket is needed for.
- Needs: Tickets that must be merged before you can start.
- Done when: The test. If you can't show it passing, it isn't done.

## 03 The system you're protecting
Fixwell is mostly serverless, which keeps it inside AWS's always‑free limits and leaves fewer servers to patch. A small private network holds the admin tools, and that's where most of the network engineering happens.

Users enter via CloudFront, admins via WireGuard, code via GitHub OIDC. Customers and artisans use the browser and mobile web. Book and pay for jobs through GitHub Actions with security gates. Deploys via OIDC, no keys.

Architecture:
- CloudFront + S3 web app (private bucket, Origin Access Control, HTTPS, security headers)
- API Gateway (JWT authorizer, throttling)
- Lambda services (business logic: bookings, artisans, payments webhook)
- DynamoDB (stores users, bookings, artisan profiles)
- S3 documents bucket (holds artisan ID documents, private, uploads only via presigned URLs)
- VPC (10.20.0.0/16) with no NAT gateway; admin Lambda runs in a private subnet, no internet route
- Ops box (t4g.micro) runs WireGuard and SSM; port 22 is closed
- CloudTrail records every AWS API call; CloudWatch Logs collects app and flow logs; EventBridge + SNS pushes alerts to chat

## 04 Security ideas you'll use every day
Sixteen ideas come up again and again. Each card gives the idea in one line, shows where it lives in Fixwell, and names the tickets where you'll use it.

1. **Least privilege** – Give every person and every piece of code only the permissions it needs. Fixwell: the bookings function can write to the bookings table and can't touch the documents bucket.
2. **Defense in depth** – Stack several independent controls so one failure doesn't become a breach. Fixwell: a stolen token still hits throttling, object‑level checks and logging.
3. **Blast radius** – How much breaks or leaks when one thing goes wrong. Good design keeps it small. Fixwell: one IAM role per function means a hacked function exposes one table, not all of them.
4. **Infrastructure as code (IaC)** – Define cloud resources in files (Terraform), so changes are reviewed, repeatable and reversible. Fixwell: the whole VPC is a reviewed .tf file, not clicks in the console.
5. **Federation and OIDC** – No stored keys. Instead of a password or key, a trusted system vouches for you and you get short‑lived credentials. Fixwell: GitHub signs a token for each pipeline run; AWS checks it and hands back credentials that expire within an hour.
6. **Authentication vs authorization** – Authentication: who are you? Authorization: are you allowed to do this, to this object? Fixwell: a valid token proves you're Ama. It must not let Ama read Tunde's booking.
6. **JSON Web Tokens (JWTs)** – A signed message saying "this is user X, valid until time T". Anyone can read it; only Cognito can sign it. Fixwell: API Gateway rejects tokens with a bad signature or that have expired. Never put secrets inside a JWT.
7. **Public vs private subnets** – A public subnet has a route to the internet; a private one doesn't. Most things belong in private. Fixwell: only the ops box is in a public subnet. The admin function has no internet route at all and reaches DynamoDB through a gateway endpoint.
8. **Security groups vs NACLs** – Security groups are stateful firewalls on each resource; replies are allowed automatically. NACLs are stateless filters on a whole subnet; you must allow both directions. Fixwell: security groups do the real work; NACLs are a coarse second layer.
9. **Encryption in transit and at rest** – In transit: data is scrambled while it moves (TLS/HTTPS). At rest: it's scrambled while stored on disk. Fixwell: TLS 1.2+ at CloudFront; DynamoDB and S3 encrypted with AWS‑managed keys; buckets refuse plain HTTP.
10. **Secrets management** – Secrets (API keys, webhook secrets) live in a vault and are read at runtime, never written into code or Git. Fixwell: the payment webhook secret lives in SSM Parameter Store as a SecureString.
11. **Shift left and security gates** – Catch problems as early as possible, on the pull request, before they reach production. Fixwell: Gitleaks, Semgrep, Trivy and Checkov run on every PR, and a high‑severity finding blocks the merge.
12. **Software supply chain** – Your code is built on other people's code. Know what's inside (an SBOM), pin exact versions and sign what you release. Fixwell: GitHub Actions are pinned to commit SHAs, because tags can be moved by an attacker.
13. **Threat modeling** – Before building, ask: what are we building, what can go wrong, what will we do about it, and did we do a good job? Fixwell: the STRIDE model below, kept in the grc repo, with every threat linked to a ticket.

## 05 The zero‑cost rules
Fixwell's AWS bill must stay at $0.00 for the whole program. That isn't only about money: an unexpected charge is often the first sign that an account has been broken into, so here a cost spike is handled like a security incident.

Why the budget is a security control:
One of the most common cloud attacks is simple: steal an access key, start dozens of large servers and mine cryptocurrency on the victim's bill. Teams that watch spending closely catch it in hours instead of at the end of the month. Free‑tier limits also push good design: fewer always‑on servers means less to patch and less to attack.

What is enforced automatically:
- **One region** – Everything runs in us‑east‑1. Requests to any other region are denied by policy.
- **Permission boundary** – Your AWS role can't create the banned services below. EC2 is allowed only as t3.micro or t4g.micro. More than two running at once is flagged as a cost incident.
- **Budgets and auto‑lock** – An alert fires at the first cent of spend. At $1, a deny‑all policy is attached to the interns' group automatically, and work stops until the mentor reviews.
- **Mandatory tags** – Every resource carries Owner, Track, Env and TTL. Untagged resources are reported every night. Night shutdown – all EC2 instances stop at 22:00 WAT. Design for it: anything important must survive a restart.
- **Short trials** – GuardDuty, Security Hub and Inspector have free trials (30, 30 and 15 days). They're switched on only for the detection milestone and switched off before the trial ends.
- **Banned services and what to use instead** – Costs are approximate AWS list prices and change over time. The point is the pattern: anything billed per hour while idle is a risk. Don't use (approx. cost) Use instead NAT Gateway (~$32/month) – No NAT: gateway endpoints for S3 and DynamoDB, or a t4g.micro NAT instance – EKS control plane (~$73/month) – Kubernetes with kind or k3s on your laptop – Interface VPC endpoints (~$7/month each) – Gateway endpoints (free) – Site‑to‑Site or Client VPN (~$36/month and up) – WireGuard on the free ops box – Route 53 hosted zones ($0.50/month) and domain names – The default *.cloudfront.net and API Gateway URLs – Secrets Manager ($0.40 per secret per month) – SSM Parameter Store SecureString, standard tier – Customer‑managed KMS keys ($1 per key per month) – AWS‑managed keys (aws/s3, aws/dynamodb, aws/ssm)

## 06 The six tracks

### CLD: Cloud Platform (Builder)
Make the AWS account safe to use: who can get in, what they can do, what it costs, and the Terraform foundation everyone else builds on.

- **CLD‑01 Root lock** – Enable MFA with an authenticator app (no SMS), delete any root access keys, set alternate contacts. Prove it with the Prowler root‑account checks.
- **CLD‑02 Identity** – No IAM users and no access keys: everyone signs in through Identity Center, with one permission set per track. Read AWS's policy evaluation logic page first, and test every policy in the IAM policy simulator before applying it. A permission boundary only limits; it never grants. The boundary must block banned services, allow EC2 only as t3.micro or t4g.micro, and keep everything in us‑east‑1.
- **CLD‑03 Budgets** – Alert at the first cent and attach a deny‑all policy to the interns' group at $1. A budget you have not seen fire does not count, so trigger a test alert and confirm it lands in email and chat.
- **CLD‑04 Terraform state** – S3 bucket with native locking, versioning, encryption and a policy that denies plain HTTP. Show the denied request as proof. Never commit `.tfstate` files.
- **CLD‑06 App stack module** – Build the serverless stack from the APP‑01 spec, with one IAM role per function so a hacked function exposes one table, not all of them. Deploy from CI only, and tag every resource Owner, Track, Env and TTL.
- **CLD‑05 Tag enforcement and night‑shutdown Lambdas** – Tag enforcement and Lambdas that stop at 22:00 WAT.
- **CLD‑07 IAM Access Analyzer external‑access findings** – Triage and fix external‑access findings.
- **CLD‑08 Disaster‑recovery drill** – Rebuild everything from Terraform into a clean state in under 45 minutes, written up for Demo Day.

### NET: Network Engineering (Builder)
Decide where traffic can and can't go, then prove it.

- **NET‑01 IP plan and segmentation ADR** – Draw the network on paper first, then write the ADR using the handbook template. Weigh the options and record the trade‑offs: public, private and isolated subnets across 2 AZs inside 10.20.0.0/16.
- **NET‑02 VPC** – No NAT gateway. Use the free S3 and DynamoDB gateway endpoints. Default‑deny security groups and NACLs. Shell access through SSM Session Manager with SSH closed.
- **NET‑02 Checkov clean; connection tests prove only allowed paths are open** – A saved query lists the top rejected sources.
- **NET‑03 Security groups and NACLs** – Default deny, SG‑to‑SG rules, no open port 22. Write the allowed flows as a table first and make your groups match it line for line. Security groups are stateful and do the real work; NACLs are stateless, so allow both directions. Prove paths with `nc -vz host port` from the ops box, testing both what should work and what shouldn't.
- **NET‑04 Ops box access via SSM Session Manager, SSH closed** – Sessions are logged.
- **NET‑04 The admin page refuses non‑VPN source IPs** – The admin page is only reachable over the VPN.
- **NET‑06 VPC Flow Logs (REJECT records only) to CloudWatch Logs, 7‑day retention** – A saved query lists the top rejected sources.
- **NET‑07 CloudFront in front of the web app: Origin Access Control, TLS 1.2+, security headers** – The S3 bucket is private; securityheaders.com grade A.
- **NET‑08 External and internal attack‑surface scan with nmap; fix findings** – Before‑and‑after report merged.
- **NET‑09 Laptop "branch office" (Containerlab + FRR) linked to AWS over WireGuard with BGP** – A branch host reaches a private AWS service over the tunnel.

### DSO: DevSecOps (Builder)
Build the road from laptop to production, with security checks nobody can skip, and no secrets stored anywhere.

- **DSO‑01 Org .github repo** – PR template, CODEOWNERS, SECURITY.md, rulesets. A direct push to main is blocked on every repo.
- **DSO‑02 GitHub OIDC to AWS** – Per‑repo roles scoped to branch and environment. No AWS keys stored in GitHub.
- **DSO‑03 Reusable security workflow** – Gitleaks, Semgrep, Trivy, Checkov on every PR. A seeded fake secret and a high‑severity finding both fail the PR.
- **DSO‑04 Terraform pipeline** – Plan posted on PR, apply on merge behind environment approval. Nobody runs `terraform apply` from a laptop.
- **DSO‑05 Supply chain** – Syft SBOM, Cosign keyless signing, Dependabot. Actions pinned to SHAs.
- **DSO‑06 Policy as code** – Conftest: no public S3, encryption on, tags required.
- **DSO‑07 OWASP ZAP baseline scan** – Attached to each run; highs fail the build.
- **DSO‑08 OpenSSF Scorecard** – Score of 7 or higher on the app repo.

### APP: Application Security (Defender)
Make Fixwell's own code safe: who can sign in, what they can see, and what they can send.

- **APP‑01 API spec** – Write the OpenAPI spec from the threat model. Every endpoint has an auth rule. This unlocks the Builder's CLD‑06.
- **APP‑02 Cognito auth** – Groups for customer, artisan and admin; JWT authorizer; MFA for admins. API Gateway rejects tokens with a bad signature or that have expired. Never put secrets inside a JWT.
- **APP‑03 Bookings** – Input validation and object‑level authorization. Tests prove user A can't read user B's booking (no IDOR).
- **APP‑04 Artisan ID‑document upload** – Presigned URLs, type and size limits, private bucket.
- **APP‑05 Payment webhook (provider test mode)** – Signature check, idempotency, replay protection.
- **APP‑06 Abuse controls** – API throttling, per‑user limits, login brute‑force lockout.
- **APP‑07 Internal pentest** – Against the OWASP API Security Top 10.

### SOC: Security Operations (Defender)
See attacks as they happen and respond before they become breaches.

- **SOC‑01 CloudTrail** – Management‑events trail to a locked S3 bucket, log‑file validation on. The trail is on; the bucket denies deletes.
- **SOC‑02 Alert route** – EventBridge to SNS to email and a chat webhook. A test event lands in chat within 1 minute.
- **SOC‑03 Detections v1** – Root login, console login without MFA, IAM change, security group open to the world, trail stopped. Each detection fires on a manual test.
- **SOC‑08 Runbooks** – Leaked key, compromised admin, public bucket, cost spike. Contain first: deactivate the key, don't delete, because you need the evidence. Each runbook used once in a drill.
- **SOC‑04 Structured JSON app logs** – 14‑day retention, saved queries for auth failures.
- **SOC‑05 Detection as code** – Sigma rules in the repo, tested in CI against sample events.
- **SOC‑06 Purple‑team runs** – Measure time to detect.
- **SOC‑07 GuardDuty and Security Hub trial** – Enable, triage, disable before the trial ends.

### GRC: Governance, Risk, Compliance (Defender)
Know what could go wrong, decide what to do about it, and prove the controls really exist.

- **GRC‑01 STRIDE threat model** – Walk each part of the system through all six STRIDE letters (Spoofing, Tampering, Repudiation, Information disclosure, Denial of service, Elevation of privilege) in OWASP Threat Dragon. Keep it in the grc repo and link every threat to a ticket, and every ticket back to its threat.
- **GRC‑02 Policy pack** – Access control, secrets, incident response and vulnerability SLAs. Each rule must be enforced by something real: a pipeline check, an IAM policy or an alert. The SLAs are used by the DSO gates.
- **GRC‑08 Cost review** – Review spend weekly, at every gate. It must read $0.00; any real charge is a SEV 1.
- **GRC‑04 Weekly Prowler CIS AWS scan** – Run in GitHub Actions, score trended. Record your first score as the baseline now, so your portfolio shows a real before‑and‑after number.
- **GRC‑05 Risk register** – Owner, likelihood × impact, treatment.
- **GRC‑06 Third‑party review** – AWS, GitHub, payment provider, shared‑responsibility notes.
- **GRC‑07 Audit evidence pack and final posture report** – Final report for Demo Day.

## 07 Workflows
A workflow is the same safe path, followed every time, so nobody forgets a security step when they're tired or rushed.

### 7.1 Ticket to merge
Every ticket, every time. This is the main loop of the project.

1. **Pick a ticket** – Take a Ready ticket whose "Needs" are all merged. Assign yourself and move it to In progress. Never more than two in progress.
2. **Understand it** – Read the ticket and its "Done when". Find the threat it addresses in the threat model. Post a three‑line plan on the issue: your approach, how you'll prove it, what might go wrong.
3. **Make a branch** – From an up‑to‑date main: `git switch -c net-03-sg-baseline`. Branch named after the ticket.
4. **Build in small commits** – Small, signed commits with clear messages. Run formatters, linters and `terraform plan` locally. Never commit secrets, `.env` or `.tfstate` files.
5. **Prove it works** – Run the "Done when" check yourself and keep the output. Test the negative case too: the thing that should fail must fail.
6. **Open a PR** – Fill in the template (Section 11): the threat, the proof, the blast radius. Keep it under about 400 changed lines; split bigger work into several PRs.
7. **CI security gates** – Scans and tests run automatically. If one fails, fix the cause. Never disable a check to get green. A suspected false positive gets a written reason and reviewer sign‑off.
8. **Review and break‑it test** – A teammate reviews (Workflow 7.3). For security tickets they get 30 minutes to try to bypass your control, and log what they tried in the PR.
9. **Merge and deploy** – Squash‑merge. The pipeline deploys; infrastructure changes wait for approval (Workflow 7.2). Link to the pipeline run.
10. **Verify and close** – Check the change in the real environment. Update docs or runbooks. Link the evidence on the issue and close it.

### 7.2 Changing infrastructure
Terraform changes can delete data or open the network in a single line, so they get one extra step: reading the plan. The plan is Terraform telling you exactly what it is about to do.

1. Edit `.tf` files on your branch.
2. `fmt`, `validate`, `plan` locally.
3. Open a PR.
4. CI: Checkov, plan posted on PR.
5. Plan looks safe? Merge after review.
6. Approval, then apply via OIDC.
7. Verify; check for drift – find out why first.
8. Nobody runs `terraform apply` from a laptop.

### 7.3 Reviewing a pull request
Review is where most real bugs are caught, and it's half of your Collaboration score. A review that says only "LGTM" doesn't count: leave at least one real question, test result or suggestion. Mark each comment blocking or nit so the author knows what must change.

- **Understand it** – Does it work? Is it secure? Is it safe to run? Good review comments are questions "What happens if bookingId belongs to another user?" teaches more, and lands better, than "this is wrong".
- **Least privilege** – No `*` actions or resources without a written reason.
- **No secrets, account IDs or state files in the diff**.
- **Input is validated; identity comes from the verified token**.
- **Errors don't leak internals; security events are logged**.
- **All four tags, a sensible TTL**.
- **The Terraform plan has no surprises (red flags in 7.2)**.
- **There's a way to roll back, and docs or runbooks are updated**.

### 7.4 From alert to postmortem
When an alert fires, follow this path in order, even if you think you know what happened.

1. **Contain first, investigate second** – Stop the damage before you look around.
2. **Acknowledge fast** – Within 15 minutes, open an incident issue and write a timestamped line for every action you take.
3. **Is it real?** – Check CloudTrail or the logs: who did it, from where, and was it planned work? If planned or harmless, close it and tune the rule so it's quieter next time.
4. **Is it severe?** – Anything touching IAM, the root account, logging, customer data or real cost is severe: escalate to the mentor immediately, then continue.
5. **Contain** – Use the matching runbook: deactivate the key, close the security group rule, block the bucket. Deactivate, don't delete; you'll need the evidence.
6. **Investigate and eradicate** – Find everything the attacker touched in CloudTrail, remove what they created, and fix the root cause.
7. **Recover and verify** – Restore service, confirm everything works.
8. **Postmortem** – Blameless: what happened, how it was detected, how long each stage took, and what will change (Section 11 template). Follow‑up tickets with owner and due date.

### 7.5 Getting unstuck
Everyone gets stuck. Struggling for a while is how you learn; struggling silently for a day is how projects slip. Follow this ladder, and climb it without embarrassment.

- **First 30 minutes** – Alone: read the error, the docs, your notes.
- **Next 30 minutes** – With your teammate: explain it out loud; often that alone is enough.
- **Written help request** – To the mentor, using the template in Section 11. Keep working on something else while you wait.

### 7.6 Design your own
For a task in your track that you do more than once.

1. **Pick a ticket** – Understand it, make a plan, and write a three‑line summary on the issue.
2. **Build** – Small signed commits, prove it works (including the negative case).
3. **PR** – Include threat, proof, blast radius. Keep under 400 lines.
4. **CI gates** – Scans run automatically; never disable a check.
5. **Review** – 30‑minute break‑it test by a teammate.
6. **Merge** – Squash‑merge; pipeline deploys.
7. **Verify** – Check the change in the real environment, update docs, close the issue with evidence links.

## 08 Proof of understanding
How you show you understand, not just that it works.

- **Explain everything you merge line by line** – AI assistants and tutorials are welcome, but you must be able to explain each line.
- **Return 404 rather than 403** for other users' objects – so an attacker can't confirm what exists.
- **Write the negative test first** – the thing that should fail must fail.
- **Untested detections don't count** – trigger them yourself and time the alert.
- **Contain before investigating** – deactivate rather than delete so the evidence survives.
- **Keep a lab notebook** of every event pattern you write and the raw event it matched.
- **Never disable a CI check to get green**.

## 09 Gate defense prep
A gate defense is a conversation, not an exam. You give a 10‑minute walkthrough of your merged work, then answer three questions you have not seen. Two misses keep the gate closed until a re‑defense, usually within two days. A strong answer explains the reasoning and the trade‑off, not just the setting. "I don't know, but here's how I'd find out" is acceptable once.

### What the mentor checks for your work
| Gate | What must be true |
|------|-------------------|
| 1 | The threat model and policy pack exist |
| 2 | CloudTrail is on and test alerts reach chat; sign‑in works through Cognito; security scans run on every PR |
| 3 | Bookings work and user A can't read user B's data; security scans block risky PRs; the mentor tries to break the API |
| 4 | Detections fire for the key attacks; an unannounced attack drill is detected, handled with a runbook and written up in a postmortem |
| Demo Day | The posture scan's top findings are fixed and all deliverables are in |

### Questions to expect
- **APP** – A customer's token is stolen. What can the thief do, and for how long? Show me the line that stops user A reading user B's booking.
- **SOC** – Walk me through everything between someone opening port 22 to the world and the alert in chat. An access key leaks: what's your first action, and why that one?
- **GRC** – Pick a threat from the model and show me the ticket that reduces it. Prowler reports 40 failed checks: how do you decide what to fix first?

### Self‑check: explain these out loud, without notes
- What each component in the architecture does, and its biggest risk
- How a request is authenticated, then authorized
- What happens, step by step, when an alert fires
- What's inside a JWT and what API Gateway checks
- What IDOR is, and the exact test that proves it's fixed
- Which CloudTrail event each detection matches
- The top three threats in the model and their controls

## 10 Deliverables, scoring and portfolio
You are scored out of 100 at Demo Day, and everything counted is visible in the GitHub organization: your PRs, reviews, docs and incident notes.

### Required deliverables
- [ ] At least 8 merged tickets, including your cross‑track ticket (GRC‑04)
- [ ] Every gate defense passed (re‑defenses count)
- [ ] One ADR (any decision with trade‑offs goes in handbook/adr/) and one runbook (SOC‑08 gives you four)
- [ ] One workflow of your own, used at least twice (suggested topics for the Builder: giving a new person AWS access, opening a new network path, adding a repo to the pipeline)
- [ ] On‑call shifts, with at least one postmortem
- [ ] At least two tech‑backs at the weekly demo
- [ ] A 10‑minute Demo Day demo
- [ ] A portfolio README
- [ ] A public write‑up of your best piece of work, with no sensitive details

### Rubric
| Area | Weight | Meets (pass) | Exceeds |
|------|--------|--------------|---------|
| Technical delivery | 30% | Tickets meet their Done‑when checks; all infrastructure is in code | Builds reusable modules or workflows the other intern adopts |
| Security quality | 25% | Least privilege, no secrets in Git, CI gates pass, gate defenses passed | Finds and fixes issues beyond the ticket, and adds tests or detections for them |
| Operations and response | 15% | Acknowledges alerts within 15 minutes; follows runbooks | Leads a drill response; improves a runbook after a postmortem |
| Documentation | 15% | Clear PRs; ADR, runbook and workflow complete | Docs good enough for a new intern to onboard alone |
| Collaboration and review | 15% | Two or more real reviews a week; good help requests | Catches a real bug or security flaw in review or in a break‑it test |

Bands: 85 and above is a distinction, 70 to 84 is a pass, and below 70 needs a follow‑up plan. A gate defense that is never re‑passed caps you at pass. Causing real AWS spend, or exposing a real secret and not reporting it, caps Security quality at Meets. Reporting it fast is never penalized.

### Portfolio README
Put it in your own GitHub profile repository so it outlasts the program. Use the handbook structure:

- **Title and role** – Builder (Cloud, Network, DevSecOps), with AWS, Terraform and GitHub Actions
- **What I built and defended** – two or three sentences plus the architecture diagram
- **My five best pull requests** – PR, what it does, the threat it stops, what I learned
- **Incidents and drills** – time to detect, time to contain, what I changed afterwards
- **Numbers** – your first and latest Prowler score, AWS spend ($0.00), PRs reviewed, and drill response times
- **What I'd do differently** – honest and specific, since interviewers read this first

Start collecting numbers now because they are hard to reconstruct later: your first and latest Prowler score, AWS spend ($0.00), PRs reviewed, and drill response times. Keep the wording realistic and grounded, with figures you can show in the repo.