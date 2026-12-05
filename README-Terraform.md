# terraform-platform ÔÇö AWS Paris (eu-west-3)

Modular Terraform for a dedicated VPC, networking, security groups, IAM, three EC2
instances and Amazon EFS in **eu-west-3 only**. The EKS module is **prepared but not
active**: nothing EKS-related is created until it is explicitly approved and enabled.

> Safety rules for this project
> - Never run `terraform destroy`.
> - Never run `terraform apply` without reviewing the saved plan and getting approval.
> - Stop if a plan shows any **update / replace / destroy** of a resource that is not
>   part of this project.
> - Do not enable the EKS module without explicit approval.

---

## 1. Architecture

```mermaid
flowchart TB
  Internet((Internet))
  Admin[Admin IP /32]

  subgraph AWS["AWS eu-west-3 (Paris)"]
    subgraph VPC["VPC 10.20.0.0/16 (terraform-platform-dev-vpc)"]
      IGW[Internet Gateway]

      subgraph AZa["eu-west-3a"]
        PubA["public-a 10.20.0.0/24<br/>NAT Gateway + EIP<br/>EC2: Jenkins Master"]
        PrivA["private-a 10.20.16.0/20<br/>EC2: Jenkins Agent<br/>EFS mount target"]
      end

      subgraph AZb["eu-west-3b"]
        PubB["public-b 10.20.1.0/24"]
        PrivB["private-b 10.20.32.0/20<br/>EC2: K8s Tools (kubectl, Helm)<br/>EFS mount target"]
      end

      subgraph AZc["eu-west-3c"]
        PubC["public-c 10.20.2.0/24"]
      end

      PubRT[Public RT<br/>0.0.0.0/0 -> IGW]
      PrivRTA[Private RT a<br/>0.0.0.0/0 -> NAT]
      PrivRTB[Private RT b<br/>0.0.0.0/0 -> NAT]

      EFS[(Amazon EFS<br/>encrypted)]
      EKS["EKS cluster + 2 nodes<br/>(PREPARED - NOT CREATED)"]
    end
  end

  Internet <--> IGW
  Admin -- "SSH 22 (allowed CIDR)" --> PubA
  Internet -- "HTTP 80" --> PubA
  IGW --- PubRT
  PubRT --- PubA & PubB & PubC
  PrivRTA --- PrivA
  PrivRTB --- PrivB
  PrivA & PrivB -. "egress via NAT" .-> PubA
  PubA -- "SSH 22 (SG ref)" --> PrivA
  PrivA & PrivB --- EFS
  EKS -. "NFS 2049 (nodes SG only)" .-> EFS
```

| Item | Value |
|---|---|
| Region | eu-west-3 (Paris), enforced by variable validation |
| VPC | `10.20.0.0/16` (configurable), DNS support + hostnames on |
| Public subnets | 3 ├ù /24 in 3a / 3b / 3c, auto-assign public IP |
| Private subnets | 2 ├ù /20 in 3a / 3b, no public IPs (room for EKS pod IPs) |
| NAT | 1 NAT Gateway + 1 EIP in `public-a` (`nat_gateway_mode = "per_az"` for HA) |
| EC2 | Jenkins Master (public-a), Jenkins Agent (private-a), K8s Tools (private-b) |
| EFS | Encrypted, elastic throughput, mount targets in both private subnets |
| EKS | Module ready in `modules/eks`, not referenced by root `main.tf` |

---

## 2. Project structure

```
terraform-infrastructure/
Ôö£ÔöÇÔöÇ versions.tf               # Terraform >= 1.9, AWS provider 6.x, backend (local by default)
Ôö£ÔöÇÔöÇ provider.tf               # region eu-west-3, allowed_account_ids, default_tags
Ôö£ÔöÇÔöÇ locals.tf                 # naming, tags, NAT placement, AMI selection
Ôö£ÔöÇÔöÇ main.tf                   # wires all modules (EKS block commented out)
Ôö£ÔöÇÔöÇ variables.tf
Ôö£ÔöÇÔöÇ outputs.tf
Ôö£ÔöÇÔöÇ terraform.tfvars.example
Ôö£ÔöÇÔöÇ .gitignore
Ôö£ÔöÇÔöÇ README.md
Ôö£ÔöÇÔöÇ templates/
Ôöé   ÔööÔöÇÔöÇ k8s-tools-userdata.sh.tftpl   # kubectl + Helm install only
ÔööÔöÇÔöÇ modules/
    Ôö£ÔöÇÔöÇ vpc/               Ôö£ÔöÇÔöÇ security_groups/   Ôö£ÔöÇÔöÇ ec2/
    Ôö£ÔöÇÔöÇ internet_gateway/  Ôö£ÔöÇÔöÇ iam_eks_nodes/     Ôö£ÔöÇÔöÇ efs/
    Ôö£ÔöÇÔöÇ subnets/           Ôö£ÔöÇÔöÇ iam_efs_csi/       ÔööÔöÇÔöÇ eks/   (inactive)
    Ôö£ÔöÇÔöÇ route_tables/
    ÔööÔöÇÔöÇ nat_gateway/
```

