# ADR-002: Human 2FA (`ops`) vs Automation (`admin`) on Bastion

- **Status:** Accepted
- **Context:** The brief requires 2FA on the bastion host (`FR-23`), least-privilege `sudo` (`FR-24`), and non-interactive two-command reproducibility (`FR-01`).
- **Alternatives Considered:**
  1. *Enable TOTP 2FA on `admin` directly*: blocks non-interactive `ansible-playbook` and `ProxyJump`, violating automated deployment.
  2. *Short-lived SSH certificates (Step-CA / HashiCorp Vault)*: strong cryptographic option, but adds extra CA/token server infrastructure and renewal scripts beyond a minimal 4-node lab.
  3. *Password + TOTP without SSH keys*: weaker against phishing/brute-force and conflicts with `PasswordAuthentication no` (`FR-22`).
- **Decision:** Separate identities: human operator `ops` uses SSH key + TOTP 2FA (`publickey,keyboard-interactive`, `pam_google_authenticator.so`, no `nullok`) with `NOEXEC:` least-privilege `sudo` logged to `/var/log/sudo.log`. Automation account `admin` remains key-only (`mgmt_cidr /32`). Close `Match` blocks with `Match all` so `/etc/ssh/sshd_config` globals (`UsePAM yes`) stay intact.
- **Consequences:** Enforces MFA and least privilege without breaking idempotent automation. Residual risk of `admin` `NOPASSWD:ALL` is documented in the Threat Model.
