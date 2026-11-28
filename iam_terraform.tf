data "aws_iam_policy_document" "terraform_assume_role" {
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
      values   = local.github.oidc.terraform_trusted_repos
    }
  }
}

# Least-privilege permissions for terraform-role (bootstrap + wise-k8s Terraform).
# Replaces AdministratorAccess. Break-glass IAM user brad retains full access via KMS key policy.
data "aws_iam_policy_document" "terraform" {
  statement {
    sid       = "STSGetCallerIdentity"
    effect    = "Allow"
    actions   = ["sts:GetCallerIdentity"]
    resources = ["*"]
  }

  statement {
    sid    = "TerraformStateBucket"
    effect = "Allow"
    actions = [
      "s3:GetBucketLocation",
      "s3:ListBucket",
      "s3:ListBucketVersions",
      "s3:GetBucketVersioning",
      "s3:GetEncryptionConfiguration",
      "s3:GetBucketPublicAccessBlock",
      "s3:GetBucketOwnershipControls",
      "s3:GetBucketTagging",
      "s3:GetBucketPolicy",
      "s3:GetBucketAcl",
      "s3:GetBucketCORS",
      "s3:GetBucketWebsite",
      "s3:GetBucketLogging",
      "s3:GetLifecycleConfiguration",
      "s3:GetReplicationConfiguration",
      "s3:GetBucketObjectLockConfiguration",
      "s3:GetAccelerateConfiguration",
      "s3:GetBucketRequestPayment",
      "s3:GetBucketNotification",
      "s3:PutBucketVersioning",
      "s3:PutEncryptionConfiguration",
      "s3:PutBucketPublicAccessBlock",
      "s3:PutBucketOwnershipControls",
      "s3:PutBucketTagging",
    ]
    resources = ["arn:aws:s3:::${local.terraform_state_bucket}"]
  }

  statement {
    sid    = "TerraformStateObjects"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
      "s3:GetObjectVersion",
      "s3:DeleteObjectVersion",
    ]
    resources = ["arn:aws:s3:::${local.terraform_state_bucket}/*"]
  }

  statement {
    sid    = "IAMManagedRoles"
    effect = "Allow"
    actions = [
      "iam:GetRole",
      "iam:UpdateRole",
      "iam:UpdateAssumeRolePolicy",
      "iam:DeleteRole",
      "iam:PutRolePolicy",
      "iam:GetRolePolicy",
      "iam:DeleteRolePolicy",
      "iam:ListRolePolicies",
      "iam:ListAttachedRolePolicies",
      "iam:TagRole",
      "iam:UntagRole",
      "iam:ListRoleTags",
    ]
    resources = [
      for name in local.terraform_managed_roles :
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${name}"
    ]
  }

  statement {
    sid       = "IAMCreateManagedRoles"
    effect    = "Allow"
    actions   = ["iam:CreateRole"]
    resources = ["*"]
    condition {
      test     = "StringEquals"
      variable = "iam:RoleName"
      values   = local.terraform_managed_roles
    }
  }

  statement {
    sid    = "IAMTerraformRolePolicyAttachments"
    effect = "Allow"
    actions = [
      "iam:AttachRolePolicy",
      "iam:DetachRolePolicy",
    ]
    resources = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/terraform-role"]
  }

  statement {
    sid    = "IAMOIDCProvidersRead"
    effect = "Allow"
    actions = [
      "iam:GetOpenIDConnectProvider",
      "iam:ListOpenIDConnectProviders",
    ]
    resources = ["*"]
  }

  statement {
    sid    = "IAMOIDCProvidersMutate"
    effect = "Allow"
    actions = [
      "iam:UpdateOpenIDConnectProvider",
      "iam:DeleteOpenIDConnectProvider",
      "iam:TagOpenIDConnectProvider",
    ]
    resources = [
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:oidc-provider/token.actions.githubusercontent.com",
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:oidc-provider/${local.homelab_oidc_provider_host}",
    ]
  }

  statement {
    sid       = "IAMCreateOIDCProvider"
    effect    = "Allow"
    actions   = ["iam:CreateOpenIDConnectProvider"]
    resources = ["*"]
    condition {
      test     = "StringEquals"
      variable = "iam:OpenIDConnectProviderUrl"
      values = [
        "https://token.actions.githubusercontent.com",
        "https://${local.homelab_oidc_provider_host}",
      ]
    }
  }

  statement {
    sid    = "Route53DelegationSet"
    effect = "Allow"
    actions = [
      "route53:CreateReusableDelegationSet",
      "route53:DeleteReusableDelegationSet",
      "route53:GetReusableDelegationSet",
      "route53:ListReusableDelegationSets",
    ]
    resources = ["arn:aws:route53:::delegationset/${local.route53_delegation_set_id}"]
  }

  statement {
    sid    = "Route53HostedZones"
    effect = "Allow"
    actions = [
      "route53:GetHostedZone",
      "route53:DeleteHostedZone",
      "route53:ListHostedZones",
      "route53:ChangeTagsForResource",
      "route53:ListTagsForResource",
    ]
    resources = ["arn:aws:route53:::hostedzone/*"]
  }

  statement {
    sid       = "Route53CreateHostedZone"
    effect    = "Allow"
    actions   = ["route53:CreateHostedZone"]
    resources = ["*"]
    condition {
      test     = "StringEquals"
      variable = "route53:domainName"
      values   = [local.homelab_zone_name]
    }
  }

  statement {
    sid       = "KMSCreateKey"
    effect    = "Allow"
    actions   = ["kms:CreateKey", "kms:TagResource"]
    resources = ["*"]
  }

  statement {
    sid    = "KMSSopsKey"
    effect = "Allow"
    actions = [
      "kms:DescribeKey",
      "kms:GetKeyPolicy",
      "kms:PutKeyPolicy",
      "kms:EnableKeyRotation",
      "kms:DisableKeyRotation",
      "kms:ScheduleKeyDeletion",
      "kms:CancelKeyDeletion",
      "kms:TagResource",
      "kms:UntagResource",
      "kms:ListResourceTags",
      "kms:CreateAlias",
      "kms:UpdateAlias",
      "kms:DeleteAlias",
    ]
    resources = [
      aws_kms_key.sops.arn,
      "arn:aws:kms:${local.region}:${data.aws_caller_identity.current.account_id}:alias/sops",
    ]
  }

  # ListAliases does not support resource-level IAM; Terraform refresh always calls it on *.
  statement {
    sid       = "KMSListAliases"
    effect    = "Allow"
    actions   = ["kms:ListAliases"]
    resources = ["*"]
  }

  statement {
    sid    = "SSMParameters"
    effect = "Allow"
    actions = [
      "ssm:PutParameter",
      "ssm:DeleteParameter",
      "ssm:GetParameter",
      "ssm:GetParameters",
      "ssm:AddTagsToResource",
      "ssm:RemoveTagsFromResource",
      "ssm:ListTagsForResource",
    ]
    resources = [
      for name in local.terraform_ssm_parameter_names :
      "arn:aws:ssm:${local.region}:${data.aws_caller_identity.current.account_id}:parameter${name}"
    ]
  }

  # DescribeParameters does not support resource-level IAM; Terraform refresh always calls it on *.
  statement {
    sid       = "SSMDescribeParameters"
    effect    = "Allow"
    actions   = ["ssm:DescribeParameters"]
    resources = ["*"]
  }
}

resource "aws_iam_role" "terraform" {
  name               = "terraform-role"
  assume_role_policy = data.aws_iam_policy_document.terraform_assume_role.json
}

resource "aws_iam_role_policy" "terraform" {
  name   = "terraform-scoped"
  role   = aws_iam_role.terraform.id
  policy = data.aws_iam_policy_document.terraform.json
}
