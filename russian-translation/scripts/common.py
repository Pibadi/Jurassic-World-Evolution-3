"""Общие пути и вызов Cobra Tools для проекта русского перевода JWE3."""
import pathlib
import subprocess

ROOT = pathlib.Path(__file__).resolve().parent.parent
TOOLS = ROOT / "tools"
COBRA = TOOLS / "cobra-tools"
PY = TOOLS / "venv" / "Scripts" / "python.exe"
BACKUP = ROOT / "backup"
WORK = ROOT / "work"
DATA = ROOT / "data"
EN = DATA / "en"          # исходные строки: en/<pack>.json
RU = DATA / "ru"          # перевод: ru/<pack>/<batch>.json
OUT = ROOT / "out"        # собранные Loc.ovl в той же структуре, что в игре
GAME_OVLDATA = pathlib.Path(r"C:\SteamLibrary\steamapps\common\Jurassic World Evolution 3\Win64\ovldata")
GAME = "Jurassic World Evolution 3"

# Паки с текстом (у ContentDeluxe своего текста нет)
PACKS = ["Content0", "ContentPDLC1", "ContentPDLC3", "ContentPDLC4", "ContentPDLC5", "ContentPDLCRebirth"]
VARIANTS = ["UnitedKingdom", "UnitedStates"]
BASE_VARIANT = "UnitedKingdom"

# Строки, которые не переводим (юридический текст, титры с именами)
SKIP_PREFIXES = ("frontiereula", "credits")


def loc_rel(pack: str, variant: str) -> pathlib.Path:
    return pathlib.Path(pack) / "Localised" / "English" / variant / "Loc.ovl"


def cobra(*args: str) -> None:
    r = subprocess.run([str(PY), "ovl_tool_cmd.py", *args], cwd=COBRA,
                       capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode != 0 or "SUCCESS" not in (r.stdout + r.stderr):
        raise RuntimeError(f"cobra-tools {args[0]} failed:\n{r.stdout}\n{r.stderr}")
