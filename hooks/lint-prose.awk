# lint-prose.awk checks the mechanical rules of style/STYLE.md in Markdown files: em and en dashes, arrows in prose, banned phrases, headings phrased as questions and title-case headings. Fenced code, inline code, YAML front matter, HTML comments and regions between <!-- alp-lint: off --> and <!-- alp-lint: on --> are skipped. Run with LC_ALL=C and -v BANNED=<file>. Prints "file:line: message".

BEGIN {
  nb = 0
  while ((getline line < BANNED) > 0) {
    if (line ~ /^#/ || line ~ /^[ \t]*$/) continue
    nb++
    PH[nb] = tolower(line)
  }
  close(BANNED)
  EM = "\342\200\224"
  EN = "\342\200\223"
  n = split("\342\206\222 \342\206\220 \342\207\222 \342\206\224 \342\237\266", ARW, " ")
  n2 = split("a an the and or but nor of in on at to for with by from as is are vs via into onto per over under than then that this", m, " ")
  for (i = 1; i <= n2; i++) MINOR[m[i]] = 1
}

FNR == 1 { fence = 0; off = 0; fm = 0; incomment = 0 }

FNR == 1 && $0 == "---" { fm = 1; next }
fm { if ($0 == "---" || $0 == "...") fm = 0; next }

/^[ \t]*(```|~~~)/ { fence = !fence; next }
fence { next }

/<!--[ \t]*alp-lint:[ \t]*off[ \t]*-->/ { off = 1; next }
/<!--[ \t]*alp-lint:[ \t]*on[ \t]*-->/ { off = 0; next }
off { next }

/^    / || /^\t/ { next }

{
  t = $0
  if (incomment) {
    e = index(t, "-->")
    if (e == 0) next
    t = substr(t, e + 3)
    incomment = 0
  }
  while ((s = index(t, "<!--")) > 0) {
    e = index(substr(t, s + 4), "-->")
    if (e == 0) { t = substr(t, 1, s - 1); incomment = 1; break }
    t = substr(t, 1, s - 1) substr(t, s + 4 + e + 2)
  }
  gsub(/`[^`]*`/, "", t)
  gsub(/\]\([^)]*\)/, "]", t)
  gsub(/<https?:[^>]*>/, "", t)
  gsub(/https?:\/\/[^ \t)]*/, "", t)

  if (index(t, EM)) report("em dash")
  if (index(t, EN)) report("en dash")
  for (i = 1; i <= n; i++) if (index(t, ARW[i])) { report("arrow in prose"); break }
  if (t ~ /[^-<=>!]->[^>]/ || t ~ /^->/ || t ~ /[ \t]=>[ \t]/ || t ~ /[ \t]<-[ \t]/) report("arrow in prose")

  low = tolower(t)
  for (i = 1; i <= nb; i++) if (hasphrase(low, PH[i])) report("banned phrase \"" PH[i] "\"")

  if (t ~ /^#+[ \t]/) {
    h = t
    sub(/^#+[ \t]+/, "", h)
    sub(/[ \t#]+$/, "", h)
    if (h ~ /\?$/) report("heading phrased as a question")
    if (titlecase(h)) report("title-case heading, use sentence case")
  }
}

function report(msg) { print FILENAME ":" FNR ": " msg }

function hasphrase(s, p,    pos, before, after, rest, off) {
  off = 0
  rest = s
  while ((pos = index(rest, p)) > 0) {
    before = (off + pos > 1) ? substr(s, off + pos - 1, 1) : " "
    after = substr(s, off + pos + length(p), 1)
    if (before !~ /[a-z0-9]/ && after !~ /[a-z0-9]/) return 1
    off = off + pos
    rest = substr(s, off + 1)
  }
  return 0
}

function titlecase(h,    n, w, i, caps, cands, word) {
  n = split(h, w, /[ \t]+/)
  caps = 0
  cands = 0
  for (i = 2; i <= n; i++) {
    word = w[i]
    gsub(/^[^A-Za-z]+|[^A-Za-z]+$/, "", word)
    if (length(word) < 3) continue
    if (tolower(word) in MINOR) continue
    if (word ~ /^[A-Z][a-z]+$/) { caps++; cands++ }
    else if (word ~ /^[a-z]+$/) cands++
  }
  return caps >= 2 && caps * 2 >= cands
}
