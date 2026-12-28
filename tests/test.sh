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

# Help flags (must pass)
run "help flag -h"     ./main.sh -h
run "help flag --help" ./main.sh --help

# New format: vpn generate
run "gen openvpn (new)"    ./main.sh vpn generate -p openvpn
run "gen wireguard (new)"  ./main.sh vpn generate -p wireguard
run "gen wg shorthand (new)"  ./main.sh vpn generate -p wg
run "gen ovpn shorthand (new)"  ./main.sh vpn generate -p ovpn

# Old format: bare flags (backward compatible - still work)
run "gen openvpn (old)"    ./main.sh -p openvpn
run "gen wireguard (old)"  ./main.sh -p wireguard
run "gen wg shorthand (old)"  ./main.sh -p wg
run "gen ovpn shorthand (old)"  ./main.sh -p ovpn

# New format: vpn connect
run "connect openvpn (new)"    ./main.sh vpn connect -p openvpn
run "connect wireguard (new)"  ./main.sh vpn connect -p wireguard

# Old format: bare connect (backward compatible)
run "connect openvpn (old)"    ./main.sh -p openvpn --connect
run "connect wireguard (old)"  ./main.sh -p wireguard --connect

# New format: gen+connect
run "gen+connect openvpn (new)"    ./main.sh vpn generate -p openvpn --connect --gen
run "gen+connect wireguard (new)"  ./main.sh vpn generate -p wireguard --connect --gen

# Old format: gen+connect (backward compatible)
run "gen+connect openvpn (old)"    ./main.sh -p openvpn --connect --gen
run "gen+connect wireguard (old)"  ./main.sh -p wireguard --connect --gen

# New format: random
run "gen random wireguard (new)" ./main.sh vpn generate -p wireguard -r

# Old format: random (backward compatible)
run "gen random wireguard (old)" ./main.sh -p wireguard -r

# Error: no protocol specified
run "error no protocol" ./main.sh 2>/dev/null && echo "FAIL: should have errored" || ((PASS++))

# vpn disconnect with protocol
run "vpn disconnect with protocol" ./main.sh vpn disconnect -p openvpn

echo "Passed: $PASS  Failed: $FAIL"
[[ $FAIL -eq 0 ]] || exit 1
