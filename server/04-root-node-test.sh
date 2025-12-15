#!/bin/bash
# Task 1.4 & 1.5: Test Root Node Startup
# Execute initial test run and verify listener status

set -e

echo "=== EasyTier Root Node Test ==="

# Load configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../config/network-config.sh"

# Validate configuration
if ! validate_config; then
    echo "Configuration validation failed. Please check your .env file."
    exit 1
fi

show_config

echo ""
echo "Starting EasyTier Root Node (test mode)..."
echo "Press Ctrl+C to stop the test"
echo ""

# Build command
CMD="easytier-core --ipv4 0.0.0.0 --network-name \"$NETWORK_NAME\" --network-secret \"$NETWORK_SECRET\""

# Add optional parameters
if [ "$ENABLE_PRIVATE_MODE" = "true" ]; then
    CMD="$CMD --no-listener"
fi

if [ -n "$CUSTOM_VIP" ]; then
    CMD="$CMD --ip $CUSTOM_VIP"
fi

CMD="$CMD -l $LOG_LEVEL"

echo "Command: $CMD"
echo ""
echo "=== Starting in 3 seconds... ==="
sleep 3

# Run test (will run until Ctrl+C)
eval $CMD &
TEST_PID=$!

# Wait a bit for startup
sleep 5

# Verify process is running
if ps -p $TEST_PID > /dev/null; then
    echo ""
    echo "✓ Root node is running (PID: $TEST_PID)"
    
    # Check if port is listening
    echo ""
    echo "Checking port $SERVER_PORT..."
    if command -v ss &> /dev/null; then
        ss -tulpn | grep $SERVER_PORT || echo "Note: Port may not show immediately"
    elif command -v netstat &> /dev/null; then
        netstat -tulpn | grep $SERVER_PORT || echo "Note: Port may not show immediately"
    fi
    
    echo ""
    echo "=== Test Status ==="
    echo "Root node is running successfully!"
    echo "Public endpoint: $VPS_PUBLIC_IP:$SERVER_PORT"
    echo ""
    echo "Press Ctrl+C to stop the test, or let it run to verify stability."
    echo ""
    
    # Wait for user to stop
    wait $TEST_PID
else
    echo "✗ Root node failed to start"
    echo "Check logs for errors"
    exit 1
fi

echo ""
echo "=== Test Complete ==="
echo ""
echo "If the test was successful, proceed to install as a systemd service:"
echo "  sudo cp easytier-root.service /etc/systemd/system/"
echo "  sudo systemctl daemon-reload"
echo "  sudo systemctl enable easytier-root"
echo "  sudo systemctl start easytier-root"
