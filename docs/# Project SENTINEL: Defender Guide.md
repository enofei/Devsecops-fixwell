# Project SENTINEL: Defender Guide

Nov 22, 2026 · Owner: Dami

## Your mission

The Defender makes Fixwell's own code safe, sees attacks as they happen, and proves the controls really exist. By Demo Day the platform must detect and respond to an unannounced attack drill, with every decision explained and evidenced.

You own three tracks:

- **APP (Application Security):** who can sign in, what they can see, and what they can send. This is Fixwell's API, Cognito sign-in and booking logic.
- **SOC (Security Operations):** logs, detections, alerts and incident response, so attacks are seen and stopped before they become breaches.
- **GRC (Governance, Risk, Compliance):** the STRIDE threat model that drives every other track, the policy pack, and the weekly cost review. Every policy must be enforced by something real, or it is just a document.

Your **cross-track ticket** is DSO-03, the shared security workflow (Gitleaks, Semgrep, Trivy, Checkov). It sits on the Builder's side so that you touch both halves of the project. The Builder does the same with GRC-04.

Fixwell holds customer addresses, artisan ID documents, booking history and payment events. If a stranger reads someone's home address, an artisan's ID leaks, or a fake "payment succeeded" message gives away free jobs, your controls failed. If you cannot say which failure a ticket prevents, stop and ask.

## Core path by gate

You have 11 of the 25 CORE tickets. A gate does not move, so close any gap before starting new work.

| Gate | Ticket | What you do | Level | Needs | Done when |
| --- | --- | --- | --- | --- | --- |
| 1 | GRC-01 | STRIDE threat model of Fixwell in OWASP Threat Dragon | L2 | none | Top 10 threats each linked to a ticket |
| 1 | GRC-02 | Policy pack: access control, secrets, incident response, vulnerability SLAs | L1 | none | Policies merged; SLAs used by the DSO gates |
| Every gate | GRC-08 | Weekly cost review | L1 | CLD-03 | Spend stays at $0.00 every week |
| 2 | APP-01 | OpenAPI spec for the booking API, written from the threat model | L1 | GRC-01 | Spec merged; every endpoint has an auth rule |
| 2 | DSO-03 | Reusable security workflow: Gitleaks, Semgrep, Trivy, Checkov on every PR | L2 | DSO-01 | A seeded fake secret and a high-severity finding both fail the PR |
| 2 | SOC-01 | CloudTrail management-events trail to a locked S3 bucket, log-file validation on | L1 | CLD-04 | The trail is on; the bucket denies deletes |
| 2 | SOC-02 | Alert route: EventBridge to SNS to email and a chat webhook | L1 | CLD-03 | A test event lands in chat within 1 minute |
| 2 | APP-02 | Cognito auth: customer, artisan and admin groups; JWT authorizer; MFA for admins | L2 | CLD-06 | Unauthenticated calls get 401; admin login requires MFA |
| 3 | APP-03 | Bookings and artisan profiles with input validation and object-level authorization | L2 | APP-02 | Tests prove user A can't read user B's booking (no IDOR) |
| 4 | SOC-03 | Detections v1: root login, console login without MFA, IAM change, SG open to the world, trail stopped | L2 | SOC-01, SOC-02 | Each detection fires on a manual test |
| 4 | SOC-08 | IR runbooks: leaked key, compromised admin, public bucket, cost spike | L2 | SOC-03 | Each runbook used once in a drill |
| Demo Day | Drill fixes | Fixes and evidence arising from the attack drills |  |  | Follow-up tickets closed and evidenced |

DSO-03 is your cross-track ticket. The last row is not a numbered ticket: the handbook's core path ends with fixes from drills and evidence, so keep your drill postmortems and follow-up tickets organized.

## Ticket-by-ticket playbook

For every ticket, run the standard loop: three-line plan, branch named `<ticket-id>-short-name`, small signed commits, prove it works (including the negative case), PR with threat, proof and blast radius, then a 30-minute break-it test by your teammate.

### GRC: governance, risk, compliance

- **GRC-01 Threat model.** Walk each part of the system through all six STRIDE letters (Spoofing, Tampering, Repudiation, Information disclosure, Denial of service, Elevation of privilege) in OWASP Threat Dragon. Keep it in the grc repo and link every threat to a ticket, and every ticket back to its threat. Quick drill: pick one component and write one threat per letter in five minutes.
- **GRC-02 Policy pack.** Access control, secrets, incident response and vulnerability SLAs. Each rule must be enforced by something real: a pipeline check, an IAM policy or an alert. The SLAs are used by the DSO gates.
- **GRC-08 Cost review.** Review spend weekly, at every gate. It must read $0.00; any real charge is a SEV 1.

