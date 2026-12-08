#!/bin/bash
# test_ip_map.sh — check if server names map 1:1 to IPs or collide

cd ~/github-projects/protonvpn-credentialless

# Build name:ip pairs
map=$(grep -H "^Endpoint" proton-wg/*.conf | awk -F'/' '{name=$1; ip=$NF; gsub(/.*Endpoint = /,"",ip); gsub(/:.*$/,"",ip); print name, ip}')

echo "=== IP MAP TEST ==="
echo "Total configs: $(echo "$map" | wc -l)"
echo "Unique IPs:    $(echo "$map" | awk '{print $2}' | sort -u | wc -l)"
echo ""

# Collision: multiple names → same IP
echo "--- Collisions (multiple names, same IP) ---"
echo "$map" | awk '{print $2}' | sort | uniq -d | while read ip; do
  echo "IP $ip shared by:"
  echo "$map" | awk -v i="$ip" '$2==i {print "  " $1}'
done

# Divergence: same name → multiple IPs (only possible with multiple Endpoint lines per file)
echo ""
echo "--- Divergence (same name, different IPs) ---"
echo "$map" | sort | awk '{name=$1; ip=$2; if (name==prev && ip!=previp) print "  " name ": " previp " → " ip; prev=name; previp=ip}'

echo ""
echo "=== DONE ==="   
