#!/usr/bin/env python3
"""Retired V1.1 generator; kept as a safe compatibility entry point."""
from __future__ import annotations

import sys


def main() -> int:
    print(
        "This legacy writer is disabled: its inputs and assumptions do not match the current checkout. "
        "No files were changed. Use the V1.2 documentation workflow and validator.",
        file=sys.stderr,
    )
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
