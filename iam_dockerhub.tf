data "aws_iam_policy_document" "dockerhub_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = local.github.oidc.dockerhub_trusted_repos
    }
  }
}

resource "aws_iam_role" "dockerhub" {
  name               = "dockerhub-role"
  assume_role_policy = data.aws_iam_policy_document.dockerhub_assume_role.json
}

data "aws_iam_policy_document" "dockerhub_policy" {
  statement {
    effect  = "Allow"
    actions = ["ssm:GetParameter"]
    resources = [
      aws_ssm_parameter.dockerhub_username.arn,
      aws_ssm_parameter.dockerhub_token.arn
    ]
  }
}

resource "aws_iam_role_policy" "dockerhub_policy" {
  name   = "dockerhub-policy"
  role   = aws_iam_role.dockerhub.name
  policy = data.aws_iam_policy_document.dockerhub_policy.json
}
