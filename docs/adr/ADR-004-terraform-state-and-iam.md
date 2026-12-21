# ADR-004: Encrypted S3 Remote State with Native Locking

- **Status:** Accepted
- **Context:** Terraform state must be remote, encrypted at rest, and locked (`FR-06`) with zero credentials in git (`FR-39`).
- **Alternatives Considered:**
  1. *Local state file (`terraform.tfstate`)*: violates `FR-06`, lacks locking and encryption, and cannot be used safely from CI (`FR-37`).
  2. *S3 backend + DynamoDB lock table*: traditional AWS pattern, but provisions and maintains an extra service when Terraform >= 1.10 supports native S3 locking.
  3. *Terraform Cloud / HCP Terraform*: simplifies state management, but adds an external SaaS dependency outside the student AWS account.
- **Decision:** Provision an S3 state bucket in `terraform/bootstrap/` with versioning, `AES256` server-side encryption, all 4 public access blocks, TLS-only bucket policy, and native `use_lockfile = true`.
- **Consequences:** Remote, encrypted, locked state inside AWS with minimal cost and zero DynamoDB overhead. `terraform/backend.hcl` is gitignored; `terraform/backend.hcl.example` is tracked.
