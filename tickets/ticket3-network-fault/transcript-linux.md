# Transcript — Linux (lab01-ubuntu), bash

Worked over SSH from the host (`ssh -p 2222 yasmina@127.0.0.1`, NAT-network port forward), because pasting into the VirtualBox console did not work. Session date: 15.12.2026.

| # | Command | Expected | Got | Concluded |
|---|---|---|---|---|
| 1 | `ip link` | enp0s3 and enp0s8 UP | both `state UP`, LOWER_UP | layer 1–2 fine on both adapters |
| 2 | `ip addr \| tee ~/evidence/linux-ipaddr-before.txt` | address on enp0s3 in 10.0.2.0/24 | address shown, but `tee: ... No such file or directory` | **dead end / my mistake:** `~/evidence` did not exist yet, nothing saved. Address itself: enp0s3 10.0.2.3/24 (dynamic), enp0s8 192.168.56.101/24 — DHCP answered on both |
| 3 | `ip route \| tee ~/evidence/linux-route-before.txt` | `default via 10.0.2.1` | same tee error; routes: 10.0.2.0/24, 10.0.2.1, `192.168.0.1 via 10.0.2.1`, 192.168.56.0/24 — **no default route** | suspect: without a default route nothing can leave the local network |
| 4 | `mkdir -p ~/evidence`, then rows 2–3 again with tee | files saved | saved: [linux-ipaddr-before.txt](evidence/linux-ipaddr-before.txt), [linux-route-before.txt](evidence/linux-route-before.txt) | evidence captured before any change |
| 5 | `ping -c 4 10.0.2.1` | reply from the gateway | 4/4, 0% loss, ~0.6 ms | gateway reachable; local network fine |
| 6 | `ping -c 4 8.8.8.8` | reply | `connect: Network is unreachable` | kernel has no route for 8.8.8.8 — matches missing default route |
| 7 | `ping -c 2 google.com` | — | `connect: Network is unreachable` | not "Temporary failure in name resolution", so the name probably resolved; DNS is not the first suspect |
| 8 | `cat /etc/resolv.conf` | a nameserver line | `nameserver 127.0.0.53` (systemd-resolved stub) | **dead end:** DNS config looks normal |
| 9 | `getent hosts google.com` | an address | `2a00:1450:400f:806::200e google.com` | DNS works — ruled out |
| 10 | `sudo ip route add default via 10.0.2.1` | default route appears | `ip route` now shows `default via 10.0.2.1 dev enp0s3` | temporary fix applied (will not survive reboot) |
| 11 | `ping -c 4 8.8.8.8` | reply | 4 sent, 0 received, 100% loss | **dead end:** temporary fix did not seem to help — started suspecting a second fault (filter) |
| 12 | `ping -c 2 google.com` | reply | resolved to 142.251.38.110, 100% loss | DNS definitely fine; traffic still not coming back |
| 13 | `ls -l /etc/netplan/` | one yaml | `00-installer-config.yaml`, root, 14 Dec 12:37 | config file found |
| 14 | `sudo cat /etc/netplan/*.yaml` ([before](evidence/linux-netplan-before.txt)) | `dhcp4: true` | `dhcp4: true` + `dhcp4-overrides: use-routes: false` | **root cause:** DHCP gives the address but its routes (incl. the default gateway) are ignored |
| 15 | `ping -c 4 8.8.8.8` (again) | reply | 4/4, 0% loss, ~90 ms | temporary fix works; row 11 was only the first packets after the change |
| 16 | `sudo iptables -S` | ACCEPT policies | `-P INPUT/FORWARD/OUTPUT ACCEPT`, no rules | **dead end:** no filtering |
| 17 | `sudo ufw status verbose` | inactive | `Status: inactive` | **dead end:** no firewall — suspicion from row 11 was wrong |
| 18 | `sudo cp /etc/netplan/00-installer-config.yaml /root/netplan-backup.yaml` | — | done | backup before editing |
| 19 | `sudo sed -i 's/use-routes: false/use-routes: true/' /etc/netplan/00-installer-config.yaml` | file changed | [after](evidence/linux-netplan-after.txt): `use-routes: true` | permanent fix in the config |
| 20 | `sudo ip route del default via 10.0.2.1` then `sudo netplan apply` | default route comes back from DHCP | `default via 10.0.2.1 dev enp0s3 proto dhcp` ([route-after](evidence/linux-route-after.txt)) | route is now given by DHCP via netplan, not by my manual command |
| 21 | `ping -c 4 8.8.8.8` | reply | 4/4, 0% loss | fixed without the manual route |
| 22 | `sudo reboot`, reconnect, `ip route` ([after reboot](evidence/linux-route-after-reboot.txt)) | default via 10.0.2.1 proto dhcp | same | fix survives reboot |
| 23 | `ping -c 4 10.0.2.1` | reply | 4/4, 0% loss | gateway OK after reboot |
| 24 | `ping -c 4 8.8.8.8 \| tee ...` ([file](evidence/linux-ping-after-reboot.txt)) | reply | 100% loss | unexpected — checked further before concluding |
| 25 | `ping -c 2 google.com` | reply | 2/2, 0% loss (142.251.38.110) | names and internet work after reboot |
| 26 | `ping -c 2 192.168.56.1` | reply from host (2nd adapter) | 2/2, 0% loss | host-only adapter still works |
| 27 | `ping -c 4 8.8.8.8` | reply | 4/4, 0% loss ([file](evidence/linux-ping-after-reboot-2.txt)) | row 24 was the first packets after boot, same as row 11 |
| 28 | `ip route get 8.8.8.8` / `ip rule` | via 10.0.2.1 / 3 default rules | `8.8.8.8 via 10.0.2.1 dev enp0s3`; only local, main, default | no hidden policy routing — nothing else broken |
| 29 | `uptime -s` | boot time after the fix | 2026-12-15 10:04:59 | confirms rows 22–28 really are after a reboot |
