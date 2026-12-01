#!/usr/bin/env python3
"""Turn a JUnit XML file from CTest or pytest into one HTML page.

Usage: tools/test_report.py <results.xml> <report.html> <title>

The page shows a summary, then the failures, then every test grouped by
suite, with a tab each for unit and integration tests. Opening a test shows
its Google Test or pytest output exactly as printed. Used by `just cpp-test`
and `just py-test`; needs only the Python standard library.
"""

from __future__ import annotations

import html
import re
import sys
import xml.etree.ElementTree as ET
from collections import defaultdict
from dataclasses import dataclass
from datetime import datetime
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
STATUSES = ("passed", "failed", "skipped")


@dataclass
class Case:
    suite: str
    name: str
    status: str  # one of STATUSES
    label: str  # "unit", "integration" or ""
    seconds: float
    output: str  # what the test tool printed for this test, exactly
    summary: str  # for a failure: the failed assertion, else ""
    tool: str  # "Google Test" or "pytest"

    @property
    def full_name(self) -> str:
        return f"{self.suite}.{self.name}" if self.name else self.suite


def _status(tc: ET.Element) -> str:
    if tc.find("failure") is not None or tc.find("error") is not None:
        return "failed"
    if tc.get("status") == "fail":
        return "failed"
    if tc.find("skipped") is not None or tc.get("status") in ("notrun", "disabled"):
        return "skipped"
    return "passed"


def _relative(text: str) -> str:
    return text.replace(f"{REPO_ROOT}/", "")


def _gtest_summary(full_name: str, output: str) -> str:
    """The lines between Google Test's [ RUN ] and [ FAILED ] lines.

    That is where Google Test prints the failed assertions.
    """
    lines = output.splitlines()
    start = next(
        (
            i
            for i, line in enumerate(lines)
            if line.startswith("[ RUN") and line.endswith(full_name)
        ),
        None,
    )
    if start is None:
        return ""
    end = next(
        (
            i
            for i in range(start + 1, len(lines))
            if re.match(r"\[ +(OK|FAILED|SKIPPED) +\]", lines[i])
        ),
        len(lines),
    )
    return _relative("\n".join(lines[start + 1 : end]).strip())


def read_ctest(tc: ET.Element) -> Case:
    suite, _, name = tc.get("name", "").partition(".")
    status = _status(tc)
    label = next(
        (p.get("value", "") for p in tc.iter("property") if p.get("name") == "cmake_labels"), ""
    )
    output = tc.findtext("system-out") or ""
    summary = _gtest_summary(f"{suite}.{name}", output) if status == "failed" else ""
    return Case(
        suite, name, status, label, float(tc.get("time", "0")), output, summary, "Google Test"
    )


# pytest colours log levels with terminal escape codes. XML cannot hold the
# escape character, so pytest writes it as the text "#x1B".
COLOUR_CODE = re.compile(r"(?:\x1b|#x1B)\[[0-9;]*m")
CAPTURED_HEADING = re.compile(r"^-{3,} Captured .* -{3,}$")


def _captured(text: str) -> str:
    """pytest's captured output, without colour codes or empty "Captured ..." sections.

    pytest writes a heading for each captured stream (log, stdout, stderr), even
    when nothing was captured.
    """
    blocks: list[list[str]] = []
    for line in COLOUR_CODE.sub("", text).splitlines():
        if CAPTURED_HEADING.match(line) or not blocks:
            blocks.append([line])
        else:
            blocks[-1].append(line)
    kept = [
        b
        for b in blocks
        if any(line.strip() for line in (b[1:] if CAPTURED_HEADING.match(b[0]) else b))
    ]
    return "\n".join("\n".join(b).rstrip() for b in kept)


