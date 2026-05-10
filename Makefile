.PHONY: up down logs restart register-connector connector-status consume-topic ps consumer-setup consumer-run

up:
	docker compose up -d --build

down:
	docker compose down -v

logs:
	docker compose logs -f

restart:
	docker compose restart

ps:
	docker compose ps

# Register the Debezium MySQL connector (wait ~30s after `make up` for services to be ready)
register-connector:
	curl -s -X POST http://localhost:8083/connectors \
		-H "Content-Type: application/json" \
		-d @debezium-connector.json | jq .

connector-status:
	curl -s http://localhost:8083/connectors/mysql-connector/status | jq .

# Consume CDC events from the products table topic
consume-topic:
	docker exec debezium-kafka kafka-console-consumer \
		--bootstrap-server localhost:9092 \
		--topic dbserver1.inventory.products \
		--from-beginning

# Tail API logs only
api-logs:
	docker compose logs -f api

# Setup local venv and install kafka-python
consumer-setup:
	python3 -m venv venv
	venv/bin/pip install kafka-python

# Run the Python Kafka consumer
consumer-run:
	venv/bin/python consumer.py
