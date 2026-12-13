# Stage 7 — Full Cloud Production (`dam` Provisions Everything Around `desk`)

**Tools used:** All 7 tools + **AWS**, **Cloudflare**, and **SSH** providers inside `dam`

A container orchestrator like `desk` can run your app containers, rolling updates, and health checks — **but it can't create the world outside the containers**. This stage shows how `dam` ([stack.dcf](stack.dcf)) provisions every piece that *cannot* live inside `desk`, installs the 17robots control plane onto the new VMs, bridges the cloud outputs into `dial`, and hands the app off to [cluster.dcf](cluster.dcf).

## What Lives Outside `desk` (Provisioned by `dam`) vs. Inside `desk`

| Layer | Provisioned by `dam` ([stack.dcf](stack.dcf)) | Why it cannot live inside `desk` |
| :--- | :--- | :--- |
| **Cloud Network** | `aws.vpc`, `aws.subnet`, `aws.internet_gateway`, `aws.route_table`, `aws.security_group` | Creates the private network and firewall rules before any VM or container exists |
| **Managed Database** | `aws.rds_instance` (`sensitive = [master_password]`, `create_before_destroy = true`, `postcondition`) | Managed Postgres with automated backups/failover outside container lifecycle |
| **Object Storage & Registry** | `aws.s3_bucket`, `aws.ecr_repository`, `aws.iam_role` + `aws.iam_role_policy` | Durable blob storage, immutable OCI image registry, and cloud IAM identity |
| **Public DNS** | `cloudflare.dns_record` | External DNS pointing `app.example.com` at the control-plane edge IP |
| **Compute VMs** | `aws.ec2_instance` (`cp_vm`, `worker_vm` with IMDSv2 & encrypted EBS) | The actual Linux machines that `desk`, `dial`, and `door` run on |
| **Host OS Tuning** | `ssh.file` (`/etc/sysctl.d/99-starter.conf`) | Kernel sysctls that unprivileged containers are forbidden from changing |
| **17robots Platform** | `dial.server`, `desk.control_plane`, `desk.agent`, `door.server` (with `host = ...` over SSH) | Installs and starts the control plane itself as systemd services |
| **Secret & Access Bridge** | `dial.kv_secret` (`generate = true` for `db_password` & `signing_secret`) + `door.target` (`prod-postgres` with break-glass approval) | Generates the RDS password inside `dial` (fed to RDS via ephemeral output — zero plaintext in git/state) and gives DBAs audited access to RDS with zero public port 5432 |
| **App Containers** | `desk.apply` → [cluster.dcf](cluster.dcf) | Hands off non-secret cloud coordinates (`DB_HOST`, `UPLOADS_BUCKET`) and runs 2 replicas with non-root/RO-rootfs policies and rolling updates |

## How Cloud Outputs & Secrets Flow into Your App Container

```text
dial.kv_secret ("app/db_password", generate = true)
       │                                      │
       │ ephemeral ${ref.db_password.value}   │ dial://app/db_password (at runtime)
       ▼                                      ▼
aws.rds_instance ──▶ ${ref.postgres.endpoint} ──▶ desk.apply env (DB_HOST) ──▶ starter-app container
aws.s3_bucket    ──▶ ${ref.uploads_bucket.bucket} ──▶ desk.apply env (UPLOADS_BUCKET) ┘
```

## Try It Offline (Zero Cloud Account Needed)

```bash
# Validate schemas, policies, and the full 22-resource cloud dependency graph
mise exec -- dam validate stages/07-cloud-production/stack.dcf
mise exec -- dam policy check stages/07-cloud-production/stack.dcf --policy infra/policy.dcf
mise exec -- dam graph stages/07-cloud-production/stack.dcf

# Run the offline mocked plan -> apply -> clean re-plan suite
mise exec -- dam test stages/07-cloud-production/stack.test.dcf
```

**Previous:** [← Stage 6 (`dam` local & root stack)](../06-dam/README.md) · **Back to top:** [Repository README](../../README.md)
