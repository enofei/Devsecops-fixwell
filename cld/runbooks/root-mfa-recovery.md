Root MFA Recovery

Root account: dammyyadebisi@gmail.com
Updated: 2026-12-18
Owner: Enofe (Builder)
Track: CLD-01

Purpose

Reco if root MFA device(s) are lost. AWS Support root MFA takes 5-7 business days — plan around it.

Root MFA devices

| # | Device | Type | Location | Role |
|---|--------|------------|----------|------|
| 1 | Primary | Hardware (YubiKey) | Builder | Daily root console access |
| 2 | Backup | Virtual (TOTP) | 1Password vault, device #1 | Backup if YubiKey lost |
| 3 | Backup 2 | Virtual (TOTP) | 1Password vault, different device | Secondary |

Alternate contacts

| Role | Name | Email | Use for |
|------|------|-------|---------|
| Security | Favour | usunobunfavour0@gmail.com | MFA compromise, root lockout |
| Billing | Enofe | enofefavour04@gmail.com | Billing during recovery |
| Operations | Enofe | enofefavour04@gmail.com | Continuity |

Reco scenarios

YubiKey lost

1. Sign in as root with Backup TOTP #1 (1Password)
2. Console → IAM → Security credentials → Manage MFA
3. Remove old YubiKey, add new hardware MFA device (restore 3 set)

All TOTP unavailable unavailable

1. Sign in as root with YubiKey
2. Re-register virtual MFA via console
3. Keep new TOTP seed on controlled device only

Complete loss (bothKey+both TOTP)

Contact AWS Support immediately (expect 5-7 business days), provide:
- root email (dammyyadebisi@gmail.com)
- government ID + business docs proving control

AWS Support disables root MFA; re-register devices on recovery.

Locked out completely

1. AWS Support case with root email (dammyyadebisi@gmail.com)
2. Escalate: Security (usun usunobunfavour0@gmail.com), request emergency access via government ID + business docs
3. AWS Support disables MFA; re-register hardware + both TOTP

Prevention

- never store al MFA devices same location
- test monthly backup TOTP via console (sign in, re-sign out)
- quarterly review inventory
- AWS Support contact saved local (1Password)

Validation (run after any recovery)

```bash
aws iam list-mfa-devices --user-name root     # should show 3
aws iam list-access-keys --user-name root     # empty
aws account get-alternate-contact --alternate-contact-type SECURITY
aws account get-alternate-contact --alternate-contact-type BILLING
aws account get-alternate-contact --alternate-contact-type OPERATIONSaws iam get-account-summary --query 'SummaryMap.AccountMFAEnabled'  # true
```

Reco MFA devices same day

Roles

| Role | Name | What does |
|------|------|-----------|
| Builder/Enofe | Root actions, MFA inventory |
| Security/Favour | Breach response, opens support |
| AWS Support | root MFA disablement (5-7d) |

Timeline verifies same day

CLD-01 note: does not depend DSO-03 merge to main

References:

- [AWS root MFA documentation](https://docs.aws.amazon.com/IAM/latest/UserGuide/best-practices.html#mfa-root)
- [AWS account alternate contacts](https://docs.aws.amazon.com/account/latest/reference/alternate-contact.html)

Validation (run after any recovery):

```bash
aws iam list-mfa-devices --user-name root     # should show 3
aws iam list-access-keys --user-name root     # empty
aws account get-alternate-contact --alternate-contact-type SECURITY
aws account get-alternate-contact --alternate-contact-type BILLING
aws account get-alternate-contact --alternate-contact-type OPERATIONS
aws iam get-account-summary --query 'SummaryMap.AccountMFAEnabled'  # true
```
