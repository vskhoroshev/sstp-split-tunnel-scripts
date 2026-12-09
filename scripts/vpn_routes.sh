#!/usr/bin/env bash

# VPN Route Configurator
#
# Execution rights: chmod +x ./vpn_routes.sh
# Usage:
#   ./vpn_routes.sh [interface_number] [destinations_file]
#   ./vpn_routes.sh                    - uses ppp0 and ./vpn_destinations
#   ./vpn_routes.sh 1                  - uses ppp1 and ./vpn_destinations
#   ./vpn_routes.sh 1 /path/to/dests   - uses ppp1 and custom destinations file
#   ./vpn_routes.sh "" /path/to/dests  - uses ppp0 and custom destinations file
#
# Purpose: Adds routes through existing VPN connection

set -euo pipefail
shopt -s nocasematch

SCRIPTS_ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DESTINATIONS_FILE="${2:-${SCRIPTS_ROOT_DIR}/vpn_destinations}"

DESTINATIONS=()
INTERFACE="ppp${1:-0}"

# ---------------------------------------------------------------------------
# Load destinations
# ---------------------------------------------------------------------------
if [[ ! -f "${DESTINATIONS_FILE}" ]]; then
  echo "ERROR: Destinations file not found: ${DESTINATIONS_FILE}"
  echo "Create it using:"
  echo ""
  echo "cat > ${DESTINATIONS_FILE} << 'EOF'"
  echo "DESTINATIONS=("
  echo ")"
  echo "EOF"
  echo ""
  exit 1
fi

# shellcheck source=/dev/null
source "${DESTINATIONS_FILE}"

if [[ ${#DESTINATIONS[@]} -eq 0 ]]; then
  echo "ERROR: DESTINATIONS not set in ${DESTINATIONS_FILE}"
  exit 1
fi

# ---------------------------------------------------------------------------
# Check if VPN interface exists
# ---------------------------------------------------------------------------
if ! ifconfig "${INTERFACE}" &> /dev/null; then
  echo "ERROR: Interface ${INTERFACE} not found"
  exit 1
fi

# ---------------------------------------------------------------------------
# Get peer IP from VPN interface
# ---------------------------------------------------------------------------
PEER_IP=$(ifconfig "${INTERFACE}" | sed -n 's/.*--> \([0-9.]*\).*/\1/p')

if [[ -z "${PEER_IP}" ]]; then
  echo "ERROR: Failed to get peer IP from ${INTERFACE} interface"
  exit 1
fi

# ---------------------------------------------------------------------------
# Configure routes
# Remove existing route (if any) then add new one via peer
# This ensures routes always point to the correct gateway
# ---------------------------------------------------------------------------
echo "Configuring routes..."
echo "  Interface: ${INTERFACE}"
echo "  Peer IP: ${PEER_IP}"
echo ""

sudo -v || {
  echo "ERROR: Failed to obtain admin privileges"
  exit 1
}

for destination in "${DESTINATIONS[@]}"; do
  if netstat -rn -f inet | grep -q "^${destination} "; then
    echo ""
    sudo route delete -net "${destination}"
  fi

  sudo route add -net "${destination}" "${PEER_IP}"
done

# ---------------------------------------------------------------------------
# Display all routes via current peer IP
# ---------------------------------------------------------------------------
echo ""
echo "Routes via ${PEER_IP}:"
echo ""

netstat -rn -f inet | grep -E "${PEER_IP}"

echo ""
echo "Routes configured successfully"
