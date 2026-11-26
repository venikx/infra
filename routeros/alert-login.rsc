# Source of /system script "alert-login", loaded by alerts.rsc. Not imported on its own.
# The scheduler runs it every minute. It emails each login and failed login logged since its last run;
# if sending fails, it tries again the next minute. Test it: log out and back in, wait a minute.

# Only the memory log: the disk copies (account logging in common.rsc) would repeat logins and survive reboots.
# alertLoginLast is the last line already handled. Both it and the memory log are cleared on reboot.
:global alertLoginLast
:local to [/system logging action get [find name=mail] email-to]
:local host [/system identity get name]
:local lines [/log find where buffer=memory and ((topics~"account" and message~"logged in") or (topics~"critical" and message~"login failure"))]
:local new ([:typeof $alertLoginLast] = "nothing" || [:typeof [:find $lines $alertLoginLast]] = "nil")
:local failed false
:local sent 0
:local more 0
:local prev ""

:foreach l in=$lines do={
  :if ($new && !$failed) do={
    :local msg [/log get $l message]
    :local when [/log get $l time]
    :if ([:pick $msg 0 5] = "user ") do={ :set msg [:pick $msg 5 [:len $msg]] }
    # Winbox can log the same login twice in the same second; mail it once.
    :if (($msg . $when) = $prev) do={
      :set alertLoginLast $l
    } else={
      :set prev ($msg . $when)
      # At most three emails per run; the rest go into one summary below.
      :if ($sent < 3) do={
        :local body ("Someone logged in to " . $host . ": " . $msg . ",\nat " . $when . ".\n\nIf this wasn't you, change the password and check:\n  /log print where topics~\"account\"\n")
        :if ($msg ~ "login failure") do={
          :set body ("A login to " . $host . " failed: " . $msg . ",\nat " . $when . ".\n\nOne mistyped password is harmless. Repeated failures mean someone is guessing passwords.\n")
        }
        :do { /tool e-mail send to=$to subject=($host . ": " . $msg) body=$body; :set alertLoginLast $l; :set sent ($sent + 1) } on-error={ :set failed true }
      } else={
        :set more ($more + 1)
        :set alertLoginLast $l
      }
    }
  }
  :if ($l = $alertLoginLast) do={ :set new true }
}

# A burst (a backlog, or someone guessing passwords) becomes one summary instead of an email per line.
:if ($more > 0) do={
  :do { /tool e-mail send to=$to subject=($host . ": " . $more . " more logins or failed logins") body=("There were " . $more . " more logins or failed logins on " . $host . " than fit in individual emails.\n\nSee them all with:\n  /log print where topics~\"account\" or message~\"login failure\"\n") } on-error={}
}
