# wise-aws-terraform-bootstrap

> Bootstrap AWS account resources required to do Terraform management.

This repository provisions the foundational AWS resources that everything else
depends on: remote state storage, the CI/CD identity used by GitHub Actions,
DNS delegation, and secret encryption.

## Managed Resources

| Resource | Terraform | Purpose |
| --- | --- | --- |
| S3 bucket (versioned) | `aws_s3_bucket.state` | Stores Terraform remote state |
| IAM role | `aws_iam_role.terraform` | Assumed by GitHub Actions (via OIDC) for Terraform runs; scoped inline policy (not AdministratorAccess) |
| GitHub OIDC provider | `aws_iam_openid_connect_provider.github` | Trust anchor that lets workflows assume the IAM role |
| Route53 delegation set | `aws_route53_delegation_set.main` | Locks down a stable set of nameservers |
| KMS key (`alias/sops`) | `aws_kms_key.sops` | Encrypts/decrypts secrets via SOPS |
| SSM parameter | `aws_ssm_parameter.infracost_api_token` | Stores the [Infracost API](https://www.infracost.io/docs/infracost_cloud/api/) token |

## Terraform role scope

`terraform-role` uses an inline **`terraform-scoped`** policy (see `iam_terraform.tf`), not `AdministratorAccess`. It is limited to:

- S3 state bucket `brad-tf-state` (bucket metadata reads Terraform uses on `aws_s3_bucket` refresh, plus the Put* APIs for versioning/encryption/public access/ownership/tags)
- IAM roles listed in `local.terraform_managed_roles` (bootstrap + wise-k8s IRSA roles)
- GitHub + homelab OIDC providers
- Route53 delegation set and `home.bradandmarsha.com` hosted zone
- KMS key `alias/sops`, plus account-level `kms:ListAliases` (required by the ListAliases API)
- SSM parameters under `/infracost/` and `/dockerhub/`, plus account-level `ssm:DescribeParameters` (required by the DescribeParameters API)

When adding a new IRSA role in `wise-k8s/iac/terraform`, add the role name to `terraform_managed_roles` in `locals.tf`.

Break-glass: IAM user `brad` retains full access via the KMS key policy and can fix a mis-scoped terraform apply.

## CI/CD

| Workflow | Trigger | Action |
| --- | --- | --- |
| `terraform-plan.yml` | Pull request to `main` | Runs `terraform plan` and comments the result (plus Infracost) on the PR |
| `terraform-apply.yml` | Push to `main` | Plans, then applies on change; comments results to the originating PR |
