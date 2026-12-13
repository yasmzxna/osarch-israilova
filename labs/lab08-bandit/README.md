# Lab 8 — Bandit 0–12, and our first bash script
Arsen Yermakanov, Yasmina Israilova (CYB-5), duo work · Date: 13 December 2026

Played from our Ubuntu guest in UTM. Passwords are kept in private local folders outside the repo (`~/bp/`), not committed here.

## Division of work

- **Arsen:** Solved Bandit levels 0–6 (file navigation, hidden/special filenames, permissions/size filtering) and wrote the initial connection logic in `scripts/bandit.sh`.
- **Yasmina:** Solved Bandit levels 7–12 (text processing, encodings, nested archive extraction), added input validation and error handling to `scripts/bandit.sh`, and collected the terminal evidence logs.

## Levels

We ran each command as `ssh banditN@bandit.labs.overthewire.org -p 2220 '<command>'` from the guest, so the output came back to our terminals and we piped the passwords straight into our local private files.

| Level | Solved by | Command | Reasoning (one sentence) |
|---|---|---|---|
| 0 → 1 | Arsen | `cat readme` | The level page says the password is in `readme` in the home folder, and `ls -la` showed it there. |
| 1 → 2 | Arsen | `cat ./-` | The file is called `-`, and `cat -` would read standard input, so a path starting with `./` was used to force it as a file name. |
| 2 → 3 | Arsen | `cat ./*` | `ls -la` showed one file, `--spaces in this filename--`; the `./` stops the leading `--` being read as an option and the glob keeps the spaces as one argument. |
| 3 → 4 | Arsen | `ls -la inhere` then `cat inhere/.* 2>/dev/null` | The goal says the file is hidden, `ls -la` showed `...Hiding-From-You` (starts with a dot), and `.*` matches it while `2>/dev/null` hides the errors for `.` and `..`. |
| 4 → 5 | Arsen | `file inhere/*` then `cat` of the one that says ASCII text | The goal says the password is the only human-readable file, and `file` showed only `-file07` as "ASCII text", the rest were "data". |
| 5 → 6 | Arsen | `find inhere -type f -size 1033c ! -executable` | The goal gives three properties (human-readable, 1033 bytes, not executable) and `find` can test size and executable at once; it found only `inhere/maybehere07/.file2`. |
| 6 → 7 | Arsen | `find / -user bandit7 -group bandit6 -size 33c 2>/dev/null` | The file can be anywhere on the server, so we searched from `/` by owner, group and size, and `2>/dev/null` removed all the "Permission denied" lines; it found `/var/lib/dpkg/info/bandit7.password`. |
| 7 → 8 | Yasmina | `grep millionth data.txt` | The password is next to the word "millionth" in a 98567-line file, so `grep` for that word prints just the one line. |
| 8 → 9 | Yasmina | `sort data.txt \| uniq -u` | The password is the only line that appears once; `uniq` only compares neighbouring lines, so it had to be sorted with `sort` first, and `-u` keeps only the unique one. |
| 9 → 10 | Yasmina | `strings data.txt \| grep ===` | `file` said the file is "data" (binary), so `strings` pulls out the readable parts and the goal says the password comes after several `=` signs. |
| 10 → 11 | Yasmina | `base64 -d data.txt` | The goal says the file is base64 encoded, so `base64 -d` decodes it. |
| 11 → 12 | Yasmina | `tr 'A-Za-z' 'N-ZA-Mn-za-m' < data.txt` | All letters are rotated by 13 (ROT13), so `tr` maps every letter back 13 places in both cases. |
| 12 → 13 | Yasmina | `cd "$(mktemp -d)"`, `cp ~/data.txt .`, `xxd -r data.txt > f`, then `file f` and gunzip / bunzip2 / `tar xf` again and again | The file is a hexdump of a file compressed many times, and the home folder is read-only, so the work was done in a temp folder by reversing the hexdump and using `file` after each step to see what to unpack next (gzip → bzip2 → gzip → tar → tar → bzip2 → tar → gzip → ASCII text, 9 steps). |

## The script

`scripts/bandit.sh` connects us to a level: `./scripts/bandit.sh 5` runs `ssh bandit5@bandit.labs.overthewire.org -p 2220`. It replaces the repetitive command we typed at every level in the table above, where only the user name changed.

Three validation checks (added by Yasmina) run before it connects:
1. Exactly one argument (`$# -ne 1`), otherwise it prints the usage to stderr and exits 1, because without a level it doesn't know who to log in as.
2. The argument is only digits (`[[ "$level" =~ ^[0-9]+$ ]]`), otherwise exit 2, so something like `abc` never becomes a user name.
3. The level is not above 12, otherwise exit 3, because we only played 0–12.

All messages go to stderr with `>&2` and the exit code is not 0, because a refusal is an error. Variables are quoted. There is no password in the script, SSH asks for it.

## What did not work the first time

- **Hidden/special files listing (Arsen):** For levels 1 and 2 I first ran `ls -la | tail -n +4` to skip the `total`, `.` and `..` lines, but `ls` sorts `-` and `--spaces...` before the dot files, so the cut also removed exactly the file I was looking for. I changed it to `grep -v '^total'` and then the file showed up.
- **ShellCheck installation (Yasmina):** Installing ShellCheck in the guest failed: `curl` said `SSL certificate ... certificate is not yet valid`. The guest clock is wrong (it thinks it is 18 November), so GitHub's certificate looked like it was from the future, and we don't have the sudo password to fix the time or use apt. That is also why the dates in `script-run-level-5.txt` say November.

## Evidence

- `evidence/script-run-level-5.txt` — the script connecting as bandit5 (`whoami` → `bandit5`, then `exit`). Recorded by Yasmina with `script` in the guest and copied from the screen; the two ASCII-art logos of the banner are left out.
- `evidence/script-run-no-argument.txt` — the refusal with no argument (exit 1) and with `abc` (exit 2).
- `evidence/shellcheck-clean.txt` — ShellCheck with no findings. Because ShellCheck could not be installed in the guest (see above), Yasmina ran it on another Linux machine on the exact same file (sha256 `1df70387…1148c5` in both places).

Before committing, we verified all repository files against our private password files with `grep -rlFf` — no matches.
