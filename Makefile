.PHONY: up down status logs

up:
	docker compose up -d
	@echo "Waiting for LocalStack..."
	@until curl -sf localhost:4566/_localstack/health >/dev/null; do sleep 2; done
	@echo "LocalStack is ready"

down:
	docker compose down

status:
	docker compose ps

logs:
	docker compose logs -f localstack

.PHONY: policy-test
policy-test:
	docker run --rm -v "$$PWD":/project -w /project openpolicyagent/conftest:v0.56.0 verify --policy policies

.PHONY: drift
drift:
	./scripts/drift-check.sh

.PHONY: state-backup
state-backup:
	./scripts/state-backup.sh

.PHONY: secret-scan
secret-scan:
	./scripts/secret-scan.sh
