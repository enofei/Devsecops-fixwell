# Cloud Architecture Overview

## 1. Goals
- Build a secure, production‑ready system for Fixwell that stays within a $0.00 AWS bill.
- Use serverless services where possible to minimize always‑free tier usage.
- Enforce least‑privilege access, defense‑in‑depth, and auditability.

## 2. High‑Level Diagram (textual)

```
Internet
   |
[CloudFront Distribution]---(HTTPS)---[S3 Private Bucket] (static website assets)
   |
   v
[API Gateway (Regional)]---(JWT authorizer)---[Lambda Functions]
   |                |                |                |
   |                |                |                |
   v                v                v                v
[Cognito User Pools]  [Bookings Lambda]  [Artisan Lambda]  [Payments Lambda]
   |                |                |                |
   v                v                v                v
[DynamoDB Tables]  (users, bookings, artisan profiles)
```

## 3. Component Details

| Component | Purpose | Security / Cost Controls |
|-----------|---------|--------------------------|
| **CloudFront** | Global CDN, TLS termination, OAC to S3, WAF optional | Free tier: 1 TB data out, 10 M requests – stays within free tier. |
| **S3 (private bucket)** | Host static website, store artisan ID documents | Versioning enabled, bucket policy denies public access, uses OAC – free tier 5 GB storage, 20 k GET/PUT requests. |
| **API Gateway** | Expose Lambda APIs, JWT authorizer, throttling | Free tier: 1 M requests, 750 KB data out – expected usage far below limits. |
| **Cognito** | User pools & groups (customer, artisan, admin); MFA for admins | Free tier: 50 k active users, 1 GB user data – well within limits. |
| **Lambda Functions** | Business logic (bookings, artisan profile, payment webhook) | Free tier: 1 M requests, 400 k GB‑s compute – expected usage low. Each function has its own IAM role (least privilege). |
| **DynamoDB** | Persist users, bookings, artisan profiles | Free tier: 25 GB storage, 25 read/write capacity units – ample for early workloads. |
| **VPC** | Isolate admin tools, private subnets for Lambdas | 2 AZs, 10.20.0.0/16, public subnet only for ops box (t4g.micro). Private subnets have no internet route; DynamoDB accessed via gateway endpoints (free). |
| **NAT / Gateway Endpoints** | Avoid NAT cost | Use S3 & DynamoDB gateway endpoints (free) instead of NAT gateway ($32/mo). |
| **Security Groups / NACLs** | Default deny inbound, SG‑to‑SG rules, no open port 22 | Statefull SG allows return traffic; NACLs add stateless layer. |
| **SSM Session Manager** | Secure shell/remote admin without open SSH | Ops box (t4g.micro) runs WireGuard VPN; SSH port 22 closed. Sessions logged. |
| **CloudTrail** | Record all API calls, S3 data events optional | Free tier includes management events; logs stored in S3 with validation – cost‑free. |
| **CloudWatch Logs** | Collect app & flow logs, create metrics/alarms | Free tier: 5 GB log ingestion, 5 GB storage – sufficient for low‑volume logs. |
| **EventBridge + SNS** | Event‑driven alerts to chat/webhook/email | Free tier: 1000 events/month, 7 GB SNS data out – ample. |
| **IAM Roles & Policies** | Enforce least‑privilege, permission boundaries | Each Lambda has a role limited to its table; permission boundary limits allowed services (e.g., EC2 only t3.micro/t4g.micro). |
| **Tags** | Owner, Track, Env, TTL on every resource | Enforced by CI checks; untagged resources trigger nightly report. |
| **Budget & Cost Controls** | $0.00 target, alerts at $1, auto‑deny policy for interns | Budgets fire at first cent; deny‑all policy attached to interns’ group at $1. All resources stop at 22:00 WAT. |

## 4. Security & Compliance Highlights

- **Least Privilege**: Each Lambda has a dedicated IAM role; no `*` actions. Cognito groups map to specific authorizers.
- **Defense‑in‑Depth**: Public‑facing CloudFront → private S3 → API Gateway → Lambda → DynamoDB, with multiple checks (WAF, API throttling, input validation, object‑level auth).
- **Blast Radius**: Compromise of a single Lambda role only exposes its DynamoDB table, not the whole database.
- **Auditability**: CloudTrail logs all API activity; CloudWatch logs capture request/response details; runbooks for incident response.
- **Zero‑Cost Design**: All services selected have always‑free tiers; no NAT gateway, no EC2 beyond free‑tier t4g.micro, no paid KMS keys (use AWS‑managed keys).

## 5. Cost Estimate (Free‑Tier Only)

| Service | Free‑Tier Allowance | Expected Usage | Monthly Cost |
|---------|--------------------|----------------|--------------|
| CloudFront | 1 TB data out, 10 M requests | < 100 GB, < 1 M requests | $0.00 |
| S3 (private bucket) | 5 GB storage, 20 k GET/PUT | < 1 GB storage, < 5 k requests | $0.00 |
| API Gateway | 1 M requests, 750 KB data out | < 10 k requests, < 100 MB data | $0.00 |
| Cognito | 50 k users, 1 GB user data | < 1 k users, < 100 MB data | $0.00 |
| Lambda | 1 M requests, 400 k GB‑s | < 100 k requests, < 10 GB‑s | $0.00 |
| DynamoDB | 25 GB storage, 25 RCU/WCU | < 5 GB, < 5 k ops | $0.00 |
| S3 Transfer (Data Out) | 1 TB | < 100 GB | $0.00 |
| CloudWatch Logs | 5 GB ingestion, 5 GB storage | < 1 GB | $0.00 |
| SNS | 1 M publish requests, 7 GB data out | < 10 k messages | $0.00 |
| EventBridge | 1000 events/month | < 100 events | $0.00 |
| CloudTrail | Management events free | < 5 GB storage | $0.00 |
| IAM, KMS (AWS‑managed) | Free | — | $0.00 |
| **Total** | — | — | **$0.00** |

*Note*: All services are within the AWS Free Tier limits for a typical small‑scale deployment. As long as usage stays within those limits, the monthly AWS bill remains $0.00.

## 6. Deployment Flow

1. **Infrastructure as Code** – Terraform modules define VPC, subnets, security groups, IAM roles, Lambda functions, API Gateway, DynamoDB tables, S3 bucket, CloudFront distribution, CloudTrail, CloudWatch, SNS topics, and EventBridge rules. All resources are tagged (Owner, Track, Env, TTL).

2. **CI/CD Pipeline (DSO‑04)** – On each PR:
   - `terraform plan` is posted as a comment.
   - Checkov scans for security mis‑configurations.
   - On merge, pipeline applies the plan after environment approval (no `terraform apply` from laptops).

3. **Security Gates (DSO‑03)** – Every PR triggers Gitleaks, Semgrep, Trivy, and Checkov scans. A high‑severity finding blocks the merge.

4. **Break‑It Test** – A teammate has 30 minutes to attempt to bypass a security control (e.g., try IDOR, inject malicious payload). Results are logged in the PR.

5. **Verification** – After merge, the change is validated in the live environment (e.g., test API calls, verify DynamoDB entries, confirm CloudWatch logs).

## 7. Next Steps

- Flesh out detailed Terraform module structure.
- Populate `docs/pricing.md` with a deeper cost‑breakdown and monitoring plan.
- Create initial `progress.md` and `summary.md` entries (already done).
- Begin implementation of the first core ticket (e.g., CLD‑01 or DSO‑01) after architecture approval.

---

*This architecture is designed to satisfy the project’s zero‑cost, secure, and serverless requirements while staying within AWS Free Tier limits.*