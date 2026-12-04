"""Checks a built test store: every page exists, and text from packages was
escaped or dropped, never run.

    python3 test/check-site.py <built site folder>
"""
import json
import pathlib
import sys

site = pathlib.Path(sys.argv[1])
problems = []


def read(rel):
    path = site / rel
    if not path.is_file():
        problems.append(f"missing {rel}")
        return ""
    return path.read_text()


catalog = json.loads(read("rustic-store.json") or "{}")
apps = {app["id"]: app for app in catalog.get("apps", [])}
if set(apps) != {"com.example.helper", "org.other.unsigned"}:
    problems.append(f"catalog apps: {sorted(apps)}")
helper = apps.get("com.example.helper", {})
versions = [v["version"] for v in helper.get("versions", [])]
if versions != ["1.1.0", "1.0.0"]:
    problems.append(f"helper versions: {versions}")
elif not helper["versions"][1].get("yanked"):
    problems.append("helper 1.0.0 isn't marked yanked")

pages = {
    "index.html": read("index.html"),
    "apps/com.example.helper/index.html": read("apps/com.example.helper/index.html"),
    "apps/org.other.unsigned/index.html": read("apps/org.other.unsigned/index.html"),
}
for name, html in pages.items():
    lowered = html.lower()
    for bad in ("<script>alert", "onerror=", "javascript:", "<b>corp</b>"):
        if bad in lowered:
            problems.append(f"{name}: contains {bad!r} unescaped")
    if "{% raw %}" in html or "{{ site.time }}" in html:
        pass  # shown as text: fine
for name in ("apps/com.example.helper/index.html", "index.html"):
    if "{{ site.time }}" not in pages[name]:
        problems.append(f"{name}: the Liquid in the tagline didn't come through as text")
helper_page = pages["apps/com.example.helper/index.html"]
for expected in ("Verified: Test Publisher", "Loses messages on restart.", "{% include evil.html %}",
                 "&lt;script&gt;alert(&quot;tagline&quot;)&lt;/script&gt;", "Example &lt;b&gt;Corp&lt;/b&gt;"):
    if expected not in helper_page:
        problems.append(f"helper page: expected {expected!r}")
if "Unsigned" not in pages["apps/org.other.unsigned/index.html"]:
    problems.append("unsigned page doesn't say Unsigned")
for rel in ("packages/com.example.helper-1.1.0.rustic", "assets/css/store.css", "assets/js/search.js",
            "assets/apps/com.example.helper/icon.svg"):
    if not (site / rel).is_file():
        problems.append(f"missing {rel}")
for leaked in ("store.yaml", "trusted-publishers.yaml", ".rustic-store-generated", "_apps"):
    if (site / leaked).exists():
        problems.append(f"{leaked} was published")

if problems:
    print("\n".join(problems))
    sys.exit(1)
print(f"{site}: ok")
