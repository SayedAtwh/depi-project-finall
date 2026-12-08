# Dental Store Ansible

This repository is implemented in gated phases. Phase 1 prepares the existing
Amazon Linux 2023 bastion as the Ansible control node and establishes a
configurable inventory. It does not provision or modify AWS infrastructure.

## Phase 1 files

- `ansible.cfg`: local inventory, role, and collection paths; SSH host-key
  checking remains enabled.
- `requirements.yml`: Ansible collections used by later SSM and Kubernetes
  phases.
- `inventory/hosts.ini`: bastion localhost and private EC2 aliases. Replace
  each `REPLACE_WITH_TERRAFORM_OUTPUT` value with its corresponding Terraform
  private-IP output; no addresses are assumed.
- `group_vars/all.yml`: region, EKS version, and tool download settings.
- `group_vars/managed_hosts.yml`: requires SSH user and private-key path from
  environment variables, not from Ansible files.
- `roles/common`, `roles/aws_cli`, `roles/kubectl`, `roles/helm`: reusable,
  repeatable bastion prerequisites.
- `playbooks/bastion.yml`: applies those roles locally on the bastion.

## Phase 2 files: EC2 application hosts

- `roles/java`: installs Amazon Corretto OpenJDK 21.
- `roles/jenkins`: installs Jenkins LTS from its signed RPM repository and
  enables/verifies the systemd service. The existing private subnet and
  Terraform security group govern access; no public ingress is added.
- `roles/docker`, `roles/docker_compose`: install/start Docker and ensure the
  Compose v2 plugin is available.
- `roles/trivy`: configures Aqua's RPM repository and installs Trivy.
- `roles/jenkins_agent`: creates the `jenkins` OS user, adds it to Docker's
  group, installs Git, adds the controller-generated public key, and enables
  SSH.
- `roles/sonarqube`: sets Elasticsearch host limits, installs SonarQube and
  PostgreSQL natively, and manages both services with systemd. It preserves
  the legacy SonarQube data directories and migrates a running PostgreSQL 16
  container through a protected logical backup without deleting its container
  or volume.
- `playbooks/jenkins_master.yml`, `jenkins_agent.yml`, `sonarqube.yml`, and
  `verify_jenkins_agent.yml`: configure hosts independently, then verify the
  controller-to-agent SSH path after SonarQube configuration. They depend on
  successful bastion preparation and working SSH connectivity to the private
  instances.
- `group_vars/sonarqube.yml`: requires the database password from Ansible
  Vault. The encrypted vault file itself is intentionally not generated with a
  fake password.

Install the required collections before running these plays:

```bash
ansible-galaxy collection install -r requirements.yml
```

Create the SonarQube secret interactively; the file will be ignored by Git:

```bash
ansible-vault create group_vars/sonarqube/vault.yml
```

Add this YAML to the editor opened by Ansible Vault, replacing the placeholder
with a randomly generated password of at least 20 characters:

```yaml
---
vault_sonarqube_db_password: "<GENERATED_SECRET>"
```

Before managing private instances, export instance IDs from Terraform and
provide the actual AMI SSH username. The SSH private-key path is configurable;
if unset, the bootstrap creates a dedicated key at
`~/.ssh/dental-store-ansible` on the bastion:

```bash
export JENKINS_MASTER_INSTANCE_ID="$(terraform -chdir=../terraform output -raw jenkins_master_instance_id)"
export JENKINS_AGENT_INSTANCE_ID="$(terraform -chdir=../terraform output -raw jenkins_agent_instance_id)"
export SONARQUBE_INSTANCE_ID="$(terraform -chdir=../terraform output -raw sonarqube_instance_id)"
export ANSIBLE_SSH_USER='<AMI_SSH_USERNAME>'
# Optional:
export ANSIBLE_SSH_PRIVATE_KEY_FILE='<PRIVATE_KEY_PATH_ON_BASTION>'
ansible-playbook playbooks/ssm_ssh_bootstrap.yml
ansible-playbook playbooks/verify_ssh.yml
```

After SSH verification, run the host plays in order:

```bash
ansible-playbook playbooks/jenkins_master.yml --ask-become-pass
ansible-playbook playbooks/jenkins_agent.yml --ask-become-pass
ansible-playbook playbooks/sonarqube.yml --ask-become-pass --ask-vault-pass
ansible-playbook playbooks/verify_jenkins_agent.yml --ask-become-pass
```

The SSM bootstrap installs the Ansible public key and returns each instance's
SSH host key through the authenticated SSM channel; host-key checking remains
enabled. Jenkins generates a separate controller-to-agent Ed25519 key. Its
private key remains on the Jenkins controller and is read by Configuration as
Code into the encrypted Jenkins credential store. The controller's known
hosts file is populated from the host key obtained over SSM.

