# Root MFA Recovery Procedure

**Project:** SENTINEL
**Track:** CLD-01 Root Lock
**Owner:** @Enofe (Builder)
**Last Updated:** 2026-12-18

---

## Purpose

Document the recovery procedure for loss of root MFA device(s). AWS Support recovery takes **5-7 business days** — plan accordingly.

## CLD-01 Architecture Note (Isolated, No DSO-03 Dependency)

- CLD-01 lives on its own branch (`cld-01-root-lock`) with isolated reusable workflows
- Does NOT depend on DSO-03 (which is still on `dso-03-reusable-workflows` branch)
- Runbook escalation contacts are for root account security, not CLD-01 workflow CI/CD

## MFA Device Inventory (Root Account)

| Device | Type | Storage Location | Purpose |
|--------|------|------------------|---------|
| Primary | Hardware (YubiKey) | Builder's physical possession | Daily root console access |
| Backup 1 | Virtual (TOTP) | 1Password team vault on device #1 | Backup if YubiKey lost |
| Backup 2 | Virtual (TOTP) | 1Password team vault on different physical device | Secondary backup |

**Root account email:** `dammyyadebisi@gmail.com`

## Recovery Scenarios

### Scenario 1: Primary YubiKey Lost

1. Use Backup TOTP device #1 (1Password) to sign in as root
2. Navigate to `https://console.aws.amazon.com/iam/` → Security credentials → Manage MFA
3. Remove lost YubiKey, register new hardware MFA device
4. Register a new backup TOTP device to restore 3-device inventory

### Scenario 2: All TOTP Devices Unavailable (1Password locked, second device lost)

1. Use YubiKey to sign in as root
2. Re-register virtual MFA devices via AWS Console
3. Store new TOTP seed in a secure 1Password device you control

### Scenario 3: Complete MFA Loss (YubiKey + all TOTP lost)

1. **Immediate:** Contact AWS Support via support console (expect **5-7 business days**")
2. Provide:
   - Root email (`dammyyadebisi@gmail.com`)
   - Government ID + business documentation (ownership, control)
3. AWS Support will disable MFA on root account
4. Root email receives temporary disablement notice with instructions
5. Re-register all MFA devices immediately after recovery

### Scenario 4: Locked Out of All Root Access

1. Open AWS Support case with root email (`dammyyadebisi@gmail.com`)
2. First escalation: **Security contact** (Favour) for root access request:
   - Email: `usunobunfavour0@gmail.com`
   - Purpose: Emergency root MFA recovery due to lockout
3. Provide government ID + business documentation for identity verification
4. AWS Support disables MFA on root account
5. Re-register all MFA devices (hardware + 2 TOTP) with same process as Scenario 3

## Prevention

- Never store all MFA devices in the same location
- Store 1Password vault on a device *on your person* when possible
- Review MFA device inventory quarterly
- Test backup TOTP device monthly via AWS Console (sign in, re-sign out)
- Keep AWS Support contact information locally (saved in 1Password)
- Maintain documented MFA DRP (this runbook) with last-updated date for each emergency

## Organization Alternate Contacts

| Role | Name | Email | Purpose |
|------|------|-------|---------|
| **Security** | Favour | usunobunfavour0@gmail.com | Security incidents, MFA compromise, root lockout |
| **Billing** | Enofe | enofefavour04@gmail.com | Billing alerts during recovery, account questions |
| **Operations** | Enofe | enofefavour04@gmail.com | Operational continuity during recovery |

## CLD-01 Specific Recovery Contacts

| Item | Contact | Purpose |
|------|---------|---------|
| **Builder/Enofe** | enofefavour04@gmail.com | Root account actions, MFA inventory management |
| **Security/Favour** | usunobunfavour0@gmail.com | Security incident escalation, emergency root access request |
| **AWS Support** | support console (root account) | MFA disablement (5-7 business days) |

## Validation Steps for Root Owner (Post-Recovery)

After any MFA recovery, verify:

1. **Root MFA exists:**
   ```bash
   aws iam list-mfa-devices --user-name root
   ```

2. **Root does NOT have access keys:**
   ```bash
   aws iam list-access-keys --user-name root
   ```

3. **Alternate contacts configured:**
   ```bash
   aws account get-alternate-contact --alternate-contact-type SECURITY
   aws account get-alternate-contact --alternate-contact-type BILLING
   aws account get-alternate-contact --alternate-contact-type OPERATIONS
   ```

4. **MFA enabled for console access:**
   ```bash
   aws iam get-account-summary --query 'SummaryMap.AccountMFAEnabled'
   ```

## Recovery Timeline

| Milestone | Time | Owner |
|-----------|------|-------|
| MFA lost/detect breach | Immediate | Builder + Security |
| AWS Support case open | ≤30 minutes | Builder (via root console or IAM user) |
| AWS Support disable MFA | 5-7 business days | AWS Support |
| Re-register MFA devices | Immediate (post-disablement) | Builder |
| Runbook update to reflect new devices | Within 1 hour | Builder |
| CLD-01 VPN/infrastructure continuity check | Within 4 hours | Builder |
| Root compliance verification (CLI commands) | Same day | Builder |

## Building vs Security Roles During MFA Recovery

- **Builder (Enofe)**: Maintains IAM user access for CI/CD, configures new MFA devices
- **Security (Favour)**: Coordinates breach response, opens AWS Support case if needed
- **During 5-7 day recovery window:** Use IAM user `Favour` + OIDC roles for all infrastructure work (unaffected by root MFA loss)

## References

- CLD-01 implementation: `cld/cloudtrail/root-activity.tf`, `cld/config/root-compliance.tf`
- CLD-01 policies: `.github/workflows/cld-01-root-lock.yml`
- AWS root MFA documentation: https://docs.aws.amazon.com/IAM/latest/UserGuide/best-practices.html#mfa-root
