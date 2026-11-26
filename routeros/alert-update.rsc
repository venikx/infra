# Source of /system script "alert-update", loaded by alerts.rsc. Not imported on its own.
# The scheduler runs it weekly; it only emails when MikroTik has a newer RouterOS. Test it: /system script run alert-update

/system package update check-for-updates
:delay 15s
:local installed [/system package update get installed-version]
:local latest [/system package update get latest-version]

:if ([:len $latest] > 0 && $latest != $installed) do={
  :local to [/system logging action get [find name=mail] email-to]
  :local host [/system identity get name]
  /tool e-mail send to=$to subject=($host . ": RouterOS " . $latest . " is available") body=("A newer RouterOS is out for " . $host . " (" . [/system resource get board-name] . ").\n\n  Installed  " . $installed . "\n  Available  " . $latest . " (" . [/system package update get channel] . ")\n\nRelease notes: https://mikrotik.com/download/changelogs\n\nTo update, in the " . $host . " terminal:\n  /system package update install\nOnce it's back, reboot once more so the bootloader updates too:\n  /system reboot\n")
}
