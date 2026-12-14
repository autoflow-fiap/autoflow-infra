locals {
  service_queues = {
    execution_commands       = "execution-commands"
    billing_commands         = "billing-commands"
    atendimento_events       = "atendimento-events"
    billing_execution_facts  = "billing-execution-facts"
  }
}

resource "aws_sqs_queue" "dlq" {
  for_each                  = local.service_queues
  name                      = "${each.value}-dlq"
  message_retention_seconds = 1209600
  sqs_managed_sse_enabled   = true
  tags = {
    Project = var.project_name
  }
}

resource "aws_sqs_queue" "commands" {
  for_each                   = local.service_queues
  name                       = each.value
  visibility_timeout_seconds = 60
  message_retention_seconds  = 345600
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.dlq[each.key].arn
    maxReceiveCount     = 5
  })
  sqs_managed_sse_enabled = true
  tags = {
    Project = var.project_name
  }
}

resource "aws_cloudwatch_metric_alarm" "dlq_messages" {
  for_each            = local.service_queues
  alarm_name          = "${each.value}-dlq-messages"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "ApproximateNumberOfMessagesVisible"
  namespace           = "AWS/SQS"
  period              = 300
  statistic           = "Maximum"
  threshold           = 0
  alarm_description   = "Mensagens retidas na DLQ ${each.value}-dlq"
  dimensions = {
    QueueName = aws_sqs_queue.dlq[each.key].name
  }
  treat_missing_data = "notBreaching"
}

output "autoflow_sqs_queue_urls" {
  value = { for key, queue in aws_sqs_queue.commands : key => queue.url }
}

output "autoflow_sqs_dlq_urls" {
  value = { for key, queue in aws_sqs_queue.dlq : key => queue.url }
}