### APP: application security

- **APP-01 API spec.** Write the OpenAPI spec from the threat model, with an auth rule on every endpoint. Never trust IDs, roles or prices sent by the client. This unlocks the Builder's CLD-06.
- **APP-02 Cognito auth.** Groups for customer, artisan and admin, a JWT authorizer, and MFA for admins using an authenticator app. API Gateway must reject tokens with a bad signature or that have expired, and unauthenticated calls get 401. Never put secrets inside a JWT.
- **APP-03 Bookings.** Write the authorization test before the feature: "user A gets 404 for user B's booking". Take the user ID from the verified token, never the request body, and return 404 rather than 403 so an attacker can't confirm what exists. Be ready to show the exact line that stops user A reading user B's booking.

### SOC: security operations

- **SOC-01 CloudTrail.** A management-events trail to a locked S3 bucket with log-file validation on, and a bucket that denies deletes. This is your evidence for investigations and your main detection source.
- **SOC-02 Alert route.** EventBridge to SNS to email and a chat webhook. Prove a test event reaches chat within 1 minute.
- **SOC-03 Detections v1.** Cover root login, console login without MFA, IAM change, security group open to the world, and trail stopped. Trigger every detection yourself and time the alert; untested detections don't count. A good alert says who, what, where, and which runbook to open. Use the handbook's seven-step detection workflow: write the hypothesis, cause the event in dev, find the raw event, write the rule, test it, link a runbook, then tune after a week. If you can't find the raw event, you have a visibility gap: open a ticket and tell the mentor rather than writing a rule for something you can't see.
- **SOC-08 Runbooks.** Cover a leaked key, a compromised admin, a public bucket and a cost spike. Contain first: deactivate, don't delete, because you need the evidence. Each runbook must be used once in a drill.

### DSO-03: your cross-track ticket

- Build the reusable security workflow every repo calls: Gitleaks, Semgrep, Trivy and Checkov on every PR, with a high-severity finding blocking the merge. Pin every third-party action to a full commit SHA. Prove it by opening a deliberately bad PR (a fake secret, a security group open to the world). Never disable a check to get green; a suspected false positive needs a written reason and reviewer sign-off. It depends on the Builder's DSO-01 rulesets.

## Dependencies and hand-offs

Dependencies are real. If you are waiting on the Builder, say so at standup the same day and pick up something else: a review, a doc, an extension ticket with no blockers, or pairing on the blocking ticket.

| Direction | Hand-off | Why it matters |
| --- | --- | --- |
| Within your work | GRC-01 (threat model) unlocks APP-01 | The API spec is written from the threat model |
| You to Builder | APP-01 (API spec) unlocks CLD-06 | The Builder cannot build the stack module without the spec |
| Builder to you | CLD-06 unlocks APP-02 (Cognito auth) | Your sign-in work needs the deployed stack |
| Builder to you | DSO-01 (repo rules) unlocks DSO-03 | Your shared security workflow needs the rulesets in place |
| Builder to you | CLD-03 (budgets) unlocks SOC-02 and GRC-08 | Alert routing and the cost review depend on it |
| Builder to you | CLD-04 (state) unlocks SOC-01 | The CloudTrail ticket builds on the Terraform foundation |
| Within your work | SOC-01 and SOC-02 unlock SOC-03, which unlocks SOC-08 | Detections need logs and an alert route; runbooks need detections |
| Within your work | APP-02 unlocks APP-03 | Bookings need working sign-in |

You and the Builder review each other's pull requests constantly. At least two real reviews a week are part of your Collaboration score, and a review that says only "LGTM" doesn't count.

## On-call, incidents and attack drills

From go-live (Gate 2) onwards, Fixwell is a real service and someone is always on call during working hours. You are the first responder: you don't have to fix everything alone, but you do have to respond. Most of this falls on the Defender's detections and runbooks.

**Your duties on call**

- Watch the alerts channel from 09:00 to 17:00 WAT. Acknowledge any alert within 15 minutes and open an incident issue.
- Follow the alert-to-postmortem workflow and the matching runbook. Log every action with a timestamp in the incident issue.
- Escalate to the mentor straight away for anything severe, or anything you are unsure about.
- Write a blameless postmortem within 2 working days of any real incident or drill.
- At handover, post a short note: open incidents, anything noisy, anything you'd watch.

**From alert to postmortem**