Each module has `main.tf`, `variables.tf`, `outputs.tf`.

Naming: `<project>-<environment>-<resource>`, e.g. `terraform-platform-dev-vpc`.
Tags on everything (via `default_tags` + module tags): `Project`, `Environment`,
`ManagedBy=terraform`, `Region`, `Name`.

---

## 3. Modules

| Module | Creates | Key inputs ÔåÆ outputs |
|---|---|---|
| `vpc` | `aws_vpc` with DNS support/hostnames | `cidr_block` ÔåÆ `vpc_id` |
| `internet_gateway` | `aws_internet_gateway` attached to the VPC | `vpc_id` ÔåÆ `internet_gateway_id` |
| `subnets` | 3 public + 2 private `aws_subnet` (for_each maps). Public tagged `kubernetes.io/role/elb`, private `kubernetes.io/role/internal-elb` for future load balancers | subnet maps ÔåÆ `public_subnet_ids`, `private_subnet_ids` |
| `nat_gateway` | One `aws_eip` (`domain = "vpc"`) + `aws_nat_gateway` per entry of `nat_subnet_ids` | AZÔåÆpublic subnet map ÔåÆ `nat_gateway_ids` |
| `route_tables` | 1 public RT (0.0.0.0/0 ÔåÆ IGW) + 1 private RT per private subnet (0.0.0.0/0 ÔåÆ NAT) + all 5 associations. Private subnets can never be associated with the public RT | subnet IDs, IGW, NAT map |
| `security_groups` | 6 SGs + rules as separate `aws_vpc_security_group_ingress_rule` / `egress_rule` resources | CIDR lists, `additional_ingress_rules` ÔåÆ SG IDs |
| `iam_eks_nodes` | Node role (EC2 trust) + `AmazonEKSWorkerNodePolicy`, `AmazonEC2ContainerRegistryReadOnly`, optional `AmazonEKS_CNI_Policy` | ÔåÆ `role_arn` |
| `iam_efs_csi` | EFS CSI driver role + AWS-managed `AmazonEFSCSIDriverPolicy`. Pod Identity trust (default) needs no cluster; IRSA mode waits for an OIDC provider ARN | `auth_method` ÔåÆ `role_arn` |
| `ec2` | One instance (reused 3├ù): IMDSv2 required, encrypted gp3 root, optional SSM role/profile, `ignore_changes = [ami]` so a new AMI never replaces a running server | AMI, subnet, SGs ÔåÆ IDs/IPs |
| `efs` | Encrypted EFS, backup policy, TLS-only file system policy, one mount target per private subnet | subnets, SG ÔåÆ ID, DNS, mount targets |
| `eks` | (inactive) cluster role, cluster (private endpoint, API auth mode), launch template, managed node group (2 nodes), add-ons incl. `aws-efs-csi-driver` with Pod Identity, admin access entries | see `modules/eks/variables.tf` |

### Security group rules

| SG | Inbound | Outbound |
|---|---|---|
| `eks-cluster` | 443 from eks-nodes, 443 from k8s-tools | 443 + 1025-65535 to eks-nodes |
| `eks-nodes` | all from itself; 443 + 1025-65535 from eks-cluster | all |
| `jenkins-master` | 22 from `ssh_allowed_cidrs`; 80 from `jenkins_master_http_cidrs` | all |
| `jenkins-agent` | 22 from jenkins-master SG | all (via NAT) |
| `k8s-tools` | 22 from `ssh_allowed_cidrs` only if placed in a public subnet | all (via NAT) |
| `efs` | 2049 from eks-nodes SG **only** | none |

SSH from `0.0.0.0/0` is rejected by variable validation. Extra ports go in
`additional_ingress_rules`.

---

## 4. Deployment

