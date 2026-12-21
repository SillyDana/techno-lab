# ADR-004: Encrypted S3 Remote State with Native Locking
- **Status:** Accepted
- **Decision:** Provision S3 state bucket in `terraform/bootstrap/` with versioning, `AES256` encryption, all 4 public access blocks, TLS-only bucket policy, and native `use_lockfile = true` (Terraform >= 1.10).
- **Consequences:** Remote encrypted locked state without DynamoDB cost. `terraform/backend.hcl` is gitignored; `terraform/backend.hcl.example` is tracked.
