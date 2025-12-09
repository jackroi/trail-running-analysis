"""Write a subset of a CSV keeping whole races (by race_id hash)."""
# Usage: python3 scripts/subset.py <in.csv> <out.csv> <fraction>
import csv, sys, zlib
src, dst, frac = sys.argv[1], sys.argv[2], float(sys.argv[3])
thr = int(frac * 2**32)
with open(src, newline="", encoding="utf-8") as f, \
     open(dst, "w", newline="", encoding="utf-8") as g:
    r, w = csv.reader(f), csv.writer(g, lineterminator="\n")
    w.writerow(next(r))
    for row in r:
        if zlib.crc32(row[0].encode()) < thr:
            w.writerow(row)