### Prerequisites
- Terraform >= 1.9, AWS CLI v2, credentials for the **correct** account
  (profile or SSO ÔÇö never in files).
- Optional for SSM access: the Session Manager plugin for the AWS CLI.

### Step 1 ÔÇö confirm identity and region (read-only)
```bash
aws sts get-caller-identity --query "{Account:Account,Arn:Arn}" --output table
aws configure get region            # informational only; the provider forces eu-west-3
aws ec2 describe-availability-zones --region eu-west-3 \
  --query "AvailabilityZones[].ZoneName" --output text
```

### Step 2 ÔÇö check for conflicts (read-only)
```bash
# Existing VPC CIDRs (choose a vpc_cidr that does not overlap)
aws ec2 describe-vpcs --region eu-west-3 \
  --query "Vpcs[].{Id:VpcId,Cidr:CidrBlock,Name:Tags[?Key=='Name']|[0].Value}" --output table

# Anything already using this project's name prefix
aws resourcegroupstaggingapi get-resources --region eu-west-3 \
  --tag-filters Key=Project,Values=terraform-platform --query "ResourceTagMappingList[].ResourceARN"
aws iam list-roles --query "Roles[?starts_with(RoleName,'terraform-platform')].RoleName"

# Key pairs available in Paris
aws ec2 describe-key-pairs --region eu-west-3 --query "KeyPairs[].KeyName"
```

### Step 3 ÔÇö configure
```bash
cp terraform.tfvars.example terraform.tfvars
# set allowed_account_ids, ssh_allowed_cidrs, key_name, sizes ...
```

### Step 4 ÔÇö validate and plan (no changes to AWS)
```bash
terraform fmt -recursive
terraform init            # local backend by default ÔÇö review versions.tf first
terraform validate
terraform plan -out=tfplan
terraform show -no-color tfplan > plan.txt
```

Review the plan:
```bash
# Must print nothing: no updates, replaces or deletes on a fresh deploy
terraform show -json tfplan | jq -r '.resource_changes[]
  | select(.change.actions != ["create"] and .change.actions != ["no-op"] and .change.actions != ["read"])
  | "\(.change.actions) \(.address)"'

# Must not contain any aws_eks_* resource
terraform show -json tfplan | jq -r '.resource_changes[].type' | grep -c '^aws_eks_' || true
```

### Step 5 ÔÇö apply (only after explicit approval)
```bash
terraform apply tfplan
```

**Never** run `terraform destroy` in this project.

### Expected resources on first plan (approx. 60, all `create`)
VPC, IGW, 5 subnets, 1 EIP, 1 NAT GW, 3 route tables, 3 routes, 5 associations,
6 SGs + their rules, node role + 3 attachments, EFS CSI role + 1 attachment,
3 EC2 instances + 3 SSM roles/attachments/profiles, EFS + backup policy +
file system policy + 2 mount targets. **Zero `aws_eks_*` resources.**

---

## 5. Access to the instances

| Instance | Recommended | Alternative |
|---|---|---|
| Jenkins Master (public) | SSH from your `/32`, or `aws ssm start-session` | ÔÇö |
| Jenkins Agent (private) | `aws ssm start-session --target <id>` | SSH jump through the Master (`ssh -J ec2-user@<master-ip> ec2-user@<agent-private-ip>`) |
| K8s Tools (private) | `aws ssm start-session --target <id>` | Move to `public-b` + SSH from your `/32` |

SSM needs no open inbound port, no key on disk, and logs sessions in CloudTrail.
`terraform output ssm_connect_commands` prints the commands.

On the tools machine: `kubectl version --client`, `helm version`. Bootstrap log:
`/var/log/k8s-tools-bootstrap.log`.

---

## 6. Activating EKS (later ÔÇö only after approval)

1. Confirm a supported version: `aws eks describe-cluster-versions --region eu-west-3`.
2. Set `eks_kubernetes_version`, `eks_node_*` in `terraform.tfvars`.
3. Uncomment the `module "eks"` block at the end of `main.tf`, and add outputs
   if needed (e.g. `module.eks.kubeconfig_command`).
4. `terraform init` ÔåÆ `terraform validate` ÔåÆ `terraform plan -out=tfplan-eks`.
5. The plan must show **only** `create` for `aws_eks_*`, `aws_launch_template`,
   the cluster IAM role and access entries ÔÇö nothing else changed.
