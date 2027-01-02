"""Validate the shared Blood/WebUI scale and export opt-in WinUI 3 resources."""
from pathlib import Path
import argparse
import re

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "pkg/dracula/typography.blood"
XAML = ROOT / "sdk/winui/Dracula.Typography.xaml"


def read_scale(source):
    weights = dict(re.findall(r"\.(Regular|Medium|Semibold) => (\d+)", source))
    roles = re.findall(
        r"\.(\w+)(?: \| \.Muted)? => TypeToken \{ size: (\d+)\.0, "
        r"line_height: (\d+)\.0, weight: \.(\w+) \}", source)
    tones = dict(re.findall(r"\.(Primary|Secondary|Tertiary|Disabled) => (\d+\.\d+)", source))
    if ([role[0] for role in roles] != ["Title", "Heading", "Body", "Label", "Caption"]
            or len(weights) != 3 or len(tones) != 4):
        raise SystemExit("Check the five type roles, three weights and four tones in typography.blood")
    return weights, roles, tones


def check_web(css, weights, roles, tones):
    values = dict(re.findall(r"^\s*(--[\w-]+):\s*([^;]+);", css, re.M))
    for role, size, line, weight in roles:
        for suffix, value in (("size", size+"px"), ("line-height", line+"px"), ("weight", weights[weight])):
            key = f"--type-{role.lower()}-{suffix}"
            if values.get(key) != value:
                raise SystemExit(f"docs/live/blood/tokens.css: {key} must match {role} ({value})")
    for tone, amount in tones.items():
        key = "--ink-" + tone.lower()
        value = ("var(--foreground)" if tone == "Primary" else
                 f"color-mix(in srgb, var(--ink-primary) {float(amount):.0%}, transparent)")
        if values.get(key) != value:
            raise SystemExit(f"docs/live/blood/tokens.css: {key} must match {tone} ({value})")


def dictionary(roles, tones):
    lines = [
        '<!-- Generated from pkg/dracula/typography.blood by tools/typography.py -->',
        '<ResourceDictionary',
        '    xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"',
        '    xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">',
    ]
    for tone, opacity in tones.items():
        lines.append(f'    <x:Double x:Key="Dracula{tone}Opacity">{opacity}</x:Double>')
    for role, size, line, weight in roles:
        lines.extend([
            f'    <Style x:Key="Dracula{role}TextStyle" TargetType="TextBlock">',
            f'        <Setter Property="FontSize" Value="{size}"/>',
            f'        <Setter Property="LineHeight" Value="{line}"/>',
            '        <Setter Property="LineStackingStrategy" Value="BlockLineHeight"/>',
            f'        <Setter Property="FontWeight" Value="{weight}"/>',
            '    </Style>',
        ])
    return "\n".join([*lines, "</ResourceDictionary>", ""])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    weights, roles, tones = read_scale(SOURCE.read_text(encoding="utf8"))
    check_web((ROOT / "docs/live/blood/tokens.css").read_text(encoding="utf8"), weights, roles, tones)
    result = dictionary(roles, tones)
    if args.check:
        if not XAML.is_file() or XAML.read_text(encoding="utf8") != result:
            raise SystemExit("Run python tools/typography.py to refresh the WinUI dictionary")
    else:
        XAML.parent.mkdir(parents=True, exist_ok=True)
        XAML.write_bytes(result.encode("utf8"))


if __name__ == "__main__":
    main()
