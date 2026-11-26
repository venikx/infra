# hAP: addresses, DHCP, DNS. Imported by hap.rsc.
#
# 172.19.10.0/24  MGMT (ether2)
# 172.19.20.0/24  home LAN. Static: .10-.19 infrastructure, .20-.29 workstations, .30-.99 VMs; DHCP .100+
# 172.19.30.0/24  guest Wi-Fi
# 172.19.90.0/24  WireGuard

/ip address
add interface=ether2-mgmt address=172.19.10.1/24
add interface=bridge-lan address=172.19.20.1/24
add interface=bridge-guest address=172.19.30.1/24
add interface=wg0 address=172.19.90.1/24

/ip pool
add name=pool-mgmt ranges=172.19.10.100-172.19.10.199
add name=pool-lan ranges=172.19.20.100-172.19.20.254
add name=pool-guest ranges=172.19.30.100-172.19.30.254
/ip dhcp-server
add name=dhcp-mgmt interface=ether2-mgmt address-pool=pool-mgmt lease-time=1h
add name=dhcp-lan interface=bridge-lan address-pool=pool-lan lease-time=8h
add name=dhcp-guest interface=bridge-guest address-pool=pool-guest lease-time=1h
/ip dhcp-server network
add address=172.19.10.0/24 gateway=172.19.10.1 dns-server=172.19.10.1
add address=172.19.20.0/24 gateway=172.19.20.1 dns-server=172.19.20.1
add address=172.19.30.0/24 gateway=172.19.30.1 dns-server=172.19.30.1
:global nasMac; /ip dhcp-server lease add server=dhcp-lan address=172.19.20.10 mac-address=$nasMac comment=nas
:global earthMac; /ip dhcp-server lease add server=dhcp-lan address=172.19.20.20 mac-address=$earthMac comment=earth

/ip dns
set allow-remote-requests=yes servers=1.1.1.1,9.9.9.9
