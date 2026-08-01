locals {
  region = "us-east-2"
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
      }
      dockerhub_trusted_repos = [
        for name, id in local.github.oidc.dockerhub_trusted_repo_ids :
        "repo:sbwise01@${local.github.oidc.owner_id}/${name}@${id}:*"
      ]
    }
  }
}
