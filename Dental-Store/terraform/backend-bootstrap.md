# S3 remote state bootstrap

Before enabling the S3 backend for this project, create these bootstrap resources:

1. An S3 bucket with a unique name.
2. Bucket versioning enabled.
3. Server-side encryption enabled.
4. Public access blocked.
5. Native S3 lockfile support enabled for Terraform 1.6+.

After copying `backend.tf.example` to `backend.tf`, initialize from `terraform/` with:

```powershell
terraform init `
  -backend-config="backend.hcl.example" `
  -reconfigure
```

Do not run `terraform apply` until the backend, AWS credentials, and deployment plan are explicitly approved.
