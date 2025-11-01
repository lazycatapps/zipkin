#!/bin/bash

# Zipkin Test Script
# This script demonstrates how to send trace data to Zipkin and verify the system is working correctly

# Function to display help information
show_help() {
    cat << EOF
Zipkin Test Script - Verify Zipkin functionality by sending sample traces

USAGE:
    $0 [OPTIONS] [BOXNAME]

ARGUMENTS:
    BOXNAME             The box name for your Zipkin deployment
                        If not provided, will auto-detect using 'lzc-cli box default'

OPTIONS:
    -h, --help         Show this help message and exit

DESCRIPTION:
    This script performs a comprehensive test of your Zipkin deployment by:
    1. Checking Zipkin API health
    2. Sending a simple trace
    3. Sending a multi-span trace (simulating microservice calls)
    4. Sending an error trace
    5. Verifying traces are stored and queryable

    The script will send traces to: https://zipkin.{BOXNAME}.heiyu.space

EXAMPLES:
    # Auto-detect box name
    $0

    # Specify box name explicitly
    $0 mybox

    # Show help
    $0 --help

REQUIREMENTS:
    - curl command
    - jq command (optional, for better JSON formatting)
    - Access to https://zipkin.{BOXNAME}.heiyu.space

EXIT STATUS:
    0    Success
    1    Error (health check failed, box name not found, etc.)

EOF
}

