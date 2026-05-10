#!/bin/bash

BASE_URL="http://localhost:8000"
ID="${1:?Usage: ./crud.sh <id>}"

echo "=== LIST ==="
curl -s "$BASE_URL/products"

echo -e "\n\n=== CREATE ==="
curl -s -X POST "$BASE_URL/products" \
  -H "Content-Type: application/json" \
  -d '{"name":"My Product","description":"A test product","price":19.99,"stock":100}'

echo -e "\n\n=== GET (id=$ID) ==="
curl -s "$BASE_URL/products/$ID"

echo -e "\n\n=== UPDATE (id=$ID) ==="
curl -s -X PUT "$BASE_URL/products/$ID" \
  -H "Content-Type: application/json" \
  -d '{"price":14.99,"stock":80}'

echo -e "\n\n=== DELETE (id=$ID) ==="
curl -s -X DELETE "$BASE_URL/products/$ID" -w "HTTP %{http_code}\n"
