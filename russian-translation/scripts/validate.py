"""Проверка перевода: data/ru/<pack>/*.json против data/en/<pack>.json.

Ошибки (сборка не пройдёт): неизвестный ключ, пустой перевод, другие {вставки}, другие <теги>,
потерянные пробелы по краям. Предупреждения: другое число переносов строк, сильное удлинение
короткой строки, оставшиеся английские слова.

Запуск: validate.py [pack ...] [--warn]
"""
import collections
import json
import re
import sys

from common import EN, RU, PACKS

TOKEN = re.compile(r"\{[^{}]*\}")
TAG = re.compile(r"<[^<>]*>")
LATIN_WORD = re.compile(r"\b[A-Za-z]{4,}\b")


PLURAL = re.compile(r"^\{(\w+):plural:(.*)\}$", re.S)


def tokens(s: str):
    """Вставки; у {X:plural:o=…,x=…} сравниваем только имя, формы проверяем отдельно."""
    res = []
    for t in TOKEN.findall(s):
        m = PLURAL.match(t)
        res.append(f"{{{m.group(1)}:plural}}" if m else t)
    return collections.Counter(res)


def bad_plurals(s: str):
    out = []
    for t in TOKEN.findall(s):
        m = PLURAL.match(t)
        if m and not re.fullmatch(r"(o=.*?,)?x=(?:(?!,x=).)*", m.group(2), re.S):
            out.append(t)
    return out


def norm_tag(t: str) -> str:
    return re.sub(r"\s+", " ", t).replace(" >", ">")


def load_ru(pack: str) -> dict:
    res = {}
    d = RU / pack
    if not d.exists():
        return res
    for f in sorted(d.glob("*.json")):
        data = json.loads(f.read_text(encoding="utf-8"))
        for k, v in data.items():
            if k in res and res[k] != v:
                res.setdefault("__dups__", []).append((k, f.name))
            res[k] = v
    return res


def check(key: str, en: str, ru: str):
    errs, warns = [], []
    if not ru.strip() and en.strip():
        errs.append("пустой перевод")
    if tokens(en) != tokens(ru):
        errs.append(f"вставки {sorted(TOKEN.findall(en))} -> {sorted(TOKEN.findall(ru))}")
    for t in bad_plurals(ru):
        errs.append(f"plural должен иметь вид {{X:plural:o=…,x=…}}: {t}")
    if collections.Counter(map(norm_tag, TAG.findall(en))) != collections.Counter(map(norm_tag, TAG.findall(ru))):
        errs.append("теги отличаются")
    if (en[:1].isspace(), en[-1:].isspace()) != (ru[:1].isspace(), ru[-1:].isspace()):
        errs.append("пробелы по краям")
    plain = re.sub(r"\\[nrt]", " ", TAG.sub(" ", TOKEN.sub(" ", ru)))
    mixed = [w for w in re.findall(r"[A-Za-zА-Яа-яЁё]+", plain)
             if re.search(r"[а-яё]", w, re.I) and re.search(r"[a-z]", w, re.I)]
    if mixed:
        errs.append(f"смешанный алфавит в словах: {mixed[:3]}")
    if en.count("\n") != ru.count("\n"):
        warns.append(f"переносов {en.count(chr(10))} -> {ru.count(chr(10))}")
    if len(en) <= 30 and len(ru) > max(len(en) * 1.6, len(en) + 8):
        warns.append(f"длинно: {len(en)} -> {len(ru)}")
    clean = TAG.sub(" ", TOKEN.sub(" ", ru))
    latin = [w for w in LATIN_WORD.findall(clean) if w not in ALLOWED_LATIN]
    if latin and re.search("[а-яё]", clean, re.I) is None:
        warns.append("нет кириллицы")
    return errs, warns


ALLOWED_LATIN = {"Jurassic", "World", "Park", "Evolution", "InGen", "Frontier", "Steam", "Workshop",
                 "Mosasaurus", "DLSS", "HDR", "FidelityFX", "NVIDIA", "AMD", "Intel", "XeSS", "Reflex"}


def check_file(path: str) -> int:
    """validate.py --file data/ru/<pack>/<name>.json — проверить один файл перевода."""
    import pathlib
    p = pathlib.Path(path).resolve()
    pack = p.parent.name
    en = json.loads((EN / f"{pack}.json").read_text(encoding="utf-8"))
    ru = json.loads(p.read_text(encoding="utf-8"))
    n_err = 0
    for k, v in ru.items():
        if k not in en:
            print(f"ОШИБКА {k}: нет такого ключа")
            n_err += 1
            continue
        errs, warns = check(k, en[k], v)
        for e in errs:
            print(f"ОШИБКА {k}: {e}")
        for w in warns:
            print(f"предупр. {k}: {w}")
        n_err += len(errs)
    print(f"{p.name}: строк {len(ru)}, ошибок {n_err}")
    return 1 if n_err else 0


def main() -> int:
    if "--file" in sys.argv:
        return check_file(sys.argv[sys.argv.index("--file") + 1])
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    show_warn = "--warn" in sys.argv
    packs = args or PACKS
    n_err = n_warn = n_done = n_total = 0
    for pack in packs:
        en = json.loads((EN / f"{pack}.json").read_text(encoding="utf-8"))
        ru = load_ru(pack)
        dups = ru.pop("__dups__", [])
        for k, f in dups:
            print(f"[{pack}] ОШИБКА {k}: разный перевод в нескольких файлах ({f})")
            n_err += 1
        n_total += len(en)
        for k, v in ru.items():
            if k not in en:
                print(f"[{pack}] ОШИБКА {k}: нет такого ключа")
                n_err += 1
                continue
            n_done += 1
            errs, warns = check(k, en[k], v)
            for e in errs:
                print(f"[{pack}] ОШИБКА {k}: {e}")
            n_err += len(errs)
            n_warn += len(warns)
            if show_warn:
                for w in warns:
                    print(f"[{pack}] предупр. {k}: {w}")
    print(f"переведено {n_done} из {n_total} ({n_done * 100 / max(n_total, 1):.1f}%), "
          f"ошибок {n_err}, предупреждений {n_warn}")
    return 1 if n_err else 0


if __name__ == "__main__":
    sys.exit(main())