def read_pytest(tc: ET.Element) -> Case:
    # classname is the module path, such as tests.unit.test_logger (plus a class, if any).
    parts = tc.get("classname", "").split(".")
    label = parts[1] if len(parts) > 2 and parts[0] == "tests" else ""
    suite = ".".join(parts[2:] if label else parts)
    status = _status(tc)
    problem = tc.find("failure")
    if problem is None:
        problem = tc.find("error")
    if problem is None:
        problem = tc.find("skipped")
    sections = []
    if problem is not None:
        sections.append((problem.text or problem.get("message") or "").rstrip())
    for stream in ("system-out", "system-err"):
        sections.append(_captured(tc.findtext(stream) or ""))
    summary = ""
    if status == "failed" and problem is not None:
        summary = _relative(problem.get("message", "").strip())
    output = "\n\n".join(s for s in sections if s)
    return Case(
        suite,
        tc.get("name", ""),
        status,
        label,
        float(tc.get("time", "0")),
        output,
        summary,
        "pytest",
    )


def read(path: str) -> tuple[list[Case], str]:
    """Return the test cases in a CTest or pytest JUnit file, and when the run started."""
    root = ET.parse(path).getroot()
    suite = root if root.tag == "testsuite" else root.find("testsuite")
    is_pytest = suite is not None and suite.get("name") == "pytest"
    cases = [(read_pytest if is_pytest else read_ctest)(tc) for tc in root.iter("testcase")]
    stamp = suite.get("timestamp", "") if suite is not None else ""
    try:
        when = datetime.fromisoformat(stamp)
        # pytest records UTC; CTest records local time without a time zone.
        stamp = (when.astimezone() if when.tzinfo else when).strftime("%Y-%m-%d %H:%M:%S")
    except ValueError:
        pass
    return cases, stamp


def duration(seconds: float) -> str:
    return f"{seconds * 1000:.0f} ms" if seconds < 1 else f"{seconds:.2f} s"


def render_case(case: Case, *, show_full_name: bool, open_: bool) -> str:
    e = html.escape
    parts = []
    if case.summary:
        parts.append(
            f'<div class="label">Failure</div><pre class="failure">{e(case.summary)}</pre>'
        )
    parts.append(
        f'<div class="label">{e(case.tool)} output</div><pre>{e(case.output.rstrip())}</pre>'
        if case.output.strip()
        else '<p class="muted">No output.</p>'
    )
    name = case.full_name if show_full_name else (case.name or case.suite)
    return (
        f'<details class="case {case.status}"{" open" if open_ else ""}>'
        f'<summary><span class="pill {case.status}">{case.status}</span>'
        f'<span class="name">{e(name)}</span>'
        + (f'<span class="tag">{e(case.label)}</span>' if case.label else "")
        + f'<span class="time">{duration(case.seconds)}</span></summary>'
        f'<div class="body">{"".join(parts)}</div></details>'
    )


def render(cases: list[Case], timestamp: str, title: str) -> str:
    """The whole page: one tab per label (unit, integration, ...) after "All"."""
    e = html.escape
    order = {"unit": 0, "integration": 1}
    labels = sorted({c.label for c in cases if c.label}, key=lambda x: (order.get(x, 2), x))
    tabs = [("all", "All", cases)] + [
        (label, label.capitalize(), [c for c in cases if c.label == label]) for label in labels
    ]
    if len(labels) < 2:
        body = render_panel(cases)
    else:
        buttons = "".join(
            f'<button class="tab{" has-failures" if any(c.status == "failed" for c in group) else ""}"'
            f' type="button" role="tab" data-tab="{e(key)}"'
            f' aria-selected="{"true" if i == 0 else "false"}">'
            f'{e(name)} <span class="count">{len(group)}</span></button>'
            for i, (key, name, group) in enumerate(tabs)
        )
        panels = "".join(
            f'<div class="panel" role="tabpanel" data-panel="{e(key)}"{"" if i == 0 else " hidden"}>'
            f"{render_panel(group)}</div>"
            for i, (key, _, group) in enumerate(tabs)
        )
        body = f'<nav class="tabs" role="tablist">{buttons}</nav>{panels}'

    return (
        '<!doctype html>\n<html lang="en"><head><meta charset="utf-8">'
        '<meta name="viewport" content="width=device-width, initial-scale=1">'
        f"<title>{e(title)}</title><style>{CSS}</style>"
        f"<script>{THEME_INIT_JS}</script></head><body><main>"
        f'<header><div><h1>{e(title)}</h1><div class="muted">Run {e(timestamp)}</div></div>'
        '<button class="theme" id="theme" type="button"></button></header>'
        f"{body}</main>"
        f"<script>{THEME_TOGGLE_JS}{TABS_JS}</script></body></html>\n"
    )


