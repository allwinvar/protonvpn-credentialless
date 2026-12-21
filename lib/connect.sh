#!/bin/bash

# ─── Firewall backend detection ───
if command -v ufw &>/dev/null && [[ $(sudo ufw status 2>/dev/null | head -1) == "Status: active" ]]; then
  FW=ufw
else
  FW=iptables
fi

# ─── Helpers ───
fw_allow_out_to() {
  local ip="$1" port="$2" proto="$3"
  if [[ $FW == ufw ]]; then
    sudo ufw allow out to "$ip" port "$port" proto "$proto"
  else
    sudo iptables -C OUTPUT -d "$ip" -p "$proto" --dport "$port" -j ACCEPT 2>/dev/null \
      || sudo iptables -A OUTPUT -d "$ip" -p "$proto" --dport "$port" -j ACCEPT
  fi
}

fw_allow_out_iface() {
  local iface="$1"
  if [[ $FW == ufw ]]; then
    sudo ufw allow out on "$iface"
  else
    sudo iptables -C OUTPUT -o "$iface" -j ACCEPT 2>/dev/null \
      || sudo iptables -A OUTPUT -o "$iface" -j ACCEPT
  fi
}

fw_delete_out_iface() {
  local iface="$1"
  if [[ $FW == ufw ]]; then
    sudo ufw delete allow out on "$iface" 2>&1 | grep -v "non-existent" || true
  else
    sudo iptables -D OUTPUT -o "$iface" -j ACCEPT 2>/dev/null || true
  fi
}

# ─── Connect ───
connect_openvpn(){
  sudo openvpn --config "$OVPN_CONF" --redirect-gateway def1 --script-security 2 \
    --up ./update-resolv-conf --down ./update-resolv-conf 2>&1 | tee /tmp/openvpn-log.txt &

  for i in {1..15}; do
    REMOTE_LINE=$(grep -m1 'Preserving recently used remote address' /tmp/openvpn-log.txt 2>/dev/null)
    [ -n "$REMOTE_LINE" ] && break
    sleep 1
  done
  SERVER_IP=$(echo "$REMOTE_LINE" | sed 's/.*AF_INET]\([0-9.]*\):\([0-9]*\).*/\1/')
  PORT=$(echo "$REMOTE_LINE" | sed 's/.*AF_INET][0-9.]*:\([0-9]*\).*/\1/')

  fw_allow_out_to "$SERVER_IP" "$PORT" tcp
  echo "server ip $SERVER_IP port $PORT"
  fw_allow_out_iface tun0
}

connect_wireguard(){
  local wg_server=$(grep -oP 'Endpoint = \K[0-9.]+' "$WG_CONF")
  local wg_port=$(grep -oP 'Endpoint = [0-9.]+:\K[0-9]+' "$WG_CONF")

  fw_allow_out_to "$wg_server" "$wg_port" udp
  echo "wg server $wg_server port $wg_port"

  sudo wg-quick up "./$WG_CONF"

  local wg_iface=$(basename "$WG_CONF" .conf)
  fw_allow_out_iface "$wg_iface"
}

connect_random_wireguard() {
  local conf
  conf=$(ls proton-wg/*.conf 2>/dev/null | shuf -n1)
  if [[ -z "$conf" ]]; then
    echo "No configs in proton-wg/" >&2
    exit 1
  fi

  local wg_server=$(grep -oP 'Endpoint = \K[0-9.]+' "$conf")
  local wg_port=$(grep -oP 'Endpoint = [0-9.]+:\K[0-9]+' "$conf")

  fw_allow_out_to "$wg_server" "$wg_port" udp
  echo "wg server $wg_server port $wg_port"

  echo "Connecting to: $conf"
  sudo wg-quick up "$conf"

  local wg_iface=$(basename "$conf" .conf)
  fw_allow_out_iface "$wg_iface"
}

# ─── Disconnect ───
disconnect() {
  local disconnected=0
  local wg_ifaces
  wg_ifaces=$(sudo wg show 2>/dev/null | awk '/^interface:/{print $2}')

  if [[ -n "$wg_ifaces" ]]; then
    local iface
    while IFS= read -r iface; do
      [[ -n "$iface" ]] || continue
      if [[ -f "proton-wg/$iface.conf" ]]; then
        sudo wg-quick down "proton-wg/$iface.conf"
      else
        sudo ip link set "$iface" down 2>/dev/null || true
      fi
      fw_delete_out_iface "$iface"
      echo "Disconnected WireGuard: $iface"
      disconnected=1
    done <<< "$wg_ifaces"
  fi

  if pgrep -f "openvpn.*--config" >/dev/null 2>&1; then
    sudo pkill -f "openvpn.*--config"
    fw_delete_out_iface tun0
    echo "Disconnected OpenVPN"
    disconnected=1
  fi

  if (( ! disconnected )); then
    echo "No active VPN connection found" >&2
    return 1
  fi
}   
