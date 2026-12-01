# git-parse.awk reads one shell command from the file CMDFILE and prints what guard-git.sh has to check. It is written for the BWK awk that ships with macOS, so it uses no gawk extensions.
#
# Output, one finding per line, fields separated by a tab:
#   BLOCK  <dir>  <rule>  <message>   a forbidden git or gh operation that would run in <dir>
#   ADDN   <dir>  <path>              a `git add -N <path>` that guard-git.sh checks against the files changed in this turn
#
# <dir> is the directory the operation runs in: "." for the hook's cwd, otherwise a path relative to it or absolute. Variables set with -v: CMDFILE, CWD, HOME, EXTRA (read-only subcommands allowed on top of rule 1).

BEGIN {
  TAB = "\t"
  CMD = ""
  first = 1
  while ((getline line < CMDFILE) > 0) {
    CMD = first ? line : CMD "\n" line
    first = 0
  }
  close(CMDFILE)
  CURDIR = "."
  init_tables()
  analyze(CMD, 0)
  exit 0
}

function init_tables(   n, i, a) {
  n = split("status diff log show blame ls-files rev-parse check-ignore", a, " ")
  for (i = 1; i <= n; i++) ALLOW[a[i]] = 1
  n = split(EXTRA, a, " ")
  for (i = 1; i <= n; i++) ALLOW[a[i]] = 1

  n = split("sh bash zsh dash ksh fish", a, " ")
  for (i = 1; i <= n; i++) SHELLS[a[i]] = 1
  n = split("python python2 python3 perl ruby node deno bun osascript php lua", a, " ")
  for (i = 1; i <= n; i++) INTERP[a[i]] = 1
  n = split("nohup builtin time caffeinate unbuffer chronic noglob nocorrect", a, " ")
  for (i = 1; i <= n; i++) SIMPLEWRAP[a[i]] = 1
  n = split("! { } if then else elif fi do done while until", a, " ")
  for (i = 1; i <= n; i++) RESERVED[a[i]] = 1

  M_HISTORY = "rewrites or extends history, which belongs to Alp. Describe the intended history change in your tracelog entry."
  M_REMOTE = "touches a remote, which belongs to Alp. Work from the current checkout and name what you need in your tracelog entry."
  M_BRANCH = "changes or creates branches, which belongs to Alp. Stay on the current branch; read another revision with `git show <rev>:<path>` or `git diff <rev>`."
  M_DISCARD = "discards working tree changes, which belongs to Alp. Edit the file back by hand, or ask Alp."
  M_INTERNAL = "changes repository internals, which belongs to Alp. Ask Alp."
  M_STAGE = "stages a change, which belongs to Alp. Use plain `mv` or `rm` and leave the staging to Alp."

  setmsg("commit", 2, "`git commit` belongs to Alp. Leave the change in the working tree and draft the commit message in your tracelog entry.")
  setmsg("stash", 2, "`git stash` is forbidden in every form, because a stash hides work from the tracelog and from Alp. Leave the change in the working tree and describe it in your tracelog entry.")
  setmsg("tag", 2, "`git tag` belongs to Alp. Name the tag you would set in your tracelog entry.")
  setmsg("config", 2, "`git config` belongs to Alp. Ask Alp for the setting you need.")
  n = split("push pull fetch remote ls-remote clone submodule request-pull send-email", a, " ")
  for (i = 1; i <= n; i++) setmsg(a[i], 2, "`git " a[i] "` " M_REMOTE)
  n = split("rebase reset revert merge cherry-pick am mergetool bisect commit-tree", a, " ")
  for (i = 1; i <= n; i++) setmsg(a[i], 2, "`git " a[i] "` " M_HISTORY)
  n = split("checkout switch branch worktree sparse-checkout", a, " ")
  for (i = 1; i <= n; i++) setmsg(a[i], 2, "`git " a[i] "` " M_BRANCH)
  n = split("restore clean", a, " ")
  for (i = 1; i <= n; i++) setmsg(a[i], 2, "`git " a[i] "` " M_DISCARD)
  n = split("mv rm", a, " ")
  for (i = 1; i <= n; i++) setmsg(a[i], 2, "`git " a[i] "` " M_STAGE)
  n = split("gc prune reflog update-ref update-index symbolic-ref filter-branch filter-repo replace notes maintenance fast-import read-tree write-tree init lfs", a, " ")
  for (i = 1; i <= n; i++) setmsg(a[i], 2, "`git " a[i] "` " M_INTERNAL)

  # oh-my-zsh git plugin aliases that expand to a forbidden subcommand. Claude Code's Bash tool loads the user's shell aliases, so `gcm` can run `git checkout main`.
  omz("ga gaa gapa gau gav", "add")
  omz("gb gba gbd gbD gbr gbm ggsup", "branch")
  omz("gc gc! gca gca! gcam gcan! gcans! gcmsg gcs gcsm gcn gcn! gwip", "commit")
  omz("gcb gcm gcd gco gcor", "checkout")
  omz("gcf", "config")
  omz("gcl", "clone")
  omz("gclean", "clean")
  omz("gcp gcpa gcpc", "cherry-pick")
  omz("gf gfa gfo", "fetch")
  omz("gl gpr gpra gprav gup gupa gupv glum ggpull ggl ggu", "pull")
  omz("gp gpd gpf gpf! gpu gpsup gpsupf ggpush ggp", "push")
  omz("gpristine grh grhh grhk grhs groh gru gunwip", "reset")
  omz("grb grba grbc grbi grbm grbo grbs", "rebase")
  omz("grm grmc", "rm")
  omz("grs grss grst", "restore")
  omz("grev greva grevc", "revert")
  omz("gr grv gra grset grmv grrm grup", "remote")
  omz("gsta gstaa gstall gstc gstd gstl gstp gsts gstu", "stash")
  omz("gsw gswc gswm gswd", "switch")
  omz("gts gtv gtl gta", "tag")
  omz("gm gma gmc gms gmom gmum gmtl", "merge")
  omz("gwt gwta gwtls gwtmv gwtrm", "worktree")
  omz("gam gama gamc gams gamscp", "am")
  omz("gignore gunignore", "update-index")
  omz("gbs gbsb gbsg gbsr gbss", "bisect")
  omz("gsu gsi", "submodule")
}

