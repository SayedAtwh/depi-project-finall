# Dental Store AWS Terraform

This configuration provisions the AWS infrastructure described for the Dental Store project.

## Local validation

```powershell
cd terraform
terraform fmt -recursive
terraform init -backend=false
terraform validate
```

## AWS deployment plan

Set valid AWS credentials and run:

```powershell
terraform plan `
  -input=false `
  -var-file="./environments/dev/terraform.tfvars" `
  -out="./dental-store.tfplan"
```

Do not run `terraform apply` unless the plan is reviewed and deployment is explicitly approved.

## Cost considerations

The configuration uses:

- one NAT Gateway
- four EC2 instances
- one EKS cluster
- two initial EKS worker nodes
- one EFS filesystem
- two ECR repositories

The NAT Gateway, EKS control plane, EC2 instances, EKS worker nodes, EFS data usage, and data transfer are the primary recurring costs.

## AWS Load Balancer Controller

Terraform creates the EKS OIDC provider and the controller IRSA IAM role. After private cluster connectivity is available, install the controller using Helm:

```bash
helm repo add eks https://aws.github.io/eks-charts
helm repo update

helm upgrade --install aws-load-balancer-controller eks/aws-load-balancer-controller \
  -n kube-system \
  --set clusterName=dental-store-dev \
  --set serviceAccount.create=true \
  --set serviceAccount.name=aws-load-balancer-controller \
  --set serviceAccount.annotations."eks\.amazonaws\.com/role-arn"=<CONTROLLER_ROLE_ARN>
```
