# ADR-002: Human 2FA (`ops`) vs Automation (`admin`) on Bastion
- **Status:** Accepted
- **Decision:** Human operator `ops` uses SSH key + TOTP 2FA (`publickey,keyboard-interactive`, `pam_google_authenticator.so`, no `nullok`) and least-privilege `sudo` logged to `/var/log/sudo.log`. Automation account `admin` remains key-only (`mgmt_cidr /32`) for non-interactive Ansible and `ProxyJump`. Close `Match` blocks with `Match all` so `/etc/ssh/sshd_config` globals stay intact.
- **Consequences:** Enforces MFA and least privilege without breaking two-command reproducibility.
