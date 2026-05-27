#!/usr/bin/env python3
"""Generate an HTML coverage report from frontend/coverage/lcov.info."""

from __future__ import annotations

import html
import re
from dataclasses import dataclass, field
from datetime import datetime
from pathlib import Path


@dataclass
class FileCoverage:
    path: str
    lines_found: int
    lines_hit: int
    line_hits: dict[int, int] = field(default_factory=dict)

    @property
    def pct(self) -> float:
        if self.lines_found == 0:
            return 100.0
        return 100.0 * self.lines_hit / self.lines_found

    @property
    def missed(self) -> int:
        return self.lines_found - self.lines_hit


def parse_lcov(lcov_text: str) -> list[FileCoverage]:
    files: list[FileCoverage] = []
    for block in lcov_text.split("end_of_record"):
        sf = re.search(r"^SF:(.+)$", block, re.M)
        if not sf:
            continue
        path = sf.group(1).replace("\\", "/")
        lf_m = re.search(r"^LF:(\d+)$", block, re.M)
        lh_m = re.search(r"^LH:(\d+)$", block, re.M)
        if not lf_m or not lh_m:
            continue
        line_hits: dict[int, int] = {}
        for da in re.finditer(r"^DA:(\d+),(\d+)$", block, re.M):
            line_hits[int(da.group(1))] = int(da.group(2))
        files.append(
            FileCoverage(
                path=path,
                lines_found=int(lf_m.group(1)),
                lines_hit=int(lh_m.group(1)),
                line_hits=line_hits,
            )
        )
    return files


def pct_class(pct: float) -> str:
    if pct >= 80:
        return "good"
    if pct >= 50:
        return "medium"
    return "bad"


def summarize(files: list[FileCoverage], predicate) -> tuple[int, int, float]:
    subset = [f for f in files if predicate(f)]
    hit = sum(f.lines_hit for f in subset)
    total = sum(f.lines_found for f in subset)
    pct = 100.0 * hit / total if total else 0.0
    return hit, total, pct


def render_file_page(
    file_cov: FileCoverage,
    source_root: Path,
    out_dir: Path,
) -> str:
    rel = file_cov.path.replace("\\", "/")
    source_path = source_root / rel
    slug = rel.replace("/", "__").replace(".dart", ".html")
    out_path = out_dir / "files" / slug

    lines: list[str] = []
    if source_path.exists():
        lines = source_path.read_text(encoding="utf-8", errors="replace").splitlines()

    body_lines: list[str] = []
    for i, content in enumerate(lines, start=1):
        hits = file_cov.line_hits.get(i)
        if hits is None:
            css = "na"
            badge = "&nbsp;"
        elif hits > 0:
            css = "hit"
            badge = str(hits)
        else:
            css = "miss"
            badge = "0"
        body_lines.append(
            f'<tr class="{css}"><td class="num">{i}</td>'
            f'<td class="cnt">{badge}</td>'
            f"<td><pre>{html.escape(content)}</pre></td></tr>"
        )

    page = f"""<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="utf-8">
  <title>{html.escape(rel)} — cobertura</title>
  <link rel="stylesheet" href="../style.css">
</head>
<body>
  <header>
    <a href="../index.html">← Volver al resumen</a>
    <h1>{html.escape(rel)}</h1>
    <p class="meta">{file_cov.lines_hit}/{file_cov.lines_found} líneas ({file_cov.pct:.1f}%)</p>
  </header>
  <table class="source">
    <thead><tr><th>#</th><th>hits</th><th>código</th></tr></thead>
    <tbody>
      {''.join(body_lines) if body_lines else '<tr><td colspan="3">Fuente no encontrada</td></tr>'}
    </tbody>
  </table>
</body>
</html>"""
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(page, encoding="utf-8")
    return f"files/{slug}"


