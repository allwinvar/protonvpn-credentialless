parse_args() {
  protocol=""
  server_query=""
  output_file=""
  NO_IPV6=0
  NO_DNS_LEAK=0
  RANDOM_SERVER=0
  CONNECT=0
  GEN=0
  DISCONNECT=0
  ALL_SERVERS=0
  command=""
  # Track if we're using the new vpn prefix format
  use_new_format=false

  while (($#)); do
    case "$1" in
      # New noun subcommand structure: vpn generate, vpn connect, vpn disconnect
      vpn)
        use_new_format=true
        shift
        if (($#)); then
          case "$1" in
            generate|gen)
              command="generate"
              shift
              ;;
            connect)
              command="connect"
              shift
              ;;
            disconnect|disc)
              command="disconnect"
              DISCONNECT=1
              shift
              ;;
            *)
              echo "Unknown subcommand: $1" >&2
              print_help >&2
              return 2
              ;;
          esac
        else
          echo "Missing subcommand after vpn" >&2
          print_help >&2
          return 2
        fi
        ;;
      # Old standalone form: main.sh -p openvpn etc (backward compatible)
      -p|--protocol)
        (($# >= 2)) || { echo "Missing value for --protocol" >&2; return 2; }
        protocol=$2
        shift 2
        # Support shorthand aliases
        case "$protocol" in
          wg) protocol=wireguard ;;
          ovpn) protocol=openvpn ;;
        esac
        ;;
      -pw|--protocol-wg)
        protocol="wireguard"
        shift
        ;;
      -po|--protocol-ovpn)
        protocol="openvpn"
        shift
        ;;
      # Old standalone commands (backward compatible - only when not using new format)
      generate|gen)
        if [[ "$use_new_format" == "false" ]]; then
          command="generate"
          shift
        else
          echo "Use 'vpn generate' instead of bare 'generate'" >&2
          return 2
        fi
        ;;
      connect)
        if [[ "$use_new_format" == "false" ]]; then
          command="connect"
          shift
        else
          echo "Use 'vpn connect' instead of bare 'connect'" >&2
          return 2
        fi
        ;;
      -d|--disconnect)
        if [[ "$use_new_format" == "false" ]]; then
          DISCONNECT=1
          shift
        else
          echo "Use 'vpn disconnect' instead of bare '-d/--disconnect'" >&2
          return 2
        fi
        ;;
      --server)
        (($# >= 2)) || { echo "Missing value for --server" >&2; return 2; }
        server_query=$2
        shift 2
        ;;
      --output)
        (($# >= 2)) || { echo "Missing value for --output" >&2; return 2; }
        output_file=$2
        shift 2
        ;;
      --no-ipv6)
        NO_IPV6=1
        shift
        ;;
      --no-dns-leak)
        NO_DNS_LEAK=1
        shift
        ;;
      -r|--random)
        RANDOM_SERVER=1
        shift
        ;;
      --connect)
        CONNECT=1
        shift
        ;;
      --gen)
        GEN=1
        shift
        ;;
      --all-servers)
        ALL_SERVERS=1
        shift
        ;;
      -h|--help)
        print_help
        exit 0
        ;;
      *)
        echo "Unknown option: $1" >&2
        print_help >&2
        return 2
        ;;
    esac
  done
  

  # If using old standalone form (no vpn prefix), determine command from flags
  if [[ "$use_new_format" == "false" ]]; then
    if (( GEN )); then
      command="generate"
    elif (( CONNECT )); then
      command="connect"
    elif (( DISCONNECT )); then
      command="disconnect"
    fi
  fi
  

  if (( DISCONNECT )); then
    return 0
  fi

  # Legacy connect-only mode needs a configuration path too.
  if (( CONNECT && ! GEN )); then
    if [[ -z "$output_file" ]]; then
      if [[ "$protocol" == openvpn ]]; then
        output_file="proton.ovpn"
      else
        output_file="proton-wg.conf"
      fi
    fi

    case "$output_file" in
      /*) ;;
      *) output_file="$PWD/$output_file" ;;
    esac
    return 0
  fi
  

  case "$protocol" in
    openvpn|wireguard) ;;
    *)
        echo "error: unspecified protocol" >&2
        echo "hint: use --protocol openvpn or --protocol wireguard" >&2
      return 2
      ;;
  esac

  if [[ -z "$output_file" ]]; then
    if [[ "$protocol" == openvpn ]]; then
      output_file="proton.ovpn"
    else
      output_file="proton-wg.conf"
    fi
  fi

  case "$output_file" in
    /*) ;;
    *) output_file="$PWD/$output_file" ;;
  esac
}

print_help() {
  cat <<'EOF'
ProtonVPN Credentialless Client

Description:
  Generates OpenVPN or WireGuard VPN configuration files and optionally connects 
  to ProtonVPN using anonymous/credentialless guest authentication without 
  requiring a pre-existing ProtonVPN account.

Usage:
  vpn generate     Generate VPN configuration
  vpn connect      Connect to VPN
  vpn disconnect   Disconnect active VPN

Subcommands:
  vpn generate     Generate VPN configuration
  vpn connect      Connect to VPN
  vpn disconnect   Disconnect active VPN

Options (for vpn generate and vpn connect):
  --protocol openvpn|wireguard    VPN protocol to use (required)
  --server TEXT                   Server name or city to select
  -r, --random                    Pick a random server
  --output PATH                   Config output path
  --no-ipv6                       Add the OpenVPN IPv6-disable settings
  --no-dns-leak                   Add the OpenVPN DNS settings
  --gen                           Generate config before connecting (vpn generate only)
  --connect                       Dial/connect (vpn connect only)

Required Arguments (vpn generate):
  --protocol openvpn|wireguard    VPN protocol to use (required unless using -d/--disconnect or -h/--help)

Options (vpn generate only):
  -pw, --protocol-wg            VPN protocol wireguard (shorthand, deprecated)
  -po, --protocol-ovpn          VPN protocol openvpn (shorthand, deprecated)

Environment Variables:
  CURL_VERBOSE                    Enable verbose output for curl requests
  CURL_NO_SILENT                  Disable silent mode for curl requests
  VERB                            OpenVPN verbosity level (default: 1)

Modes:
  vpn generate:                  ./main.sh vpn generate -p openvpn
  vpn generate only:             ./main.sh vpn generate -p openvpn
  vpn connect:                   ./main.sh vpn connect -p openvpn
  vpn disconnect:                ./main.sh vpn disconnect
  vpn help:                      ./main.sh vpn -h
EOF
}   
