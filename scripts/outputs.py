"""Extract text outputs (and inline-text numbers) from an rmarkdown HTML."""
# Usage: python3 scripts/outputs.py <rendered.html> > outputs.txt  (then diff two runs)
import html, re, sys
s = open(sys.argv[1], encoding="utf-8").read()
s = re.sub(r'data:image/[^"]+', "IMG", s)
for m in re.finditer(r'<h[2-5][^>]*>(.*?)</h[2-5]>|<pre><code>(.*?)</code></pre>|<p>(.*?)</p>', s, re.S):
    h, c, p = m.groups()
    if h: print("### " + re.sub("<[^>]+>", "", h))
    elif c: print(html.unescape(c))
    elif p: print("P: " + " ".join(html.unescape(re.sub("<[^>]+>", "", p)).split()))
