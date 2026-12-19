"""Разовый анализ распакованных строк: вставки, теги, префиксы ключей."""
import collections, pathlib, re, sys

root = pathlib.Path(sys.argv[1])
files = sorted(root.glob("*.txt"))
tok = collections.Counter()
tags = collections.Counter()
prefix = collections.Counter()
prefix_chars = collections.Counter()
bom = 0
nl = 0
for f in files:
    raw = f.read_bytes()
    if raw.startswith(b"\xef\xbb\xbf"):
        bom += 1
    t = raw.decode("utf-8-sig")
    if "\n" in t:
        nl += 1
    for m in re.findall(r"\{[^{}]*\}", t):
        tok[re.sub(r"\d+", "N", m)] += 1
    for m in re.findall(r"<[^<>]*>", t):
        tags[re.sub(r'"[^"]*"', '"…"', m)] += 1
    p = f.stem.split("_")[0]
    prefix[p] += 1
    prefix_chars[p] += len(t)
print("files", len(files), "bom", bom, "multiline", nl)
print("\n== {tokens} top 40")
for k, v in tok.most_common(40):
    print(v, k)
print("\n== <tags> top 30")
for k, v in tags.most_common(30):
    print(v, k)
print("\n== prefixes by chars")
for k, v in prefix_chars.most_common(60):
    print(f"{k}\t{prefix[k]}\t{v}")
