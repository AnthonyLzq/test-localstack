#!/bin/bash

source .env

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}📊 Estado de Recursos AWS en LocalStack${NC}\n"

# DynamoDB Tables
echo -e "${BLUE}━━━ DynamoDB Tables ━━━${NC}"
awslocal dynamodb list-tables --output table

# Lambda Functions
echo -e "\n${BLUE}━━━ Lambda Functions ━━━${NC}"
awslocal lambda list-functions \
  --query 'Functions[*].[FunctionName,Runtime,LastModified]' \
  --output table

# API Gateway
echo -e "\n${BLUE}━━━ API Gateway WebSocket APIs ━━━${NC}"
awslocal apigatewayv2 get-apis \
  --query 'Items[*].[Name,ApiId,ProtocolType]' \
  --output table

# S3 Buckets
echo -e "\n${BLUE}━━━ S3 Buckets ━━━${NC}"
awslocal s3 ls

# SQS Queues
echo -e "\n${BLUE}━━━ SQS Queues ━━━${NC}"
awslocal sqs list-queues --output table

# IAM Roles
echo -e "\n${BLUE}━━━ IAM Roles ━━━${NC}"
awslocal iam list-roles \
  --query 'Roles[*].[RoleName,CreateDate]' \
  --output table

echo ""
