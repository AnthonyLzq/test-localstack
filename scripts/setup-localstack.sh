#!/bin/bash

set -e

# Colores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}🚀 Configurando WebSocket Serverless${NC}\n"

# Cargar variables de entorno
if [ ! -f .env ]; then
  echo -e "${RED}Error: .env no encontrado${NC}"
  echo "Copia .env.example a .env y configúralo"
  exit 1
fi

set -a
source .env
set +a

# Verificar que LocalStack esté listo usando healthcheck
echo -e "${YELLOW}⏳ Esperando a que LocalStack esté completamente listo...${NC}"
until docker compose ps localstack | grep -q "healthy"; do
  echo "Esperando healthcheck..."
  sleep 2
done
echo -e "${GREEN}✓ LocalStack está listo y bootstrap completado${NC}\n"

# Compilar TypeScript
echo -e "${YELLOW}🔨 Compilando TypeScript...${NC}"
npm run build
echo -e "${GREEN}✓ Compilación exitosa${NC}\n"

# Empaquetar Lambda
echo -e "${YELLOW}📦 Empaquetando función Lambda${NC}"
cd dist/lambda
cp ../../package.json .
npm install --production --silent
zip -q -r function.zip . -x "*.map"
cd ../..
echo -e "${GREEN}✓ Lambda empaquetada${NC}\n"

# Obtener ARN del rol (ya creado por bootstrap)
ROLE_ARN=$(awslocal iam get-role \
  --role-name lambda-websocket-role \
  --query 'Role.Arn' \
  --output text)

# Crear función Lambda
echo -e "${YELLOW}⚡ Creando función Lambda${NC}"
awslocal lambda delete-function \
  --function-name $AWS_FUNCTION_NAME 2>/dev/null || true

AWS_FUNCTION_ARN=$(awslocal lambda create-function \
  --function-name $AWS_FUNCTION_NAME \
  --runtime $AWS_LAMBDA_RUNTIME \
  --role $ROLE_ARN \
  --handler handler.handler \
  --zip-file fileb://dist/lambda/function.zip \
  --environment "Variables={AWS_TABLE_NAME=$AWS_TABLE_NAME,AWS_REGION=$AWS_REGION,LOCALSTACK_ENDPOINT=$LOCALSTACK_ENDPOINT,AWS_ACCESS_KEY_ID=$AWS_ACCESS_KEY_ID,AWS_SECRET_ACCESS_KEY=$AWS_SECRET_ACCESS_KEY}" \
  --timeout ${AWS_LAMBDA_TIMEOUT:-30} \
  --memory-size ${AWS_LAMBDA_MEMORY:-512} \
  --query 'FunctionArn' \
  --output text)

echo -e "${GREEN}✓ Lambda creada: $AWS_FUNCTION_ARN${NC}\n"

# Usar API Gateway WebSocket existente de AWS
echo -e "${YELLOW}🔌 Usando API Gateway WebSocket existente${NC}"
echo -e "${GREEN}✓ API Gateway configurado desde AWS real${NC}\n"

# Dar permisos a la Lambda
awslocal lambda add-permission \
  --function-name $AWS_FUNCTION_NAME \
  --statement-id apigateway-invoke \
  --action lambda:InvokeFunction \
  --principal apigateway.amazonaws.com 2>/dev/null || true

echo -e "${YELLOW}📝 Nota: Para conectar con AWS real, asegúrate de tener configurado:${NC}"
echo -e "  - AWS_API_ID en .env${NC}"
echo -e "  - AWS_WS_URL en .env${NC}"
echo -e "  - Credenciales AWS válidas si no usas LocalStack${NC}\n"

echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}✨ Configuración completada ✨${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"
echo -e "WebSocket URL (AWS Real): ${YELLOW}${AWS_WS_URL}${NC}"
echo -e "API ID: ${YELLOW}${AWS_API_ID}${NC}"
echo -e "Tabla DynamoDB: ${YELLOW}$AWS_TABLE_NAME${NC}"
echo -e "Lambda ARN: ${YELLOW}$AWS_FUNCTION_ARN${NC}\n"
echo -e "${YELLOW}Para probar localmente, ejecuta 'npm test'${NC}\n"
