from kafka import KafkaConsumer
import json
import base64
from decimal import Decimal

TOPIC = "dbserver1.inventory.products"
BOOTSTRAP_SERVERS = "localhost:9092"

OP_LABELS = {
    "r": "SNAPSHOT",
    "c": "CREATE",
    "u": "UPDATE",
    "d": "DELETE",
}


def decode_decimal(value, scale=2) -> str:
    # Debezium encodes DECIMAL as base64 bytes
    if isinstance(value, str):
        raw = base64.b64decode(value)
        num = int.from_bytes(raw, byteorder="big", signed=True)
        return str(Decimal(num) / (10**scale))
    return str(value)


def fmt_row(row: dict) -> str:
    if not row:
        return "null"
    price = decode_decimal(row["price"])
    return f"id={row['id']} name={row['name']!r} price={price} stock={row['stock']}"


consumer = KafkaConsumer(
    TOPIC,
    bootstrap_servers=BOOTSTRAP_SERVERS,
    auto_offset_reset="latest",
    value_deserializer=lambda b: json.loads(b.decode("utf-8")) if b else None,
)

print(f"Listening on topic: {TOPIC}\n")

for message in consumer:
    # skip tombstone messages (null value emitted after DELETE)
    if message.value is None:
        continue

    print(f"[message.value]: {message.value}")
    print(">>")
    payload = message.value.get("payload", {})
    op = payload.get("op")
    label = OP_LABELS.get(op, op)
    before = payload.get("before")
    after = payload.get("after")

    print(f"[{label}]")
    if before:
        print(f"  before: {fmt_row(before)}")
    if after:
        print(f"  after:  {fmt_row(after)}")
    print()
