# Lab 7 — рабочий лог (заполняется по ходу, из реальных скриншотов)

Start: 17:18 (05:18 PM), 2026-12-06

| # | Challenge | Command | Time |
|---|-----------|---------|------|
| 1 | Print the current folder | `cd` | 17:21 |
| 2 | Create C:\dojo\a\b\c with one command | `mkdir C:\dojo\a\b\c` | 17:21 |
| 3 | Write today's date into C:\dojo\info.txt | `date /t > C:\dojo\info.txt` | 17:21 |
| 4 | Append computer name, print the file | `echo %COMPUTERNAME% >> C:\dojo\info.txt` then `type C:\dojo\info.txt` | 17:23 |
| 5 | Home folder and computer name from env vars | `echo %USERPROFILE% %COMPUTERNAME%` | 17:24 |
| 6 | List net*.exe in System32 | `dir C:\Windows\System32\net*.exe` | 17:24 |
| 7 | Count .dll files in System32 | `dir /b C:\Windows\System32\*.dll \| find /c /v ""` | 17:27 |
| 8 | Only IPv4 and default gateway lines | `ipconfig \| findstr "IPv4 Gateway"` | 17:27 |
| 9 | MAC address | `getmac` | 17:27 |
| 10 | Ping default gateway exactly twice | `ping -n 2 10.0.2.1` | 17:29 |
| 11 | IP of ubuntu.com and which DNS answered | `nslookup ubuntu.com` | 17:29 |
| 12 | Route to 8.8.8.8 without name lookups | `tracert -d 8.8.8.8` | 17:29 |
| 13 | Which PID listens on port 135 | `netstat -ano \| findstr :135` | 17:33 (redo; first run 17:30) |
| 14 | Turn that PID into a program name | `tasklist /fi "PID eq 896"` | 17:33 |
| 15 | Start Notepad, end it from the command line | `start notepad` then `taskkill /im notepad.exe` | 17:36 |
| 16 | Every svchost.exe with its services | `tasklist /svc /fi "imagename eq svchost.exe"` | 17:37 |
| 17 | Files in C:\Windows\Logs (and below) changed in last 7 days | `forfiles /p C:\Windows\Logs /s /d +11/29/2026 /c "cmd /c echo @fdate @path"` | 17:40 |
| 18 | When this machine last booted, one line | `systeminfo \| find "System Boot Time"` (Administrator window) | 17:50 (redo as admin; first run 17:46 in normal window) |
| 19 | Mirror C:\dojo to C:\dojo-copy, skip *.txt, write a log | `robocopy C:\dojo C:\dojo-copy /MIR /XF *.txt /LOG:%USERPROFILE%\robocopy-dojo.log` | 17:52 |

Notes: 19 -> read `robocopy /? | more`; switches /MIR, /XF, /LOG:file. Log: 5 dirs copied, Files total 1 / copied 0 / skipped 1 (info.txt excluded).
Notes: 19 first try 17:51 failed: `/LOG:C:\robocopy-dojo.log` -> "ERROR 5 (0x00000005) Opening Log File ... Access is denied" + "Invalid Parameter #6" — normal user can't write to the root of C:\. Fix: log into %USERPROFILE%.
Notes: 18 -> System Boot Time: 12/6/2026, 5:15:04 PM. Ran in the normal (non-admin) window by accident — worked anyway; systeminfo boot time does not actually need admin.
Notes: 17 -> read `forfiles /? | more`: "/D date — Selects files with a last modified date greater than or equal to (+), or less than or equal to (-)". So +date = last 7 days. Output: files dated 11/30–12/6/2026; 2x "Access is denied" (MeasuredBoot, Telephony) in normal window.

Notes: 16 -> PID 896 hosts RpcEptMapper, RpcSs (explains who listens on 135).

Notes: 13 -> PID 896 (0.0.0.0:135 and [::]:135 LISTENING). First try of 14 failed: typed placeholder literally -> "ERROR: The search filter cannot be recognized." Fixed with real PID: 896 = svchost.exe (Services, session 0).
Notes: 10 -> 2/2 replies; 11 -> DNS 192.168.0.1, ubuntu.com 185.125.190.20/.21/.29 (+3 IPv6); 12 -> only 1 hop shown (VirtualBox NAT hides intermediate hops), 8.8.8.8 ~90 ms.
Notes: 7 -> 3441 dll; IPv4 10.0.2.4, gateway 10.0.2.1; MAC 08-00-27-23-A1-3C.
Notes: computer = DESKTOP-KNR8RCS, home = C:\Users\yasmin; task 6 found 11 files.
