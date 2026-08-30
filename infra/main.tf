terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

resource "aws_sqs_queue" "this" {
  name = "lab-devportal-y-events"

  tags = {
    environment = "develop"
    managed_by  = "backstage-scaffolder-teste"
  }
}

# Permite que o bucket "lab-devportal-y" (criado num repositório
# separado, pelo mesmo template) publique eventos nesta fila. É a
# dependência real entre os dois recursos: o ARN do bucket é conhecido de
# antemão (vem do nome escolhido no formulário), então essa política não
# depende do outro repositório já ter sido aplicado — evita uma corrida
# entre as duas pipelines, que disparam de forma independente.
data "aws_iam_policy_document" "this" {
  statement {
    sid     = "AllowS3BucketSendMessage"
    effect  = "Allow"
    actions = ["sqs:SendMessage"]

    principals {
      type        = "Service"
      identifiers = ["s3.amazonaws.com"]
    }

    resources = [aws_sqs_queue.this.arn]

    condition {
      test     = "ArnEquals"
      variable = "aws:SourceArn"
      values   = ["arn:aws:s3:::lab-devportal-y"]
    }
  }
}

resource "aws_sqs_queue_policy" "this" {
  queue_url = aws_sqs_queue.this.id
  policy    = data.aws_iam_policy_document.this.json
}
