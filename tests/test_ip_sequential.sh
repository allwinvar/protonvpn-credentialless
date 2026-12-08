#!/bin/bash
# test_ip_sequential.sh — check if server number correlates with IP order

cd ~/github-projects/protonvpn-credentialless

echo "=== SEQUENTIAL CHECK ==="
for cc in $(ls proton-wg/ | cut -c1-2 | sort -u); do
  echo "  $cc:"
  grep -H "^Endpoint" proton-wg/${cc}-*.conf | awk -F: '{name=$1; ip=$2; gsub(/.*Endpoint = /,"",ip); gsub(/:.*$/,"",ip); gsub(/proton-wg\//,"",name); gsub(/-wg\.conf$/,"",name); n=name; gsub(/.*-/,"",n); print "    " n, ip}' | sort -n
  echo ""
done

echo "=== DONE ==="
