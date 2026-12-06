# Lab 7 — CLI dojo
Pair: Yasmina (solo, at home) · Started: 17:18 · Finished: 18:15 · Date: 2026-12-06

Windows 11 guest (`win11`, VirtualBox), Command Prompt only (`C:\...>` prompt, no `PS`).
Window 1: normal cmd. Window 2: cmd "Run as administrator" (challenges 18 and 20).
Times are from `time /t` run right after each challenge.

| # | Challenge | Command | Time |
|---|-----------|---------|------|
| 1 | Print the current folder | `cd` | 17:21 |
| 2 | Create `C:\dojo\a\b\c` with one command | `mkdir C:\dojo\a\b\c` | 17:21 |
| 3 | Write today's date into `C:\dojo\info.txt` | `date /t > C:\dojo\info.txt` | 17:21 |
| 4 | Append the computer name, print the file | `echo %COMPUTERNAME% >> C:\dojo\info.txt` then `type C:\dojo\info.txt` | 17:23 |
| 5 | Home folder and computer name from env variables | `echo %USERPROFILE% %COMPUTERNAME%` | 17:24 |
| 6 | Every `.exe` in System32 starting with "net" | `dir C:\Windows\System32\net*.exe` | 17:24 |
| 7 | Count the `.dll` files in System32 | `dir /b C:\Windows\System32\*.dll \| find /c /v ""` | 17:27 |
| 8 | Only IPv4 and default gateway lines | `ipconfig \| findstr "IPv4 Gateway"` | 17:27 |
| 9 | MAC address of the adapter | `getmac` | 17:27 |
| 10 | Ping the default gateway exactly two times | `ping -n 2 10.0.2.1` | 17:29 |
| 11 | IP of ubuntu.com and which DNS server answered | `nslookup ubuntu.com` | 17:29 |
| 12 | Route to 8.8.8.8 without name lookups | `tracert -d 8.8.8.8` | 17:29 |
| 13 | Which PID listens on port 135 | `netstat -ano \| findstr :135` | 17:33 |
| 14 | Turn that PID into a program name | `tasklist /fi "PID eq 896"` | 17:33 |
| 15 | Start Notepad, end it from the command line | `start notepad` then `taskkill /im notepad.exe` | 17:36 |
| 16 | Every `svchost.exe` with its services | `tasklist /svc /fi "imagename eq svchost.exe"` | 17:37 |
| 17 | Files in `C:\Windows\Logs` (and below) changed in the last 7 days | `forfiles /p C:\Windows\Logs /s /d +11/29/2026 /c "cmd /c echo @fdate @path"` | 17:40 |
| 18 | When the machine last booted, one line (Administrator) | `systeminfo \| find "System Boot Time"` | 17:50 |
| 19 | Mirror `C:\dojo` to `C:\dojo-copy`, skip `*.txt`, write a log | `robocopy C:\dojo C:\dojo-copy /MIR /XF *.txt /LOG:%USERPROFILE%\robocopy-dojo.log` | 17:52 |
| 20 | Check protected system files without repairing (Administrator) | `sfc /verifyonly` | 18:15 |

### Results worth noting
- 5: `C:\Users\yasmin`, computer `DESKTOP-KNR8RCS`. 6: 11 files. 7: **3441** DLLs.
- 8: IPv4 `10.0.2.4`, gateway `10.0.2.1`. 9: MAC `08-00-27-23-A1-3C`. 10: 2 sent / 2 received.
- 11: answered by DNS `192.168.0.1`; ubuntu.com = 185.125.190.20 / .21 / .29 (+3 IPv6).
- 12: only one hop shown — VirtualBox NAT hides the hops in between.
- 13/14/16: port 135 is held by PID 896 = `svchost.exe`, which hosts `RpcEptMapper, RpcSs` (the RPC endpoint mapper).
- 18: System Boot Time 12/6/2026, 5:15:04 PM.
- 19: 5 folders copied, 1 file (`info.txt`) skipped by `/XF *.txt`.
- 20: "Windows Resource Protection did not find any integrity violations." — every protected system file matches its original; nothing is corrupted, so no repair (`sfc /scannow`) is needed. `/verifyonly` only checks and changes nothing.

Screenshots of the console after each block (backup only — the evidence is the text file): `screenshots/`.

## Read the help
- **17: `forfiles /?`** — the switch that selects by date is `/D`: "Selects files with a last modified date greater than or equal to (+), or less than or equal to (-)". So `/D +11/29/2026` (date format MM/dd/yyyy, 7 days before 12/06/2026) = changed in the last 7 days. `/D -7` would mean *older* than 7 days. Also `/P` (start folder), `/S` (recurse), `/C` with `@fdate @path`.
- **19: `robocopy /?`** — `/MIR` (mirror a directory tree), `/XF file [file]...` (eXclude Files matching the given names/wildcards), `/LOG:file` (output status to a log file, overwrite).

## Five hardest
`evidence/output-for-five-hardest.txt` — output of challenges **13, 16, 17, 18, 19**, each re-run with `>>` under an `=== N: ... ===` header line (18 was added last, from the Administrator window, so it is at the end of the file). Made in the guest as `C:\dojo\evidence\output-for-five-hardest.txt`, copied to the host with `type ... | clip` (VirtualBox shared clipboard).

## What did not work the first time
- 14: typed the placeholder literally (`tasklist /fi "PID eq ЧИСЛО"`) → `ERROR: The search filter cannot be recognized.` Fixed by putting the real PID (896) from challenge 13.
- 18: first ran it in the normal window (17:46) — it worked, but re-ran it in the Administrator window as the brief asks (17:50).
- 19: `/LOG:C:\robocopy-dojo.log` → `ERROR 5 (0x00000005) Opening Log File ... Access is denied` — a normal user cannot create files in the root of `C:\`. Moved the log to `%USERPROFILE%`.
- 12: expected many hops, got one — NAT in VirtualBox.

## AI use
Claude (Anthropic) explained each challenge and gave the commands; I typed challenges 1–19 myself. Claude guided me with 20 task and helped to collect evidence
