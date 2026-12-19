"""Распаковывает оригинальные Loc.ovl из backup и пишет data/en/<pack>.json (ключ -> английский текст).

Базовый вариант — UnitedKingdom. Различия с UnitedStates пишутся в data/en/us_diff.json для справки.
"""
import json
import shutil

from common import BACKUP, WORK, EN, PACKS, VARIANTS, BASE_VARIANT, GAME, loc_rel, cobra


def extract(pack: str, variant: str) -> dict:
    out = WORK / "extract" / pack / variant
    if out.exists():
        shutil.rmtree(out)
    cobra("extract", "-g", GAME, "-o", str(out), str(BACKUP / loc_rel(pack, variant)))
    return {f.stem: f.read_bytes().decode("utf-8") for f in sorted(out.glob("*.txt"))}


def main() -> None:
    EN.mkdir(parents=True, exist_ok=True)
    diff = {}
    total = 0
    for pack in PACKS:
        texts = {v: extract(pack, v) for v in VARIANTS}
        base = texts[BASE_VARIANT]
        (EN / f"{pack}.json").write_text(json.dumps(base, ensure_ascii=False, indent=1), encoding="utf-8")
        total += len(base)
        other = texts["UnitedStates"]
        d = {k: [base.get(k), other.get(k)] for k in set(base) | set(other) if base.get(k) != other.get(k)}
        diff[pack] = d
        print(f"{pack}: {len(base)} строк, отличий UK/US: {len(d)}, "
              f"ключей только в US: {len(set(other) - set(base))}, только в UK: {len(set(base) - set(other))}")
    (EN / "us_diff.json").write_text(json.dumps(diff, ensure_ascii=False, indent=1), encoding="utf-8")
    print("всего строк:", total)


if __name__ == "__main__":
    main()
