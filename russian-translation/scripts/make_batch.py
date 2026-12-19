"""Готовит задание на перевод: строки пака с ключами по регулярному выражению, ещё не переведённые.

make_batch.py <pack> <name> <regex> [--chunk 25000]
Пишет work/batches/<pack>/<name>_NN.json (ключ -> английский), не больше --chunk символов в куске.
Строки из SKIP_PREFIXES и уже переведённые пропускаются. Ключи идут по алфавиту, чтобы соседние
строки одного экрана оказались в одном куске.
"""
import json
import re
import sys

from common import EN, WORK, SKIP_PREFIXES
from validate import load_ru


def main() -> None:
    pack, name, rx = sys.argv[1:4]
    chunk = 25000
    if "--chunk" in sys.argv:
        chunk = int(sys.argv[sys.argv.index("--chunk") + 1])
    pat = re.compile(rx)
    en = json.loads((EN / f"{pack}.json").read_text(encoding="utf-8"))
    done = load_ru(pack)
    keys = sorted(k for k in en if pat.search(k) and k not in done and not k.startswith(SKIP_PREFIXES))
    out_dir = WORK / "batches" / pack
    out_dir.mkdir(parents=True, exist_ok=True)
    for old in out_dir.glob(f"{name}_*.json"):
        old.unlink()
    parts, cur, size = [], {}, 0
    for k in keys:
        if cur and size + len(en[k]) > chunk:
            parts.append(cur)
            cur, size = {}, 0
        cur[k] = en[k]
        size += len(en[k]) + len(k)
    if cur:
        parts.append(cur)
    for i, p in enumerate(parts, 1):
        (out_dir / f"{name}_{i:02d}.json").write_text(json.dumps(p, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"{name}: {len(keys)} строк, {sum(len(en[k]) for k in keys)} символов, кусков {len(parts)}")


if __name__ == "__main__":
    main()
