#!/bin/bash

check_private_key() {
    if [ -f "$WG_PRIVATE_KEY_FILE" ]; then
        echo "Private key file exists at $WG_PRIVATE_KEY_FILE."
        echo "Skipping key generation."
        return 0
    else
        echo "Private key file missing at $WG_PRIVATE_KEY_FILE."
        echo "Generating new one..."
        (umask 0077; wg genkey > "$WG_PRIVATE_KEY_FILE") && echo "Success!"

        # echo "Generated private key at $WG_PRIVATE_KEY_FILE with secure permissions (600)"
        return 0
    fi
}

show_public_key() {
    if [ ! -f "$WG_PRIVATE_KEY_FILE" ]; then
        echo "Error: Private key file missing at $WG_PRIVATE_KEY_FILE"
        return 1
    fi
    
    local public_key=$(cat "$WG_PRIVATE_KEY_FILE" | wg pubkey)
    echo "Public key for $WG_PRIVATE_KEY_FILE:"
    echo "    $public_key"
    return 0
}

check_private_key && echo "" && show_public_key


# ---- Logic for generating the configuration ----
generate_interface() {
    local private_key=$(cat "$WG_PRIVATE_KEY_FILE")
    local public_key=$(echo "$private_key" | wg pubkey)

    echo "# WireGuard Interface configuration (WG_TYPE: $WG_TYPE)"
    echo "# PrivateKey: @$WG_PRIVATE_KEY_FILE"
    echo "# PublicKey: $public_key"
    echo ""
    echo "[Interface]"
    echo "PrivateKey = $private_key"

    if [ "$WG_TYPE" = "hub" ]; then
        echo "Address = $WG_HUB_ADDRESS"
        echo "ListenPort = $WG_HUB_PORT"
    elif [ "$WG_TYPE" = "spoke" ]; then
        echo "Address = $WG_ADDRESS"
    fi
}

generate_spoke_peers() {
    local peers=$(echo "$WG_PUBLIC_SPOKE_KEYS" | tr ' ' '\n')
    
    echo "# Peer configuration entries for WireGuard"
    echo "$peers" | while IFS=':' read -r ip key; do
        echo "[Peer]"
        echo "PublicKey = $key"
        echo "AllowedIPs = $ip/32"
        echo ""
    done
}

generate_hub_peer() {
    echo "# Hub configuration entry for WireGuard"
    echo "[Peer]"
    echo "PublicKey = $WG_PUBLIC_HUB_KEY"
    echo "Endpoint = $WG_HUB_ENDPOINT:$WG_HUB_PORT"
    echo "AllowedIPs = $WG_HUB_ADDRESS"
    echo ""
}


generate_config() {
    generate_interface
    echo ""

    if [ "$WG_TYPE" = "hub" ]; then
        generate_spoke_peers
    elif [ "$WG_TYPE" = "spoke" ]; then
        generate_hub_peer
    fi
}

check_config() {
    if [ -f "$WG_CONFIG_FILE" ]; then
        echo "Found configuration at $WG_CONFIG_FILE."
        echo "Skipping config generation."
    else
        echo "Generating config..."
        (generate_config > $WG_CONFIG_FILE) && echo "Success"
    fi
}

check_config

# ---- Print the config for debugging ----
echo ""
echo "-----"
generate_config


wg-quick up $WG_CONFIG_FILE

# ---- block forever, signal-safe ----
trap 'echo "Stopping…"; wg-quick down $WG_CONFIG_FILE' TERM INT
sleep infinity &
wait $!
