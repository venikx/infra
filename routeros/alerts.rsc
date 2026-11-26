# hAP: email alerts through Fastmail. Imported by hap.rsc.
# secrets.rsc provides smtpUser (your Fastmail login), smtpPassword (an app password with SMTP access),
# alertFrom ("hap <you@yourdomain>", an address your Fastmail account may send as) and alertTo.
# Test: /system script run alert-boot sends a "restarted" email right away.

:global smtpUser; :global smtpPassword; :global alertFrom; /tool e-mail set server=smtp.fastmail.com port=465 tls=yes user=$smtpUser password=$smtpPassword from=$alertFrom
# Where alerts go. No logging rule uses this action; the alert scripts read the address from it.
:global alertTo; /system logging action add name=mail target=email email-to=$alertTo

# Script sources come from alert-boot.rsc, alert-login.rsc and alert-update.rsc.
/system script
add name=alert-boot source=[/file get alert-boot.rsc contents]
add name=alert-login source=[/file get alert-login.rsc contents]
add name=alert-update source=[/file get alert-update.rsc contents]
/system scheduler
add name=alert-boot start-time=startup on-event=":delay 60s; /system script run alert-boot"
add name=alert-login interval=1m on-event="/system script run alert-login"
add name=alert-update interval=1w on-event="/system script run alert-update"
