"""Simple automated tests for the website (the 'Test' stage of the pipeline).

Run locally:   python scripts/test_site.py
Exit code 0 = all tests passed, 1 = at least one test failed (pipeline stops).
"""
import re
import sys
from html.parser import HTMLParser
from pathlib import Path

SITE = Path(__file__).resolve().parent.parent / "index.html"


class Collector(HTMLParser):
    def __init__(self):
        super().__init__()
        self.ids, self.hrefs, self.tags = set(), [], []
        self.img_without_alt = 0
        self.stack, self.errors = [], []
        self.void = {"meta", "link", "br", "img", "input", "hr"}

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        self.tags.append(tag)
        if "id" in a:
            self.ids.add(a["id"])
        if tag == "a" and "href" in a:
            self.hrefs.append(a["href"])
        if tag == "img" and "alt" not in a:
            self.img_without_alt += 1
        if tag not in self.void:
            self.stack.append(tag)

    def handle_endtag(self, tag):
        if tag in self.void:
            return
        if not self.stack or self.stack[-1] != tag:
            self.errors.append(f"unexpected closing </{tag}>")
        else:
            self.stack.pop()


def main():
    results = []

    def check(name, ok):
        results.append((name, ok))
        print(("PASS  " if ok else "FAIL  ") + name)

    check("index.html exists", SITE.is_file())
    if not SITE.is_file():
        sys.exit(1)

    html = SITE.read_text(encoding="utf-8")
    p = Collector()
    p.feed(html)

    check("has <!DOCTYPE html>", html.lstrip().lower().startswith("<!doctype html>"))
    check("has lang attribute on <html>", re.search(r"<html[^>]*\blang=", html) is not None)
    check("has <title>", re.search(r"<title>.+?</title>", html, re.S) is not None)
    check("has viewport meta tag (mobile friendly)", 'name="viewport"' in html)
    check("has exactly one <h1>", p.tags.count("h1") == 1)
    check("all tags are properly closed", not p.errors and not p.stack)
    check("all images have alt text", p.img_without_alt == 0)
    broken = [h for h in p.hrefs if h.startswith("#") and len(h) > 1 and h[1:] not in p.ids]
    check("all #links point to an existing id" + (f" (broken: {broken})" if broken else ""), not broken)

    failed = [n for n, ok in results if not ok]
    print(f"\n{len(results) - len(failed)}/{len(results)} tests passed")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
