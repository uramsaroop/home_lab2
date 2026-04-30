#!/usr/bin/env python3
import shutil
import sys
from pathlib import Path


def copy_to_tmp(paths: list[str]) -> None:
    for src in paths:
        source = Path(src)
        if not source.exists():
            print(f"skipping {src}: not found")
            continue
        dest = Path("/tmp") / source.name
        shutil.copy2(source, dest)
        print(f"copied {source} -> {dest}")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(f"usage: {sys.argv[0]} <file> [file ...]")
        sys.exit(1)
    copy_to_tmp(sys.argv[1:])
