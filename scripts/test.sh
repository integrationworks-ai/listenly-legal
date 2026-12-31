#!/bin/sh
# Page checks for listenly-legal (GIG-1421). One PASS or FAIL line per check, a TESTS: summary, exit 0 only when all pass.
# Read only: it changes no file. It checks structure and links, never the legal wording.
cd "$(dirname "$0")/.." || exit 1
python3 -I - <<'PY'
import json, os, re, sys
from html.parser import HTMLParser
from urllib.parse import urlparse
res = []
def check(name, ok, why=""):
    res.append(ok)
    print(("PASS " if ok else "FAIL ") + name + ("" if ok else ": " + why))
PAGES = ["index.html", "terms/index.html", "delete-account/index.html", "confirmed/index.html",
         "es/index.html", "es/delete-account/index.html", "404.html"]
for p in PAGES:
    check("page exists: " + p, os.path.isfile(p), "missing")
ALLOWED = {"fonts.gstatic.com", "fonts.googleapis.com", "www.revenuecat.com", "www.cloudflare.com",
           "www.apple.com", "www.anthropic.com", "supabase.com", "policies.google.com", "apps.apple.com",
           "play.google.com", "listenly.integrationworks.org"}
class P(HTMLParser):
    def __init__(s): super().__init__(); s.links = []
    def handle_starttag(s, tag, attrs):
        for k, v in attrs:
            if k in ("href", "src") and v: s.links.append(v)
bad_local, bad_host, bad_http = [], [], []
for root, dirs, files in os.walk("."):
    dirs[:] = [d for d in dirs if d != ".git"]
    for f in files:
        if not f.endswith(".html"): continue
        path = os.path.join(root, f)
        p = P(); p.feed(open(path, encoding="utf-8").read())
        for l in p.links:
            u = urlparse(l)
            if u.scheme in ("mailto", "data") or l.startswith("#"): continue
            if u.scheme == "http": bad_http.append(path + " " + l)
            elif u.scheme == "https" or (u.scheme == "" and u.netloc):
                # https links and protocol-relative links (//host/...) are external: host allowlist
                if u.scheme == "" or u.hostname not in ALLOWED: bad_host.append(path + " " + l)
            elif u.scheme:
                bad_host.append(path + " " + l)
            else:
                # local link: root-relative or relative to the containing page
                if l.startswith("/"): t = u.path.lstrip("/")
                else: t = os.path.normpath(os.path.join(os.path.dirname(path), u.path))
                if t.startswith(".."): bad_local.append(path + " " + l); continue
                ok = u.path == "" or t in ("", ".") or os.path.isfile(t) or os.path.isfile(os.path.join(t, "index.html"))
                if not ok: bad_local.append(path + " " + l)
check("no plain http links", not bad_http, "; ".join(bad_http))
check("every https link goes to a known host", not bad_host, "; ".join(bad_host))
check("every local link resolves to a page", not bad_local, "; ".join(bad_local))
try:
    j = json.load(open(".well-known/apple-app-site-association"))
    check("apple-app-site-association is JSON with applinks", "applinks" in j)
except Exception as e:
    check("apple-app-site-association is JSON with applinks", False, str(e))
check("CNAME names the site", open("CNAME").read().strip() == "listenly.integrationworks.org", "unexpected CNAME")
SITE = "https://listenly.integrationworks.org"
class H(HTMLParser):
    def __init__(s): super().__init__(); s.canon = []; s.alt = {}; s.noindex = False
    def handle_starttag(s, tag, attrs):
        a = dict(attrs)
        if tag == "link" and a.get("rel") == "canonical": s.canon.append(a.get("href"))
        if tag == "link" and a.get("rel") == "alternate" and a.get("hreflang"): s.alt[a["hreflang"]] = a.get("href")
        if tag == "meta" and a.get("name") == "robots" and "noindex" in (a.get("content") or ""): s.noindex = True
heads = {}
for root, dirs, files in os.walk("."):
    dirs[:] = [d for d in dirs if d != ".git"]
    for f in files:
        if f == "index.html" or f == "404.html":
            path = os.path.normpath(os.path.join(root, f))
            h = H(); h.feed(open(path, encoding="utf-8").read()); heads[path] = h
def clean(path):
    d = os.path.dirname(path)
    return SITE + "/" + (d + "/" if d else "")
bad_canon = [p for p, h in heads.items() if not h.noindex and h.canon != [clean(p)]]
bad_noindex = [p for p, h in heads.items() if h.noindex and h.canon]
check("every indexable page has one canonical tag at its clean address", not bad_canon, "; ".join(bad_canon))
check("a noindex page carries no canonical tag", not bad_noindex, "; ".join(bad_noindex))
by_url = {clean(p): p for p, h in heads.items() if not h.noindex}
bad_alt = []
for p, h in heads.items():
    if not h.alt: continue
    for lang, href in h.alt.items():
        t = by_url.get(href)
        if t is None: bad_alt.append(p + " hreflang " + lang + " points at no page"); continue
        if lang != "x-default" and heads[t].alt.get(lang) != href: bad_alt.append(p + " hreflang " + lang + " is not repeated on " + t)
        if lang != "x-default" and heads[t].alt != h.alt: bad_alt.append(p + " and " + t + " list different alternates")
    if h.alt.get("x-default") is None or clean(p) not in h.alt.values(): bad_alt.append(p + " must list itself and an x-default")
check("hreflang alternates point at real pages and every page of a pair lists the same set", not bad_alt, "; ".join(bad_alt))
n = sum(res)
print("TESTS: %d passed, %d failed" % (n, len(res) - n))
sys.exit(0 if n == len(res) else 1)
PY