Phase 2 checks:

```bash
ansible-playbook playbooks/jenkins_master.yml --syntax-check
ansible-playbook playbooks/jenkins_agent.yml --syntax-check
ansible-playbook playbooks/sonarqube.yml --syntax-check
ansible-playbook playbooks/verify_jenkins_agent.yml --syntax-check
ansible jenkins_master -b -m command -a 'systemctl is-active jenkins'
ansible jenkins_agent -b --become-user jenkins -m command -a 'docker version'
ansible sonarqube -b -m command -a 'systemctl is-active postgresql'
ansible sonarqube -b -m command -a 'systemctl is-active sonarqube'
```

SonarQube binds its HTTP port to the configured private instance address; the
Terraform security group still controls which private hosts can connect. The
native PostgreSQL service listens only on loopback. Existing Docker services
and installations are not removed.

### Native SonarQube deployment and database migration

The SonarQube play now uses only `common`, `trivy`, and `sonarqube`; it does not
install or configure Docker or Docker Compose. Java 21, native PostgreSQL 16,
SonarQube, and Trivy are managed directly on the existing EC2 instance.
PostgreSQL package names, service name, data/config paths, and the SonarQube
version can be overridden in inventory or host variables for a different
Amazon Linux 2023 image.

Before the production run, confirm that the encrypted
`group_vars/sonarqube/vault.yml` contains the same database password currently
used by the legacy Compose deployment. Keep the instance's free disk space
large enough for both the PostgreSQL dump and a second database copy. Run this
in a maintenance window: the role stops the legacy SonarQube application
container for a consistent dump, but does not stop or delete its PostgreSQL
container or volume.

For the automatic migration, the old PostgreSQL container must be running and
must use the configured PostgreSQL major version (16 by default). The role
stores a protected custom-format dump (readable only by root and PostgreSQL) at
`/var/backups/dental-store-sonarqube/postgres-pre-native.dump`, verifies that
the archive is readable, restores it into a new native database, verifies
tables, and records completion. It retains the old Docker container, volume,
and backup after success. SonarQube's old `data`, `logs`, and `extensions`
host directories are reused. The old SonarQube server version is read from
`/api/server/version` while it is available; if it is unavailable, set
`sonarqube_version` to the exact version already in use before running.

If a native PostgreSQL data directory already exists alongside the old
container, the legacy container is unavailable, its major version differs, or
a previous cutover was rolled back, automation stops without overwriting either
database. Back up and reconcile those cases manually. Do not remove the legacy
container, Compose file, or `postgres_data` Docker volume until native
SonarQube has reported `UP`, its data has been checked, and an independent
backup has been retained. Because PostgreSQL version or SonarQube database
schema upgrades are not automatically reversed, do not point the old app at a
native database that was altered after rollback.

Run syntax validation and execute the deployment from `ansible/`:

```bash
ansible-galaxy collection install -r requirements.yml
ansible-playbook playbooks/sonarqube.yml --syntax-check
ansible-playbook playbooks/sonarqube.yml --ask-become-pass --ask-vault-pass
```

Verify the services and API on the SonarQube EC2 instance:

```bash
systemctl status postgresql
systemctl status sonarqube
trivy --version
trivy image --image-src remote --scanners vuln alpine:3.22
curl http://localhost:9000/api/system/status
```

The SonarQube API response must contain `"status":"UP"`. The test image scan
uses Trivy's remote registry source and does not require SonarQube to run in
Docker.

## Bootstrap and execution

Run the one-time bootstrap from an administrator workstation with existing SSH
access to the bastion. Replace angle-bracketed values with the bastion login
details and key path you already use:

```powershell
ssh -i <BASTION_KEY_PATH> <BASTION_SSH_USER>@<BASTION_PUBLIC_IP>
```

On the bastion, install Ansible in a Python virtual environment (Ansible cannot
install itself before this bootstrap):

```bash
sudo dnf install -y python3 python3-pip git
python3 -m venv "$HOME/.venvs/dental-store-ansible"
source "$HOME/.venvs/dental-store-ansible/bin/activate"
python -m pip install --upgrade pip ansible-core
```

Place or clone the project on the bastion using your approved repository
access method, then run:

```bash
cd Dental-Store/ansible
source "$HOME/.venvs/dental-store-ansible/bin/activate"
ansible-galaxy collection install -r requirements.yml
python -m pip install -r python-requirements.txt
ansible-playbook playbooks/bastion.yml --ask-become-pass
```

`--ask-become-pass` prompts for sudo; no password is stored in this project.
If the bastion user has passwordless sudo, it can be omitted.

## Inventory values

