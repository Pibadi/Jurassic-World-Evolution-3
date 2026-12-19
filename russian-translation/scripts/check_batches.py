"""Сверяет куски work/batches/<pack>/<name>_NN.json с переводами data/ru/<pack>/<name>_NN.json:
нет файла, пропущенные ключи, лишние ключи, непереведённые строки (совпадают с английским)."""
import json
import sys

from common import WORK, RU


def main() -> int:
    pack, name = sys.argv[1:3]
    bad = 0
    for src in sorted((WORK / "batches" / pack).glob(f"{name}_*.json")):
        en = json.loads(src.read_text(encoding="utf-8"))
        dst = RU / pack / src.name
        if not dst.exists():
            print(f"{src.name}: НЕТ ПЕРЕВОДА")
            bad += 1
            continue
        ru = json.loads(dst.read_text(encoding="utf-8"))
        miss = [k for k in en if k not in ru]
        extra = [k for k in ru if k not in en]
        same = [k for k in en if k in ru and ru[k] == en[k] and any(c.isalpha() for c in en[k]) and len(en[k]) > 3]
        print(f"{src.name}: {len(ru)}/{len(en)}, пропущено {len(miss)}, лишних {len(extra)}, как в оригинале {len(same)}")
        if miss[:5]:
            print("   пропущены:", ", ".join(miss[:5]))
        bad += bool(miss or extra)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