function setmsg(sub_, rule, msg) { MSG[sub_] = msg; RULE[sub_] = rule }

function omz(names, sub_,    n, i, a) {
  n = split(names, a, " ")
  for (i = 1; i <= n; i++) OMZ[a[i]] = sub_
}

function emit(line) {
  if (!(line in SEEN)) {
    SEEN[line] = 1
    print line
  }
}

function block(dir, rule, msg) { emit("BLOCK" TAB dir TAB rule TAB msg) }

function base(w) {
  sub(/.*\//, "", w)
  return w
}

function shq(s) {
  gsub(/'/, "'\\''", s)
  return "'" s "'"
}

function joinw(W, a, b,    s, i) {
  s = ""
  for (i = a; i <= b; i++) s = s (i > a ? " " : "") shq(W[i])
  return s
}

function joinplain(W, a, b,    s, i) {
  s = ""
  for (i = a; i <= b; i++) s = s (i > a ? " " : "") W[i]
  return s
}

function joindir(b, d) {
  if (d ~ /^\//) return d
  if (d == "~") return HOME
  if (d ~ /^~\//) return HOME substr(d, 2)
  if (b == ".") return d
  return b "/" d
}

function absdir(d) {
  if (d ~ /^\//) return d
  if (d == ".") return CWD
  return CWD "/" d
}

# ---- tokenizer ------------------------------------------------------------
# Splits s into words (TT "w"), separators (TT "o"), redirections whose next word is a target (TT "r"), here-string markers (TT "q") and here-document or here-string bodies (TT "h"). Quotes are removed. The contents of $(...), backticks and <(...) are collected in S and analysed after the outer command, so the tokenizer's globals are never shared between two live calls.

function endword(T, TT) {
  if (!TIN) return
  TN++
  T[TN] = TW
  TT[TN] = "w"
  if (WANT == "delim") {
    NPD++
    PD[NPD] = TW
    PDS[NPD] = WSTRIP
    WANT = ""
  } else if (WANT == "here") {
    TT[TN] = "h"
    WANT = ""
  }
  TW = ""
  TIN = 0
}

function addop(T, TT, type, v) {
  TN++
  T[TN] = v
  TT[TN] = type
}

function capture_paren(s, i,    depth, c, len, q) {
  len = length(s)
  depth = 1
  q = ""
  for (; i <= len; i++) {
    c = substr(s, i, 1)
    if (q == "'") { if (c == "'") q = ""; continue }
    if (q == "\"") {
      if (c == "\\") { i++; continue }
      if (c == "\"") q = ""
      continue
    }
    if (c == "\\") { i++; continue }
    if (c == "'" || c == "\"") { q = c; continue }
    if (c == "(") depth++
    else if (c == ")") {
      depth--
      if (depth == 0) return i
    }
  }
  return len + 1
}

function bq_end(s, i,    len, c) {
  len = length(s)
  for (; i <= len; i++) {
    c = substr(s, i, 1)
    if (c == "\\") { i++; continue }
    if (c == "`") return i
  }
  return len + 1
}

function subst(s, i, S,    j, content) {
  # s[i] is "$" and s[i+1] is "(". Returns the index of the closing paren.
  j = capture_paren(s, i + 2)
  content = substr(s, i + 2, j - i - 2)
  if (substr(content, 1, 1) != "(") {
    TNS++
    S[TNS] = content
  }
  TW = TW "__SUBST__"
  TIN = 1
  return j
}

function dquote(s, i, S,    len, c, c2, j) {
  len = length(s)
  TIN = 1
  for (; i <= len; i++) {
    c = substr(s, i, 1)
    if (c == "\"") return i
    if (c == "\\") {
      c2 = substr(s, i + 1, 1)
      if (c2 == "\"" || c2 == "\\" || c2 == "$" || c2 == "`") { TW = TW c2; i++; continue }
      if (c2 == "\n") { i++; continue }
      TW = TW c
      continue
    }
    if (c == "$" && substr(s, i + 1, 1) == "(") { i = subst(s, i, S); continue }
    if (c == "`") {
      j = bq_end(s, i + 1)
      TNS++
      S[TNS] = substr(s, i + 1, j - i - 1)
      TW = TW "__SUBST__"
      i = j
      continue
    }
    TW = TW c
  }
  return len
}

function heredocs(s, i, T, TT,    k, pos, len, e, line, cmp, body) {
  # s[i] is a newline. Consumes the bodies of pending here-documents and returns the index of the last character consumed.
  if (NPD == 0) return i
  len = length(s)
  pos = i + 1
  for (k = 1; k <= NPD; k++) {
    body = ""
    while (pos <= len) {
      e = index(substr(s, pos), "\n")
      if (e == 0) { line = substr(s, pos); e = len - pos + 2 } else line = substr(s, pos, e - 1)
      pos = pos + e
      cmp = line
      if (PDS[k]) sub(/^\t+/, "", cmp)
      if (cmp == PD[k]) break
      body = body line "\n"
    }
    TN++
    T[TN] = body
    TT[TN] = "h"
  }
  NPD = 0
  return pos - 2
}

function tokenize(s, T, TT, S,    i, c, c2, c3, len, j) {
  TN = 0; TW = ""; TIN = 0; TNS = 0; NPD = 0; WANT = ""; WSTRIP = 0
  len = length(s)
  for (i = 1; i <= len; i++) {
    c = substr(s, i, 1)
    if (c == " " || c == "\t" || c == "\r") { endword(T, TT); continue }
    if (c == "\n") {
      endword(T, TT)
      i = heredocs(s, i, T, TT)
      addop(T, TT, "o", ";")
      continue
    }
    if (c == "#" && !TIN) {
      j = index(substr(s, i), "\n")
      if (j == 0) break
      i = i + j - 2
      continue
    }
    if (c == "\\") {
      c2 = substr(s, i + 1, 1)
      i++
      if (c2 == "\n") continue
      TW = TW c2
      TIN = 1
      continue
    }
    if (c == "'") {
      j = index(substr(s, i + 1), "'")
      if (j == 0) j = len - i + 1
      TW = TW substr(s, i + 1, j - 1)
      TIN = 1
      i = i + j
      continue
    }
    if (c == "\"") { i = dquote(s, i + 1, S); continue }
    if (c == "`") {
      j = bq_end(s, i + 1)
      TNS++
      S[TNS] = substr(s, i + 1, j - i - 1)
      TW = TW "__SUBST__"
      TIN = 1
      i = j
      continue
    }
    if (c == "$" && substr(s, i + 1, 1) == "(") { i = subst(s, i, S); continue }
    c2 = substr(s, i + 1, 1)
    if ((c == "<" || c == ">") && c2 == "(" && !TIN) {
      j = capture_paren(s, i + 2)
      TNS++
      S[TNS] = substr(s, i + 2, j - i - 2)
      i = j
      continue
    }
    if (c == ";") { endword(T, TT); addop(T, TT, "o", ";"); continue }
    if (c == "(" || c == ")") { endword(T, TT); addop(T, TT, "o", c); continue }
    if (c == "&") {
      endword(T, TT)
      if (c2 == "&") { addop(T, TT, "o", "&&"); i++ }
      else if (c2 == ">") { addop(T, TT, "r", "&>"); i++; if (substr(s, i + 1, 1) == ">") i++ }
      else addop(T, TT, "o", "&")
      continue
    }
    if (c == "|") {
      endword(T, TT)
      if (c2 == "|") { addop(T, TT, "o", "||"); i++ }
      else if (c2 == "&") { addop(T, TT, "o", "|&"); i++ }
      else addop(T, TT, "o", "|")
      continue
    }
    if (c == "<" || c == ">") {
      if (TIN && TW ~ /^[0-9]+$/) { TW = ""; TIN = 0 } else endword(T, TT)
      c3 = substr(s, i + 2, 1)
      if (c == "<" && c2 == "<" && c3 == "<") { addop(T, TT, "q", "<<<"); WANT = "here"; i += 2; continue }
      if (c == "<" && c2 == "<") {
        addop(T, TT, "r", "<<")
        WANT = "delim"
        WSTRIP = 0
        i++
        if (c3 == "-") { WSTRIP = 1; i++ }
        continue
      }
      if (c2 == ">" || c2 == "&" || c2 == "|" || (c == "<" && c2 == ">")) i++
      addop(T, TT, "r", c)
      continue
    }
    TW = TW c
    TIN = 1
  }
  endword(T, TT)
  return TN
}

# ---- analysis -------------------------------------------------------------

function analyze(s, depth,    T, TT, S, nt, ns, i, k, W, nw, H, nh, skip, seg, segfirst) {
  if (depth > 8) return
  nt = tokenize(s, T, TT, S)
  ns = TNS
  NEEDALL[depth] = 0
  nw = 0; nh = 0; skip = 0
  split("", W); split("", H)
  for (i = 1; i <= nt + 1; i++) {
    if (i > nt || TT[i] == "o") {
      if (nw > 0 || nh > 0) simple(W, nw, H, nh, depth)
      split("", W); split("", H)
      nw = 0; nh = 0; skip = 0
      continue
    }
    if (TT[i] == "r") { skip = 1; continue }
    if (TT[i] == "q") continue
    if (TT[i] == "h") { nh++; H[nh] = T[i]; continue }
    if (skip) { skip = 0; continue }
    nw++
    W[nw] = T[i]
  }
  for (k = 1; k <= ns; k++) analyze(S[k], depth + 1)
  if (NEEDALL[depth]) {
    # A shell reads its script from a pipe. The script is whatever the earlier commands print, so each word, and the arguments of each segment read as one command line, are analysed as scripts.
    NEEDALL[depth] = 0
    seg = ""
    segfirst = 1
    for (i = 1; i <= nt + 1; i++) {
      if (i > nt || TT[i] == "o") {
        if (seg != "") analyze(seg, depth + 1)
        seg = ""
        segfirst = 1
        continue
      }
      if (TT[i] == "w" || TT[i] == "h") {
        analyze(T[i], depth + 1)
        if (TT[i] == "w") {
          if (segfirst) segfirst = 0
          else seg = seg (seg == "" ? "" : " ") T[i]
        }
      }
    }
  }
}

function simple(W, nw, H, nh, depth,    k, w, b, j) {
  k = 1
  while (k <= nw) {
    w = W[k]
    if (w in RESERVED) { k++; continue }
    if (w ~ /^[A-Za-z_][A-Za-z0-9_]*=/) { k++; continue }
    b = base(w)
    if (b == "for" || b == "case" || b == "select" || b == "function") return
    if (b == "env") {
      k++
      while (k <= nw) {
        if (W[k] == "-u" || W[k] == "-P") { k += 2; continue }
        if (W[k] == "-C") { CURDIR = joindir(CURDIR, W[k + 1]); k += 2; continue }
        if (W[k] == "-S") { analyze(joinw(W, k + 1, nw), depth + 1); return }
        if (W[k] ~ /^-S/) { analyze(substr(W[k], 3) " " joinw(W, k + 1, nw), depth + 1); return }
        if (W[k] ~ /^-/ || W[k] ~ /^[A-Za-z_][A-Za-z0-9_]*=/) { k++; continue }
        break
      }
      continue
    }
    if (b == "command") {
      if (W[k + 1] == "-v" || W[k + 1] == "-V") return
      k++
      if (W[k] == "-p") k++
      continue
    }
    if (b in SIMPLEWRAP) {
      k++
      while (k <= nw && W[k] ~ /^-/) { if (W[k] == "-t" || W[k] == "-w") k++; k++ }
      continue
    }
    if (b == "exec") {
      k++
      while (k <= nw && W[k] ~ /^-/) { if (W[k] == "-a") k++; k++ }
      continue
    }
    if (b == "nice") {
      k++
      while (k <= nw && W[k] ~ /^-/) { if (W[k] == "-n") k++; k++ }
      continue
    }
    if (b == "sudo" || b == "doas") {
      k++
      while (k <= nw && W[k] ~ /^-/) { if (W[k] ~ /^-[ugpCDhrtUT]$/) k++; k++ }
      continue
    }
    if (b == "timeout" || b == "gtimeout") {
      k++
      while (k <= nw && W[k] ~ /^-/) { if (W[k] == "-s" || W[k] == "-k") k++; k++ }
      k++
      continue
    }
    if (b == "xargs") {
      k++
      while (k <= nw && W[k] ~ /^-/) { if (W[k] ~ /^-[InLPsdEa]$/) k++; k++ }
      continue
    }
    if (b == "stdbuf") {
      k++
      while (k <= nw && W[k] ~ /^-/) { if (W[k] ~ /^-[ioe]$/) k++; k++ }
      continue
    }
    if (b == "xcrun") {
      k++
      while (k <= nw && W[k] ~ /^-/) { if (W[k] == "--sdk" || W[k] == "--toolchain") k++; k++ }
      continue
    }
    if (b == "arch") {
      k++
      while (k <= nw && W[k] ~ /^-/) k++
      continue
    }
    if (b == "watch") {
      k++
      while (k <= nw && W[k] ~ /^-/) { if (W[k] == "-n") k++; k++ }
      if (k <= nw) analyze(joinw(W, k, nw), depth + 1)
      return
    }
    break
  }
  if (k > nw) {
    return
  }
  w = W[k]
  b = base(w)
  if (b == "cd" || b == "pushd") {
    if (k < nw && W[k + 1] !~ /^-/) CURDIR = joindir(CURDIR, W[k + 1])
    else if (k == nw) CURDIR = HOME
    return
  }
  if (b in SHELLS) { shellcmd(W, k, nw, H, nh, depth); return }
  if (b in INTERP) { interp(W, k, nw, H, nh); return }
  if (b == "eval") { analyze(joinplain(W, k + 1, nw), depth + 1); return }
  if (b == "source" || b == ".") { if (k < nw) scriptfile(W[k + 1], depth); return }
  if (b == "find") { findexec(W, k, nw, depth); return }
  if (b == "gh" || b == "hub") {
    block(CURDIR, 2, "`" b "` belongs to Alp, in every subcommand. Draft the pull request, issue or release text in your tracelog entry and ask Alp to run it.")
    return
  }
  if (b == "git" || b == "g") { gitcmd(W, k + 1, nw, CURDIR, depth); return }
  if (b ~ /^git-[a-z]/) { gitsub(substr(b, 5), W, k + 1, nw, CURDIR, depth); return }
  if (b in OMZ) {
    if (OMZ[b] in MSG) block(CURDIR, RULE[OMZ[b]], "`" b "` is the oh-my-zsh alias for `git " OMZ[b] "`. " MSG[OMZ[b]])
    else block(CURDIR, 1, "`" b "` is the oh-my-zsh alias for `git " OMZ[b] "`, which is outside the read-only set an agent may run.")
    return
  }
  if (w ~ /\//) scriptfile(w, depth)
}

function shellcmd(W, k, nw, H, nh, depth,    i, w, found, j) {
  i = k + 1
  found = 0
  while (i <= nw) {
    w = W[i]
    if (w == "-o" || w == "+o" || w == "-O" || w == "+O") { i += 2; continue }
    if (w ~ /^--/) { i++; continue }
    if (w ~ /^[-+][A-Za-z]+$/) {
      if (substr(w, 1, 1) == "-" && w ~ /c/) { found = 1; i++; break }
      i++
      continue
    }
    break
  }
  if (found) {
    if (i <= nw) analyze(W[i], depth + 1)
    return
  }
  if (i <= nw) { scriptfile(W[i], depth); return }
  for (j = 1; j <= nh; j++) analyze(H[j], depth + 1)
  if (nh == 0) NEEDALL[depth] = 1
}

function interp(W, k, nw, H, nh,    i, j) {
  for (i = k + 1; i <= nw; i++) {
    if (W[i] == "-c" || W[i] == "-e" || W[i] == "-E" || W[i] == "--eval" || W[i] == "-p") {
      if (i < nw) scantext(W[i + 1])
      return
    }
  }
  for (j = 1; j <= nh; j++) scantext(H[j])
}

function scantext(t) {
  if (t ~ /(^|[^A-Za-z0-9_.\/-])gh([ \t\n"',]|$)/) {
    block(CURDIR, 2, "an interpreter one-liner calls `gh`, which belongs to Alp. Ask Alp to run it.")
    return
  }
  if (t ~ /(^|[^A-Za-z0-9_.\/-])git([^A-Za-z0-9_.-]|$)/ && t ~ /(^|[^A-Za-z0-9_-])(commit|push|pull|fetch|stash|rebase|reset|revert|merge|cherry-pick|checkout|switch|clean|restore|remote)([^A-Za-z0-9_-]|$)/)
    block(CURDIR, 2, "an interpreter one-liner appears to run a forbidden git operation. Run the allowed git subcommand directly, or ask Alp.")
}

function scriptfile(p, depth,    full, line, content, n) {
  if (p ~ /^\//) full = p
  else full = absdir(CURDIR) "/" p
  content = ""
  n = 0
  while ((getline line < full) > 0) {
    content = content line "\n"
    if (++n > 2000) break
  }
  close(full)
  if (n > 0) analyze(content, depth + 1)
}

function findexec(W, k, nw, depth,    i, j, E, ne, H0) {
  for (i = k + 1; i <= nw; i++) {
    if (W[i] == "-exec" || W[i] == "-execdir" || W[i] == "-ok" || W[i] == "-okdir") {
      split("", E)
      ne = 0
      for (j = i + 1; j <= nw && W[j] != ";" && W[j] != "+"; j++) { ne++; E[ne] = W[j] }
      split("", H0)
      if (ne > 0) simple(E, ne, H0, 0, depth)
      i = j
    }
  }
}

function gitcmd(W, i, nw, dir, depth,    w, v) {
  while (i <= nw) {
    w = W[i]
    if (w == "-C") { dir = joindir(dir, W[i + 1]); i += 2; continue }
    if (w == "-c") {
      if (W[i + 1] ~ /^alias\./) { block(dir, 2, "`git -c alias.*` defines an inline alias, which can rename any forbidden subcommand. Run the allowed subcommand by its own name."); return }
      i += 2
      continue
    }
    if (w ~ /^--config-env=alias\./) { block(dir, 2, "`git --config-env=alias.*` defines an inline alias. Run the allowed subcommand by its own name."); return }
    if (w ~ /^--work-tree=/) { dir = joindir(dir, substr(w, 13)); i++; continue }
    if (w ~ /^--git-dir=/) { v = substr(w, 11); sub(/\/?\.git\/?$/, "", v); if (v != "") dir = joindir(dir, v); i++; continue }
    if (w == "--work-tree") { dir = joindir(dir, W[i + 1]); i += 2; continue }
    if (w == "--git-dir") { v = W[i + 1]; sub(/\/?\.git\/?$/, "", v); if (v != "") dir = joindir(dir, v); i += 2; continue }
    if (w == "--namespace" || w == "--super-prefix" || w == "--config-env") { i += 2; continue }
    if (w == "--version" || w == "--help" || w == "-h" || w == "--exec-path" || w == "--html-path" || w == "--man-path" || w == "--info-path") return
    if (w ~ /^-/) { i++; continue }
    break
  }
  if (i > nw) return
  gitsub(W[i], W, i + 1, nw, dir, depth)
}

function gitsub(sub_, W, i, nw, dir, depth,    val, cmd) {
  if (sub_ in ALLOW) return
  if (sub_ == "help" || sub_ == "version") return
  if (sub_ == "add") { gitadd(W, i, nw, dir); return }
  if (sub_ in MSG) { block(dir, RULE[sub_], MSG[sub_]); return }
  if (depth < 6 && sub_ ~ /^[A-Za-z0-9_.-]+$/) {
    val = ""
    cmd = "git -C " shq(absdir(dir)) " config --get " shq("alias." sub_) " 2>/dev/null"
    cmd | getline val
    close(cmd)
    if (val != "") {
      if (substr(val, 1, 1) == "!") analyze(substr(val, 2) " " joinw(W, i, nw), depth + 1)
      else analyze("git -C " shq(absdir(dir)) " " val " " joinw(W, i, nw), depth + 1)
      return
    }
  }
  block(dir, 1, "`git " sub_ "` is outside the read-only set an agent may run: status, diff, log, show, blame, ls-files, rev-parse, check-ignore and `add -N <file>`. Use one of those, or ask Alp.")
}

function gitadd(W, i, nw, dir,    w, intent, np, dd, P, k, p) {
  intent = 0; np = 0; dd = 0
  split("", P)
  for (; i <= nw; i++) {
    w = W[i]
    if (!dd && w == "--") { dd = 1; continue }
    if (!dd && w ~ /^--/) {
      if (w == "--intent-to-add") { intent = 1; continue }
      if (w == "--verbose" || w == "--dry-run") continue
      block(dir, 1, "`git add " w "` is not allowed. The only staging an agent may do is `git add -N <file>` on a file it changed in this turn.")
      return
    }
    if (!dd && w ~ /^-./) {
      if (w ~ /^-[Nvn]+$/) { if (w ~ /N/) intent = 1; continue }
      block(dir, 1, "`git add " w "` is not allowed. The only staging an agent may do is `git add -N <file>` on a file it changed in this turn.")
      return
    }
    np++
    P[np] = w
  }
  if (!intent) {
    block(dir, 1, "`git add` without `-N` stages content, which belongs to Alp. Use `git add -N <file>` on a file you changed in this turn, so that it shows in `git diff`.")
    return
  }
  if (np == 0) {
    block(dir, 1, "`git add -N` needs an explicit file path. Name each file you changed in this turn.")
    return
  }
  for (k = 1; k <= np; k++) {
    p = P[k]
    if (p == "." || p == ".." || p ~ /[*?[]/ || p ~ /\/$/ || p ~ /^:/) {
      block(dir, 1, "`git add -N " p "` can name more than one file. Name each file you changed in this turn explicitly.")
      return
    }
    emit("ADDN" TAB dir TAB p)
  }
}
