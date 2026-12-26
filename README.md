# Xclade Enterprise Self-Hosted (BYOC) Deployment Kit

Run the compiled Xclade commerce engine + version-locked Admin Console (`/app`) strictly inside your own cloud VPC or server while retaining full Xclade OAuth 2.1 login and Ed25519 enterprise licensing.

**Data Privacy Guarantee:** 100% of orders, customers, products, pricing, B2B contracts, and PostgreSQL data stay inside your infrastructure. Zero store data transits Xclade Cloud.

## Quick Deploy Options

1. **AWS 1-Click (CloudFormation):** `aws/cloudformation.yaml` — provisions isolated VPC, encrypted RDS PostgreSQL 17 (`jit=off`), S3 bucket, Secrets Manager auto-generated keys, ALB, and ARM64 Graviton ECS Fargate.
2. **GCP 1-Click (Terraform / Cloud Shell):** `gcp/main.tf` — provisions Cloud SQL PostgreSQL 17 (`jit=off`), GCS bucket, and Cloud Run v2.
3. **Any Linux VPS / Hetzner / Bare-Metal (1-Line CLI):**
   ```sh
   sh docker/install.sh --pair xcl_pair_... --domain api.yourcompany.com
   ```
4. **Kubernetes (Helm):**
   ```sh
   helm upgrade --install my-store ./helm/xclade-store --namespace commerce --create-namespace
   ```

## Air-Gapped / Offline Enterprise Licenses
Replace `XCLADE_PAIRING_TOKEN` with `XCLADE_LICENSE_KEY=xcl1.k1....` (issued via Xclade Enterprise Support). No outbound internet access is required.

## Zero-Downtime Upgrades
Bump the container image tag (`public.ecr.aws/h2v5j9c0/xclade/store-enterprise:v3.x.y`) and restart. Embedded SQL migrations run automatically and idempotently on startup, and the embedded `/app` Admin Console is always version-locked to the backend GraphQL schema.
