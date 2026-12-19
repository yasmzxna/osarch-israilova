# Transcript — Windows (win11), CMD

Note: rows 1–5 (15.12.2026) were run by mistake in **PowerShell as Administrator**, not CMD; the commands are the same CMD tools (`netsh`, `ipconfig`, `route`). From row 6 (17.12.2026) everything is in **CMD as Administrator**. Rows 1–11 were typed by me; from row 13 the commands were typed into the VM's CMD by an AI assistant (Claude) controlling the VirtualBox window, with me watching — declared in the AI table of the root README.

| # | Command | Expected | Got | Concluded |
|---|---|---|---|---|
| 1 | `mkdir C:\evidence` | folder created | created; on a second run `An item ... already exists` | harmless repeat; evidence goes to C:\evidence inside the VM |
| 2 | `netsh interface show interface` | Ethernet Enabled / Connected | `Enabled  Connected  Dedicated  Ethernet` | adapter is up — layer 1–2 not the problem |
| 3 | `ipconfig /all > C:\evidence\win-ipconfig-before.txt` | address in 10.0.2.0/24, gateway, DNS | IPv4 10.0.2.4, mask 255.255.255.0, gateway 10.0.2.1, DHCP server 10.0.2.2, DNS 192.168.0.1, DHCP enabled | addressing looks sensible (Ubuntu got the same DNS from DHCP) |
| 4 | `route print` | `0.0.0.0 → 10.0.2.1` | `0.0.0.0 0.0.0.0 10.0.2.1 10.0.2.4 25`; no persistent routes | default route present — Windows fault is **not** the same as on Ubuntu |
| 5 | (session stopped, VM shut down; continued 17.12) | | | |
| 6 | `ping 10.0.2.1` | reply from the gateway | `General failure.` ×4, 100% loss | packets do not even leave this machine — the stack itself refuses to send |
| 7 | `ping 8.8.8.8` | reply | `General failure.` ×4 | consequence of row 6 |
| 8 | `ping google.com` | reply | `could not find host google.com` | looks like DNS, but DNS server cannot be reached because of row 6 |
| 9 | `nslookup google.com` | answer from 192.168.0.1 | `DNS request timed out`, Server UnKnown 192.168.0.1 | **dead end:** DNS is a symptom, not the cause |
| 10 | `type C:\Windows\System32\drivers\etc\hosts` | only comments | only the default sample comments | hosts file not overriding anything — ruled out |
| 11 | `netsh advfirewall show allprofiles` | ON, BlockInbound,AllowOutbound | all three profiles ON, `BlockInbound,AllowOutbound` | default policy allows outbound — but a specific outbound **rule** could still block; check rules next |
| 12 | `netsh advfirewall firewall show rule name=all dir=out > C:\evidence\win-fw-out.txt` | file saved | the line wrapped when pasted: CMD ran `dir=out > ...` as a separate command → `File Not Found`, rules printed to screen | **dead end / my mistake:** paste broke the command; `findstr` on the missing file found nothing |
| 13 | `ipconfig /all > C:\evidence\win-ipconfig-fault.txt` | 10.0.2.4 like on 15.12 | `Autoconfiguration IPv4 Address 169.254.76.213`, mask 255.255.0.0, **no default gateway**, DNS fec0:0:0:ffff::1 | DHCP did not answer → Windows gave itself an APIPA address. Explains row 6: 10.0.2.1 is not on its subnet and there is no gateway, so the stack cannot send ("General failure") |
| 14 | `sc query dhcp` / `sc qc dhcp` | DHCP Client running, auto | `RUNNING`, `AUTO_START` | **dead end:** DHCP client service is fine — the requests are being sent but get no answer, or are not allowed out |
| 15 | `ipconfig /renew` | new lease 10.0.2.x | hung for ~2 min with no result, stopped with Ctrl+C | DHCP traffic is not getting through. On the host the VirtualBox NAT-network DHCP processes were running, and Ubuntu on the same network got DHCP — so the block is inside Windows |
| 16 | `netsh advfirewall firewall show rule name=all > C:\evidence\win-fw-rules.txt` + `findstr /n /i "block" ...` | maybe nothing | exactly one hit: line 428 `Action: Block` | one blocking rule among all rules — look at it |
| 17 | `more +412 C:\evidence\win-fw-rules.txt` | rule details | `Delivery Optimization (Outbound)`, Enabled Yes, Direction Out, Profiles Domain,Private,Public, Remote IP Any, Protocol Any, Action Block | suspicious: a name that sounds like a normal Windows rule, but it blocks *everything* going out |
| 18 | `netsh advfirewall firewall show rule name="Delivery Optimization (Outbound)" verbose > C:\evidence\win-fw-badrule.txt` | a Program/Service filter | no Program, no Service, Protocol Any, Rule source: Local Setting | **root cause:** a local rule blocking all outbound traffic on every profile, disguised with a harmless name. It also blocks the DHCP request (UDP 67), hence the 169.254 address |
| 19 | `netsh advfirewall firewall delete rule name="Delivery Optimization (Outbound)"` | `Deleted 1 rule(s).` | `Deleted 1 rule(s). Ok.` | removed only the bad rule; firewall stays ON (not "fixed" by switching it off) |
| 20 | `ipconfig /renew` | lease 10.0.2.x | IPv4 10.0.2.4, mask 255.255.255.0, gateway 10.0.2.1 — in seconds | DHCP works again → confirms the cause |
| 21 | `ping -n 2 10.0.2.1`, `ping -n 4 8.8.8.8`, `ping -n 2 google.com`, `nslookup google.com` → [win-tests-after-fix.txt](evidence/win-tests-after-fix.txt) | replies, name resolves | gateway 2/2 <1 ms; 8.8.8.8 4/4 ~95 ms; google.com → 142.251.20.100 2/2; nslookup answers via 192.168.0.1 | network, internet and names all work; deleting a rule is a permanent change (stored in the firewall policy), so it should survive reboot |
| 22 | `shutdown /r /t 0` | VM restarts | restarted | reboot test next |
| 23 | after login: `ipconfig` → [win-after-reboot.txt](evidence/win-after-reboot.txt) | 10.0.2.4 + gateway | IPv4 10.0.2.4, mask 255.255.255.0, gateway 10.0.2.1 | DHCP works straight after boot |
| 24 | `ping -n 2 10.0.2.1`, `ping -n 4 8.8.8.8`, `ping -n 2 google.com` (same file) | replies | 2/2, 4/4 (~95 ms), 2/2 → 142.251.20.100 | gateway, internet by IP and by name all work after reboot |
| 25 | `netsh advfirewall show allprofiles state` + `netsh advfirewall firewall show rule name="Delivery Optimization (Outbound)"` (same file) | firewall ON, rule gone | all three profiles `ON`; `No rules match the specified criteria.` | fix survives reboot, and the firewall itself is still protecting the machine |
