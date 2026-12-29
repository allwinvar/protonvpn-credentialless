#!/usr/bin/env bash
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
cd "$SCRIPT_DIR"

set -euo pipefail

source lib/cli.sh
source lib/requirements.sh
source lib/auth.sh
source lib/vpn_api.sh
source lib/server_selection.sh
source lib/openvpn.sh
source lib/wireguard.sh
source lib/flow.sh
source lib/connect.sh   

parse_args "$@"

if [[ "$use_new_format" == "true" ]]; then
# Determine the actual command to run
# If vpn prefix was used, command is set from subcommand
# Otherwise, determine from flags (backward compatibility)
if [[ -z "$command" ]]; then
  if (( GEN )); then
    command="generate"
  elif (( CONNECT )); then
    command="connect"
  elif (( DISCONNECT )); then
    command="disconnect"
  fi
fi

case "$command" in
  generate|gen)
    if (( DISCONNECT )); then
      disconnect
      exit 0
    fi
    check_requirements "$protocol"
    WG_CONF="$output_file"
    OVPN_CONF="$output_file"
    VERB="${VERB:-1}"
    run_flow "$protocol"
    ;;
  connect)
    if (( RANDOM_SERVER )); then
      if [[ "$protocol" == wireguard ]]; then
        connect_random_wireguard
      fi
    elif [[ "$protocol" == openvpn ]]; then
      connect_openvpn
    else
      connect_wireguard
    fi
    ;;
  disconnect)
    if [[ -z "$protocol" ]]; then
      echo "error: --protocol is required with vpn disconnect" >&2
      echo "hint: use 'vpn disconnect --protocol openvpn' or 'vpn disconnect --protocol wireguard'" >&2
      exit 1
    fi
    disconnect
    exit 0
    ;;
  "")
    # No command specified, show help
    print_help
    exit 1
    ;;
esac   

# Legacy CLI: preserve original flag-based execution
else
  # Support the legacy standalone connect command too.
  if [[ "$command" == "connect" ]]; then
    CONNECT=1
  fi

  if (( DISCONNECT )); then
    disconnect
    exit 0
  fi

  if (( CONNECT && GEN )); then
    check_requirements "$protocol"
    WG_CONF="$output_file"
    OVPN_CONF="$output_file"
    VERB="${VERB:-1}"
    run_flow "$protocol"
  elif (( CONNECT )); then
    OVPN_CONF="$output_file"
    WG_CONF="$output_file"
  else
    check_requirements "$protocol"
    WG_CONF="$output_file"
    OVPN_CONF="$output_file"
    VERB="${VERB:-1}"
    run_flow "$protocol"
  fi

  if (( CONNECT )); then
    if (( RANDOM_SERVER )); then
      if [[ "$protocol" == wireguard ]]; then
        connect_random_wireguard
      fi
    elif [[ "$protocol" == openvpn ]]; then
      connect_openvpn
    else
      connect_wireguard
    fi
  fi
fi
