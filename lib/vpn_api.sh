#vpn_api.sh       
# Multi-domain API fallback - try each domain if primary fails
API_DOMAINS=(
  "https://vpn-api.proton.me/"
  "https://api.protonmail.ch/"
  "https://api.protonvpn.ch/"
)

# Try a URL with domain fallback
# Returns response body on success, empty string on complete failure
try_api_url() {
  local full_url="$1"

  for domain in "${API_DOMAINS[@]}"; do
    # Extract path after domain (everything after the third /)
    local path="${full_url#$domain}"

    local test_url="${domain}${path}"
    # Make sure we don't double-add the path if it starts with /
    if [[ "$path" == /* ]]; then
      test_url="${domain}${path:1}"
    fi

    echo "Trying: $test_url" >&2
    local response
    response=$(curl ${CURL_VERBOSE:+-v} ${CURL_NO_SILENT:--sS} \
      --fail \
      --connect-timeout 10 \
      --retry 1 \
      -X "GET" \
      -H "Authorization: Bearer $credentialless_access_token" \
      -H "x-pm-uid: $x_pm_uid" \
      -H "User-Agent: PVPN/5.18.75.1 (Android 12; Google Pixel 6)" \
      -H "x-pm-appversion: android-vpn@5.18.75.1-dev+play" \
      -H "x-pm-apiversion: 4" \
      -H "Accept: application/vnd.protonmail.v1+json" \
      "$test_url" 2>/dev/null)

    local http_code=0
    if [[ -n "$response" ]]; then
      http_code=$(echo "$response" | head -1 | grep -oE '[0-9]{3}' 2>/dev/null || echo "0")
    fi

    if [[ "$http_code" -ge 200 && "$http_code" -lt 400 ]]; then
      echo "$response"
      return 0
    elif [[ "$http_code" -eq 0 ]]; then
      echo "Connection failed to $domain, trying next domain..." >&2
      continue
    else
      echo "HTTP $http_code from $domain, trying next domain..." >&2
      continue
    fi
  done

  echo "" >&2
  return 1
}

fetch_servers(){
	# Fetch logical servers (WireGuard-capable, Tier 0 = Free)
logical_servers_response=$(
  try_api_url "https://vpn-api.proton.me/vpn/v2/logicals?WithEntriesForProtocols=wireguard&WithState=true" \
    | jq -r '.LogicalServers | map(select(.Tier == 0))'
)
	}

fetch_vpn_credentials(){
  vpn_credential_response=$(
  try_api_url "https://vpn-api.proton.me/vpn/v2" | jq .
  )

# Line with .Name →
vpn_name=$(echo "$vpn_credential_response" | jq -r '.VPN.Name')

# Line with .Password →
vpn_password=$(echo "$vpn_credential_response" | jq -r '.VPN.Password')   
	}
