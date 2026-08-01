locals {
  region = "us-east-2"
  github = {
    oidc = {
      thumbprint_list = ["6938fd4d98bba010e4b1f1b56cb8e9b3a7e3a5f8"]
      terraform_trusted_repos = [
        "repo:sbwise01/wise-aws-terraform-bootstrap:*",
        "repo:sbwise01/wise-k8s:*",
      ]
      dockerhub_trusted_repos = [
        "repo:sbwise01/a-cruet:*",
        "repo:sbwise01/wise-home-index:*",
        "repo:sbwise01/pms-docker:*",
        "repo:sbwise01/route53-ddns:*",
        "repo:sbwise01/dockerhub-image-retention:*",
      ]
    }
  }
}
