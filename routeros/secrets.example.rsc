# Copy to secrets.rsc (gitignored) and fill in. Escape " \ and $ inside the quotes with a backslash.
# Every value is required unless marked optional: a missing one makes its line fail and stops the deploy partway.
:global wifiHomeSsid "home network name"
:global wifiHomePsk "home passphrase, 8-63 characters"
:global wifiGuestSsid "guest network name"
:global wifiGuestPsk "guest passphrase, 8-63 characters"
# Optional, from `wg genkey`. Left empty, every deploy makes a new WireGuard key and clients need updating.
:global wgPrivateKey ""
# WireGuard listen port (hAP only), any free UDP port. Changing it means updating the endpoint on every client.
:global wgPort 51820

# DHCP reservations (hAP only): MAC addresses of the machines with a fixed LAN address.
# Their addresses are in hap-network.rsc; a new reservation needs a global here and a lease line there.
:global nasMac "AA:BB:CC:DD:EE:FF"
:global earthMac "AA:BB:CC:DD:EE:FF"

# Email alerts (hAP only). smtpPassword is a Fastmail app password with SMTP access.
# alertFrom must be an address your Fastmail account is allowed to send as.
:global smtpUser "you@fastmail.com"
:global smtpPassword "app password"
:global alertFrom "hap <alerts@yourdomain>"
:global alertTo "you@yourdomain"