1. Alert fires in chat and email. Acknowledge within 15 minutes.
2. Is it real? Check CloudTrail or the logs: who did it, from where, and was it planned work? If planned or harmless, close it and tune the rule so it is quieter next time.
3. Is it severe? Anything touching IAM, the root account, logging, customer data or real cost is severe: escalate to the mentor immediately, then continue.
4. Contain first, investigate second. Use the matching runbook: deactivate the key, close the security group rule, block the bucket. Deactivate, don't delete.
5. Investigate and eradicate. Find everything the attacker touched in CloudTrail, remove what they created, and fix the root cause.
6. Recover and verify.
7. Write the postmortem, then raise follow-up tickets.

**How bad is it?**

| Severity | Examples | What you do |
| --- | --- | --- |
| SEV 1 | Root account used; a real key leaked; customer data exposed; logging stopped; any real AWS charge | Escalate to the mentor now, then continue with the runbook. Everyone stops other work to help |
| SEV 2 | A firewall opened to the world; IAM policy changed outside the pipeline; prod down | Contain within the hour; tell the mentor; postmortem required |
| SEV 3 | A noisy detection; a dev resource misbehaving; a failed scheduled job | Fix or ticket it the same day; note it at handover |

**Attack drills.** After the detection work is in place, your mentor will run unannounced attack drills against the dev environment, using the same techniques real attackers use against AWS accounts. You won't be told what, when or how, so treat every alert as real until proven otherwise. Three times are measured:

| Measure | From | To | Target |
| --- | --- | --- | --- |
| Time to detect | The attack starting | The alert firing | Measures your detections |
| Time to acknowledge | The alert | A human responding | Under 15 minutes |
| Time to contain | Acknowledging | The damage stopping | Measures your runbooks |

A missed drill isn't a failure: you have found a real gap safely. Score is lost only by not writing it up.

**Postmortem (blameless).** Use the handbook template: a two-sentence summary, a timeline in WAT (attack started, alert fired, acknowledged, contained), how it was detected, root cause (keep asking "why?" until you reach something you can fix), what went well and badly, and follow-up tickets with owner and due date. Describe systems and decisions, never "X was careless".

## Rules you must never break

**Zero cost.** The AWS bill stays at $0.00 for the whole program, and a cost spike is handled like a security incident. If a cost alert fires, stop, post in the cost channel, tell the on-call intern and the mentor, and follow the cost-spike runbook. Never wait and see, and never quietly delete something to hide it. GuardDuty, Security Hub and Inspector have short free trials (30, 30 and 15 days): switch them on only for the detection milestone and off before the trial ends.

**No secrets in Git.** The repos are public, so a key that touches a commit counts as leaked even if you delete it a minute later. Never commit access keys, tokens, passwords, webhook secrets, `.env` files, real account IDs or real personal data. The payment webhook secret belongs in SSM Parameter Store as a SecureString. If you commit one, deactivate or rotate it first, then tell the on-call intern and the mentor. Reporting fast is never penalized.

**Habits that make Defender work credible**

- Never trust IDs, roles or prices sent by the client; take identity from the verified token.
- Return 404 rather than 403 for other users' objects.
- Write the negative test first: the thing that should fail must fail.
- An untested detection doesn't count. Trigger it yourself and time the alert.
- Contain before investigating, and deactivate rather than delete so the evidence survives.
- Keep a lab notebook of every event pattern you write and the raw event it matched.
- Never disable a CI check to get green.

**Data protection.** Under the Nigeria Data Protection Act 2023, a personal-data breach must be reported to the Nigeria Data Protection Commission within 72 hours. Keep that in mind when you write the incident runbooks and policy pack.

## Gate defense prep

A gate defense is a conversation, not an exam. You give a 10-minute walkthrough of your merged work, then answer three questions you have not seen. Two misses keep the gate closed until a re-defense, usually within two days. A strong answer explains the reasoning and the trade-off, not just the setting. "I don't know, but here's how I'd find out" is acceptable once.

**What the mentor checks for your work**

| Gate | What must be true |
| --- | --- |
| 1 | The threat model and policy pack exist |
| 2 | CloudTrail is on and test alerts reach chat; sign-in works through Cognito; security scans run on every PR |
| 3 | Bookings work and user A can't read user B's data; security scans block risky PRs; the mentor tries to break the API |
| 4 | Detections fire for the key attacks; an unannounced attack drill is detected, handled with a runbook and written up in a postmortem |
| Demo Day | The posture scan's top findings are fixed and all deliverables are in |

**Questions to expect**

