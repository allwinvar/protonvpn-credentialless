# strict-ks.sh
if command -v ufw &>/dev/null && [[ $(sudo ufw status 2>/dev/null | head -1) == "Status: active" ]]; then
  sudo ufw logging full
  sudo ufw default deny incoming
  sudo ufw default deny outgoing
  sudo ufw allow from 185.159.159.148 to any port 443 proto tcp
  sudo ufw allow out to 185.159.159.148 port 443 proto tcp
  sudo ufw enable
  sudo ufw status verbose
else
  sudo iptables -P INPUT DROP
  sudo iptables -P OUTPUT DROP
  sudo iptables -A INPUT -i lo -j ACCEPT
  sudo iptables -A OUTPUT -o lo -j ACCEPT
  sudo iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
  sudo iptables -A OUTPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
  sudo iptables -A INPUT -s 185.159.159.148 -p tcp --dport 443 -j ACCEPT
  sudo iptables -A OUTPUT -d 185.159.159.148 -p tcp --dport 443 -j ACCEPT
  sudo iptables -L -n -v
fi

echo "185.159.159.148  vpn-api.proton.me" | sudo tee -a /etc/hosts   