def render_index(
    files: list[FileCoverage],
    source_root: Path,
    out_dir: Path,
    generated_at: str,
) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)
    files_dir = out_dir / "files"
    files_dir.mkdir(exist_ok=True)

    all_hit, all_total, all_pct = summarize(files, lambda _: True)
    lib_hit, lib_total, lib_pct = summarize(
        files,
        lambda f: f.path.replace("\\", "/").lower().startswith("lib/")
        and "gen_l10n" not in f.path.lower(),
    )

    lib_files = sorted(
        [
            f
            for f in files
            if f.path.replace("\\", "/").lower().startswith("lib/")
            and "gen_l10n" not in f.path.lower()
            and f.lines_found > 0
        ],
        key=lambda f: (-f.missed, f.path),
    )

    rows: list[str] = []
    for f in lib_files:
        link = render_file_page(f, source_root, out_dir)
        cls = pct_class(f.pct)
        rows.append(
            f"<tr class='{cls}'>"
            f"<td><a href='{html.escape(link)}'>{html.escape(f.path)}</a></td>"
            f"<td>{f.pct:.1f}%</td>"
            f"<td>{f.lines_hit}</td>"
            f"<td>{f.lines_found}</td>"
            f"<td>{f.missed}</td>"
            f"</tr>"
        )

    style = """
:root {
  --bg: #0f1419;
  --card: #1a2332;
  --text: #e6edf3;
  --muted: #8b949e;
  --good: #3fb950;
  --medium: #d29922;
  --bad: #f85149;
  --hit: rgba(63, 185, 80, 0.15);
  --miss: rgba(248, 81, 73, 0.18);
  --na: transparent;
}
* { box-sizing: border-box; }
body {
  margin: 0;
  font-family: "Segoe UI", system-ui, sans-serif;
  background: var(--bg);
  color: var(--text);
  line-height: 1.5;
}
header {
  padding: 24px 32px;
  background: linear-gradient(135deg, #1f6feb 0%, #8957e5 100%);
}
header a { color: #fff; }
h1 { margin: 8px 0 4px; font-size: 1.6rem; }
.meta { color: rgba(255,255,255,0.85); margin: 0; }
main { padding: 24px 32px 48px; max-width: 1200px; margin: 0 auto; }
.cards {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
  gap: 16px;
  margin-bottom: 28px;
}
.card {
  background: var(--card);
  border-radius: 12px;
  padding: 18px 20px;
  border: 1px solid rgba(255,255,255,0.06);
}
.card .label { color: var(--muted); font-size: 0.85rem; text-transform: uppercase; letter-spacing: .04em; }
.card .value { font-size: 2rem; font-weight: 700; margin-top: 6px; }
.card.good .value { color: var(--good); }
.card.medium .value { color: var(--medium); }
.card.bad .value { color: var(--bad); }
table.files, table.source {
  width: 100%;
  border-collapse: collapse;
  background: var(--card);
  border-radius: 12px;
  overflow: hidden;
}
table.files th, table.files td,
table.source th, table.source td {
  padding: 10px 12px;
  text-align: left;
  border-bottom: 1px solid rgba(255,255,255,0.06);
  vertical-align: top;
}
table.files th { background: rgba(255,255,255,0.04); color: var(--muted); font-size: 0.8rem; text-transform: uppercase; }
table.files tr.good td:nth-child(2) { color: var(--good); font-weight: 600; }
table.files tr.medium td:nth-child(2) { color: var(--medium); font-weight: 600; }
table.files tr.bad td:nth-child(2) { color: var(--bad); font-weight: 600; }
table.files a { color: #58a6ff; text-decoration: none; }
table.files a:hover { text-decoration: underline; }
table.source pre { margin: 0; white-space: pre-wrap; font-family: Consolas, monospace; font-size: 0.85rem; }
table.source td.num, table.source td.cnt { color: var(--muted); width: 48px; text-align: right; white-space: nowrap; }
table.source tr.hit { background: var(--hit); }
table.source tr.miss { background: var(--miss); }
footer { padding: 16px 32px 32px; color: var(--muted); font-size: 0.85rem; }
"""

    (out_dir / "style.css").write_text(style.strip(), encoding="utf-8")

    index = f"""<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="utf-8">
  <title>Aplec — Informe de cobertura</title>
  <link rel="stylesheet" href="style.css">
</head>
<body>
  <header>
    <h1>Aplec Frontend — Cobertura de tests</h1>
    <p class="meta">Generado: {html.escape(generated_at)} · Fuente: coverage/lcov.info</p>
  </header>
  <main>
    <div class="cards">
      <div class="card {pct_class(lib_pct)}">
        <div class="label">lib/ (sin gen_l10n)</div>
        <div class="value">{lib_pct:.1f}%</div>
        <div>{lib_hit}/{lib_total} líneas</div>
      </div>
      <div class="card {pct_class(all_pct)}">
        <div class="label">Todo el informe lcov</div>
        <div class="value">{all_pct:.1f}%</div>
        <div>{all_hit}/{all_total} líneas</div>
      </div>
      <div class="card medium">
        <div class="label">Archivos lib/</div>
        <div class="value">{len(lib_files)}</div>
        <div>ordenados por líneas sin cubrir</div>
      </div>
    </div>

    <h2>Detalle por archivo (lib/)</h2>
    <table class="files">
      <thead>
        <tr>
          <th>Archivo</th>
          <th>Cobertura</th>
          <th>Cubiertas</th>
          <th>Total</th>
          <th>Sin cubrir</th>
        </tr>
      </thead>
      <tbody>
        {''.join(rows)}
      </tbody>
    </table>
  </main>
  <footer>
    Objetivo RNF-M2: ≥80% en lib/ (excl. gen_l10n). Verde ≥80%, ámbar ≥50%, rojo &lt;50%.
  </footer>
</body>
</html>"""
    (out_dir / "index.html").write_text(index, encoding="utf-8")


def main() -> None:
    frontend = Path(__file__).resolve().parent.parent
    lcov_path = frontend / "coverage" / "lcov.info"
    out_dir = frontend / "coverage" / "html"

    if not lcov_path.exists():
        raise SystemExit(
            f"No se encontró {lcov_path}. Ejecuta antes: flutter test --coverage"
        )

    files = parse_lcov(lcov_path.read_text(encoding="utf-8", errors="replace"))
    generated_at = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    render_index(files, frontend, out_dir, generated_at)

    lib_hit, lib_total, lib_pct = summarize(
        files,
        lambda f: f.path.replace("\\", "/").lower().startswith("lib/")
        and "gen_l10n" not in f.path.lower(),
    )
    print(f"Informe generado: {out_dir / 'index.html'}")
    print(f"Cobertura lib/ (excl. gen_l10n): {lib_hit}/{lib_total} = {lib_pct:.2f}%")


if __name__ == "__main__":
    main()
