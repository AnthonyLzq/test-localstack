#!/bin/bash

if [ ! -f .env ]; then
  echo "Error: .env no encontrado"
  exit 1
fi

source .env

echo "Conexiones activas en DynamoDB:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

awslocal dynamodb scan \
  --table-name $AWS_TABLE_NAME \
  --endpoint-url $LOCALSTACK_ENDPOINT \
  --output table
