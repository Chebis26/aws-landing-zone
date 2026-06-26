locals {
  scp_policies = {
    deny_root_account = {
      description = "Deny all root account actions"
      content = jsonencode({
        Version = "2012-10-17"
        Statement = [{
          Sid      = "DenyRootAccountActions"
          Effect   = "Deny"
          Action   = ["*"]
          Resource = ["*"]
          Condition = {
            StringLike = {
              "aws:PrincipalArn" = ["arn:aws:iam::*:root"]
            }
          }
        }]
      })
    }

    deny_regions = {
      description = "Restrict to approved AWS regions"
      content = jsonencode({
        Version = "2012-10-17"
        Statement = [{
          Sid    = "DenyNonApprovedRegions"
          Effect = "Deny"
          NotAction = [
            "a4b:*", "acm:*", "aws-marketplace-management:*",
            "aws-marketplace:*", "budgets:*", "ce:*", "chime:*",
            "cloudfront:*", "config:*", "cur:*", "directconnect:*",
            "ec2:DescribeRegions", "ec2:DescribeTransitGateways",
            "health:*", "iam:*", "importexport:*", "kms:*",
            "mobileanalytics:*", "organizations:*", "pricing:*",
            "route53:*", "route53domains:*", "s3:GetAccountPublic*",
            "s3:ListAllMyBuckets", "s3:PutAccountPublic*",
            "shield:*", "sts:*", "support:*", "trustedadvisor:*",
            "waf-regional:*", "waf:*", "wafv2:*"
          ]
          Resource = ["*"]
          Condition = {
            StringNotEquals = {
              "aws:RequestedRegion" = var.allowed_regions
            }
          }
        }]
      })
    }

    require_mfa = {
      description = "Require MFA for console access"
      content = jsonencode({
        Version = "2012-10-17"
        Statement = [{
          Sid    = "DenyWithoutMFA"
          Effect = "Deny"
          NotAction = [
            "iam:CreateVirtualMFADevice",
            "iam:EnableMFADevice",
            "iam:GetUser",
            "iam:ListMFADevices",
            "iam:ListVirtualMFADevices",
            "iam:ResyncMFADevice",
            "sts:GetSessionToken"
          ]
          Resource = ["*"]
          Condition = {
            BoolIfExists = {
              "aws:MultiFactorAuthPresent" = "false"
            }
          }
        }]
      })
    }

    deny_unencrypted_s3 = {
      description = "Deny creation of unencrypted S3 buckets"
      content = jsonencode({
        Version = "2012-10-17"
        Statement = [
          {
            Sid      = "DenyS3UnencryptedObjectUploads"
            Effect   = "Deny"
            Action   = ["s3:PutObject"]
            Resource = ["*"]
            Condition = {
              "Null" = {
                "s3:x-amz-server-side-encryption" = "true"
              }
            }
          },
          {
            Sid      = "DenyS3PublicACL"
            Effect   = "Deny"
            Action   = ["s3:PutBucketAcl", "s3:PutObjectAcl"]
            Resource = ["*"]
            Condition = {
              StringEquals = {
                "s3:x-amz-acl" = ["public-read", "public-read-write", "authenticated-read"]
              }
            }
          }
        ]
      })
    }

    require_tags = {
      description = "Require mandatory cost allocation tags"
      content = jsonencode({
        Version = "2012-10-17"
        Statement = [{
          Sid    = "RequireMandatoryTags"
          Effect = "Deny"
          Action = [
            "ec2:RunInstances", "rds:CreateDBInstance",
            "eks:CreateCluster", "ecs:CreateCluster",
            "lambda:CreateFunction", "s3:CreateBucket"
          ]
          Resource = ["*"]
          Condition = {
            "Null" = {
              "aws:RequestTag/Environment" = "true"
              "aws:RequestTag/Owner"       = "true"
              "aws:RequestTag/CostCenter"  = "true"
            }
          }
        }]
      })
    }
  }
}

resource "aws_organizations_policy" "policies" {
  for_each = local.scp_policies

  name        = each.key
  description = each.value.description
  content     = each.value.content
  type        = "SERVICE_CONTROL_POLICY"

  tags = {
    ManagedBy = "Terraform"
  }
}

resource "aws_organizations_policy_attachment" "root_deny_root_account" {
  policy_id = aws_organizations_policy.policies["deny_root_account"].id
  target_id = var.root_id
}

resource "aws_organizations_policy_attachment" "workloads_deny_regions" {
  policy_id = aws_organizations_policy.policies["deny_regions"].id
  target_id = var.workloads_ou_id
}

resource "aws_organizations_policy_attachment" "workloads_require_mfa" {
  policy_id = aws_organizations_policy.policies["require_mfa"].id
  target_id = var.workloads_ou_id
}

resource "aws_organizations_policy_attachment" "workloads_deny_unencrypted_s3" {
  policy_id = aws_organizations_policy.policies["deny_unencrypted_s3"].id
  target_id = var.workloads_ou_id
}

resource "aws_organizations_policy_attachment" "workloads_require_tags" {
  policy_id = aws_organizations_policy.policies["require_tags"].id
  target_id = var.workloads_ou_id
}
