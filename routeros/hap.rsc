# hAP: router, home + guest Wi-Fi, WireGuard, CAPsMAN for the wAP.
#
# Upload in Winbox → Files:
#   hap.rsc             this file, the order everything is applied in
#   hap-interfaces.rsc  ports, bridges, Wi-Fi, WireGuard, interface lists, CAPsMAN
#   hap-network.rsc     addresses, DHCP, DNS
#   hap-firewall.rsc    IPv4 and IPv6 firewall, NAT
#   common.rsc          time, logging, management lockdown (shared with the wAP)
#   alerts.rsc          email alerts: logins, failed logins, reboots, RouterOS updates
#   alert-boot.rsc      reboot email, loaded as a script by alerts.rsc
#   alert-login.rsc     login and failed-login emails, loaded as a script by alerts.rsc
#   alert-update.rsc    update email, loaded as a script by alerts.rsc
#   secrets.rsc         SSIDs, passphrases, WireGuard key, SMTP login (gitignored, see secrets.example.rsc)
#
# Check a file:  /import file-name=hap-firewall.rsc verbose=yes dry-run
# Deploy:        /system reset-configuration keep-users=yes no-defaults=yes skip-backup=yes run-after-reset=hap.rsc
# Done when /log print shows "hap.rsc: applied". keep-users keeps your login across deploys;
# before the first deploy, add it: /user add name=<user> group=full password="..."

# After a reset the Wi-Fi interfaces appear late, so wait for both radios.
{
  :local i 0
  :while ([:len [/interface wifi find]] < 2 && $i < 60) do={ :delay 1s; :set i ($i + 1) }
}

/import file-name=secrets.rsc
/system identity set name=hap
/import file-name=hap-interfaces.rsc
/import file-name=hap-network.rsc
/import file-name=hap-firewall.rsc
/import file-name=common.rsc
/import file-name=alerts.rsc

# WAN last: the router only gets a public address once the firewall is in place.
/ip dhcp-client remove [find]
/ip dhcp-client add interface=ether1-wan use-peer-dns=no

/system script environment remove [find]
:log info "hap.rsc: applied"
