FROM alpine:latest
RUN apk add --no-cache wireguard-tools

# Possible values are hub/spoke
ENV WG_TYPE=""
ENV WG_CONFIG_FILE=/etc/wireguard/wg0.conf
ENV WG_PRIVATE_KEY_FILE=/etc/wireguard/private.key

ENV WG_HUB_PORT=52507
ENV WG_HUB_HOST="vpn.example.com"
ENV WG_HUB_ADDRESS="10.200.0.1/24"

# This is used when WG_TYPE=hub
# Peers are given in IP:PUBLIC-KEY pairs,
# which are then space separated.
ENV WG_PUBLIC_SPOKE_KEYS=""

# This is used when WG_TYPE=spoke
ENV WG_PUBLIC_HUB_KEY=""
ENV WG_ADDRESS="10.200.0.65/24"

COPY ./run.sh .

CMD [ "./run.sh" ]
