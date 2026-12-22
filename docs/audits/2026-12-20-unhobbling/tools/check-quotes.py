#!/usr/bin/env python3
"""Check every article quote in the given files against the article markdown.
An article quote is the "…" right after a claim tag: **C1.** "…", **A1 Name.** "…", [GV1] "…",
or after "Also: " on a line that carries such a tag. Other quoted text is not checked.
The article is normalized: links -> link text, *, `, and \\ removed, whitespace collapsed."""
import re, sys
art = open(sys.argv[1], encoding='utf-8').read()
def norm(s):
    s = re.sub(r'!?\[([^\]]*)\]\([^)]*\)', r'\1', s)
    s = s.replace('*', '').replace('`', '').replace('\\', '')
    return re.sub(r'\s+', ' ', s)
A = norm(art)
bad = n = 0
for f in sys.argv[2:]:
    for i, line in enumerate(open(f, encoding='utf-8'), 1):
        qs = re.findall(r'\*\*[A-Z]{1,2}\d+[^*]*\*\* "([^"]+)"', line) + re.findall(r'\[[A-Z]{1,2}\d+\] "([^"]+)"', line)
        if qs: qs += re.findall(r'Also: "([^"]+)"', line)
        for q in qs:
            n += 1
            if norm(q) not in A:
                bad += 1; print('MISS %s:%d: %s' % (f, i, q[:90]))
print('quotes checked: %d, missing: %d' % (n, bad)); sys.exit(1 if bad or n == 0 else 0)