# Check for help flag
if [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    show_help
    exit 0
fi

# Get boxname from argument or auto-detect
if [ -n "$1" ]; then
    BOXNAME="$1"
    echo "Using provided boxname: $BOXNAME"
else
    BOXNAME=$(lzc-cli box default)
    if [ -z "$BOXNAME" ]; then
        echo "Error: Could not detect default box. Please provide boxname as argument."
        echo "Usage: $0 [boxname]"
        echo "Run '$0 --help' for more information."
        exit 1
    fi
    echo "Auto-detected boxname: $BOXNAME"
fi

ZIPKIN_URL="https://zipkin.${BOXNAME}.heiyu.space"
SERVICE_NAME="demo-service"

echo "=========================================="
echo "Zipkin Functionality Test Script"
echo "=========================================="
echo "Target: $ZIPKIN_URL"
echo ""

# Color codes for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

# Function to generate current timestamp in microseconds
get_timestamp() {
    echo $(($(date +%s) * 1000000))
}

# Function to generate random trace ID (must be 16 hex chars = 64 bits)
generate_trace_id() {
    if command -v openssl &> /dev/null; then
        openssl rand -hex 8
    else
        printf '%016x' $(date +%s)$(( RANDOM * RANDOM ))
    fi
}

# Function to generate random span ID (must be 16 hex chars = 64 bits)
generate_span_id() {
    if command -v openssl &> /dev/null; then
        openssl rand -hex 8
    else
        printf '%016x' $(( RANDOM * RANDOM * RANDOM ))
    fi
}

echo -e "${BLUE}Step 1: Check Zipkin API health${NC}"
echo "----------------------------------------"
health_response=$(curl -s -o /dev/null -w "%{http_code}" "$ZIPKIN_URL/health")
if [ "$health_response" = "200" ]; then
    echo -e "${GREEN}✓ Zipkin is healthy (HTTP $health_response)${NC}"
else
    echo -e "${RED}✗ Zipkin health check failed (HTTP $health_response)${NC}"
    echo "Please check if Zipkin is running correctly"
    exit 1
fi
echo ""

echo -e "${BLUE}Step 2: Send a simple trace${NC}"
echo "----------------------------------------"
TRACE_ID=$(generate_trace_id)
TIMESTAMP=$(get_timestamp)

http_code=$(curl -s -X POST "$ZIPKIN_URL/api/v2/spans" \
  -H "Content-Type: application/json" \
  -d "[{\"traceId\":\"$TRACE_ID\",\"id\":\"$TRACE_ID\",\"name\":\"hello-world\",\"timestamp\":$TIMESTAMP,\"duration\":50000,\"localEndpoint\":{\"serviceName\":\"demo-service\",\"ipv4\":\"127.0.0.1\"},\"tags\":{\"test_type\":\"simple\",\"version\":\"1.0\"}}]" \
  -o /dev/null \
  -w "%{http_code}")

if [ "$http_code" = "202" ]; then
    echo -e "${GREEN}✓ Simple trace uploaded successfully${NC}"
    echo "  Trace ID: $TRACE_ID"
else
    echo -e "${RED}✗ Failed to upload trace (HTTP $http_code)${NC}"
fi
echo ""

sleep 1

echo -e "${BLUE}Step 3: Send a multi-span trace (simulating a microservice call chain)${NC}"
echo "----------------------------------------"
TRACE_ID=$(generate_trace_id)
PARENT_SPAN_ID=$(generate_span_id)
CHILD_SPAN_ID=$(generate_span_id)
TIMESTAMP=$(get_timestamp)

# Build JSON using printf for better control
JSON_DATA=$(printf '[{"traceId":"%s","id":"%s","name":"GET /api/users","timestamp":%d,"duration":150000,"kind":"SERVER","localEndpoint":{"serviceName":"api-gateway","ipv4":"192.168.1.10","port":8080},"tags":{"http.method":"GET","http.path":"/api/users","http.status_code":"200"}},{"traceId":"%s","parentId":"%s","id":"%s","name":"SELECT users","timestamp":%d,"duration":80000,"kind":"CLIENT","localEndpoint":{"serviceName":"user-service","ipv4":"192.168.1.20","port":8081},"remoteEndpoint":{"serviceName":"postgres-db","ipv4":"192.168.1.30","port":5432},"tags":{"db.type":"sql","db.statement":"SELECT * FROM users WHERE active=true","db.instance":"production"}}]' \
  "$TRACE_ID" "$PARENT_SPAN_ID" "$TIMESTAMP" \
  "$TRACE_ID" "$PARENT_SPAN_ID" "$CHILD_SPAN_ID" "$((TIMESTAMP + 20000))")

http_code=$(curl -s -X POST "$ZIPKIN_URL/api/v2/spans" \
  -H "Content-Type: application/json" \
  -d "$JSON_DATA" \
  -o /dev/null \
  -w "%{http_code}")

if [ "$http_code" = "202" ]; then
    echo -e "${GREEN}✓ Multi-span trace uploaded successfully${NC}"
    echo "  Trace ID: $TRACE_ID"
    echo "  Services: api-gateway -> user-service -> postgres-db"
else
    echo -e "${RED}✗ Failed to upload trace (HTTP $http_code)${NC}"
fi
echo ""

sleep 1

echo -e "${BLUE}Step 4: Send an error trace (simulating a failed request)${NC}"
echo "----------------------------------------"
TRACE_ID=$(generate_trace_id)
TIMESTAMP=$(get_timestamp)

http_code=$(curl -s -X POST "$ZIPKIN_URL/api/v2/spans" \
  -H "Content-Type: application/json" \
  -d "[{\"traceId\":\"$TRACE_ID\",\"id\":\"$TRACE_ID\",\"name\":\"POST /api/order\",\"timestamp\":$TIMESTAMP,\"duration\":25000,\"kind\":\"SERVER\",\"localEndpoint\":{\"serviceName\":\"order-service\",\"ipv4\":\"192.168.1.40\",\"port\":8082},\"tags\":{\"http.method\":\"POST\",\"http.path\":\"/api/order\",\"http.status_code\":\"500\",\"error\":\"true\"}}]" \
  -o /dev/null \
  -w "%{http_code}")

if [ "$http_code" = "202" ]; then
    echo -e "${GREEN}✓ Error trace uploaded successfully${NC}"
    echo "  Trace ID: $TRACE_ID"
    echo "  Error: Database connection timeout"
else
    echo -e "${RED}✗ Failed to upload trace (HTTP $http_code)${NC}"
fi
echo ""

sleep 2

echo -e "${BLUE}Step 5: Verify traces are stored (query services)${NC}"
echo "----------------------------------------"
services=$(curl -s "$ZIPKIN_URL/api/v2/services")
service_count=$(echo "$services" | jq -r 'length' 2>/dev/null)

if [ -n "$services" ] && [ "$services" != "[]" ]; then
    echo -e "${GREEN}✓ Services retrieved from storage:${NC}"
    echo "$services" | jq '.' 2>/dev/null || echo "$services"
    echo ""
    echo -e "${YELLOW}Service count: $service_count${NC}"
else
    echo -e "${RED}✗ No services found in storage${NC}"
    echo "Note: It may take a few seconds for data to be indexed"
fi
echo ""

echo -e "${BLUE}Step 6: Query recent traces for each service${NC}"
echo "----------------------------------------"

# Query traces for each service we created
for service in "demo-service" "api-gateway" "user-service" "order-service"; do
    echo "Querying: $service"
    traces=$(curl -s "$ZIPKIN_URL/api/v2/traces?serviceName=$service&limit=10")
    trace_count=$(echo "$traces" | jq 'length' 2>/dev/null || echo "0")

    if [ "$trace_count" -gt 0 ]; then
        echo -e "  ${GREEN}✓ Found $trace_count trace(s)${NC}"
    else
        echo -e "  ${YELLOW}○ No traces found (may need more time to index)${NC}"
    fi
done
echo ""

echo "=========================================="
echo "Test Summary"
echo "=========================================="
echo -e "${GREEN}✓ Test script completed${NC}"
echo ""
echo "Next steps:"
echo "1. Visit the Zipkin UI: $ZIPKIN_URL"
echo "2. Click 'Run Query' to view all traces"
echo "3. Search for specific services:"
echo "   - demo-service (simple trace)"
echo "   - api-gateway (multi-span trace)"
echo "   - user-service (database query)"
echo "   - order-service (error trace)"
echo "4. Click the 'Dependencies' tab to view service dependency graph"
echo ""
echo "Tip: If you don't see all traces immediately, wait a few seconds"
echo "     and refresh. Elasticsearch indexing may take a moment."
echo ""
