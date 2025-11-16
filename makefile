.PHONY: start setup build deploy test clean logs check-env check-resources help

start:
	@npm start

setup:
	@npm run setup

build:
	@npm run build

deploy:
	@npm run deploy

test:
	@npm test

test-connections:
	@npm run test:connections

logs:
	@docker compose logs -f localstack

logs-tail:
	@docker compose logs --tail=100 -f localstack

clean:
	@npm run clean

check-env:
	@bash scripts/check-env.sh

check-resources:
	@bash scripts/check-resources.sh

restart:
	@docker compose restart localstack
	@echo "⏳ Esperando a que LocalStack reinicie..."
	@sleep 5
	@make check-resources

help:
	@echo "Comandos disponibles:"
	@echo "  make start            - Inicia LocalStack y configura todo"
	@echo "  make setup            - Solo ejecuta setup (requiere LocalStack)"
	@echo "  make build            - Compila TypeScript"
	@echo "  make deploy           - Re-despliega Lambda"
	@echo "  make test             - Prueba WebSocket"
	@echo "  make test-connections - Muestra conexiones activas"
	@echo "  make logs             - Muestra logs en tiempo real"
	@echo "  make logs-tail        - Muestra últimas 100 líneas de logs"
	@echo "  make check-env        - Valida variables de entorno"
	@echo "  make check-resources  - Lista todos los recursos AWS"
	@echo "  make restart          - Reinicia LocalStack"
	@echo "  make clean            - Limpia todos los recursos"
