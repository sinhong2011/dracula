"""Embed the offline WebUI theme in the Blood package. No package manager required."""
import argparse
import json
from pathlib import Path

root = Path(__file__).resolve().parents[1]
css = (root / "docs/live/blood/tokens.css").read_text(encoding="utf8")
target = root / "pkg/dracula_web/tokens.blood"
source = ("// Generated from docs/live/blood/tokens.css by tools/web_tokens.py\n"
          "namespace dracula.web\n\nconst THEME: str = " + json.dumps(css) + "\n")

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--check", action="store_true")
if parser.parse_args().check:
    if target.read_text(encoding="utf8") != source:
        raise SystemExit("Run python tools/web_tokens.py to refresh the embedded WebUI theme")
else:
    target.write_text(source, encoding="utf8")
