// The role Terraform runs as, and what it's allowed to do.
//
// One IAM user is trusted to assume the role. The role can only manage EC2,
// the project's CloudWatch alarms and the project's SNS topics, and nothing
// else in the account.

// Look up the trusted user so its ARN can go in the trust policy.
data "aws_iam_user" "trusted_user_arn" {
  user_name = local.aws.trusted_username
}

resource "aws_iam_role" "terraform_runner" {
  name               = local.project.tf_runner_role_name
  assume_role_policy = data.aws_iam_policy_document.trust_policy.json
}

// One inline policy per service, so each one is easy to find in the console.
resource "aws_iam_role_policy" "terraform_runner" {
  for_each = {
    ec2        = data.aws_iam_policy_document.ec2
    cloudwatch = data.aws_iam_policy_document.cloudwatch
    sns        = data.aws_iam_policy_document.sns_topics
  }
  name   = "${local.project.prefix}-${each.key}"
  role   = aws_iam_role.terraform_runner.id
  policy = each.value.json
}

// Who can assume the role: only the trusted user.
data "aws_iam_policy_document" "trust_policy" {
  statement {
    sid     = "TrustPolicy"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "AWS"
      identifiers = [data.aws_iam_user.trusted_user_arn.arn]
    }
  }
}

data "aws_iam_policy_document" "ec2" {
  // Describe calls don't support resource-level permissions
  statement {
    sid       = "EC2Read"
    effect    = "Allow"
    actions   = ["ec2:Describe*"]
    resources = ["*"]
  }

  // Manage instances and security groups, only in the project's region
  statement {
    sid    = "EC2Manage"
    effect = "Allow"
    actions = [
      "ec2:RunInstances",
      "ec2:StartInstances",
      "ec2:StopInstances",
      "ec2:RebootInstances",
      "ec2:TerminateInstances",
      "ec2:ModifyInstanceAttribute",
      "ec2:MonitorInstances",
      "ec2:UnmonitorInstances",
      "ec2:CreateSecurityGroup",
      "ec2:DeleteSecurityGroup",
      "ec2:AuthorizeSecurityGroupIngress",
      "ec2:AuthorizeSecurityGroupEgress",
      "ec2:RevokeSecurityGroupIngress",
      "ec2:RevokeSecurityGroupEgress",
      "ec2:CreateTags",
      "ec2:DeleteTags"
    ]
    resources = ["*"]
    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = [local.aws.region]
    }
  }
}

data "aws_iam_policy_document" "cloudwatch" {
  // Reading alarms and metrics doesn't change anything, so it's allowed everywhere
  statement {
    sid    = "CloudWatchRead"
    effect = "Allow"
    actions = [
      "cloudwatch:DescribeAlarms",
      "cloudwatch:GetMetricData",
      "cloudwatch:GetMetricStatistics",
      "cloudwatch:ListMetrics"
    ]
    resources = ["*"]
  }

  // Manage only the project's alarms
  statement {
    sid    = "CloudWatchManageAlarms"
    effect = "Allow"
    actions = [
      "cloudwatch:PutMetricAlarm",
      "cloudwatch:DeleteAlarms",
      "cloudwatch:SetAlarmState",
      "cloudwatch:EnableAlarmActions",
      "cloudwatch:DisableAlarmActions",
      "cloudwatch:ListTagsForResource",
      "cloudwatch:TagResource",
      "cloudwatch:UntagResource"
    ]
    resources = [
      "arn:aws:cloudwatch:${local.aws.region}:${local.aws.account_id}:alarm:${local.project.prefix}-*"
    ]
  }
}

data "aws_iam_policy_document" "sns_topics" {
  // ListTopics can't be limited to certain topics
  statement {
    sid       = "SNSList"
    effect    = "Allow"
    actions   = ["sns:ListTopics"]
    resources = ["*"]
  }

  // Manage only the project's topics and their subscriptions
  statement {
    sid    = "SNSManageTopics"
    effect = "Allow"
    actions = [
      "sns:CreateTopic",
      "sns:DeleteTopic",
      "sns:GetTopicAttributes",
      "sns:SetTopicAttributes",
      "sns:ListSubscriptionsByTopic",
      "sns:Subscribe",
      "sns:Unsubscribe",
      "sns:GetSubscriptionAttributes",
      "sns:SetSubscriptionAttributes",
      "sns:ListTagsForResource",
      "sns:TagResource",
      "sns:UntagResource"
    ]
    resources = [
      "arn:aws:sns:${local.aws.region}:${local.aws.account_id}:${local.project.prefix}-*"
    ]
  }
}