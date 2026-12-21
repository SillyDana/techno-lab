# ADR-001: Cloud Provider Selection (AWS `eu-north-1`)
- **Status:** Accepted
- **Decision:** Use AWS `eu-north-1` (`t3.micro`, free-tier project account) and dedicated IAM user `terraform`.
- **Rejected:** VirtualBox (WSL2 networking issues, not cloud-reproducible), OCI Stockholm (`Out of capacity` for A1 ARM + trial expiry), Hetzner (VAT requirement).
- **Consequences:** Reliable VPC/SG/IMDSv2/EBS encryption and S3 state. Low RAM (`717 MiB` usable on Rocky 9 `t3.micro`) resolved with an automated `1G` swapfile in `roles/common`.
- **Operational Lesson (`dnf-automatic` on `db-01`):** Triggering a full `dnf-automatic` security patch run on a `t3.micro` (`717 MiB` RAM) alongside PostgreSQL caused transient swap/CPU saturation requiring an EC2 reboot; for production `db-01`, size up to `t3.small` (2 GiB RAM).
