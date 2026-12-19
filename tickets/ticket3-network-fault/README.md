# Ticket 3 — The intern cannot see the shared folder

Pair: Yasmina Israilova + Temirlan Yermukhan. Machines: `lab01-ubuntu` (Ubuntu, bash) and `win11` (Windows 11, CMD), both on Yasmina's laptop, VirtualBox NAT network 10.0.2.0/24.
Who did what: Ubuntu — Temirlan; Windows — Yasmina. 

## 1. What was asked

> From: Madina S. (Accounts) · Subject: internet not working on the new machines
>
> "The intern cannot open the shared folder and says the internet is broken. I checked on my machine and everything is fine. Both new computers have the problem. It was working on Friday. Please fix today, we have reporting."

## 2. What was actually needed

- **"The internet is broken" is a symptom, not a diagnosis.** Madina's own machine works, so the office network and the internet connection are fine; the problem is inside the two new machines.
- **"It was working on Friday"** means something was *changed* on these machines. So the job is to find the changed setting, not to reinstall or swap network modes.
- **"Both new computers have the problem"** suggested one shared cause. It was not: the two machines had *different* faults (a routing setting on Linux, a firewall rule on Windows). Assuming one cause would have sent us looking for the same thing twice.
- **"Shared folder"** stands for any network resource. The target we set: each machine gets an address, reaches the gateway, reaches the internet by IP and by name — and still does after a restart.
- What the message leaves out and we would have asked: which shared folder (server name), what exactly the intern sees (error text), whether anything was installed or updated since Friday. With no answers we assumed: "shared folder" = the gateway/host on the local network plus the internet; the fault is a configuration change on each VM.
- Constraint from the brief: fix it properly — no switching the firewall off, no changing VirtualBox network mode, no restoring the `before-ticket3` snapshot.

## 3. What I did

**Linux** ([transcript-linux.md](transcript-linux.md)). Worked bottom-up over SSH. Adapters UP, address 10.0.2.3/24 from DHCP, gateway 10.0.2.1 answered — but `ip route` had **no default route**, so `ping 8.8.8.8` gave `Network is unreachable`. Dead ends: DNS (`resolv.conf`, `getent` were fine) and a suspected firewall (`iptables`/`ufw` empty) after the first ping after a temporary `ip route add default` lost packets. Root cause in `/etc/netplan/00-installer-config.yaml`: `dhcp4-overrides: use-routes: false` — DHCP gave the address but its gateway was ignored. Fix: `use-routes: true`, removed my manual route, `netplan apply` → `default via 10.0.2.1 proto dhcp`. After reboot (`uptime -s` = 10:04:59): gateway, 8.8.8.8, google.com and the second (host-only) adapter 192.168.56.1 all answer.

**Windows** ([transcript-windows.md](transcript-windows.md)). Adapter connected and the route table looked normal at first, but `ping` even to the gateway gave **General failure**. `ipconfig /all` showed an APIPA address **169.254.76.213** with no gateway: DHCP was not answering. The DHCP Client service was running and `ipconfig /renew` hung, while Ubuntu on the same NAT network got DHCP fine — so the block was inside Windows. Firewall profiles were the normal `BlockInbound,AllowOutbound`, but searching all rules for "block" found exactly one: **`Delivery Optimization (Outbound)`** — Out, all profiles, any protocol, any address, no program, Action **Block**. A harmless-sounding name on a rule that blocks *all* outgoing traffic, including the DHCP request. Fix: deleted only that rule (`netsh advfirewall firewall delete rule name=...`), firewall stays ON. `ipconfig /renew` → 10.0.2.4 at once. After reboot: address, gateway, 8.8.8.8, google.com OK; firewall ON; rule gone.

Open question we could not explain: on 15.12 (before we started on Windows) `ipconfig` showed a valid 10.0.2.4 lease, although the rule was presumably already there. Possibly the lease was still cached from before the fault; we did not test it further.

