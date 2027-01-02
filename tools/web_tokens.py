"""Embed the offline WebUI theme in the Blood package. No package manager required."""
import argparse
import json
from pathlib import Path
import re

root = Path(__file__).resolve().parents[1]
tokens = root / "docs/live/blood/tokens.css"
css = tokens.read_text(encoding="utf8")
target = root / "pkg/dracula_web/tokens.blood"
source = ("// Generated from docs/live/blood/tokens.css by tools/web_tokens.py\n"
          "namespace dracula.web\n\nconst THEME: str = " + json.dumps(css) + "\n")

# Share the metrics and locale rules with the site and canvas previews without
# importing the WebUI component defaults into QuartzDocs.
metrics = "\n".join(line for line in css.split("}", 1)[0].splitlines()
                    if line.startswith(("  --font-", "  --type-")))
rules = "\n".join(re.findall(r"^:where\([^{}]*\) \{\s*--font-sans:[^{}]+\}", css, re.M)) + "\n"
fonts = ("/* Generated from tokens.css by tools/web_tokens.py */\n"
         + ":root {\n" + metrics + "\n}\n" + rules
         + ":where([lang]:not(pre *, code *, kbd *)) { font-family: var(--font-sans) }\n")
fonts = fonts.replace("--font-", "--dr-font-").replace("--type-", "--dr-type-")


def check_typography():
    """Check only framework-owned declarations, including the built-in HTML sample."""
    roles = ("title", "heading", "body", "label", "caption")
    values = dict(re.findall(r"^\s*(--[\w-]+):\s*([^;]+);", css, re.M))
    for role in roles:
        name = "--type-" + role
        for prop in ("size", "line-height", "weight"):
            key = f"{name}-{prop}"
            unit = "" if prop == "weight" else "px"
            if not re.fullmatch(r"[1-9]\d*" + unit, values.get(key, "")):
                raise SystemExit(f"Missing or invalid typography token {key} in {tokens.name}")
        expected = f"var({name}-weight) var({name}-size)/var({name}-line-height) var(--font-sans)"
        if values.get(name) != expected:
            raise SystemExit(f"Build {name} from its metrics and --font-sans in {tokens.name}")
    code = "var(--type-body-weight) var(--type-label-size)/var(--type-body-line-height) var(--font-mono)"
    if values.get("--type-code") != code:
        raise SystemExit(f"Build --type-code from shared metrics and --font-mono in {tokens.name}")

    allowed = {
        "font": {"--type-" + r for r in (*roles, "code")},
        "font-family": {"--font-sans", "--font-mono", "--font-system"},
        "font-size": {f"--type-{r}-size" for r in roles},
        "font-weight": {f"--type-{r}-weight" for r in roles},
        "line-height": {f"--type-{r}-line-height" for r in roles},
        "letter-spacing": set(),
    }
    # CSS declarations occur in stylesheets, HTML and the example template
    # literal in replies.js. Ignore comments while retaining source line numbers.
    declaration = re.compile(r"(?<![\w-])(" + "|".join(allowed) + r")\s*:\s*([^;}]+)", re.I)
    literal = re.compile(
        r"(?<![\w-])color\s*:\s*(?:#|(?:rgb|hsl|oklch|lab)a?\()"
        r"|\.style\.(?:font(?:Size|Weight|Family)?|lineHeight|letterSpacing)\s*=\s*['\"](?:\d|\.)",
        re.I,
    )
    files = [tokens, tokens.with_name("html.js"), tokens.with_name("host.js"), root / "tools/web-runtime.js"]
    files.extend(sorted(f for f in (root / "docs/replies").iterdir() if f.suffix in (".css", ".html", ".js")))
    files.extend(f for f in target.parent.glob("*.blood") if f != target and not f.name.endswith("_tests.blood"))
    files.extend(root / "examples" / name for name in (
        "extensions/main.blood", "services/page.blood", "sqlite/page.blood",
        "bridge/web/style.css", "bridge/typescript/web/style.css",
    ))
    errors = []
    # The site shares the metric variables. Only the homepage display titles
    # scale with the viewport. Other values must come from fonts.css.
    site = ("docs/gallery/gallery.css", "docs/tooltip.css", "docs/menu.css",
            "docs/site.css", "docs/live/index.html", "web/docs/src/style.css")
    for name in site:
        text = re.sub(r"/\*.*?\*/", lambda m: "\n" * m[0].count("\n"),
                      (root / name).read_text(encoding="utf8"), flags=re.S)
        for m in declaration.finditer(text):
            prop, value = m[1].lower(), m[2].strip()
            if prop not in ("font", "font-size", "font-weight", "line-height") or value == "inherit":
                continue
            if any(value == f"var(--dr-{key[2:]})" for key in allowed[prop]):
                continue
            if name == "docs/site.css" and re.fullmatch(r"var\(--display-(hero|chapter)-(size|leading)\)", value):
                continue
            line = text.count("\n", 0, m.start()) + 1
            errors.append(f"{name}:{line}: use a --dr-type-* token for {prop}: {value[:72]}")
    for path in files:
        text = re.sub(r"/\*.*?\*/", lambda m: "\n" * m[0].count("\n"), path.read_text(encoding="utf8"), flags=re.S)
        for m in literal.finditer(text):
            line = text.count("\n", 0, m.start()) + 1
            errors.append(f"{path.relative_to(root)}:{line}: use a token for text color or typography")
        for m in declaration.finditer(text):
            prop, value = m[1].lower(), m[2].strip()
            if value == "inherit" or any(value == f"var({key})" for key in allowed[prop]):
                continue
            # The WASM host supports both the prefixed gallery and the standalone WebUI.
            if prop == "font" and value == "var(--dr-type-label, var(--type-label, inherit))":
                continue
            line = text.count("\n", 0, m.start()) + 1
            errors.append(f"{path.relative_to(root)}:{line}: use a typography token for {prop}: {value[:72]}")
    if errors:
        raise SystemExit("\n".join(errors))


parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--check", action="store_true")
check = parser.parse_args().check
check_typography()
for path, data in ((target, source), (root / "docs/live/blood/fonts.css", fonts)):
    if check:
        if not path.is_file() or path.read_text(encoding="utf8") != data:
            raise SystemExit(f"Run python tools/web_tokens.py to refresh {path.name}")
    else:
        path.write_bytes(data.encode("utf8"))
