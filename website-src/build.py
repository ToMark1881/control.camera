#!/usr/bin/env python3
"""Builds the site: website-src/pages/**/index.html -> website/, plus sitemap.xml. Stdlib only.

  python3 website-src/build.py

Commit the result: Cloudflare serves website/ as is and does not run this script. 404.html, llms.txt, robots.txt,
site.css, the .js files and images are written by hand in website/.

A page has its own <title> and description. {{head}}, {{footer}}, {{store}} and {{updated}} are filled in here.
An article in learn/ also has article:published_time. A page may have its own og:title and og:image (1200 x 630).
"""
import datetime, html, json, re, sys
from pathlib import Path

SRC = Path(__file__).resolve().parent / "pages"
OUT = SRC.parent.parent / "website"
SITE = "https://controlcamera.app"
APP = "https://apps.apple.com/app/id6443953369"
# A campaign shows in App Store Connect from 5 first downloads, so there are only two: site-learn for articles, site-home for the rest.
STORE = "https://apps.apple.com/app/apple-store/id6443953369?pt=119393519&amp;ct={campaign}&amp;mt=8"
ABOUT_APP = {"", "press/"}   # pages that describe the app itself in JSON-LD
MAKERS = [{"@type": "Person", "name": "Vladyslav Vdovychenko", "jobTitle": "Developer", "url": f"{SITE}/press/"},
          {"@type": "Person", "name": "Vitaliy Udovenko", "jobTitle": "Designer", "url": f"{SITE}/press/"}]

HEAD = """<link rel="canonical" href="{url}">
<meta property="og:type" content="{kind}">
<meta property="og:site_name" content="Control">
{og}<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:url" content="{url}">
<meta name="twitter:card" content="summary_large_image">
<meta name="apple-itunes-app" content="app-id=6443953369">
<meta name="theme-color" content="#000000">
<link rel="icon" href="/img/icon.png">
<link rel="apple-touch-icon" href="/img/icon.png">
<link rel="stylesheet" href="/site.css">
{ld}"""

OG = """<meta property="og:title" content="{title}">
<meta property="og:description" content="{description}">
"""

OG_IMAGE = """<meta property="og:image" content="https://controlcamera.app/img/preview.jpg">
<meta property="og:image:alt" content="Control only what you need: the camera app on an iPhone with shutter, ISO and focus dials">
"""

FOOTER = """<footer class="wrap foot">
  <span>© 2026 control.camera</span>
  <a href="/learn/">Guides</a>
  <a href="/press/">Press</a>
  <a href="/privacy/">Privacy</a>
  <a href="/support/">Support</a>
  <a href="https://www.apple.com/legal/internet-services/itunes/dev/stdeula/">Terms of Use</a>
</footer>"""


def json_ld(path, article=None):
    graph = [{"@type": "WebSite", "@id": f"{SITE}/#website", "name": "Control", "url": f"{SITE}/", "inLanguage": "en",
              "alternateName": ["Control: Manual Camera", "control.camera"], "publisher": MAKERS}]
    if path in ABOUT_APP:
        graph.append({
            "@type": "SoftwareApplication", "@id": f"{SITE}/#app", "name": "Control: Manual Camera",
            "alternateName": ["Control", "control.camera"], "url": f"{SITE}/",
            "description": "A manual camera app for iPhone with film looks.",
            "applicationCategory": "MultimediaApplication", "operatingSystem": "iOS 15.6 or later",
            "downloadUrl": APP, "installUrl": APP, "image": f"{SITE}/img/preview.jpg", "author": MAKERS,
            "offers": {"@type": "Offer", "price": "0", "priceCurrency": "USD"},   # free to download, PRO is a purchase in the app
            "sameAs": [APP, "https://www.instagram.com/control.camera/"]})
    if article:
        graph.append({"@type": "Article", "url": f"{SITE}/{path}", "inLanguage": "en",
                      "author": MAKERS[0], "publisher": MAKERS, "isPartOf": {"@id": f"{SITE}/#website"}, **article})
        graph.append({"@type": "BreadcrumbList", "itemListElement": [
            {"@type": "ListItem", "position": 1, "name": "Guides", "item": f"{SITE}/learn/"},
            {"@type": "ListItem", "position": 2, "name": article["headline"]}]})
    data = json.dumps({"@context": "https://schema.org", "@graph": graph}, ensure_ascii=False, indent=1)
    # A data block, not a script: the CSP does not apply to it
    return '<script type="application/ld+json">\n' + data.replace("</", "<\\/") + "\n</script>"


