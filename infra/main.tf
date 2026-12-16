// The monitored server and its low-CPU alert.
//
// EC2 sends CPU readings to CloudWatch every 5 minutes. If the average stays
// under 3% for three readings in a row, the alarm goes off and SNS emails
// the support team.

locals {
  aws = {
    region           = var.region
    account_id       = var.account_id
    trusted_username = var.trusted_username
    profile          = "terraform-runner"
  }

  // Everything is named with this prefix. The runner role's IAM policies
  // only allow alarms and topics that start with it, so keep it on new ones.
  project = {
    prefix              = "aws-server-monitoring"
    name                = "aws-server-monitoring"
    tf_runner_role_name = "aws-server-monitoring-tf-runner"
  }

}

// Windows Server 2022 Base (Full Locale English, x86_64) provided by Amazon.
// The brief asked for 2012, but that's out of support, so 2022 is used instead.
// Amazon publishes a new build every month and most_recent picks the latest.
data "aws_ami" "windows_server" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["Windows_Server-2022-English-Full-Base-*"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }
}

// t3.micro is free-tier eligible in London. Windows is slow on 1 GiB of
// memory, but it only needs to run and report its CPU.
resource "aws_instance" "windows_server" {
  ami           = data.aws_ami.windows_server.id
  instance_type = "t3.micro"
}

// The topic the alarm publishes to.
resource "aws_sns_topic" "alerts" {
  name = "${local.project.prefix}-alerts"
}

// AWS emails a confirmation link to this address after apply. Nothing is
// delivered until someone clicks it.
resource "aws_sns_topic_subscription" "support_email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

// Goes off when average CPU is under 3% for 3 out of 3 five-minute periods
// (15 minutes in a row). With 1 out of 1, a single quiet reading would set it off.
resource "aws_cloudwatch_metric_alarm" "name" {
  alarm_name          = "${local.project.prefix}-low-cpu"
  alarm_description   = "CPU below 3% for three 5 minutes"
  namespace           = "AWS/EC2"
  metric_name         = "CPUUtilization"
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 3
  datapoints_to_alarm = 3
  threshold           = 3
  comparison_operator = "LessThanThreshold"
  dimensions          = { InstanceId = aws_instance.windows_server.id }
  alarm_actions       = [aws_sns_topic.alerts.arn]
}
