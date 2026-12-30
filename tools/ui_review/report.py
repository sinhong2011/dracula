"""Write one self-contained, offline UI review from a capture manifest."""

from __future__ import annotations

import base64
import hashlib
import json
import math
from pathlib import Path, PureWindowsPath
from tempfile import NamedTemporaryFile


def _png(run: Path, name: object) -> bytes | None:
    """Only read PNG files from this run, including on Windows and through links."""
    if not isinstance(name, (str, Path)) or not name:
        return None
    try:
        path = PureWindowsPath(name)
        if path.anchor or path.suffix.lower() != ".png" or any(
            ":" in part or not part.rstrip(" .") for part in path.parts
        ):
            return None
        source = run.joinpath(*path.parts).resolve(strict=True)
        if not source.is_relative_to(run) or not source.is_file():
            return None
        with source.open("rb") as handle:
            header = handle.read(16)
            if header == b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR":
                return header + handle.read()
    except (OSError, ValueError, RuntimeError):
        pass
    return None


def _fields(record: dict, names: str) -> dict:
    # Include only report fields. Do not copy arbitrary fixture data or file paths.
    result = {}
    for key in names.split():
        value = record.get(key)
        if isinstance(value, (str, bool, int)) or (isinstance(value, float) and math.isfinite(value)):
            result[key] = value
    return result


def _visual_checks(source: dict) -> list:
    checks = []
    rules = source.get("visualChecks")
    if not isinstance(rules, list):
        return checks
    for rule in rules[:32]:
        if not isinstance(rule, dict):
            continue
        at = rule.get("at")
        if at != "initial" and (type(at) is not int or not 1 <= at <= 100):
            continue
        row = _fields(rule, "name at expected observed status")
        boxes = rule.get("regions")
        row["regions"] = [
            box for box in (boxes[:64] if isinstance(boxes, list) else [])
            if isinstance(box, list) and len(box) == 4 and all(type(v) is int for v in box)
            and min(box[:2]) >= 0 and min(box[2:]) > 0
        ]
        checks.append(row)
    return checks


def _evidence(run: Path, manifest: dict) -> str:
    images = []
    lookup = {}

    def embed(name, expected=None):
        data = _png(run, name)
        if not data:
            return None
        digest = hashlib.sha256(data).digest()
        if expected is not None and digest.hex() != expected:
            return None
        if digest not in lookup:
            lookup[digest] = len(images)
            images.append(base64.b64encode(data).decode("ascii"))
        return lookup[digest]

    def verified(record, name, checksum):
        expected = record.get(checksum)
        if record.get("status") == "skipped" or not isinstance(expected, str) or len(expected) != 64:
            return None
        return embed(record.get(name), expected.lower())

    screens = []
    for source in manifest.get("screens") or []:
        item = _fields(source, "name target surface entry content_only theme reduced_motion status error reason")
        if manifest.get("action") in ("interact", "journey"):
            journey = manifest["action"] == "journey"
            item.update(_fields(source, "fixture route" if journey else "interaction"))
            if journey:
                item["initial"] = verified(source, "initial", "initial_sha256")
                item["visualChecks"] = _visual_checks(source)
                view = source.get("viewport")
                if isinstance(view, list) and len(view) == 2 and all(type(n) is int and n > 0 for n in view):
                    item["viewport"] = view
            item["steps"] = []
            for step in source.get("steps") or []:
                if not isinstance(step, dict):
                    continue
                row = _fields(step, "action expected observed ms status detail")
                if journey:
                    row.update(_fields(step, "argument"))
                    row["image"] = verified(step, "image", "sha256")
                item["steps"].append(row)
            screens.append(item)
            continue
        viewport = source.get("viewport") or [source.get("width"), source.get("height")]
        if isinstance(viewport, (list, tuple)) and len(viewport) == 2 and all(type(n) is int for n in viewport):
            item["viewport"] = viewport
        item["image"] = embed(source.get("image"))
        if source.get("frame_sha256") and item["image"] is not None:
            item["frame"] = embed(source.get("window_frame"), source["frame_sha256"])
        comparison = source.get("comparison") or {}
        item["comparison"] = {
            **_fields(comparison, "status changed pixels ratio threshold tolerance reason reference_run"),
            "baseline": embed(comparison.get("baseline")),
            "diff": embed(comparison.get("diff")),
        }
        item["motion"] = []
        for m in source.get("motion") or []:
            trace = _fields(m, "name expect status reason intermediate")
            trace["frames"] = [
                [*f[:3], bool(f[3]) if len(f) > 3 else False]
                for f in m.get("frames") or []
                if isinstance(f, (list, tuple)) and len(f) >= 3
                and all(type(n) in (int, float) and math.isfinite(n) for n in f[:3])
            ]
            item["motion"].append(trace)
        screens.append(item)
    data = {**_fields(manifest, "version action created commit dirty platform"), "screens": screens, "images": images}
    # A literal closing script tag would terminate a JSON script element too.
    return json.dumps(data, ensure_ascii=True, allow_nan=False, separators=(",", ":")).replace("<", "\\u003c")


def write_report(run: Path, manifest: dict) -> Path:
    """Bundle safe local images and measurements into run/index.html."""
    run = Path(run)
    run.mkdir(parents=True, exist_ok=True)
    data = _evidence(run.resolve(), manifest)
    digest = base64.b64encode(hashlib.sha256(_SCRIPT.encode()).digest()).decode("ascii")
    html = _PAGE.replace("@HASH@", digest).replace("@SCRIPT@", _SCRIPT).replace("@DATA@", data)
    target = run / "index.html"
    # Replace an existing report atomically, even if the old path is a symlink.
    with NamedTemporaryFile(dir=run, delete=False) as tmp:
        tmp.write(html.encode("utf-8"))
    Path(tmp.name).replace(target)
    return target


