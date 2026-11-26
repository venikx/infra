# hAP: ports, bridges, Wi-Fi, WireGuard, interface lists, CAPsMAN. Imported by hap.rsc.
#
# ether1       WAN (DHCP from ISP)
# ether2       MGMT, standalone recovery port
# ether3-5     home LAN, together with the home Wi-Fi
# guest Wi-Fi  its own bridge, internet only
# wg0          WireGuard, trusted like the LAN

/interface ethernet
set [find default-name=ether1] name=ether1-wan
set [find default-name=ether2] name=ether2-mgmt
set [find default-name=ether3] name=ether3-nas
set [find default-name=ether4] name=ether4-proxmox
set [find default-name=ether5] name=ether5-pc

/interface bridge
add name=bridge-lan
add name=bridge-guest

:global wgPrivateKey; :global wgPort; :if ([:len $wgPrivateKey] > 0) do={ /interface wireguard add name=wg0 listen-port=$wgPort private-key=$wgPrivateKey } else={ /interface wireguard add name=wg0 listen-port=$wgPort }
# Peers, one per client:
# /interface wireguard peers add interface=wg0 name=phone allowed-address=172.19.90.2/32 public-key="..."

# ft: fast roaming between the hAP and the wAP.
:global wifiHomePsk; /interface wifi security add name=sec-home authentication-types=wpa2-psk,wpa3-psk passphrase=$wifiHomePsk ft=yes ft-over-ds=yes
:global wifiGuestPsk; /interface wifi security add name=sec-guest authentication-types=wpa2-psk,wpa3-psk passphrase=$wifiGuestPsk
:global wifiHomeSsid; /interface wifi configuration add name=cfg-home country=Finland mode=ap ssid=$wifiHomeSsid security=sec-home
:global wifiGuestSsid; /interface wifi configuration add name=cfg-guest country=Finland mode=ap ssid=$wifiGuestSsid security=sec-guest datapath.client-isolation=yes
/interface wifi
set [find default-name=wifi1] name=wifi-5g configuration=cfg-home channel.width=20/40/80mhz channel.skip-dfs-channels=10min-cac disabled=no
set [find default-name=wifi2] name=wifi-2g configuration=cfg-home channel.width=20mhz disabled=no
add name=wifi-5g-guest master-interface=wifi-5g configuration=cfg-guest disabled=no
add name=wifi-2g-guest master-interface=wifi-2g configuration=cfg-guest disabled=no

/interface bridge port
add bridge=bridge-lan interface=ether3-nas
add bridge=bridge-lan interface=ether4-proxmox
add bridge=bridge-lan interface=ether5-pc
add bridge=bridge-lan interface=wifi-5g
add bridge=bridge-lan interface=wifi-2g
add bridge=bridge-guest interface=wifi-5g-guest
add bridge=bridge-guest interface=wifi-2g-guest

/interface list
add name=WAN
add name=LAN
/interface list member
add list=WAN interface=ether1-wan
add list=LAN interface=bridge-lan
add list=LAN interface=ether2-mgmt
add list=LAN interface=wg0

# The wAP's 5 GHz radio is its wireless uplink, so only its 2.4 GHz radio is handed to CAPsMAN.
/interface wifi capsman
set enabled=yes interfaces=bridge-lan ca-certificate=auto upgrade-policy=suggest-same-version
/interface wifi provisioning
add action=create-dynamic-enabled supported-bands=2ghz-ax master-configuration=cfg-home comment="wAP 2.4 GHz"
