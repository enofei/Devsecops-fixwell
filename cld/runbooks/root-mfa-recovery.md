# Root MFA Recovery Procedure

**Project:** SENTINEL  
**Track:** CLD-01 Root Lock  
**Owner:** @Enofe (Builder)  
**Last Updated:** 2026-12-18  

---

## Purpose

Document the recovery procedure for loss of root MFA device(s). AWS Support recovery takes **5-7 business days** — plan accordingly.

## MFA Device Inventory (Root Account)

| Device | Type | Location | Purpose |
|--------|------|----------|---------|
| Primary | Hardware (YubiKey) | Builder's physical possession | Daily root console access |
| Backup 1 | Virtual (TOTP) | 1Password team vault | Backup if YubiKey lost |
| Backup 2 | Virtual (TOTP) | Different physical device | Secondary backup |

## Recovery Scenarios

### Scenario 1: Primary YubiKey Lost

1. Use Backup TOTP device #1 (1Password) to sign in as root
2. Navigate to IAM → Security credentials → Manage MFA
3. Remove lost YubiKey, register new hardware MFA device
4. Register a new backup TOTP device to restore 3-device inventory

### Scenario 2: All TOTP Devices Unavailable (1Password locked, second device lost)

1. Use YubiKey to sign in as root
2. Navigate to IAM → Security credentials → Manage MFA
3. Re-register virtual MFA devices

### Scenario 3: Complete MFA Loss (YubiKey + all TOTP lost)

1. **Contact AWS Support immediately** — root MFA recovery requires identity verification
2. Expected recovery time: **5-7 business days**
3. During recovery, no root console access is possible
4. All infrastructure work continues via IAM user `Favour` + OIDC roles (unaffected)

### Scenario 4: Locked Out of All Root Access

1. Open AWS Support case with root email (`dammyyadebisi@gmail.com`)
2. Provide government ID + business documentation for identity verification
3. AWS Support will disable MFA on root account
4. Re-register all MFA devices immediately after recovery

## Prevention

- Never store all MFA devices in the same location
- Review MFA device inventory quarterly
- Test backup TOTP device monthly
- Keep AWS Support contact information accessible

## Escalation Contacts

| Role | Contact | Purpose |
|------|---------|---------|
| Security Team Lead | security@yourorg.com | Security incidents, MFA compromise |
| Finance Lead | billing@yourorg.com | Billing alerts during recovery |
| Platform Operations Lead | ops@yourorg.com | Operational continuity during recovery |
