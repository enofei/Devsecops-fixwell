# Pricing & Cost Management

## 1. Objective
- Keep the monthly AWS bill at **$0.00** for the entire program.
- All services used are covered by the AWS **Free Tier** (always‑free) or by the **$200 credit** that new accounts receive for the first 6 months.

## 2. Services & Free‑Tier Allowances

| Service | Free‑Tier Allowance | Expected Usage (Project) | Monthly Cost |
|---------|--------------------|--------------------------|--------------|
| **CloudFront** | 1 TB data out, 10 M HTTP(S) requests | < 100 GB, < 1 M requests | $0.00 |
| **S3 (private bucket)** | 5 GB standard storage, 20 k GET/PUT requests | < 1 GB storage, < 5 k requests | $0.00 |
| **API Gateway** | 1 M requests, 750 KB data out | < 10 k requests, < 100 MB data | $0.00 |
| **Cognito** | 50 k active users, 1 GB user data | < 1 k users, < 100 MB data | $0.00 |
| **AWS Lambda** | 1 M requests, 400 k GB‑s compute | < 100 k requests, < 10 GB‑s | $0.00 |
| **DynamoDB** | 25 GB storage, 25 read/write capacity units (on‑demand) | < 5 GB, < 5 k ops | $0.00 |
| **AWS Lambda (compute)** | 400 k GB‑s | < 10 GB‑s | $0.00 |
| **AWS CloudFront Data Transfer** | 1 TB data out | < 100 GB | $0.00 |
| **Amazon CloudWatch Logs** | 5 GB ingestion, 5 GB storage | < 1 GB | $0.00 |
| **Amazon SNS** | 1 M publish requests, 7 GB data out | < 10 k messages | $0.00 |
| **AWS EventBridge** | 1000 events/month | < 100 events | $0.00 |
| **AWS CloudTrail** | Management events free, data events stored in S3 (free tier) | < 5 GB storage | $0.00 |
| **AWS IAM** | Free | — | $0.00 |
| **AWS KMS (AWS‑managed keys)** | Free | — | $0.00 |
| **AWS SSM Parameter Store (SecureString)** | Free tier included in free tier | Minimal usage | $0.00 |
| **AWS SSM Session Manager** | Free | — | $0.00 |
| **AWS VPC (no NAT gateway)** | Free | Uses S3/DynamoDB gateway endpoints (free) | $0.00 |
| **AWS NAT Gateway** | Not used (cost $32/mo + data) | — | $0.00 |
| **AWS EC2** | t3.micro/t4g.micro free tier (750 hrs/month) for first 6 months | Ops box (t4g.micro) within limit | $0.00 |
| **AWS Budgets** | Free | Set at $0.00, alert at $1 | $0.00 |
| **AWS Cost Anomaly Detection** | Free (included in free tier) | — | $0.00 |

## 3. Cost‑Control Mechanisms

- **Budgets**: A $0.00 budget with a $1 alert; any spend triggers an automatic deny‑all policy on the interns’ IAM group.
- **Tagging**: All resources carry Owner, Track, Env, TTL tags; untagged resources generate a nightly report.
- **Stop‑Time**: All EC2 instances stop at 22:00 WAT; Lambda functions are designed to be stateless and survive restarts.
- **No NAT Gateway**: S3 and DynamoDB use gateway endpoints (free) instead of a NAT gateway.
- **Free‑Tier Eligibility**: All services listed are within the AWS Free Tier limits; usage is expected to stay well below those limits.

## 4. Summary

With the above configuration, the projected **monthly AWS cost is $0.00**. The only potential expense would be if usage exceeds the Free Tier limits, but the budget alert and auto‑deny policy are in place to prevent that. All infrastructure is defined as code (Terraform) and managed through the CI/CD pipeline (DSO‑04), ensuring repeatable, auditable, and cost‑controlled deployments.