Obtain private addresses from the existing Terraform state (run from the
Terraform directory on the machine that has access to that state):

```powershell
terraform output -raw jenkins_master_private_ip
terraform output -raw jenkins_agent_private_ip
terraform output -raw sonarqube_private_ip
```

Copy those values into `inventory/hosts.ini`. Do not commit generated state,
private keys, or credentials. The actual SSH username is required at runtime; the key path is optional
because the SSM bootstrap creates a dedicated key in the default path when
`ANSIBLE_SSH_PRIVATE_KEY_FILE` is unset:

```bash
export ANSIBLE_SSH_USER='<AMI_SSH_USERNAME>'
# Optional override:
export ANSIBLE_SSH_PRIVATE_KEY_FILE='<PRIVATE_KEY_PATH_ON_BASTION>'
```

If you provide an existing key instead, place it on the bastion through an
approved secure channel and keep it outside this repository with restrictive
file permissions. Per-host `host_vars` can override `ansible_user` or
`ansible_ssh_private_key_file` if the instances use different credentials.

## Phase 1 validation

```bash
ansible-inventory --graph
ansible-playbook playbooks/bastion.yml --syntax-check
ansible-playbook playbooks/bastion.yml --ask-become-pass
ansible-playbook playbooks/bastion.yml --ask-become-pass
aws --version
kubectl version --client
helm version --short
```

The first playbook run installs the tools; the second run should report no
changes. Check mode is not used because the installer downloads and verifies
release artifacts. The playbook installs the latest stable kubectl patch for
`eks_kubernetes_version` (currently `1.37`) and verifies the minor version.
Confirm the live cluster version before the run; update `group_vars/all.yml` if
Terraform deployed a different version. Helm is pinned to v3 because the Ansible Helm collection uses Helm v3
interfaces. Update `helm_version` only after reviewing the Ansible module and
chart compatibility.

## Kubernetes add-ons and preflight

The add-on playbook runs only on the bastion and does not create AWS
infrastructure:

```bash
ansible-playbook playbooks/kubernetes_addons.yml --ask-vault-pass
```

Run these commands in the initialized Terraform working directory on an
authorized operator workstation, then set the returned values as environment
variables on the bastion. Terraform state is not assumed to be present on the
bastion:

```powershell
terraform output -raw efs_id
terraform output -raw efs_csi_role_arn
terraform output -raw vpc_id
```

On the bastion, export those output values (or supply them through an approved
non-secret configuration channel):

```bash
export EFS_FILE_SYSTEM_ID='<TERRAFORM_EFS_ID>'
export EFS_CSI_ROLE_ARN='<TERRAFORM_EFS_CSI_ROLE_ARN>'
export VPC_ID='<TERRAFORM_VPC_ID>'
```

The playbook verifies the bastion IAM role, live EKS cluster state/version,
EFS mount targets, EFS CSI IAM policy, NFS/2049 security-group path, and
Kubernetes authorization before installing anything. The current Terraform
code attaches `AmazonElasticFileSystemClientFullAccess` to the EFS CSI role;
the CSI driver needs `AmazonEFSCSIDriverPolicy` for dynamic access-point
provisioning. The preflight will stop if it is missing. Attach the required
policy through Terraform or an authorized IAM administrator—Ansible will not
change IAM.

The Bastion instance role also needs read-only permission to call
`iam:ListAttachedRolePolicies`, `elasticfilesystem:DescribeMountTargets`, and
`ec2:DescribeSecurityGroups` for those preflight checks. The cluster version
in `group_vars/all.yml` is checked against the live cluster; the playbook
stops on mismatch. The current Terraform dev variables leave the cluster
version unset, so verify the actual version before running the add-on play.

Chart versions are pinned in `group_vars/all.yml` and were checked against the
official repositories for Kubernetes compatibility:

- AWS EFS CSI Driver chart `5.0.0` uses the Terraform-created IRSA role.
- F5 NGINX Ingress Controller chart `2.9.1` exposes a private `ClusterIP`.
  The community `ingress-nginx` project was retired in March 2026; this uses
  the maintained F5 chart rather than a retired chart.
- kube-prometheus-stack chart `94.5.0` enables Prometheus, Grafana,
  Alertmanager, Node Exporter, and Kube State Metrics. Grafana and Prometheus
  services are ClusterIP; Grafana's admin password is read from Vault.
- Argo CD chart `10.20.6` uses ClusterIP and disables ingress by default.

Create the monitoring secret (the file is ignored by Git):

```bash
ansible-vault create group_vars/monitoring/vault.yml
```

Add a strong generated value to the encrypted file:

```yaml
---
vault_grafana_admin_password: "<GENERATED_SECRET>"
```

