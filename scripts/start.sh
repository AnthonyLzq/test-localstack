#!/bin/bash

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}🐳 Iniciando stack completo...${NC}\n"

# Verificar .env
if [ ! -f .env ]; then
  echo "Creando .env desde .env.example..."
  cp .env.example .env
  echo -e "${YELLOW}⚠ Revisa y ajusta .env si es necesario${NC}\n"
fi

# Verificar que el script de bootstrap existe
if [ ! -f scripts/infra-bootstrap.sh ]; then
  echo -e "${RED}Error: scripts/infra-bootstrap.sh no encontrado${NC}"
  exit 1
fi

# Hacer ejecutable el script de bootstrap
chmod +x scripts/infra-bootstrap.sh

# Iniciar LocalStack con docker compose
echo -e "${BLUE}Iniciando LocalStack...${NC}"
docker compose up -d

# Esperar a que el healthcheck pase y el bootstrap se complete
echo -e "${YELLOW}⏳ Esperando a que LocalStack esté completamente listo...${NC}"
echo -e "${YELLOW}   (Esto incluye la inicialización automática de infraestructura)${NC}\n"

until docker compose ps localstack | grep -q "healthy"; do
  echo "Esperando healthcheck y bootstrap automático..."
  sleep 3
done

echo -e "${GREEN}✓ LocalStack listo con infraestructura base inicializada${NC}\n"

# Instalar dependencias si es necesario
if [ ! -d "node_modules" ]; then
  echo -e "${BLUE}📦 Instalando dependencias...${NC}"
  npm install
fi

# Setup de Lambda y API Gateway
chmod +x scripts/setup-localstack.sh
./scripts/setup-localstack.sh

echo -e "\n${GREEN}✅ Todo listo!${NC}\n"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Comandos disponibles:"
echo "  npm test              - Probar WebSocket"
echo "  npm run logs          - Ver logs de LocalStack"
echo "  npm run test:connections - Ver conexiones activas"
echo "  make check-resources  - Ver todos los recursos"
echo "  npm run clean         - Limpiar todo"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
