#!/usr/bin/env python3
"""Retired decision applier; kept as a safe compatibility entry point."""
from __future__ import annotations

import sys


def main() -> int:
    print(
        "This legacy writer is disabled because its Q-answer source records are absent in this checkout. "
        "No files were changed. Restore authoritative decisions before applying them.",
        file=sys.stderr,
    )
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
