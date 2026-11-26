# wAP: Wi-Fi extender for the hAP.
# 5 GHz radio: wireless uplink, station-bridge to the hAP's home SSID (local config).
# 2.4 GHz radio: home Wi-Fi, configured by the hAP's CAPsMAN.
#
# Upload in Winbox → Files (the first time over a cable, connecting by MAC):
#   wap.rsc, common.rsc and the same secrets.rsc as the hAP
# Deploy:  /system reset-configuration keep-users=yes no-defaults=yes skip-backup=yes run-after-reset=wap.rsc
# Done when /log print shows "wap.rsc: applied". Before the first deploy, add your user:
#   /user add name=<user> group=full password="..."

# After a reset the Wi-Fi interfaces appear late, so wait for both radios.
{
  :local i 0
  :while ([:len [/interface wifi find]] < 2 && $i < 60) do={ :delay 1s; :set i ($i + 1) }
}

/import file-name=secrets.rsc
/system identity set name=wap

/interface bridge
add name=bridge-lan

:global wifiHomePsk; /interface wifi security add name=sec-home authentication-types=wpa2-psk,wpa3-psk passphrase=$wifiHomePsk
:global wifiHomeSsid; /interface wifi configuration add name=cfg-uplink manager=local mode=station-bridge country=Finland ssid=$wifiHomeSsid security=sec-home channel.band=5ghz-ax
/interface wifi
set [find default-name=wifi1] name=wifi-uplink configuration=cfg-uplink disabled=no
set [find default-name=wifi2] name=wifi-2g configuration.manager=capsman disabled=no
/interface wifi datapath
add name=dp-lan bridge=bridge-lan
/interface wifi cap
set enabled=yes discovery-interfaces=bridge-lan slaves-datapath=dp-lan

/interface bridge port
add bridge=bridge-lan interface=ether1
add bridge=bridge-lan interface=wifi-uplink

/interface list
add name=LAN
/interface list member
add list=LAN interface=bridge-lan

/import file-name=common.rsc

/ip dhcp-client remove [find]
/ip dhcp-client add interface=bridge-lan

/system script environment remove [find]
:log info "wap.rsc: applied"
