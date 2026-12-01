connect_openvpn(){
	sudo openvpn --config $OVPN_CONF --redirect-gateway def1 --script-security 2 --up ./update-resolv-conf --down ./update-resolv-conf 2>&1 | tee /tmp/openvpn-log.txt &

	for i in {1..15}; do
		REMOTE_LINE=$(grep -m1 'Preserving recently used remote address' /tmp/openvpn-log.txt 2>/dev/null)
		[ -n "$REMOTE_LINE" ] && break
		sleep 1
	done
	SERVER_IP=$(echo "$REMOTE_LINE" | sed 's/.*AF_INET]\([0-9.]*\):\([0-9]*\).*/\1/')
	PORT=$(echo "$REMOTE_LINE" | sed 's/.*AF_INET][0-9.]*:\([0-9]*\).*/\1/')

	sudo ufw allow out to "$SERVER_IP" port "$PORT" proto tcp
	echo "server ip $SERVER_IP port $PORT"

	#sudo ufw allow in on tun0
	sudo ufw allow out on tun0
}

connect_wireguard(){
    # Extract endpoint from config
    WG_SERVER=$(grep -oP 'Endpoint = \K[0-9.]+' "$WG_CONF")
    WG_PORT=$(grep -oP 'Endpoint = [0-9.]+:\K[0-9]+' "$WG_CONF")

    sudo ufw allow out to "$WG_SERVER" port "$WG_PORT" proto udp
    echo "wg server $WG_SERVER port $WG_PORT"

    sudo wg-quick up "./$WG_CONF"
    
    WG_IFACE=$(basename "$WG_CONF" .conf)
    #sudo ufw allow in on "$WG_IFACE"
    sudo ufw allow out on "$WG_IFACE"
}   

connect_random_wireguard() {
  local conf
  conf=$(ls proton-wg/*.conf 2>/dev/null | shuf -n1)
  if [[ -z "$conf" ]]; then
    echo "No configs in proton-wg/" >&2
    exit 1
  fi

  # Extract endpoint (same as connect_wireguard)
  local wg_server=$(grep -oP 'Endpoint = \K[0-9.]+' "$conf")
  local wg_port=$(grep -oP 'Endpoint = [0-9.]+:\K[0-9]+' "$conf")

  sudo ufw allow out to "$wg_server" port "$wg_port" proto udp
  echo "wg server $wg_server port $wg_port"

  echo "Connecting to: $conf"
  sudo wg-quick up "$conf"

  local wg_iface=$(basename "$conf" .conf)
  sudo ufw allow out on "$wg_iface"
} 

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
      echo "Disconnected WireGuard: $iface"
      disconnected=1
    done <<< "$wg_ifaces"
  fi

  if pgrep -f "openvpn.*--config" >/dev/null 2>&1; then
    sudo pkill -f "openvpn.*--config"
    echo "Disconnected OpenVPN"
    disconnected=1
  fi

  if (( disconnected )); then
    sudo ufw delete allow out on tun0 2>&1 | grep -v "non-existent" || true
    sudo ufw delete allow out on wg0 2>&1 | grep -v "non-existent" || true   
  fi

  if (( ! disconnected )); then
    echo "No active VPN connection found" >&2
    return 1
  fi
}   
