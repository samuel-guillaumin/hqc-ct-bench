"""List a zip archive without extracting it; recurse one level into nested zips (read in memory).

Usage: python3 -I zip_list.py ARCHIVE.zip [--nested]
"""
import io
import sys
import zipfile


def list_zip(zf, prefix=""):
    for info in zf.infolist():
        print(f"{prefix}{info.filename}\t{info.file_size}\t{'%04d-%02d-%02d' % info.date_time[:3]}")


def main():
    path = sys.argv[1]
    nested = "--nested" in sys.argv
    with zipfile.ZipFile(path) as zf:
        list_zip(zf)
        if nested:
            for info in zf.infolist():
                if info.filename.lower().endswith(".zip"):
                    data = zf.read(info)
                    with zipfile.ZipFile(io.BytesIO(data)) as inner:
                        list_zip(inner, prefix=info.filename + "!/")


if __name__ == "__main__":
    main()