def main_text(page):
    """The text without the date, or a new date would count as a new text."""
    return re.sub(r"<time.*?</time>", "", re.search(r"<main.*</main>", page, re.S).group(0))


def build():
    old_map = (OUT / "sitemap.xml").read_text() if (OUT / "sitemap.xml").exists() else ""
    dates = dict(re.findall(r"<loc>(.*?)</loc><lastmod>(.*?)</lastmod>", old_map))
    pages, rows, problems = {}, [], []
    for src in sorted(SRC.rglob("index.html")):
        path = src.parent.relative_to(SRC).as_posix().strip(".")
        path += "/" if path else ""
        url, text = f"{SITE}/{path}", src.read_text(encoding="utf-8")
        title = re.search(r"<title>(.*?)</title>", text).group(1)
        description = re.search(r'<meta name="description" content="(.*?)">', text).group(1)
        for name, value, limit in (("title", title, 60), ("description", description, 160)):   # Google cuts longer ones
            if len(html.unescape(value)) > limit:
                problems.append(f"/{path}: {name} is {len(html.unescape(value))} characters, the limit is {limit}")
        og = "" if "og:title" in text else OG.format(title=title, description=description)
        image = re.search(r'property="og:image" content="(.*?)"', text)
        og += "" if image else OG_IMAGE
        learn = path.startswith("learn/")
        fill = {"head": "", "footer": FOOTER, "store": STORE.format(campaign="site-learn" if learn else "site-home"), "updated": "<time></time>"}
        page = re.sub(r"\{\{(\w+)\}\}", lambda m: fill[m.group(1)], text)
        dest = OUT / path / "index.html"
        # lastmod moves only when the text of the page changes, not its head or footer: Google ignores dates that lie
        if url not in dates or not dest.exists() or main_text(dest.read_text(encoding="utf-8")) != main_text(page):
            dates[url] = datetime.date.today().isoformat()
        day = datetime.date.fromisoformat(dates[url])
        article = {"image": image.group(1) if image else f"{SITE}/img/preview.jpg", "headline": html.unescape(title), "description": html.unescape(description), "dateModified": dates[url],
                   "datePublished": re.search(r'published_time" content="(.*?)"', text).group(1)} if learn and path != "learn/" else None
        fill["head"] = HEAD.format(url=url, og=og, kind="article" if article else "website", ld=json_ld(path, article))
        fill["updated"] = f'<time datetime="{day}">{day.day} {day:%B %Y}</time>'
        pages[dest] = re.sub(r"\{\{(\w+)\}\}", lambda m: fill[m.group(1)], text)
        rows.append(f"<url><loc>{url}</loc><lastmod>{dates[url]}</lastmod></url>")

    ids = {dest: set(re.findall(r'\bid="([^"]+)"', page)) for dest, page in pages.items()}
    for dest, page in pages.items():
        for link in re.findall(r'(?:href|src|srcset)="([/#][^"]*)"', page):
            file, _, anchor = link.partition("#")
            target = (OUT / file[1:] / "index.html" if file.endswith("/") else OUT / file[1:]) if file else dest
            if not (target in pages or target.is_file()) or anchor and anchor not in ids.get(target, ()):
                problems.append(f"{dest.relative_to(OUT)}: nothing at {link}")
    if problems:
        sys.exit("\n".join(problems))

    for dest, page in pages.items():
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_text(page, encoding="utf-8")
    (OUT / "sitemap.xml").write_text('<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
                                     + "\n".join(rows) + "\n</urlset>\n", encoding="utf-8")
    print(f"✓ {len(pages)} pages")


if __name__ == "__main__":
    build()
