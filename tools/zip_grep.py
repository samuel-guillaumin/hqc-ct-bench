"""Grep files inside a nested zip (outer.zip!/inner.zip) in memory, without extracting.

Usage: python3 -I zip_grep.py OUTER.zip INNER_NAME PATH_SUBSTRING REGEX
Prints inner file name, line number and matching line.
"""
import io
import re
import sys
import zipfile


def main():
    outer, inner_name, path_sub, pattern = sys.argv[1:5]
    rx = re.compile(pattern)
    with zipfile.ZipFile(outer) as zo:
        with zipfile.ZipFile(io.BytesIO(zo.read(inner_name))) as zi:
            for info in zi.infolist():
                if path_sub not in info.filename or info.is_dir():
                    continue
                text = zi.read(info).decode("utf-8", errors="replace")
                for n, line in enumerate(text.splitlines(), 1):
                    if rx.search(line):
                        print(f"{inner_name}!/{info.filename}:{n}: {line.rstrip()}")


if __name__ == "__main__":
    main()