The Prometheus, Alertmanager, and Grafana PVCs use the existing EFS StorageClass
because this project explicitly does not install EBS CSI. EFS provides
persistence but may have different latency/throughput characteristics from
block storage; size and performance should be load-tested before production.
The StorageClass uses the existing `sc-dental-store` name. If a class with
that name already exists but references a different EFS ID, automation fails
without deleting it or disturbing claims. The example claim is
`kubernetes/efs/pvc-example.yaml`; apply it when ready to test dynamic
provisioning:

```bash
kubectl apply -f kubernetes/efs/pvc-example.yaml
kubectl -n ns-dental-store get pvc
```

The ingress controller service and Dental Store frontend Service are
ClusterIP-only; no AWS Load Balancer Controller or AWS load balancer is
created. Configure private DNS for `ingress_host_name` separately. For
administrative access, use `kubectl port-forward` to the controller, Grafana,
or Argo CD services rather than public ingress.
If the Git repository is private, configure a repository credential in Argo CD
using an approved secret-management process; do not put a Git token in the
Ansible variables or commit it to this repository.

## Deferred prerequisites and safety gates

- The bastion role currently lacks `ssm:DescribeInstanceInformation`,
  `ssm:SendCommand`, and `ssm:GetCommandInvocation`. Terraform/IAM
  administration must grant the required scoped permissions before the SSM
  bootstrap runs. Each EC2 instance already has an SSM role; verify its agent
  is online and can reach Systems Manager through the existing network path.
- The Jenkins-agent security group allows SSH from the Jenkins master, not
  directly from the bastion. Inventory uses a verified SSH ProxyCommand
  through the master for Ansible; the existing master-to-agent SSH rule is
  reused. Jenkins itself connects directly to the agent over TCP/22. No
  security-group changes are made by Ansible.
- `administrator_cidr = "0.0.0.0/0"` is present in the checked-in development
  Terraform variables. Restrict it in Terraform before relying on public
  bastion SSH.
- NGINX Ingress defaults to a private ClusterIP with administrative
  `kubectl port-forward`; it will not create or use a public load balancer.

## Full ordered run

After you validate the prerequisites and resolve their blockers, the project
can run in the requested order with:

```bash
ansible-playbook playbooks/site.yml --ask-become-pass --ask-vault-pass
```

For production, run one playbook at a time and inspect the output at each
checkpoint. The site play does not bypass SSM, IAM, SSH, cluster-version, or
EFS preflight failures.

## Troubleshooting

- **SSM bootstrap is offline or unauthorized:** confirm the instance appears
  `Online` in Systems Manager, that its instance profile includes
  `AmazonSSMManagedInstanceCore`, and that the bastion role has the required
  scoped SSM actions. Inspect
  `aws ssm list-command-invocations --details --region eu-west-1`.
- **Ansible SSH fails:** confirm the Terraform private IP and instance ID
  match, `ANSIBLE_SSH_USER` is the AMI's actual username, and the managed
  private key exists on the bastion. Run `ansible managed_hosts -m ping -vv`
  and verify that the master's SSH path to the agent is permitted.
- **EKS access or add-on preflight fails:** check
  `aws sts get-caller-identity`, the live EKS version and endpoint reachability,
  the bastion EKS access entry, and the Terraform-exported EFS/VPC values.
  Correct IAM, EKS access, or network issues in their owning Terraform/IAM
  layer; Ansible intentionally does not repair them.
- **EFS PVC remains Pending or EFS pods fail:** inspect
  `kubectl -n ns-dental-store describe pvc`, `kubectl -n kube-system get pods`,
  and the EFS CSI controller logs. Confirm `AmazonEFSCSIDriverPolicy`,
  available EFS mount targets, and TCP/2049 from the EKS worker security group.
- **Jenkins fails to start or configure its agent:** inspect
  `systemctl status jenkins` and `journalctl -u jenkins`; verify the JCasC
  plugin/configuration, controller key ownership, known-hosts entry, and
  controller-to-agent TCP/22 path.
- **SonarQube is not healthy:** inspect `systemctl status sonarqube`,
  `journalctl -u sonarqube`, and `journalctl -u postgresql`; check
  `vm.max_map_count`, the PostgreSQL service/configuration, and the
  Vault-provided database password. Preserve the migration dump and old
  PostgreSQL volume for recovery.
- **Helm workloads are not ready:** inspect
  `kubectl -n <namespace> get pods,events` and the affected pod logs. For
  Grafana, confirm the encrypted `group_vars/monitoring/vault.yml` exists and
  that its password is at least 20 characters.
- **Argo CD cannot sync the bootstrap repository:** verify the configured
  repository URL, branch, and path. For a private repository, add credentials
  through the approved secret-management process rather than Ansible vars.
