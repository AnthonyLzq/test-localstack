#!/bin/bash

RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${YELLOW}🧹 Limpiando recursos...${NC}\n"

docker-compose down
rm -rf dist
rm -rf localstack-data
rm -f dist/lambda/function.zip

echo -e "${RED}✓ Limpieza completada${NC}"