**Decisions and alternatives.**
- *Linux — `use-routes: true` vs. a static `routes: - to: default via: 10.0.2.1` in netplan.* A static route would also survive reboot, but it hard-codes 10.0.2.1: if the network's gateway ever changes, the machine breaks again. Letting DHCP supply the gateway restores the original behaviour ("it was working on Friday"). Trade-off: we depend on the DHCP server giving a correct gateway. We also kept the manual `ip route add` only as a test and deleted it before `netplan apply`, so the final state proves the config, not the manual command.
- *Windows — delete the rule vs. disable it (`set rule ... new enable=no`) vs. turn the firewall off.* Turning the firewall off would "work" but leaves the machine unprotected and hides the fault (the brief forbids it). Disabling the rule keeps it as a trap someone could re-enable by its innocent name. We deleted it, after saving its full definition to `win-fw-badrule.txt` so nothing is lost. Trade-off: if this rule had been put there on purpose by an admin, deleting it loses that intent — the saved file lets it be recreated.
- *Neither VM:* no snapshot restore and no change of VirtualBox network mode — both would make the symptom disappear without finding what changed.

**Which shell made the fault easier to find: bash.** On Linux each command answers one question in a short output (`ip route` either has a `default` line or not), and the cause was a readable text file that `cat` shows in full. On Windows the key evidence was buried: `netsh advfirewall firewall show rule name=all` prints hundreds of rules (324 KB), the summary `show allprofiles` said "AllowOutbound" and looked healthy, and the misleading rule name hid it — we only found it by dumping to a file and filtering with `findstr`. In bash `grep` would have done the same, but in CMD we also lost time when a long pasted command was split into two.

## 4. Evidence

| File | What it proves |
|---|---|
| [linux-before-fault.txt](evidence/linux-before-fault.txt) | Ubuntu reached 8.8.8.8 and google.com before the fault ("it was working on Friday") |
| [windows-before-fault.txt](evidence/windows-before-fault.txt) | **Empty (0 bytes)** — the redirection on 14.12 did not save anything; cannot be honestly recreated after the fault |
| [linux-ipaddr-before.txt](evidence/linux-ipaddr-before.txt) | Ubuntu had valid addresses on both adapters during the fault |
| [linux-route-before.txt](evidence/linux-route-before.txt) | No default route during the fault |
| [linux-netplan-before.txt](evidence/linux-netplan-before.txt) | The cause: `use-routes: false` |
| [linux-netplan-after.txt](evidence/linux-netplan-after.txt) | The fix in the config: `use-routes: true` |
| [linux-route-after.txt](evidence/linux-route-after.txt) | Default route now comes from DHCP (`proto dhcp`) |
| [linux-route-after-reboot.txt](evidence/linux-route-after-reboot.txt) | Default route still there after reboot |
| [linux-ping-after-reboot.txt](evidence/linux-ping-after-reboot.txt) | First ping after boot lost all packets (kept on purpose — see transcript row 24) |
| [linux-ping-after-reboot-2.txt](evidence/linux-ping-after-reboot-2.txt) | Repeat ping after reboot: 0% loss |
| [win-ipconfig-before.txt](evidence/win-ipconfig-before.txt) | Windows on 15.12: 10.0.2.4 with gateway (saved from PowerShell, may be UTF-16) |
| [win-fw-out.txt](evidence/win-fw-out.txt) | The failed first attempt to save outbound rules (pasted command split) |
| [win-ipconfig-fault.txt](evidence/win-ipconfig-fault.txt) | During the fault: APIPA 169.254.76.213, no gateway — DHCP not answering |
| [win-fw-rules.txt](evidence/win-fw-rules.txt) | All firewall rules; only one with `Action: Block` (line 428) |
| [win-fw-badrule.txt](evidence/win-fw-badrule.txt) | The cause: the disguised outbound Block-everything rule |
| [win-tests-after-fix.txt](evidence/win-tests-after-fix.txt) | After deleting the rule: gateway, 8.8.8.8, google.com, nslookup all work |
| [win-after-reboot.txt](evidence/win-after-reboot.txt) | After reboot: address, pings OK, firewall ON, bad rule gone |

## 5. What I would do differently

- **Windows:** I looked at the firewall *profiles* (`show allprofiles`), saw "AllowOutbound" and almost moved on. Next time I check `ipconfig /all` **first** after a "General failure" — a 169.254 address immediately says "DHCP didn't answer" — and then list *rules*, not just profiles, filtering for `Block` straight away.
- **Linux:** after the temporary `ip route add default` the first ping lost all packets and I started suspecting a firewall; it was only the first packets after the change. Next time I repeat a failed ping once before changing my hypothesis.
- **Process:** the `windows-before-fault.txt` baseline was empty and nobody checked it on the day. I would open each evidence file right after creating it. And on Windows I would run everything in CMD from the start (rows 1–5 were in PowerShell).
