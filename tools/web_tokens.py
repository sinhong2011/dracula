"""Embed the offline WebUI theme in the Blood package. No package manager required."""
import argparse
import json
from pathlib import Path

root = Path(__file__).resolve().parents[1]
css = (root / "docs/live/blood/tokens.css").read_text(encoding="utf8")
target = root / "pkg/dracula_web/tokens.blood"
source = ("// Generated from docs/live/blood/tokens.css by tools/web_tokens.py\n"
          "namespace dracula.web\n\nconst THEME: str = " + json.dumps(css) + "\n")

# Use the same locale rules for the site and canvas previews without
# importing the rest of the offline theme into QuartzDocs.
system = next(line for line in css.splitlines() if line.startswith("  --font-system:"))
rules = css[css.index(":where(:root, [lang])"):css.index(":where(button, input")]
fonts = ("/* Generated from tokens.css by tools/web_tokens.py */\n"
         + ":root {\n" + system + "\n}\n" + rules
         + ":where([lang]:not(pre *, code *, kbd *)) { font-family: var(--font-sans) }\n")
fonts = fonts.replace("--font-", "--dr-font-")

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--check", action="store_true")
check = parser.parse_args().check
for path, data in ((target, source), (root / "docs/live/blood/fonts.css", fonts)):
    if check:
        if not path.is_file() or path.read_text(encoding="utf8") != data:
            raise SystemExit(f"Run python tools/web_tokens.py to refresh {path.name}")
    else:
        path.write_bytes(data.encode("utf8"))
