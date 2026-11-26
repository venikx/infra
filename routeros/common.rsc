# Shared by hap.rsc and wap.rsc: time, logging, management lockdown.
# Needs the LAN interface list, so it's imported after the interfaces.

/system clock set time-zone-name=Europe/Helsinki
/system ntp client set enabled=yes servers=time.cloudflare.com
# Flash the bootloader that ships with each RouterOS update; it takes effect on the reboot after.
/system routerboard settings set auto-upgrade=yes
# Logins survive reboots (the RAM log doesn't).
/system logging add action=disk topics=account

# Winbox is the only way in; MAC-Winbox and discovery stay on the LAN for recovery.
/ip service disable telnet,ftp,www,ssh,api,api-ssl,reverse-proxy
/ip service set winbox available-from=172.19.10.0/24,172.19.20.0/24,172.19.90.0/24
/tool bandwidth-server set enabled=no
/tool mac-server set allowed-interface-list=LAN
/tool mac-server mac-winbox set allowed-interface-list=LAN
/tool mac-server ping set enabled=no
/ip neighbor discovery-settings set discover-interface-list=LAN
/ip cloud set ddns-enabled=auto update-time=no

# Never lock yourself out: admin is only disabled once another full user exists.
:if ([:len [/user find where group=full disabled=no name!=admin]] > 0) do={ /user disable [find name=admin] }
