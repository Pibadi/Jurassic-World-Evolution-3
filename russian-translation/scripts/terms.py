"""Собирает кандидатов в словарь терминов: короткие строки по выбранным префиксам ключей."""
import json
import re
import sys
from collections import Counter

from common import EN, PACKS

pat = re.compile(sys.argv[1])
maxlen = int(sys.argv[2]) if len(sys.argv) > 2 else 40
seen = Counter()
for pack in PACKS:
    en = json.loads((EN / f"{pack}.json").read_text(encoding="utf-8"))
    for k, v in en.items():
        if pat.search(k) and len(v) <= maxlen and "{" not in v:
            seen[v.strip()] += 1
for v, n in sorted(seen.items()):
    print(f"{n}\t{v}")