def render_panel(cases: list[Case]) -> str:
    """Summary, failures and every test, for one set of test cases."""
    e = html.escape
    counts = {s: sum(c.status == s for c in cases) for s in STATUSES}
    failed = [c for c in cases if c.status == "failed"]
    plural = "s" if len(cases) != 1 else ""
    if failed:
        banner = (
            f'<div class="banner failed">✗ {len(failed)} of {len(cases)} test{plural} failed</div>'
        )
    else:
        banner = f'<div class="banner passed">✓ All {len(cases)} test{plural} passed</div>'

    suites: dict[str, list[Case]] = defaultdict(list)
    for case in cases:
        suites[case.suite].append(case)

    failures = ""
    if failed:
        failures = "<h2>Failures</h2>" + "".join(
            render_case(c, show_full_name=True, open_=True) for c in failed
        )
    all_tests = "".join(
        f'<section><h3>{e(suite)} <span class="muted">'
        f"{sum(c.status == 'passed' for c in group)}/{len(group)} passed</span></h3>"
        + "".join(render_case(c, show_full_name=False, open_=False) for c in group)
        + "</section>"
        for suite, group in suites.items()
    )
    stats = (
        "".join(
            f'<div class="stat {s}{" nonzero" if counts[s] else ""}"><b>{counts[s]}</b><span>{s}</span></div>'
            for s in STATUSES
        )
        + f'<div class="stat"><b>{duration(sum(c.seconds for c in cases))}</b><span>total time</span></div>'
    )

    return f'{banner}<div class="stats">{stats}</div>{failures}<h2>Tests</h2>{all_tests}'


TABS_JS = """
document.querySelectorAll(".tab").forEach((tab) => tab.addEventListener("click", () => {
  document.querySelectorAll(".tab").forEach((t) =>
    t.setAttribute("aria-selected", String(t === tab)));
  document.querySelectorAll(".panel").forEach((p) => {
    p.hidden = p.dataset.panel !== tab.dataset.tab; });
}));
"""


# The chosen theme is kept in the browser (localStorage) and applied before the
# page is drawn, so it does not flash. Without a choice, the system theme wins.
THEME_KEY = "quant-finance-test-report-theme"
THEME_INIT_JS = f"""
try {{ const t = localStorage.getItem("{THEME_KEY}");
  if (t) document.documentElement.dataset.theme = t; }} catch (e) {{}}
"""
THEME_TOGGLE_JS = f"""
(() => {{
  const root = document.documentElement, button = document.getElementById("theme");
  const current = () => root.dataset.theme ||
    (matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light");
  const label = () => {{ button.textContent = current() === "dark" ? "☀ Light" : "☾ Dark";
    button.title = "Switch to " + button.textContent.slice(2).toLowerCase() + " theme"; }};
  button.addEventListener("click", () => {{
    root.dataset.theme = current() === "dark" ? "light" : "dark";
    try {{ localStorage.setItem("{THEME_KEY}", root.dataset.theme); }} catch (e) {{}}
    label();
  }});
  matchMedia("(prefers-color-scheme: dark)").addEventListener("change", label);
  label();
}})();
"""


DARK = """--bg:#0f1115; --card:#171a21; --text:#e6e6e6; --muted:#9097a3; --line:#2a2f3a;
  --passed:#3fb950; --passed-bg:#12261a; --failed:#f85149; --failed-bg:#2d1416;
  --skipped:#d29922; --skipped-bg:#2b2410; --code:#0b0d11; color-scheme:dark;"""

