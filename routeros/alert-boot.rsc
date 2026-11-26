# Source of /system script "alert-boot", loaded by alerts.rsc. Not imported on its own.
# The scheduler runs it after every boot. Test it: /system script run alert-boot

:local to [/system logging action get [find name=mail] email-to]
:local host [/system identity get name]
:local wan "no address yet"
:do { :set wan [/ip dhcp-client get [find interface=ether1-wan] address] } on-error={}

:local subject ($host . " restarted")
:local reason "It was shut down properly, so this was a planned restart or an update."
# Only this boot's memory log counts. A deploy's reset also logs "without proper shutdown", so check for it first.
:if ([:len [/log find where buffer=memory and message~"without proper shutdown"]] > 0) do={
  :set subject ($host . " restarted after a power cut or crash")
  :set reason "It wasn't shut down properly: the power was cut, or the router crashed."
}
:if ([:len [/log find where buffer=memory and message~"rsc: applied"]] > 0) do={
  :set subject ($host . " restarted with a new configuration")
  :set reason "It was reset to apply a new configuration (a deploy)."
}

:local body ($host . " (" . [/system resource get board-name] . ") started up again and has been up for " . [/system resource get uptime] . ".\n\n" . $reason . "\n\nIf you didn't restart it, check who logged in recently:\n  /log print where topics~\"account\"\n\nRouterOS " . [/system resource get version] . ", WAN " . $wan . "\n")

# The internet may still be coming up, so keep trying for about five minutes.
:local sent false
:for i from=1 to=10 do={
  :if (!$sent) do={ :do { /tool e-mail send to=$to subject=$subject body=$body; :set sent true } on-error={ :delay 30s } }
}
