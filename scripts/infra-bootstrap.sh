#!/bin/bash

set -e

echo "🚀 Iniciando bootstrap de infraestructura AWS..."

# Colores para logs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() {
  echo -e "${BLUE}ℹ ${1}${NC}"
}

log_success() {
  echo -e "${GREEN}✓ ${1}${NC}"
}

log_warning() {
  echo -e "${YELLOW}⚠ ${1}${NC}"
}

log_error() {
  echo -e "${RED}✗ ${1}${NC}"
}

# Función para esperar que un servicio esté listo
wait_for_service() {
  local service=$1
  local max_attempts=30
  local attempt=1

  log_info "Esperando a que $service esté disponible..."

  while [ $attempt -le $max_attempts ]; do
    if awslocal $service help >/dev/null 2>&1; then
      log_success "$service está listo"
      return 0
    fi
    sleep 1
    attempt=$((attempt + 1))
  done

  log_error "$service no está disponible después de $max_attempts intentos"
  return 1
}

# Verificar que los servicios estén listos
log_info "Verificando disponibilidad de servicios AWS..."
wait_for_service dynamodb
wait_for_service lambda
wait_for_service apigatewayv2
wait_for_service s3
wait_for_service sqs

# 1. Crear tabla DynamoDB para conexiones WebSocket
log_info "Creando tabla DynamoDB: ${AWS_TABLE_NAME}"
awslocal dynamodb create-table \
  --table-name ${AWS_TABLE_NAME} \
  --attribute-definitions \
    AttributeName=connectionId,AttributeType=S \
  --key-schema \
    AttributeName=connectionId,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region ${AWS_REGION} >/dev/null 2>&1 || log_warning "Tabla ${AWS_TABLE_NAME} ya existe"

log_success "Tabla DynamoDB configurada: ${AWS_TABLE_NAME}"

# 2. Crear tabla DynamoDB para incidentes (opcional)
if [ ! -z "${AWS_TABLE_INCIDENTS}" ]; then
  log_info "Creando tabla DynamoDB: ${AWS_TABLE_INCIDENTS}"
  awslocal dynamodb create-table \
    --table-name ${AWS_TABLE_INCIDENTS} \
    --attribute-definitions \
      AttributeName=incidentId,AttributeType=S \
      AttributeName=timestamp,AttributeType=N \
    --key-schema \
      AttributeName=incidentId,KeyType=HASH \
      AttributeName=timestamp,KeyType=RANGE \
    --billing-mode PAY_PER_REQUEST \
    --global-secondary-indexes \
      "[{
        \"IndexName\": \"TimestampIndex\",
        \"KeySchema\": [{\"AttributeName\":\"timestamp\",\"KeyType\":\"HASH\"}],
        \"Projection\": {\"ProjectionType\":\"ALL\"}
      }]" \
    --region ${AWS_REGION} >/dev/null 2>&1 || log_warning "Tabla ${AWS_TABLE_INCIDENTS} ya existe"

  log_success "Tabla DynamoDB configurada: ${AWS_TABLE_INCIDENTS}"
fi

# 3. Crear bucket S3 para reportes (opcional)
if [ ! -z "${AWS_S3_BUCKET_REPORTS}" ]; then
  log_info "Creando bucket S3: ${AWS_S3_BUCKET_REPORTS}"
  awslocal s3 mb s3://${AWS_S3_BUCKET_REPORTS} \
    --region ${AWS_REGION} >/dev/null 2>&1 || log_warning "Bucket ${AWS_S3_BUCKET_REPORTS} ya existe"

  log_success "Bucket S3 configurado: ${AWS_S3_BUCKET_REPORTS}"
fi

# 4. Crear cola SQS para alertas (opcional)
if [ ! -z "${AWS_SQS_QUEUE_ALERTS}" ]; then
  log_info "Creando cola SQS: ${AWS_SQS_QUEUE_ALERTS}"
  awslocal sqs create-queue \
    --queue-name ${AWS_SQS_QUEUE_ALERTS} \
    --region ${AWS_REGION} >/dev/null 2>&1 || log_warning "Cola ${AWS_SQS_QUEUE_ALERTS} ya existe"

  log_success "Cola SQS configurada: ${AWS_SQS_QUEUE_ALERTS}"
fi

# 5. Crear rol IAM para Lambda
log_info "Creando rol IAM para Lambda"
ROLE_ARN=$(awslocal iam create-role \
  --role-name lambda-websocket-role \
  --assume-role-policy-document '{
    "Version": "2012-10-17",
    "Statement": [{
      "Effect": "Allow",
      "Principal": {"Service": "lambda.amazonaws.com"},
      "Action": "sts:AssumeRole"
    }]
  }' \
  --query 'Role.Arn' \
  --output text 2>/dev/null || \
  awslocal iam get-role \
    --role-name lambda-websocket-role \
    --query 'Role.Arn' \
    --output text)

# Adjuntar políticas necesarias
awslocal iam attach-role-policy \
  --role-name lambda-websocket-role \
  --policy-arn arn:aws:iam::aws:policy/AmazonDynamoDBFullAccess >/dev/null 2>&1 || true

awslocal iam attach-role-policy \
  --role-name lambda-websocket-role \
  --policy-arn arn:aws:iam::aws:policy/AWSLambdaBasicExecutionRole >/dev/null 2>&1 || true

awslocal iam attach-role-policy \
  --role-name lambda-websocket-role \
  --policy-arn arn:aws:iam::aws:policy/AmazonS3FullAccess >/dev/null 2>&1 || true

awslocal iam attach-role-policy \
  --role-name lambda-websocket-role \
  --policy-arn arn:aws:iam::aws:policy/AmazonSQSFullAccess >/dev/null 2>&1 || true

log_success "Rol IAM configurado"

# Marcar bootstrap como completo
touch /var/lib/localstack/.bootstrap-complete

log_success "Bootstrap de infraestructura completado ✨"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Recursos creados:"
echo "  • DynamoDB: ${AWS_TABLE_NAME}"
[ ! -z "${AWS_TABLE_INCIDENTS}" ] && echo "  • DynamoDB: ${AWS_TABLE_INCIDENTS}"
[ ! -z "${AWS_S3_BUCKET_REPORTS}" ] && echo "  • S3: ${AWS_S3_BUCKET_REPORTS}"
[ ! -z "${AWS_SQS_QUEUE_ALERTS}" ] && echo "  • SQS: ${AWS_SQS_QUEUE_ALERTS}"
echo "  • IAM Role: lambda-websocket-role"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