_PAGE = r"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; img-src data:; style-src 'unsafe-inline'; script-src 'sha256-@HASH@'; base-uri 'none'; form-action 'none'">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>UI review · Dracula</title>
<style>
:root {
  color-scheme: light dark;
  --bg:#f7f7fa; --panel:#fff; --line:#e1e1e9; --ink:#202027; --soft:#60616e;
  --tint:#efebff; --brand:#6544c6; --ok:#087458; --bad:#bd2748; --skip:#727581;
  --idle:#986015; --mesh:#74798c28; --curve:#087e87;
}
@media(prefers-color-scheme:dark) {
  :root {
    --bg:#16161a; --panel:#202027; --line:#373741; --ink:#f3f2f8; --soft:#b2b1c2;
    --tint:#393050; --brand:#c2adff; --ok:#62d8b6; --bad:#ff8aa0; --skip:#aaaaba;
    --idle:#eac06f; --mesh:#9595b834; --curve:#53ced0;
  }
}
* { box-sizing:border-box }
body { margin:0; background:var(--bg); color:var(--ink); font:14px/1.5 system-ui,sans-serif; font-variant-numeric:tabular-nums }
[hidden] { display:none!important }
button,input { font:inherit; color:inherit }
button { border:0; background:none; padding:7px 11px; border-radius:7px; cursor:pointer; font-weight:550 }
button:disabled { opacity:.45; cursor:default }
button:hover:enabled { background:var(--line) }
button[aria-pressed=true], button[aria-pressed=true]:hover { background:var(--tint); color:var(--brand) }
:focus-visible { outline:2px solid var(--brand); outline-offset:2px }
h1,h2,h3,p { margin:0; overflow-wrap:anywhere }
h1 { font-size:18px; letter-spacing:-.03em }
h2 { font-size:24px; line-height:1.3; letter-spacing:-.035em }
h3 { font-size:16px; letter-spacing:-.015em }
small,.muted { color:var(--soft); font-size:13px }
.wrap { max-width:1600px; padding:0 clamp(14px,3vw,52px); margin:auto }
.line { display:flex; flex-wrap:wrap; align-items:center; gap:10px }
.split { justify-content:space-between }
header { background:var(--panel); border-bottom:1px solid var(--line) }
header .wrap { min-height:70px; padding-block:14px }
header svg { width:32px; height:32px }
#meta { font-size:13px; color:var(--soft); overflow-wrap:anywhere }
#meta span+span { border-left:1px solid var(--line); padding-left:12px }
#filters { padding:20px 0; gap:5px }
#filters button,.tag { display:inline-flex; gap:8px; align-items:center }
#filters b { font-weight:550; font-size:13px }
.passed { --status:var(--ok) }
.failed { --status:var(--bad) }
.skipped { --status:var(--skip) }
.captured { --status:var(--idle) }
.dot { flex:none; display:inline-block; background:var(--status,var(--brand)); width:8px; height:8px; border-radius:50% }
.tag { color:var(--status); font-weight:650; font-size:13px }
.grid { display:grid; grid-template-columns:clamp(226px,21vw,300px) minmax(0,1fr); gap:clamp(18px,2.6vw,44px); padding-bottom:52px }
aside { min-width:0; position:sticky; top:15px; align-self:start }
#search { width:100%; padding:10px 12px; border:1px solid var(--line); border-radius:10px; background:var(--panel) }
#search::placeholder { color:var(--soft) }
nav { margin:10px -4px 0; padding:4px; max-height:calc(100vh - 215px); overflow:auto; scrollbar-width:thin }
nav button { display:flex; width:100%; text-align:left; gap:11px; align-items:baseline; padding:11px 12px; margin:0 0 3px }
nav button[aria-current=true] { background:var(--tint); color:var(--brand) }
nav button span { overflow-wrap:anywhere; min-width:0 }
nav small { display:block; margin-top:2px; font-weight:400; font-size:12px }
#hint { display:block; margin:8px 10px }
#screen { min-width:0 }
#screen .top { margin:4px 0 18px }
#details { margin-top:4px }
#stepper { display:flex; align-items:center; gap:5px }
#stepper button { font-size:18px; line-height:1 }
#position { min-width:50px; text-align:center }
#empty,.panel { background:var(--panel); border:1px solid var(--line); border-radius:14px }
#empty { text-align:center; padding:50px 15px; align-self:start }
#empty button { margin-top:12px; color:var(--brand) }
#error,.reason { color:var(--bad); white-space:pre-wrap; font-size:13px; overflow-wrap:anywhere }
#error { padding:12px 15px; border:1px solid var(--line); border-left:3px solid currentColor; border-radius:8px; background:var(--panel); margin-bottom:14px }
.panel { overflow:hidden }
.toolbar { padding:11px 14px; border-bottom:1px solid var(--line); font-size:13px; gap:6px }
#views { gap:3px }
#stage { display:flex; min-width:0; background:radial-gradient(var(--mesh) .85px,transparent 1px) 0 0/16px 16px }
figure { margin:0; min-width:0; flex:1 }
figure+figure { border-left:1px solid var(--line) }
figcaption { text-align:center; padding:8px; color:var(--soft); background:var(--panel); border-bottom:1px solid var(--line); font-size:12px }
.pane { display:flex; min-height:220px; max-height:72vh; overflow:auto; padding:18px; scrollbar-width:thin }
.pane img { margin:auto; flex:none; max-width:100%; max-height:65vh; object-fit:contain }
#stage.zoom img { max-width:none; max-height:none }
.placeholder { padding:72px 20px; text-align:center; width:100% }
#comparison { padding:14px 20px; border-top:1px solid var(--line); gap:8px 22px; font-size:13px; overflow-wrap:anywhere }
#comparison p { flex-basis:100%; white-space:pre-wrap }
#comparison b { font-weight:600 }
.motion { padding:18px 20px; margin-top:18px }
.motion .summary { margin:4px 0 12px; font-size:13px; color:var(--soft) }
.legend { margin:10px 0 4px; font-size:13px; gap:18px }
.legend span:before { content:""; display:inline-block; width:18px; margin:0 8px 3px 0; border-top:2px solid var(--brand) }
.legend span+span:before { border-top:2px dashed var(--curve) }
.plot { display:block; width:100%; height:126px; margin-top:14px; overflow:visible }
.plot path { fill:none; vector-effect:non-scaling-stroke }
.axis { display:flex; justify-content:space-between; color:var(--soft); font-size:12px; padding:6px 0 }
details { margin-top:10px; font-size:13px }
summary { cursor:pointer; color:var(--brand); font-weight:550 }
.samples { max-height:245px; overflow:auto; margin-top:10px }
table { width:100%; text-align:right; border-collapse:collapse }
th,td { padding:7px; border-bottom:1px solid var(--line) }
th { position:sticky; top:0; background:var(--panel); font-weight:550 }
.single { max-width:1024px; padding-top:clamp(18px,4vw,48px) }
.single .grid { display:block }
.single :is(aside,#stepper,#filters) { display:none }
.journeys.single { max-width:1250px }
#journey { overflow-wrap:anywhere; border-bottom:1px solid var(--line) }
#journey #totals { --gutter:18px; padding-block:14px }
.track { display:flex; align-items:center; padding:0 6px; gap:2px }
.track>button { font-size:22px; padding:3px 8px }
#trail { display:flex; gap:5px; overflow:auto; scrollbar-width:thin; padding:5px 4px; flex:1 }
#trail button {
  display:flex; flex:1 0 auto; align-items:center; gap:7px; padding:8px 11px; font-size:13px;
  border:1px solid var(--line); justify-content:center
}
#trail button[aria-current=step] { color:var(--brand); background:var(--tint); border-color:var(--brand) }
#trail small { color:var(--status,var(--soft)); font-size:12px; font-weight:700 }
#trail .visual { padding-left:7px; border-left:1px solid var(--line); font-weight:550 }
#outcome { padding:12px 18px 16px }
#outcome code { white-space:pre-wrap; padding:3px 7px; background:var(--bg); border-radius:5px; font-size:13px }
#outcome p { white-space:pre-wrap; margin-top:9px }
#outcome dl { display:grid; grid-template-columns:1fr 1fr; gap:8px 16px; margin:12px 0 0 }
#outcome dt { font-size:12px; color:var(--soft) }
#outcome dd { margin:2px 0 0; white-space:pre-wrap; font-weight:550 }
#outcome .failed dd { color:var(--bad) }
#outcome .line { gap:6px 12px }
#outcome details { padding:10px 0 0; border-top:1px solid var(--line) }
#outcome summary { padding-inline:3px }
#outcome summary .tag { margin-left:12px; vertical-align:middle }
#outcome summary b { font-weight:600; color:var(--ink) }
.marked { flex:none; margin:auto; position:relative; width:min(100%,var(--actual),var(--fit)) }
#stage.zoom .marked { width:var(--actual) }
.marked img { display:block; margin:0; width:100%; max-height:none }
.region { position:absolute; pointer-events:none; outline:2px solid var(--status);
  box-shadow:0 0 0 3px #0008; border-radius:2px }
.region::before { content:attr(data-index); position:absolute; top:0; left:0; transform:translate(-95%,-45%);
  background:var(--status); color:var(--panel); line-height:15px; min-width:15px; text-align:center;
  font:700 10px/15px system-ui,sans-serif; border-radius:6px }
.region.edge::before { left:100%; transform:translate(0,-45%) }
#stage.plain .region { display:none }
#journeyViews { gap:3px }
.journeys #zoom { margin-left:auto }
#timeline { --gutter:clamp(14px,2vw,24px); --lead:42px; overflow-wrap:anywhere }
#totals { padding:18px var(--gutter); gap:10px 22px }
#totals .line { gap:8px 16px }
#totals>span { margin-left:auto }
#totals b { font-weight:600 }
#totals .tag { gap:6px; font-weight:550 }
#steps { list-style:none; margin:0; padding:0 var(--gutter) }
.step,.columns {
  display:grid; grid-template-columns:minmax(0,1.6fr) 1fr 1fr minmax(132px,1.3fr);
  align-items:center; gap:6px 14px; padding:20px 0 20px var(--lead)
}
.columns { background:var(--bg); border-block:1px solid var(--line); margin:0 var(--gutter); padding-block:9px; font-size:12px; color:var(--soft) }
.columns span:last-child { text-align:right }
.step { position:relative; font-size:14px }
.step+.step::after { content:""; position:absolute; left:var(--lead); right:0; top:0; border-top:1px solid var(--line) }
.step b { font-weight:600 }
.step::before { content:""; position:absolute; left:12px; width:2px; background:var(--line); top:-1px; bottom:0 }
.step:first-child::before { top:30px }
.step:last-child::before { bottom:calc(100% - 30px) }
.mark {
  display:grid; place-items:center; position:absolute; top:18px; left:0; width:26px; height:26px;
  color:var(--status); border:1px solid currentColor; border-radius:50%; background:var(--panel);
  box-shadow:0 0 0 5px var(--panel); font-size:15px; line-height:1; font-weight:700
}
.step.failed .mark { color:var(--panel); background:var(--bad); border-color:var(--bad) }
.step.failed .actual { color:var(--bad) }
.step.skipped { color:var(--soft) }
.step .expected { color:var(--soft) }
.step .elapsed { display:flex; align-items:center; gap:10px; justify-content:flex-end; font-size:13px; white-space:nowrap }
.elapsed i { flex:auto; height:5px; border-radius:5px; background:var(--line); overflow:hidden; max-width:150px }
.elapsed i::before { content:""; display:block; height:100%; width:var(--length); background:var(--brand); border-radius:inherit }
.failed .elapsed i::before { background:var(--bad) }
.elapsed span { min-width:64px; text-align:right }
.step p { grid-column:1/-1; white-space:pre-wrap }
.step .reason { padding:9px 12px; border-radius:7px; background:color-mix(in srgb,var(--bad) 7%,var(--panel)) }
.step small { position:absolute; width:1px; height:1px; overflow:hidden; clip-path:inset(50%) }
@media(max-width:600px) {
  #timeline { --lead:34px }
  #totals { padding-block:14px; gap:8px 12px }
  #totals .line { order:1; flex-basis:100%; gap:6px 12px }
  #totals>span { font-size:13px }
  .columns { display:none }
  #steps { border-top:1px solid var(--line) }
  .step { grid-template-columns:1fr .35fr minmax(68px,.65fr); padding-block:14px; gap:5px 10px }
  .step>b:first-of-type { grid-row:1; grid-column:1/3 }
  .step .actual { grid-column:2/4 }
  .step::before { left:10px }
  .step:first-child::before { top:24px }
  .step:last-child::before { bottom:calc(100% - 24px) }
  .step .mark { width:22px; height:22px; top:14px; font-size:13px }
  .step .elapsed { grid-row:1; grid-column:3; align-self:start }
  .step .elapsed i { display:none }
  .step small { display:block; position:static; width:auto; height:auto; clip-path:none; font-size:11px; font-weight:450 }
  .step .actual,.step .expected { font-size:13px }
}
@media(max-width:800px) {
  .grid { grid-template-columns:1fr }
  aside { position:static }
  nav { display:flex; gap:6px; max-height:none }
  nav button { flex:none; width:auto; max-width:80%; border:1px solid var(--line); background:var(--panel); margin:0 }
  nav button span { display:-webkit-box; -webkit-box-orient:vertical; -webkit-line-clamp:3; overflow:hidden }
  #hint { display:none }
  #filters { padding:12px 0 }
  #filters button { padding:6px 8px; font-size:13px; gap:5px }
  .pane { min-height:128px; padding:10px }
  .motion { padding:14px }
  h2 { font-size:21px }
  .toolbar { padding:9px }
  .toolbar button { padding:7px 8px }
}
@media(max-width:540px) {
  .region::before { min-width:11px; font-size:9px; line-height:11px }
  #journey #totals { --gutter:12px }
  .track { padding-inline:2px }
  #outcome { padding:10px 12px 14px }
  #journeyViews { gap:0 }
  #journeyViews button { padding-inline:6px }
  #stage { flex-direction:column }
  figure+figure { border-left:0; border-top:1px solid var(--line) }
  #views { gap:0 }
  #meta { font-size:12px; gap:4px 14px }
  #meta span+span { padding-left:0; border-left:0 }
}
</style>
</head>
<body>
<header>
  <div class="wrap line split">
    <div class="line">
      <svg viewBox="0 0 36 36" aria-hidden="true"><rect width="36" height="36" rx="10" fill="#bba4ff"/><path fill="#191324" d="M3 9l9 4 2-6 4 4 4-4 2 6 9-4-3 9-5 1-1 4-4-1-2 7-2-7-4 1-1-4-5-1z"/><path fill="#f6edff" d="m12 15 4 1-1 2zm12 0-4 1 1 2z"/></svg>
      <h1>Dracula UI review</h1>
    </div>
    <div id="meta" class="line"></div>
  </div>
</header>
<main class="wrap">
  <noscript>Enable JavaScript to inspect this offline report.</noscript>
  <div id="filters" class="line" role="group" aria-label="Filter screens by result"></div>
  <div class="grid">
    <aside>
      <input id="search" type="search" placeholder="Find a screen" aria-label="Find a screen">
      <nav id="list" aria-label="Screens"></nav>
      <small id="hint">Use the arrow keys to switch screens.</small>
    </aside>
    <section id="empty" hidden><h2>No matching screens</h2><button id="clear">Clear filters</button></section>
    <section id="screen" hidden>
      <div class="line split top">
        <div>
          <div class="line" aria-live="polite"><h2 id="title"></h2><span id="state"></span></div>
          <p id="details" class="muted"></p>
        </div>
        <div id="stepper">
          <button id="prev" aria-label="Previous screen">←</button>
          <small id="position"></small>
          <button id="next" aria-label="Next screen">→</button>
        </div>
      </div>
      <p id="error" hidden></p>
      <section class="panel" id="timeline" aria-labelledby="flow-title" hidden></section>
      <section class="panel" id="screenshots" aria-label="Screenshot evidence">
        <section id="journey" aria-labelledby="flow-title" hidden>
          <div id="overview"></div>
          <div class="track">
            <button id="back" aria-label="Previous step">‹</button>
            <div id="trail" role="group" aria-label="Journey steps"></div>
            <button id="forward" aria-label="Next step">›</button>
          </div>
          <div id="outcome" aria-live="polite" aria-atomic="true"></div>
        </section>
        <div class="line split toolbar" id="imageTools">
          <div id="journeyViews" class="line" role="group" aria-label="Compare steps" hidden>
            <button data-mode="before">Before</button>
            <button data-mode="after">After</button>
            <button data-mode="pair">Side by side</button>
          </div>
          <div id="views" class="line" role="group" aria-label="Image view">
            <button data-mode="actual">Actual</button>
            <button data-mode="frame" hidden>With frame</button>
            <button data-mode="baseline">Baseline</button>
            <button data-mode="diff">Diff</button>
            <button data-mode="both">Side by side</button>
          </div>
          <button id="regions" aria-pressed="false" hidden>Highlight regions</button>
          <button id="zoom" aria-pressed="false" title="Display each image pixel at its original size">1:1</button>
        </div>
        <div id="stage"></div>
        <div id="comparison" class="line"></div>
      </section>
      <section id="motions" aria-label="Motion"></section>
    </section>
  </div>
</main>
<script type="application/json" id="evidence">@DATA@</script>
<script>@SCRIPT@</script>
</body>
</html>
"""

_SCRIPT = r"""
'use strict'
const $ = id => document.getElementById(id)
const { screens, images, commit, dirty, platform, created, action } = JSON.parse($('evidence').textContent)
const interactive = action === 'interact'
const journey = action === 'journey'
const titles = { all:'All', failed:'Failed', passed:'Passed', captured:'Uncompared', skipped:'Skipped' }
const status = value => ['passed','failed','captured','skipped'].includes(value) ? value : 'captured'
const num = n => n.toLocaleString('en-US', { maximumFractionDigits: 2 })
const percent = n => n > 0 && n < .00001 ? '<0.001%' : (n * 100).toLocaleString('en-US', {maximumFractionDigits:3}) + '%'
const present = Number.isFinite
let filter = 'all', active = screens.findIndex(s => s.status === 'failed'), visible = []
if (active < 0) active = screens.findIndex(s => s.status !== 'skipped')
let mode = 'actual', zoom = false

function add(parent, tag, text, cls) {
  const el = document.createElement(tag)
  if (text != null) el.textContent = text
  if (cls) el.className = cls
  parent.append(el)
  return el
}

function badge(parent, value) {
  const label = status(value)
  const tag = add(parent, 'span', '', 'tag ' + label)
  add(tag, 'i', '', 'dot')
  tag.append(titles[label])
}

function context(s) {
  if (interactive) return ['Desktop', s.entry].filter(Boolean).join(' · ')
  if (journey) return [s.target === 'web' ? 'Web' : 'Native',s.fixture,s.entry || s.route].filter(Boolean).join(' · ')
  const size = Array.isArray(s.viewport) && s.viewport.length === 2 && s.viewport.every(present)
    ? s.viewport.join(' × ') : ''
  const desktop = s.surface === 'tray-menu'
    ? (s.content_only ? 'Menu bar · AppKit content' : 'Tray menu')
    : (s.content_only ? 'Desktop window · Blood content' : 'Desktop window')
  const target = s.target === 'desktop' ? desktop
    : s.target === 'web' ? 'Web' : s.target === 'native' ? 'Native' : s.target
  return [target, s.target === 'desktop' && s.entry, s.theme, size, s.reduced_motion && 'Reduced motion'].filter(Boolean).join(' · ')
}

function metric(parent, label, value) {
  const node = add(parent, 'span')
  add(node, 'span', label + ' ', 'muted')
  add(node, 'b', value)
}

function compare(c) {
  const box = $('comparison')
  box.replaceChildren()
  box.hidden = !c.status && !c.reason && !present(c.ratio)
  if (['passed','failed'].includes(c.status)) badge(box, c.status)
  if (c.status === 'missing') add(box, 'b', 'No baseline')
  if (c.status === 'incompatible') add(box, 'b', 'Incompatible baseline')
  if (present(c.changed)) metric(box, 'Pixels changed', num(c.changed) + (present(c.pixels) ? ' / ' + num(c.pixels) : ''))
  if (present(c.ratio)) metric(box, 'Change', percent(c.ratio))
  if (present(c.threshold)) metric(box, 'Allowed change', percent(c.threshold))
  if (present(c.tolerance)) metric(box, 'Channel tolerance', num(c.tolerance))
  if (c.reference_run) metric(box, 'Baseline run', c.reference_run)
  if (c.reason) add(box, 'p', c.reason, 'muted')
}

function showImages() {
  const s = screens[active]
  const refs = { actual:s.image, frame:s.frame, baseline:s.comparison.baseline, diff:s.comparison.diff }
  const buttons = Array.from($('views').children)
  for (const button of buttons) {
    const id = button.dataset.mode
    if (id === 'frame') button.hidden = s.frame == null
    button.disabled = id === 'both' ? refs.actual == null || refs.baseline == null : refs[id] == null
  }
  if (!buttons.some(b => b.dataset.mode === mode && !b.disabled)) {
    mode = buttons.find(b => !b.disabled)?.dataset.mode ?? 'actual'
  }
  for (const b of buttons) b.setAttribute('aria-pressed', String(!b.disabled && b.dataset.mode === mode))
  const labels = { actual:'Actual', frame:'Window with frame', baseline:'Baseline', diff:'Pixel difference' }
  const keys = buttons.every(b => b.disabled) ? [] : mode === 'both' ? ['baseline','actual'] : [mode]
  drawImages(keys,refs,labels,s.status === 'skipped' ? s.reason || 'Capture skipped' : 'No image available')
}

function markRegions(img, checks, viewport) {
  const frame = img.parentElement
  const [width,height] = viewport || [img.naturalWidth,img.naturalHeight]
  frame.style.setProperty('--actual',img.naturalWidth + 'px')
  frame.style.setProperty('--fit',65 * img.naturalWidth / img.naturalHeight + 'vh')
  for (const check of checks) {
    for (const [i,[x,y,w,h]] of check.regions.entries()) {
      if (x + w > width || y + h > height) continue
      const box = add(frame,'i',null,'region ' + status(check.status))
      if (x / width < .02 && (x + w) / width < .9) box.classList.add('edge')
      box.setAttribute('aria-hidden','true')
      box.dataset.index = i + 1
      box.style.left = 100*x/width + '%'
      box.style.top = 100*y/height + '%'
      box.style.width = 100*w/width + '%'
      box.style.height = 100*h/height + '%'
    }
  }
}

function drawImages(keys, refs, labels, placeholder, checks = []) {
  const stage = $('stage')
  $('zoom').disabled = !keys.length
  $('regions').hidden = !keys.includes('after') || !checks.length
  stage.replaceChildren()
  if (!keys.length) {
    add(stage, 'p', placeholder, 'placeholder muted')
    return
  }
  const panes = []
  for (const key of keys) {
    const label = labels[key]
    const fig = add(stage, 'figure')
    if (keys.length === 2 || key === 'before') add(fig, 'figcaption', label)
    if (key === 'frame') add(fig, 'figcaption', 'Full window · Only the client area is compared')
    const pane = add(fig, 'div', null, 'pane')
    pane.tabIndex = 0
    pane.setAttribute('aria-label', label)
    panes.push(pane)
    const marked = key === 'after' && checks.length
    const img = add(marked ? add(pane,'div',null,'marked') : pane, 'img')
    img.alt = (screens[active].name || 'Screen') + ' · ' + label
    if (marked) {
      const viewport = screens[active].viewport
      img.onload = () => markRegions(img,checks,viewport)
    }
    img.onerror = () => { pane.replaceChildren(); add(pane, 'span', 'Cannot decode image', 'placeholder muted') }
    img.src = 'data:image/png;base64,' + images[refs[key]]
  }
  if (panes.length === 2) panes.forEach((p,i) => {
    p.onscroll = () => {
      const peer = panes[1-i]
      if (p.scrollWidth === peer.scrollWidth && p.scrollHeight === peer.scrollHeight) peer.scrollTo(p.scrollLeft,p.scrollTop)
    }
  })
}

function plot(panel, frames, name) {
  const first = frames[0], last = frames.at(-1)
  const peak = frames.reduce((m,f) => Math.max(m,f[1]), 1)
  const legend = add(panel, 'div', null, 'line legend')
  add(legend, 'span', 'Height ' + num(first[1]) + ' → ' + num(last[1]) + ' px')
  add(legend, 'span', 'Opacity ' + percent(first[2]) + ' → ' + percent(last[2]))
  if (frames.length > 1 && last[0] > first[0]) {
    const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg')
    svg.setAttribute('class','plot')
    svg.setAttribute('viewBox','0 0 720 120')
    svg.setAttribute('preserveAspectRatio','none')
    svg.setAttribute('role','img')
    svg.setAttribute('aria-label', name + ' over time. Height scale 0 to ' + num(peak) + ' px. Opacity 0 to 100%.')
    panel.append(svg)
    function line(d, color, width, dash) {
      const path = document.createElementNS(svg.namespaceURI, 'path')
      path.setAttribute('d',d)
      path.setAttribute('stroke',color)
      path.setAttribute('stroke-width',width)
      if (dash) path.setAttribute('stroke-dasharray','5 4')
      svg.append(path)
    }
    line('M0 0H720 M0 30H720 M0 60H720 M0 90H720 M0 120H720','var(--line)',1)
    for (const k of [1,2]) {
      const points = frames.map(f => {
        const x = 720 * (f[0] - first[0]) / (last[0] - first[0])
        const y = 120 - 120 * Math.max(0, Math.min(1, f[k] / (k === 1 ? peak : 1)))
        return x.toFixed(2) + ' ' + y.toFixed(2)
      })
      line('M' + points.join(' L'), k === 1 ? 'var(--brand)' : 'var(--curve)', k === 1 ? 3 : 2, k === 2)
    }
    const axis = add(panel,'div',null,'axis')
    for (const t of [first[0], (first[0]+last[0])/2, last[0]]) add(axis,'span',num(t) + ' ms')
  }
  const details = add(panel, 'details')
  add(details,'summary','Inspect samples (' + num(frames.length) + ')')
  details.ontoggle = () => {
    if (!details.open || details.querySelector('table')) return
    const table = add(add(details,'div',null,'samples'),'table')
    const header = add(add(table,'thead'),'tr')
    for (const t of ['Time (ms)','Height (px)','Opacity','Inert']) add(header,'th',t).scope = 'col'
    const body = add(table,'tbody')
    for (const [time,h,alpha,inert] of frames) {
      const row = add(body,'tr')
      for (const v of [num(time), num(h), percent(alpha), inert ? 'Yes' : 'No']) add(row,'td',v)
    }
  }
}

function motion(m) {
  const panel = add($('motions'),'article',null,'panel motion')
  const heading = add(panel,'div',null,'line split')
  add(heading,'h3',m.name || 'Motion')
  badge(heading,m.status)
  const frames = m.frames
  const expected = m.expect === 'instant' ? 'Instant change' : m.expect === 'exit' ? 'Exit transition' : ''
  const count = present(m.intermediate) ? num(m.intermediate) + ' intermediate frames' : ''
  add(panel,'p',[expected,count].filter(Boolean).join(' · '),'summary')
  if (m.reason) add(panel,'p',m.reason,m.status === 'failed' ? 'reason' : 'muted')
  if (frames.length) plot(panel, frames, m.name || 'Motion')
  else add(panel,'p','No motion samples','muted')
}

const timed = step => step.status !== 'skipped' && Number.isSafeInteger(step.ms) && step.ms >= 0
function summary(panel,s,title) {
  panel.replaceChildren()
  const totals = add(panel,'div',null,'line')
  totals.id = 'totals'
  add(totals,'h3',title).id = 'flow-title'
  const heading = add(totals,'div',null,'line')
  if (!s.steps.length) {
    add(heading,'span',s.reason || 'No steps recorded','muted')
    return
  }
  const durations = s.steps.filter(timed).map(step => step.ms)
  const total = durations.reduce((a,b) => a+b,0)
  if (s.visualChecks?.length) add(heading,'span','Actions','muted')
  for (const key of ['passed','failed','skipped']) {
    const count = s.steps.filter(step => step.status === key).length
    if (!count) continue
    const tag = add(heading,'span',null,'tag ' + key)
    add(tag,'i',null,'dot')
    tag.append(num(count) + ' ' + key)
  }
  if (s.visualChecks?.length) {
    const failed = s.visualChecks.filter(c => c.status === 'failed').length
    const done = s.visualChecks.filter(c => c.status === 'passed').length
    const message = failed ? num(failed) + ' failed' : num(done) + ' / ' + num(s.visualChecks.length) + ' passed'
    add(heading,'span','Visual checks · ' + message,failed ? 'tag failed' : 'muted')
  }
  const complete = s.steps.every(step => step.status === 'skipped' || timed(step))
  metric(totals,complete ? 'Total time' : 'Recorded time',durations.length ? num(total) + ' ms' : '—')
  return durations.reduce((a,b) => Math.max(a,b),1)
}

function timeline(s) {
  const panel = $('timeline')
  const peak = summary(panel,s,s.interaction === 'tray' ? 'Tray lifecycle' : 'Interaction')
  if (!s.steps.length) return
  const columns = add(panel,'div',null,'columns')
  columns.setAttribute('aria-hidden','true')
  for (const name of ['Action','Expected','Observed','Duration']) add(columns,'span',name)
  const labels = new Map([
    ['open','Launch app'], ['close','Close window'], ['icon','Click tray icon'],
    ['close-again','Close window again'], ['menu-show','Menu → Show window'], ['menu-quit','Menu → Quit']
  ])
  const state = v => v ? String(v).slice(0,1).toUpperCase() + String(v).slice(1) : '—'
  const list = add(panel,'ol')
  list.id = 'steps'
  for (const step of s.steps) {
    const result = ['passed','failed'].includes(step.status) ? step.status : 'skipped'
    const row = add(list,'li',null,'step ' + result)
    const mark = add(row,'span',{passed:'✓',failed:'×',skipped:'–'}[result],'mark')
    mark.setAttribute('role','img')
    mark.setAttribute('aria-label',titles[result])
    add(row,'b',labels.get(step.action) || step.action || 'Action')
    const expected = add(row,'span',null,'expected')
    add(expected,'small','Expected ')
    expected.append(state(step.expected))
    const actual = add(row,'b',null,'actual')
    add(actual,'small','Observed ')
    actual.append(result === 'skipped' ? 'Not run' : state(step.observed))
    const time = add(row,'span',null,'elapsed')
    if (timed(step)) {
      const bar = add(time,'i')
      bar.style.setProperty('--length',100 * step.ms / peak + '%')
    }
    add(time,'span',timed(step) ? num(step.ms) + ' ms' : '—')
    if (step.detail) add(row,'p',step.detail,result === 'failed' ? 'reason' : 'muted')
  }
}

let position = 0, highlight = null
const checksAt = (s,index) => s.visualChecks.filter(c => c.at === (index || 'initial'))

function journeyImages() {
  const s = screens[active], step = s.steps[position-1]
  const before = position > 1 ? s.steps[position-2].image : position === 1 ? s.initial : null
  const after = step ? step.image : s.initial
  const skipped = step?.status === 'skipped'
  const labels = {
    before: position === 1 ? 'Before · Initial state' : 'Before · Step ' + (position-1),
    after: step ? 'After · Step ' + position : 'Initial state'
  }
  if (before == null || (after == null && mode === 'pair')) mode = 'after'
  const controls = $('journeyViews')
  controls.hidden = !step
  for (const b of controls.children) {
    const view = b.dataset.mode
    b.disabled = view === 'pair' ? before == null || after == null : view === 'before' ? before == null : after == null
    b.setAttribute('aria-pressed',String(!b.disabled && mode === view))
  }
  const keys = mode === 'pair' ? ['before','after'] : mode === 'before' ? ['before'] : after != null ? ['after'] : []
  $('imageTools').hidden = skipped || before == null && after == null
  const missing = skipped ? 'Step skipped' : (step ? 'Step' : 'Initial') + ' screenshot missing or unverified'
  const checks = checksAt(s,position).filter(c => c.status !== 'skipped' && c.regions.length)
  const marked = highlight ?? checks.some(c => c.status === 'failed')
  $('stage').classList.toggle('plain',!marked)
  $('regions').setAttribute('aria-pressed',String(marked))
  drawImages(skipped ? [] : keys,{before,after},labels,missing,checks)
}

function revealStep(rail,button) {
  if (!button || !rail.clientWidth) return
  const rect = button.getBoundingClientRect(), bounds = rail.getBoundingClientRect()
  if (rect.left < bounds.left + 4 || rect.right > bounds.right - 4) {
    rail.scrollLeft += rect.left - bounds.left + (rect.width - bounds.width) / 2
  }
}

function valuesFor(parent,result) {
  const values = add(parent,'dl')
  for (const key of ['expected','observed']) {
    const field = add(values,'div',null,key === 'observed' ? status(result.status) : '')
    add(field,'dt',key === 'expected' ? 'Expected' : 'Observed')
    add(field,'dd',result[key] === '' ? '—' : result[key] ?? '—')
  }
}

function selectStep(index, focus = false) {
  const s = screens[active], rail = $('trail')
  if (index < 0 || index > s.steps.length) return
  position = index
  const step = s.steps[index-1]
  const button = rail.children[index]
  for (const b of rail.children) {
    b.setAttribute('aria-current',b === button ? 'step' : 'false')
    b.tabIndex = b === button ? 0 : -1
  }
  if (focus) button.focus({preventScroll:true})
  revealStep(rail,button)
  $('back').disabled = index === 0
  $('forward').disabled = index === s.steps.length
  $('error').hidden = !s.error || step?.detail === s.error
  const outcome = $('outcome')
  outcome.replaceChildren()
  const row = add(outcome,'div',null,'line')
  if (!step) add(row,'b','Initial state')
  else {
    add(row,'b','Step ' + index + ' of ' + s.steps.length + ' · ' + button.dataset.label)
    if (step.argument != null && step.argument !== '') add(row,'code',step.argument)
    const result = add(row,'span',null,'line')
    badge(result,step.status)
    if (timed(step)) add(result,'span',num(step.ms) + ' ms','muted')
    if (step.expected != null && step.expected !== '') valuesFor(outcome,step)
    else if (step.observed) metric(row,'Observed',step.observed)
    if (step.detail) add(outcome,'p',step.detail,step.status === 'failed' ? 'reason' : 'muted')
  }
  for (const check of checksAt(s,index)) {
    const details = add(outcome,'details')
    const title = add(details,'summary')
    add(title,'span','Visual check · ','muted')
    add(title,'b',check.name)
    badge(title,check.status)
    details.open = check.status === 'failed'
    valuesFor(details,check)
  }
  if (mode !== 'pair' || step?.image == null) mode = 'after'
  journeyImages()
}

function showJourney(s) {
  const rail = $('trail')
  summary($('overview'),s,'Journey')
  rail.replaceChildren()
  const empty = !s.steps.length && s.initial == null
  rail.parentElement.hidden = $('outcome').hidden = $('stage').hidden = $('imageTools').hidden = empty
  $('stage').replaceChildren()
  $('outcome').replaceChildren()
  if (empty) return
  let failed = -1
  for (const [index,step] of [null,...s.steps].entries()) {
    const action = String(step?.action || 'action')
    const label = step ? action[0].toUpperCase() + action.slice(1) : 'Initial'
    const result = step ? status(step.status) : ''
    const button = add(rail,'button',null,result)
    button.dataset.label = label
    if (step) add(button,'small',{passed:'✓',failed:'×',skipped:'–'}[result])
    button.append(step ? index + '. ' + label : label)
    button.title = step ? ['Step ' + index, label, step.argument, titles[result], timed(step) && num(step.ms) + ' ms']
      .filter(Boolean).join(' · ') : 'Initial state'
    const checks = checksAt(s,index)
    const visualFailure = checks.some(c => c.status === 'failed')
    if (checks.length) {
      const verdict = visualFailure ? 'failed' : checks.every(c => c.status === 'passed') ? 'passed' : 'skipped'
      add(button,'small',visualFailure ? '× Visual' : 'Visual','visual ' + verdict)
      button.title += ' · Visual checks' + (visualFailure ? ' failed' : '')
    }
    if (failed < 0 && (result === 'failed' || visualFailure)) failed = index
    button.setAttribute('aria-label',button.title)
    button.onclick = () => selectStep(index)
  }
  rail.onkeydown = e => {
    const next = {ArrowLeft:position-1,ArrowRight:position+1,Home:0,End:s.steps.length}[e.key]
    if (present(next)) { e.preventDefault(); selectStep(next,true) }
  }
  mode = 'after'
  selectStep(failed >= 0 ? failed : s.steps.length ? 1 : 0)
}

function select(index, focus = false) {
  const s = screens[index]
  const pos = visible.indexOf(index)
  if (!s || pos < 0) return
  active = index
  const entries = Array.from($('list').children)
  entries.forEach((el,i) => {
    el.setAttribute('aria-current', String(i === pos))
    el.tabIndex = i === pos ? 0 : -1
  })
  if (focus) entries[pos].focus({preventScroll:true})
  entries[pos].scrollIntoView({block:'nearest',inline:'nearest'})
  $('position').textContent = (pos+1) + ' / ' + visible.length
  $('prev').disabled = pos === 0
  $('next').disabled = pos === visible.length-1
  $('title').textContent = s.name || 'Unnamed screen'
  $('state').replaceChildren()
  badge($('state'),s.status)
  $('details').textContent = context(s)
  $('error').hidden = !s.error || (interactive && s.steps.some(step => step.detail === s.error))
  $('error').textContent = s.error || ''
  if (journey) return showJourney(s)
  if (interactive) return timeline(s)
  showImages()
  compare(s.comparison)
  $('motions').replaceChildren()
  for (const m of s.motion) motion(m)
}

function refresh() {
  const term = $('search').value.trim().toLowerCase()
  const list = $('list')
  list.replaceChildren()
  visible = []
  for (const b of $('filters').children) b.setAttribute('aria-pressed', String(b.dataset.filter === filter))
  screens.forEach((s,i) => {
    const result = status(s.status)
    const subtitle = context(s)
    if (filter !== 'all' && result !== filter) return
    if (![s.name,subtitle,titles[result]].join(' ').toLowerCase().includes(term)) return
    visible.push(i)
    const b = add(list,'button',null,result)
    b.setAttribute('aria-label',[s.name,titles[result],subtitle].filter(Boolean).join(' · '))
    add(b,'i',null,'dot')
    const text = add(b,'span',s.name || 'Unnamed screen')
    add(text,'small',subtitle)
    b.onclick = () => select(i)
  })
  $('screen').hidden = $('hint').hidden = !visible.length
  $('empty').hidden = !!visible.length
  if (visible.length) select(visible.includes(active) ? active : visible[0])
}

if (interactive || journey) {
  document.title = (journey ? 'Journeys' : 'Interactions') + ' · Dracula UI review'
  $('screenshots').hidden = !journey
  $('timeline').hidden = !interactive
  $('motions').hidden = true
  if (screens.length === 1) document.querySelector('main').classList.add('single')
}
if (journey) {
  document.querySelector('main').classList.add('journeys')
  $('journey').hidden = false
  $('views').hidden = $('comparison').hidden = true
  $('back').onclick = () => selectStep(position-1)
  $('forward').onclick = () => selectStep(position+1)
  $('regions').onclick = () => {
    highlight = !$('stage').classList.toggle('plain')
    $('regions').setAttribute('aria-pressed',String(highlight))
  }
  const trail = $('trail')
  window.addEventListener('resize', () => revealStep(trail,trail.children[position]))
  for (const b of $('journeyViews').children) b.onclick = () => { mode = b.dataset.mode; journeyImages() }
}
for (const [key,title] of Object.entries(titles)) {
  if ((interactive || journey) && key === 'captured') continue
  const count = key === 'all' ? screens.length : screens.filter(s => status(s.status) === key).length
  const b = add($('filters'),'button',null,key)
  if (key !== 'all') add(b,'i',null,'dot')
  b.append(title)
  add(b,'b',num(count))
  b.dataset.filter = key
  b.onclick = () => { filter = key; refresh() }
}
$('list').onkeydown = e => {
  const i = visible.indexOf(active)
  const destination = {ArrowUp:i-1,ArrowLeft:i-1,ArrowDown:i+1,ArrowRight:i+1,Home:0,End:visible.length-1}[e.key]
  if (present(destination)) { e.preventDefault(); select(visible[destination],true) }
}
$('prev').onclick = () => select(visible[visible.indexOf(active)-1])
$('next').onclick = () => select(visible[visible.indexOf(active)+1])
$('search').oninput = refresh
$('clear').onclick = () => { filter = 'all'; $('search').value = ''; refresh(); $('search').focus() }
for (const b of $('views').children) b.onclick = () => { mode = b.dataset.mode; showImages() }
$('zoom').onclick = () => {
  zoom = !zoom
  $('stage').classList.toggle('zoom',zoom)
  $('zoom').setAttribute('aria-pressed',String(zoom))
}
const timestamp = String(created || '').replace(/^(\d{4}-\d\d-\d\d)T(\d\d:\d\d:\d\d)(?:\.\d+)?(?:Z|\+00:00)$/, '$1 · $2 UTC')
for (const text of [platform,commit && String(commit).slice(0,10),dirty && 'Local changes',timestamp]) {
  if (text) add($('meta'),'span',text)
}
if (!screens.length) {
  $('empty').querySelector('h2').textContent = 'No screens in this run'
  $('clear').hidden = $('search').hidden = true
}
refresh()
"""
