"""Extract a sub-tree of an inner zip (OUTER.zip!/INNER.zip) to DEST, without touching OUTER.

Usage: python3 -I zip_extract.py OUTER.zip INNER_NAME PREFIX DEST
Only members whose path starts with PREFIX are extracted; PREFIX is stripped.
Refuses absolute paths and '..' components (zip-slip).
"""
import io
import os
import sys
import zipfile


def main():
    outer, inner_name, prefix, dest = sys.argv[1:5]
    dest = os.path.realpath(dest)
    n = 0
    with zipfile.ZipFile(outer) as zo:
        with zipfile.ZipFile(io.BytesIO(zo.read(inner_name))) as zi:
            for info in zi.infolist():
                name = info.filename
                if not name.startswith(prefix) or info.is_dir():
                    continue
                rel = name[len(prefix):].lstrip("/")
                if not rel or os.path.isabs(rel) or ".." in rel.split("/"):
                    raise SystemExit(f"refusing suspicious path: {name}")
                target = os.path.realpath(os.path.join(dest, rel))
                if not target.startswith(dest + os.sep):
                    raise SystemExit(f"refusing path outside dest: {name}")
                os.makedirs(os.path.dirname(target), exist_ok=True)
                with open(target, "wb") as f:
                    f.write(zi.read(info))
                n += 1
    print(f"extracted {n} files from {inner_name}!/{prefix} to {dest}")


if __name__ == "__main__":
    main()
