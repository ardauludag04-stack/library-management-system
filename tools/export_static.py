"""Export the read-only Flask demo as a static snapshot site.

The web app only reads from MySQL, so its pages can be rendered once and
published on any static host (Vercel, Netlify, GitHub Pages) without a
database server. Search and status filters work in the browser.

Usage (from the project root, with .env pointing at a loaded database):
    python tools/export_static.py
Output goes to the static_site/ folder.
"""

from pathlib import Path
import re
import shutil
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from webapp.app import app  # noqa: E402

OUT = ROOT / "static_site"
PAGES = {
    "/": "index.html",
    "/books": "books.html",
    "/members": "members.html",
    "/loans": "loans.html",
    "/reservations": "reservations.html",
    "/fines": "fines.html",
}

FILTER_SCRIPT = """
<script>
/* Static snapshot: search and status filters run in the browser. */
document.querySelectorAll('form.toolbar').forEach(function (form) {
  var table = document.querySelector('.table-card tbody');
  var count = form.querySelector('.result-count');
  if (!table) return;
  var rows = Array.prototype.slice.call(table.rows);
  function apply(e) {
    if (e) e.preventDefault();
    var q = (form.querySelector('input[name=q]') || {}).value || '';
    var sel = form.querySelector('select[name=status]');
    var status = sel ? sel.value : 'all';
    q = q.trim().toLowerCase();
    var shown = 0;
    rows.forEach(function (row) {
      var text = row.textContent.toLowerCase();
      var words = status === 'open' ? ['open', 'overdue'] : [status];
      var ok = (!q || text.indexOf(q) !== -1) &&
               (status === 'all' || words.some(function (w) { return text.indexOf(w) !== -1; }));
      row.hidden = !ok;
      if (ok) shown++;
    });
    if (count) count.firstChild.textContent = shown + ' shown ';
  }
  form.addEventListener('submit', apply);
  form.querySelectorAll('input, select').forEach(function (el) {
    el.addEventListener('input', apply);
    el.addEventListener('change', apply);
  });
});
</script>
"""


def rewrite(html: str) -> str:
    html = html.replace('/static/style.css', 'style.css')
    for route, name in PAGES.items():
        html = re.sub(r'(href|action)="%s"' % re.escape(route), r'\1="%s"' % name, html)
    html = html.replace('Live data · Read only', 'Database snapshot · Read only')
    html = html.replace('Connected to MySQL', 'MySQL data snapshot')
    html = html.replace('Read-only presentation demo',
                        'Static snapshot of the Flask + MySQL app · source on GitHub')
    return html.replace('</body>', FILTER_SCRIPT + '</body>')


def main() -> None:
    if OUT.exists():
        shutil.rmtree(OUT)
    OUT.mkdir()
    client = app.test_client()
    for route, name in PAGES.items():
        response = client.get(route)
        html = response.get_data(as_text=True)
        if response.status_code != 200 or 'Database connection unavailable' in html:
            sys.exit(f"Could not render {route}: check the database settings in .env")
        (OUT / name).write_text(rewrite(html), encoding="utf-8")
        print(f"{route:14} -> static_site/{name}")
    shutil.copy(ROOT / "webapp" / "static" / "style.css", OUT / "style.css")
    print("Done. Publish the static_site/ folder.")


if __name__ == "__main__":
    main()