# Light by default; dark when the system prefers it, unless the toggle chose light.
CSS = f"""
:root {{ --bg:#f7f7f8; --card:#fff; --text:#1d1d1f; --muted:#6e6e73; --line:#e3e3e6;
  --passed:#1a7f37; --passed-bg:#dafbe1; --failed:#cf222e; --failed-bg:#ffebe9;
  --skipped:#9a6700; --skipped-bg:#fff8c5; --code:#f2f2f4; color-scheme:light; }}
@media (prefers-color-scheme: dark) {{ :root:not([data-theme="light"]) {{ {DARK} }} }}
:root[data-theme="dark"] {{ {DARK} }}
"""
CSS += """
* { box-sizing:border-box }
header { display:flex; align-items:flex-start; justify-content:space-between; gap:16px }
.theme { font:inherit; font-size:13px; color:var(--text); background:var(--card);
  border:1px solid var(--line); border-radius:8px; padding:6px 12px; cursor:pointer;
  white-space:nowrap }
.theme:hover { border-color:var(--muted) }
.tabs { display:flex; gap:4px; margin:20px 0 0; border-bottom:1px solid var(--line) }
.tab { font:inherit; font-size:14px; font-weight:600; color:var(--muted); background:none;
  border:0; border-bottom:2px solid transparent; margin-bottom:-1px; padding:8px 14px;
  cursor:pointer }
.tab:hover { color:var(--text) }
.tab[aria-selected="true"] { color:var(--text); border-bottom-color:var(--text) }
.tab .count { font-size:12px; font-weight:600; color:var(--muted); background:var(--card);
  border:1px solid var(--line); border-radius:999px; padding:0 7px; margin-left:4px }
.tab.has-failures .count { color:var(--failed); background:var(--failed-bg);
  border-color:var(--failed) }
body { margin:0; background:var(--bg); color:var(--text);
  font:15px/1.5 system-ui,-apple-system,"Segoe UI",Roboto,sans-serif }
main { max-width:960px; margin:0 auto; padding:32px 20px 64px }
h1 { font-size:22px; margin:0 0 4px } h2 { font-size:17px; margin:32px 0 10px }
h3 { font-size:15px; margin:24px 0 8px; font-family:ui-monospace,monospace }
.muted { color:var(--muted); font-weight:400; font-family:system-ui,sans-serif; font-size:13px }
.banner { margin:20px 0; padding:18px 20px; border-radius:12px; font-size:18px; font-weight:600 }
.banner.passed { background:var(--passed-bg); color:var(--passed) }
.banner.failed { background:var(--failed-bg); color:var(--failed) }
.stats { display:flex; flex-wrap:wrap; gap:12px }
.stat { flex:1 1 140px; background:var(--card); border:1px solid var(--line);
  border-radius:10px; padding:12px 16px }
.stat b { display:block; font-size:22px } .stat span { color:var(--muted); font-size:13px }
.stat.failed.nonzero b { color:var(--failed) }
.case { background:var(--card); border:1px solid var(--line); border-radius:8px; margin:6px 0 }
.case.failed { border-color:var(--failed) }
summary { display:flex; align-items:center; gap:12px; padding:8px 12px; cursor:pointer;
  list-style:none }
summary::-webkit-details-marker { display:none }
.name { flex:1; font-family:ui-monospace,SFMono-Regular,Menlo,monospace; font-size:13.5px;
  overflow-wrap:anywhere }
.pill { font-size:11px; font-weight:700; text-transform:uppercase; letter-spacing:.04em;
  padding:2px 8px; border-radius:999px; min-width:62px; text-align:center }
.pill.passed { color:var(--passed); background:var(--passed-bg) }
.pill.failed { color:var(--failed); background:var(--failed-bg) }
.pill.skipped { color:var(--skipped); background:var(--skipped-bg) }
.tag { font-size:12px; color:var(--muted); border:1px solid var(--line); border-radius:6px;
  padding:0 6px }
.time { font-size:12px; color:var(--muted); min-width:52px; text-align:right }
.body { border-top:1px solid var(--line); padding:10px 12px 12px }
.label { font-size:12px; font-weight:600; color:var(--muted); margin:4px 0 6px }
pre { margin:0 0 10px; padding:12px 14px; background:var(--code); border-radius:6px;
  overflow-x:auto; font-size:12.5px; line-height:1.45 }
pre.failure { background:var(--failed-bg); color:var(--text) }
.body p { margin:0 }
"""


def main() -> None:
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    xml_path, html_path, title = sys.argv[1:]
    cases, timestamp = read(xml_path)
    Path(html_path).write_text(render(cases, timestamp, title), encoding="utf-8")


if __name__ == "__main__":
    main()