- APP: A customer's token is stolen. What can the thief do, and for how long? Show me the line that stops user A reading user B's booking.
- SOC: Walk me through everything between someone opening port 22 to the world and the alert in chat. An access key leaks: what's your first action, and why that one?
- GRC: Pick a threat from the model and show me the ticket that reduces it. Prowler reports 40 failed checks: how do you decide what to fix first?

**Self-check: explain these out loud, without notes**

- What each component in the architecture does, and its biggest risk
- How a request is authenticated, then authorized
- What happens, step by step, when an alert fires
- What's inside a JWT and what API Gateway checks
- What IDOR is, and the exact test that proves it's fixed
- Which CloudTrail event each detection matches
- The top three threats in the model and their controls

You also give a 5-minute tech-back at each weekly demo, with a diagram you drew yourself. Using an AI assistant is fine for explaining a condition line by line or quizzing yourself before a gate. Letting it write your PR answers or postmortems, pasting real logs, keys or account IDs into a chat tool, or accepting "this is secure" without proof will hurt you.

## Extension tickets

Extension tickets are for when your core tickets are finished. Core must be done in this run; extensions add depth.

| Ticket | What | Level | Needs | Gate |
| --- | --- | --- | --- | --- |
| APP-04 | Artisan ID-document upload: presigned URLs, type and size limits, private bucket | L2 | APP-03 | 3 |
| APP-05 | Payment webhook (provider test mode): signature check, idempotency, replay protection | L3 | APP-03 | 3 |
| APP-06 | Abuse controls: API throttling, per-user limits, login brute-force lockout | L2 | APP-02 | 4 |
| APP-07 | Internal pentest against the OWASP API Security Top 10 | L3 | APP-05 | Demo Day |
| SOC-04 | Structured JSON app logs, 14-day retention, saved queries for auth failures | L2 | APP-02 | 3 |
| SOC-05 | Detection as code: Sigma rules in the repo, tested in CI against sample events | L3 | SOC-03 | 4 |
| SOC-06 | Purple-team runs with Stratus Red Team; measure time to detect | L2 | SOC-03 | 4 |
| SOC-07 | GuardDuty and Security Hub trial: enable, triage, disable before the trial ends | L2 | SOC-02 | 4 |
| GRC-03 | Data inventory, classification and NDPA mapping (lawful basis, retention, 72-hour breach notice) | L2 | APP-01 | 3 |
| GRC-05 | Risk register: owner, likelihood x impact, treatment | L1 | GRC-01 | 3 |
| GRC-06 | Third-party review: AWS, GitHub, payment provider, shared-responsibility notes | L1 | GRC-02 | 4 |
| GRC-07 | Audit evidence pack and final posture report | L2 | GRC-04, GRC-05 | Demo Day |

Notes: for SOC-07, both services must be disabled by day 28. GRC-07 needs the Builder's GRC-04, so agree the timing with them. Suggestion: SOC-06 gives you measured time-to-detect numbers that strengthen your drill results and portfolio, and SOC-04 plus APP-06 build directly on your core auth work.

## Deliverables, scoring and portfolio

You are scored out of 100 at Demo Day, and everything counted is visible in the GitHub organization: your PRs, reviews, docs and incident notes.

**Required deliverables**

- [ ] At least 8 merged tickets, including your cross-track ticket (DSO-03)
- [ ] Every gate defense passed (re-defenses count)
- [ ] One ADR (any decision with trade-offs goes in handbook/adr/) and one runbook (SOC-08 gives you four)
- [ ] One workflow of your own, used at least twice (suggested topics for the Defender: writing a new detection, adding a new API endpoint, accepting a risk)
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

Bands: 85 and above is a distinction, 70 to 84 is a pass, and below 70 needs a follow-up plan. A gate defense that is never re-passed caps you at pass. Causing real AWS spend, or exposing a real secret and not reporting it, caps Security quality at Meets. Reporting it fast is never penalized. Operations and response is where the Defender can stand out: a drill you lead, and a runbook you improve after a postmortem, are the "Exceeds" examples.

**Portfolio README.** Put it in your own GitHub profile repository so it outlasts the program. Use the handbook structure:

- Title and role: Defender (Application Security, Security Operations, GRC)
- What I built and defended: two or three sentences plus the architecture diagram
- My five best pull requests: PR, what it does, the threat it stops, what I learned
- Incidents and drills: time to detect, time to contain, what I changed afterwards
- Numbers
- What I'd do differently: honest and specific, since interviewers read this first

Start collecting numbers now because they are hard to reconstruct later: time to detect, acknowledge and contain for each drill, PRs reviewed, and AWS spend ($0.00). Keep the wording realistic and grounded, with figures you can show in the repo.
