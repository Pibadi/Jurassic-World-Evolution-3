"""Собирает русские Loc.ovl в out/ из оригиналов в backup и перевода в data/ru.

Перед сборкой запускает проверку; при ошибках не собирает. Непереведённые строки остаются английскими.
Запуск: build.py [pack ...]
"""
import json
import shutil
import subprocess
import sys

from common import BACKUP, WORK, OUT, PACKS, VARIANTS, GAME, ROOT, PY, loc_rel, cobra
from validate import load_ru


def main() -> int:
    packs = [a for a in sys.argv[1:] if not a.startswith("--")] or PACKS
    r = subprocess.run([str(PY), str(ROOT / "scripts" / "validate.py"), *packs])
    if r.returncode != 0:
        print("Сборка остановлена: в переводе есть ошибки.")
        return 1
    for pack in packs:
        ru = load_ru(pack)
        ru.pop("__dups__", None)
        if not ru:
            print(f"{pack}: перевода нет, пропускаю")
            continue
        src = WORK / "build" / pack
        if src.exists():
            shutil.rmtree(src)
        src.mkdir(parents=True)
        for k, v in ru.items():
            (src / f"{k}.txt").write_bytes(v.encode("utf-8"))
        for variant in VARIANTS:
            out = OUT / loc_rel(pack, variant)
            out.parent.mkdir(parents=True, exist_ok=True)
            cobra("inject", "-g", GAME, "-i", str(src), "-o", str(out), str(BACKUP / loc_rel(pack, variant)))
        print(f"{pack}: встроено {len(ru)} строк -> out")
    return 0


if __name__ == "__main__":
    sys.exit(main())