6. Apply only after approval. Creation usually takes 15+ minutes.
7. From the tools machine: `aws eks update-kubeconfig --region eu-west-3 --name <cluster>`.

What the module creates: cluster IAM role, cluster (private endpoint on, public
endpoint off by default, `authentication_mode = "API"`), add-ons `vpc-cni`,
`kube-proxy`, `eks-pod-identity-agent`, `coredns`, `aws-efs-csi-driver`
(Pod Identity association to the EFS CSI role), a launch template (node SG +
cluster SG, IMDSv2, encrypted gp3), a managed node group with
desired/min/max = 2/2/3, and an admin access entry for the tools machine role.

If you choose IRSA instead of Pod Identity: create the cluster first, then an
`aws_iam_openid_connect_provider`, then pass its ARN/URL to `iam_efs_csi`.

StorageClasses / PersistentVolumes for EFS are intentionally **not** included.

---

## 7. Security considerations

- Provider pinned to `eu-west-3`; `aws_region` validation rejects anything else.
- `allowed_account_ids` makes Terraform refuse to run against the wrong account.
- No credentials in code; `.gitignore` excludes state, `*.tfvars`, keys.
- SSH never open to the world (validated); default is no SSH at all.
- HTTP 80 open only on the Jenkins Master, controlled by `jenkins_master_http_cidrs`.
  Jenkins itself is not installed by this project.
- Private instances have no public IPs; egress only through NAT.
- IMDSv2 required on all instances (and future EKS nodes).
- EBS gp3 and EFS encrypted at rest; EFS policy denies non-TLS clients.
- EFS reachable only from the EKS worker node SG on 2049.
- IAM uses AWS-managed, purpose-specific policies; no wildcard custom policies.
  The EFS CSI role trusts only `pods.eks.amazonaws.com` from this account.
- Consider later: moving `AmazonEKS_CNI_Policy` from the node role to the
  `aws-node` service account, customer-managed KMS keys, VPC Flow Logs,
  VPC endpoints for SSM/ECR/S3 to cut NAT traffic, and an S3 remote backend.

---

## 8. Cost considerations (no prices quoted ÔÇö check the AWS Pricing Calculator for Paris)

| Resource | How it is billed | Notes |
|---|---|---|
| NAT Gateway | Per hour **and** per GB processed | Largest fixed network cost. `per_az` multiplies it. Image pulls / updates from private subnets flow through it. VPC endpoints (S3 gateway endpoint is free) reduce it. |
| Elastic IP | Per hour (public IPv4 addresses are charged) | Also applies to the Jenkins Master's auto-assigned public IP. |
| EC2 (3├ù) | Per second while running | Stop instances when idle; consider Graviton (`t4g`) with `instance_arch = "arm64"`. |
| EBS gp3 | Per GB-month (+ IOPS/throughput above the 3000/125 baseline) | Volumes are billed even when instances are stopped. |
| EFS | Per GB-month stored; elastic throughput is billed per GB read/written | IA lifecycle (30 days) lowers storage cost; reading IA data costs extra. Mount targets have no separate hourly charge, but data crossing AZs can incur transfer costs. |
| EKS (later) | Per cluster-hour + worker EC2/EBS | Control plane is billed while the cluster exists, even with zero workloads. |

**Single NAT tradeoff:** one NAT keeps cost down, but if `eu-west-3a` has an outage
both private subnets lose outbound internet, and `private-b` traffic crosses AZs to
reach the NAT (inter-AZ data charges). For production, set `nat_gateway_mode = "per_az"`.

---

## 9. Assumptions / items to confirm

- Account ID ÔåÆ put it in `allowed_account_ids`.
- `vpc_cidr` 10.20.0.0/16 does not overlap existing VPCs, VPNs or peering.
- `ssh_allowed_cidrs` (your public IP /32) ÔÇö empty by default.
- `key_name` ÔÇö an existing key pair in eu-west-3, or `null` to rely on SSM.
- Instance sizes (t3.medium / t3.medium / t3.small) and architecture (x86_64).
- Jenkins Master HTTP 80 open to `0.0.0.0/0` by default ÔÇö restrict if not needed.
- Default placement: K8s Tools in a private subnet with SSM (needs the extra SSM roles).
- EFS CSI auth = Pod Identity.
- State: local by default; move to an existing S3 bucket for shared use.
- Helm `v3.19.0` and Kubernetes `1.34` are defaults ÔÇö confirm current releases
  and EKS-supported versions before apply.
