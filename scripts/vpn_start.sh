#!/usr/bin/env bash

# VPN Connection Starter
#
# Execution rights: chmod +x ./vpn_start.sh
# Usage:
#   ./vpn_start.sh [credentials_file]
#   ./vpn_start.sh                      - uses ./vpn_credentials
#   ./vpn_start.sh /path/to/credentials - uses custom credentials file
#
# Purpose: Establishes SSTP VPN connection
# To stop: Close this terminal window or press Ctrl+C

set -euo pipefail
shopt -s nocasematch

SCRIPTS_ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CREDENTIALS_FILE="${1:-${SCRIPTS_ROOT_DIR}/vpn_credentials}"

SERVER=""
USERNAME=""
PASSWORD=""

# ---------------------------------------------------------------------------
# Load credentials
# ---------------------------------------------------------------------------
if [[ ! -f "${CREDENTIALS_FILE}" ]]; then
  echo "ERROR: Credentials file not found: ${CREDENTIALS_FILE}"
  echo "Create it using:"
  echo ""
  echo "cat > ${CREDENTIALS_FILE} << 'EOF'"
  echo "SERVER=\"\""
  echo "USERNAME=\"\""
  echo "PASSWORD=\"\""
  echo "EOF"
  echo ""
  echo "chmod 600 ${CREDENTIALS_FILE}"
  echo ""
  exit 1
fi

# shellcheck source=/dev/null
source "${CREDENTIALS_FILE}"

if [[ -z "${SERVER}" || -z "${USERNAME}" || -z "${PASSWORD}" ]]; then
  echo "ERROR: SERVER, USERNAME or PASSWORD not set in ${CREDENTIALS_FILE}"
  exit 1
fi

# ---------------------------------------------------------------------------
# Check if sstpc is installed
# ---------------------------------------------------------------------------
if ! command -v sstpc &> /dev/null; then
  echo "ERROR: sstpc is not installed"
  echo "Install it using:"
  echo ""
  echo "brew install sstp-client"
  echo ""
  exit 1
fi

# ---------------------------------------------------------------------------
# Establish VPN connection (runs in foreground, blocks until terminated)
# ---------------------------------------------------------------------------
echo "Establishing connection..."
echo "  Server: ${SERVER}"
echo "  User: ${USERNAME}"
echo ""
echo "IMPORTANT: This terminal will be blocked while VPN is running"
echo "To stop VPN: Close this terminal window or press Ctrl+C"
echo ""

sudo sstpc \
  --user "${USERNAME}" \
  --password "${PASSWORD}" \
  --cert-warn \
  --tls-ext \
  --log-stderr \
  --log-level 4 \
  "${SERVER}" \
  usepeerdns \
  require-mschap-v2 \
  noauth \
  noipdefault \
  refuse-eap \
  refuse-pap \
  refuse-mschap \
  mtu 1500 \
  mru 1500
