#!/bin/bash
set -uo pipefail

PASS=0
FAIL=0

run() {
    local desc="$1"; shift
    echo "=== $desc ==="
    if "$@"; then
        echo "--- PASS ---"; ((PASS++)) || true
    else
        echo "--- FAIL ---"; ((FAIL++)) || true
    fi
    echo
}

# Source libraries
source lib/cli.sh
source lib/requirements.sh
source lib/server_selection.sh
source lib/openvpn.sh
source lib/wireguard.sh

# Test CLI argument parsing
test_cli_parsing() {
    parse_args --protocol openvpn --server "US" --no-ipv6 --no-dns-leak
    [[ "$protocol" == "openvpn" ]] && \
    [[ "$server_query" == "US" ]] && \
    (( NO_IPV6 == 1 )) && \
    (( NO_DNS_LEAK == 1 ))
}
run "CLI arg parsing openvpn" test_cli_parsing

test_cli_parsing_wg() {
    parse_args -p wireguard -r --output /tmp/test-wg.conf
    [[ "$protocol" == "wireguard" ]] && \
    (( RANDOM_SERVER == 1 )) && \
    [[ "$output_file" == "/tmp/test-wg.conf" ]]
}
run "CLI arg parsing wireguard" test_cli_parsing_wg

test_cli_parsing_invalid() {
    if parse_args --protocol invalid_proto; then
        return 1
    else
        return 0
    fi
}
run "CLI arg parsing invalid protocol" test_cli_parsing_invalid

# Test requirements check
run "Check requirements openvpn" check_requirements openvpn
run "Check requirements wireguard" check_requirements wireguard

test_check_requirements_invalid() {
    if check_requirements invalid; then
        return 1
    else
        return 0
    fi
}
run "Check requirements invalid" test_check_requirements_invalid

# Test server selection with mock data
test_server_selection() {
    logical_servers_response='[
      {"Name": "US-1", "City": "New York", "Load": 25, "Tier": 0, "Servers": [{"EntryIP": "1.2.3.4", "X25519PublicKey": "abc="}]},
      {"Name": "DE-1", "City": "Frankfurt", "Load": 50, "Tier": 0, "Servers": [{"EntryIP": "5.6.7.8", "X25519PublicKey": "def="}]}
    ]'
    server_query="New York"
    select_server
    [[ "$server_name" == "US-1" ]] && \
    [[ "$server_ip" == "1.2.3.4" ]]
}
run "Server selection by query" test_server_selection

test_server_selection_random() {
    logical_servers_response='[
      {"Name": "US-1", "City": "New York", "Load": 25, "Tier": 0, "Servers": [{"EntryIP": "1.2.3.4", "X25519PublicKey": "abc="}]}
    ]'
    RANDOM_SERVER=1
    select_server
    [[ "$server_name" == "US-1" ]]
    RANDOM_SERVER=0
}
run "Server selection random" test_server_selection_random

# Test WireGuard config generation
test_wireguard_config_gen() {
    server_name="US-1"
    server_city="New York"
    server_load="25"
    server_ip="1.2.3.4"
    server_pub="abc="
    wg_priv="privkey=="
    generate_wireguard_config
    [[ -f "proton-wg/US-1-wg.conf" ]] && \
    grep -q "PrivateKey = privkey==" "proton-wg/US-1-wg.conf"
    rm -rf proton-wg
}
run "WireGuard config generation" test_wireguard_config_gen

# Test OpenVPN config generation
test_openvpn_config_gen() {
    OVPN_CONF="/tmp/test-proton.ovpn"
    VERB=1
    vpn_name="testuser"
    vpn_password="testpassword"
    NO_IPV6=1
    NO_DNS_LEAK=1
    logical_servers_response='[
      {"Name": "US-1", "City": "New York", "Load": 25, "Servers": [{"EntryIP": "1.2.3.4"}]}
    ]'
    generate_ovpn
    [[ -f "$OVPN_CONF" ]] && \
    grep -q "testuser" "$OVPN_CONF" && \
    grep -q "1.2.3.4" "$OVPN_CONF"
    rm -f "$OVPN_CONF"
}
run "OpenVPN config generation" test_openvpn_config_gen

echo "Passed: $PASS  Failed: $FAIL"
[[ $FAIL -eq 0 ]] || exit 1
