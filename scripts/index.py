"""Erzeugt die Startseite der Paketquelle mit Anleitung und Paketliste."""
import html, subprocess, sys
from pathlib import Path

site = Path(sys.argv[1])
pkgs = {}
for deb in sorted(site.glob("pool/*/*.deb")):
    f = lambda k: subprocess.run(["dpkg-deb", "-f", str(deb), k], capture_output=True, text=True).stdout.strip()
    name, ver = f("Package"), f("Version")
    desc = f("Description").splitlines()[0] if f("Description") else ""
    home = f("Homepage")
    if name not in pkgs or subprocess.run(["dpkg", "--compare-versions", ver, "gt", pkgs[name][0]]).returncode == 0:
        pkgs[name] = (ver, desc, home)

rows = "\n".join(
    f'<tr><td><a href="{html.escape(h)}">{html.escape(n)}</a></td><td>{html.escape(v)}</td><td>{html.escape(d)}</td></tr>'
    for n, (v, d, h) in sorted(pkgs.items()))
base = "https://epiklal.github.io/apt"
print(f"""<!doctype html>
<html lang="de"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Epiklal apt</title>
<style>
:root {{ --bg:#fff; --fg:#1d1d1f; --muted:#666; --code:#f3f3f5; --line:#e2e2e6; --link:#2563eb; }}
@media (prefers-color-scheme: dark) {{ :root {{ --bg:#141416; --fg:#ececf0; --muted:#9a9aa3; --code:#1f1f23; --line:#2c2c31; --link:#7aa2ff; }} }}
body {{ background:var(--bg); color:var(--fg); font:16px/1.55 system-ui,sans-serif; max-width:820px; margin:0 auto; padding:24px 16px; }}
a {{ color:var(--link); }} pre {{ background:var(--code); padding:12px 14px; border-radius:8px; overflow-x:auto; font-size:14px; }}
table {{ border-collapse:collapse; width:100%; }} td,th {{ text-align:left; padding:6px 8px; border-bottom:1px solid var(--line); vertical-align:top; }}
p.muted {{ color:var(--muted); }}
</style></head><body>
<h1>Epiklal apt</h1>
<p>Eine Paketquelle für alle Projekte – für Debian, Ubuntu, Linux Mint und Kubuntu.</p>
<h2>Einrichten (einmal)</h2>
<pre>curl -fsSL {base}/epiklal-archive-keyring.gpg | sudo tee /usr/share/keyrings/epiklal-archive-keyring.gpg &gt;/dev/null
curl -fsSL {base}/epiklal.sources | sudo tee /etc/apt/sources.list.d/epiklal.sources &gt;/dev/null
sudo apt update</pre>
<h2>Installieren</h2>
<pre>sudo apt install {" ".join(sorted(pkgs))}</pre>
<p class="muted">Updates kommen mit <code>sudo apt upgrade</code> (oder Discover), zusammen mit den normalen System-Updates.</p>
<h2>Pakete</h2>
<table><tr><th>Paket</th><th>Version</th><th>Beschreibung</th></tr>
{rows}
</table>
<p class="muted">Quelle: <a href="https://github.com/Epiklal/apt">github.com/Epiklal/apt</a></p>
</body></html>""")
