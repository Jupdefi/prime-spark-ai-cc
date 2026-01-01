#!/bin/bash
# Fix Neo4j connection issue on PrimeCore2
# The Spiral Memory MCP should use internal Docker DNS instead of external Tailscale IP

set -e

echo "=== Fix Neo4j Connection on PrimeCore2 ==="
echo ""

# Check if running on PrimeCore2
if [[ "$(hostname)" != *"primecore2"* ]] && [[ "$(hostname -I)" != *"100.89.173.82"* ]]; then
    echo "This script should be run on PrimeCore2"
    echo "SSH: ssh root@100.89.173.82"
    exit 1
fi

cd /opt/memory-core

# Backup current compose
cp docker-compose.yml docker-compose.yml.bak

# Update NEO4J_URI from external IP to internal Docker DNS
sed -i 's|NEO4J_URI=bolt://100.89.173.82:7687|NEO4J_URI=bolt://neo4j:7687|g' docker-compose.yml

echo "Updated NEO4J_URI to use internal Docker DNS"
echo ""

# Recreate spiral-mcp container with new env
echo "Recreating spiral-memory-mcp container..."
docker-compose up -d --force-recreate spiral-memory-mcp

echo ""
echo "Waiting for container to be healthy..."
sleep 10

# Check health
docker-compose ps

echo ""
echo "Testing Neo4j connection..."
echo '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"health_check","arguments":{}}}' | nc -w 10 localhost 9797 | jq -r '.result.content[0].text' | jq '.health.neo4j'

echo ""
echo "=== Fix Complete ==="
