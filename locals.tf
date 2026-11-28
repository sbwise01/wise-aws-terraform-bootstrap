locals {
  region = "us-east-2"
  # Terraform CI role scope — keep in sync with IRSA roles in wise-k8s/iac/terraform.
  terraform_state_bucket     = "brad-tf-state"
  route53_delegation_set_id  = "N01520513SWFAR055EX7G"
  homelab_zone_name          = "home.bradandmarsha.com"
  homelab_oidc_provider_host = "oidc.${local.homelab_zone_name}"
  terraform_managed_roles = [
    "terraform-role",
    "dockerhub-role",
    "route53-ddns",
    "external-dns",
    "cert-manager",
    "flux-sops",
    "dockerhub-image-retention",
  ]
  terraform_ssm_parameter_names = [
    "/infracost/api/token",
    "/dockerhub/api/username",
    "/dockerhub/api/token",
  ]
  github = {
    oidc = {
      thumbprint_list = ["6938fd4d98bba010e4b1f1b56cb8e9b3a7e3a5f8"]
      # sbwise01 GitHub owner ID — immutable OIDC sub: repo:OWNER@OWNER_ID/REPO@REPO_ID:ref:...
      owner_id = "12677705"
      terraform_trusted_repos = [
        "repo:sbwise01/wise-aws-terraform-bootstrap:*",
        "repo:sbwise01/wise-k8s:*",
      ]
      dockerhub_trusted_repo_ids = {
        a-cruet                   = "1298556706"
        wise-home-index           = "1254470629"
        pms-docker                = "1289142801"
        route53-ddns              = "1274760142"
        dockerhub-image-retention = "1307147212"
        github-runners            = "1475960539"
      }
    }
  }
  dockerhub_trusted_repos = [
    for name, id in local.github.oidc.dockerhub_trusted_repo_ids :
    "repo:sbwise01@${local.github.oidc.owner_id}/${name}@${id}:*"
  ]
}
