#!/usr/bin/env python3
"""Turn a simple Markdown page (headings, paragraphs, bullet lists, **bold**, _italic_, [links](url))
into a standalone HTML page. Used by the Pages deploy for docs/privacy.md -> privacy.html.
Usage: python3 tools/md_page.py docs/privacy.md build/web/privacy.html"""
import html
import re
import sys


def inline(s: str) -> str:
    s = html.escape(s, quote=False)
    s = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", r'<a href="\2">\1</a>', s)
    s = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", s)
    s = re.sub(r"(?<!\w)_([^_]+)_(?!\w)", r"<em>\1</em>", s)
    return s


def convert(md: str) -> tuple[str, str]:
    out, para, items, title = [], [], [], "Rouletter"
    def flush():
        if para:
            out.append("<p>" + inline(" ".join(para)) + "</p>")
            para.clear()
        if items:
            out.append("<ul>" + "".join("<li>" + inline(i) + "</li>" for i in items) + "</ul>")
            items.clear()
    for line in md.splitlines():
        if line.startswith("<!--"):
            continue
        m = re.match(r"(#+)\s+(.*)", line)
        if m:
            flush()
            n = len(m.group(1))
            if n == 1:
                title = m.group(2)
            out.append(f"<h{n}>{inline(m.group(2))}</h{n}>")
        elif line.startswith("- "):
            if para:
                flush()
            items.append(line[2:].strip())
        elif line.startswith("  ") and items:
            items[-1] += " " + line.strip()
        elif not line.strip():
            flush()
        else:
            para.append(line.strip())
    flush()
    return title, "\n".join(out)


def main() -> None:
    src, dst = sys.argv[1], sys.argv[2]
    title, body = convert(open(src, encoding="utf-8").read())
    page = f"""<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>{html.escape(title)}</title>
<style>body{{background:#140d0f;color:#ece6d6;font:16px/1.6 system-ui,sans-serif;max-width:42rem;margin:2rem auto;padding:0 16px}}
h1,h2{{color:#e8c063}}a{{color:#7fd1ff}}</style></head>
<body>
{body}
</body></html>
"""
    open(dst, "w", encoding="utf-8").write(page)


if __name__ == "__main__":
    main()
