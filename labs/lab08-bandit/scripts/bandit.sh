#!/usr/bin/env bash
set -euo pipefail

# Connects to an OverTheWire Bandit level over SSH.
# Usage: ./bandit.sh <level>
# SSH asks for the password itself, nothing is stored here.

if [[ $# -ne 1 ]]; then
    echo "Usage: $0 <level>   (a number from 0 to 12)" >&2
    exit 1
fi

level="$1"

if ! [[ "$level" =~ ^[0-9]+$ ]]; then
    echo "Error: level must be a number, got '$level'" >&2
    exit 2
fi

if (( level > 12 )); then
    echo "Error: I only played levels 0-12, got $level" >&2
    exit 3
fi

user="bandit$level"
ssh "$user@bandit.labs.overthewire.org" -p 2220
