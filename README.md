# Debezium CDC Tutorial

Observe Change Data Capture (CDC) in action: every INSERT/UPDATE/DELETE on a MySQL table gets streamed as a Kafka message in real time.

## Stack

| Service | Port | Purpose |
|---|---|---|
| MySQL | 3306 | Source database |
| Zookeeper | 2181 | Kafka coordination |
| Kafka | 9092 | Event streaming |
| Kafka Connect | 8083 | Runs Debezium connector |
| FastAPI | 8000 | REST API to trigger DB changes |

## Quickstart

### 1. Start all services

```bash
make up
```

Wait ~30 seconds for Kafka Connect to be ready.

### 2. Register the Debezium MySQL connector

```bash
make register-connector
```

This tells Debezium to start tailing MySQL's binlog for the `inventory` database.

Verify it's running:

```bash
make connector-status
# "state": "RUNNING" means it's working
```

### 3. Start the Kafka consumer (Terminal 1)

```bash
make consumer-setup   # one-time: creates venv + installs kafka-python
make consumer-run     # start listening for CDC events
```

You'll see:
```
Listening on topic: dbserver1.inventory.products
```

### 4. Trigger CRUD operations (Terminal 2)

Run all operations against a product by ID:

```bash
./crud.sh <id>
# example: ./crud.sh 1
```

Or run individual curl commands:

```bash
# List all products
curl -s http://localhost:8000/products

# Create
curl -s -X POST http://localhost:8000/products \
  -H "Content-Type: application/json" \
  -d '{"name":"My Product","description":"A test product","price":19.99,"stock":100}'

# Get by ID
curl -s http://localhost:8000/products/1

# Update
curl -s -X PUT http://localhost:8000/products/1 \
  -H "Content-Type: application/json" \
  -d '{"price":14.99,"stock":80}'

# Delete
curl -s -X DELETE http://localhost:8000/products/1
```

### 5. Observe CDC events in Terminal 1

Each database change appears immediately:

```
[CREATE]
  after:  id=6 name='My Product' price=19.99 stock=100

[UPDATE]
  before: id=6 name='My Product' price=19.99 stock=100
  after:  id=6 name='My Product' price=14.99 stock=80

[DELETE]
  before: id=6 name='My Product' price=14.99 stock=80
```

## How it works

```
curl → FastAPI → MySQL (writes row)
                    ↓
              MySQL binlog (Debezium tails this)
                    ↓
                 Kafka topic: dbserver1.inventory.products
                    ↓
              consumer.py (prints CDC event)
```

Debezium connects to MySQL as a replica and reads the binary log — the same file MySQL uses for replication. It never queries the table directly, so there is zero impact on the database.

Each Kafka message contains:
- `op` — operation type: `c` (create), `u` (update), `d` (delete), `r` (snapshot)
- `before` — row state before the change (null for INSERT)
- `after` — row state after the change (null for DELETE)

## Notes

- The consumer uses `auto_offset_reset="latest"` — it only shows events that happen after it starts. Change to `"earliest"` to replay all events from the beginning.
- When a row is deleted, Debezium emits a tombstone message (null value, same key) after the DELETE event. This is used by Kafka's log compaction to eventually remove the key. The consumer skips tombstones automatically.
- The `price` field is stored as `DECIMAL` in MySQL. Debezium encodes it as base64 bytes in the Kafka message — `consumer.py` decodes this back to a readable number.

## Teardown

```bash
make down   # stops all containers and removes volumes
```
