"""One-off: wraps the game's visible text in tr(...) so it can be translated.

Finds every Swift string literal (including ones inside \\( ) interpolations and multi-line ones) and wraps it,
except literals that are clearly not shown to players: enum raw values, switch patterns, keys, file and sound
names, comparisons, and single lowercase words (which are almost always identifiers).

Usage: python3 tools/wrap_strings.py FILE...       (prints skipped single words for checking)
"""
import re
import sys

SKIP_BEFORE = [
    re.compile(r'\bcase\s+\w+\s*=\s*$'),                                    # enum raw value
    re.compile(r'^\s*case\s+((?:"(?:[^"\\]|\\.)*"|[\w.]+)\s*,\s*)*$'),     # switch pattern
    re.compile(r'\b(forKey|rawValue|systemImage|systemName|named|forResource|withExtension|subdirectory|of|separatedBy|'
               r'identifier|format|dateFormat|verbatim|id|sound|file|music|song|ambience|tab|open|prefix|suffix|key)\s*:\s*$'),
    re.compile(r'\b(AppStorage|SceneStorage|Image|play|playSound|playMusic|playLoop|playAmbience|loop|Notification\.Name|'
               r'string|URL|print|fatalError|precondition|assert|assertionFailure|hasPrefix|hasSuffix|contains|'
               r'accessibilityIdentifier|object|bool|integer|double|removeObject|firstIndex|Color|UIImage|url|custom|'
               r'range|components|trimmingCharacters|Logger|tr)\(\s*$'),
    re.compile(r'(==|!=)\s*$'),
    re.compile(r'#\w+\(\s*$'),
    re.compile(r'@\w+\(\s*$'),
    re.compile(r'\bimport\s*$'),
]
IDENT = re.compile(r'^[a-z][A-Za-z0-9_.\-]*$')


def literals(src):
    """(start, end, text) of every string literal, outermost and nested."""
    out = []
    i, n = 0, len(src)

    def lex_code(i, stop_at_paren):
        depth = 0
        while i < n:
            c = src[i]
            if src.startswith("//", i):
                j = src.find("\n", i)
                i = n if j < 0 else j
                continue
            if src.startswith("/*", i):
                d = 1
                i += 2
                while i < n and d:
                    if src.startswith("/*", i):
                        d += 1; i += 2
                    elif src.startswith("*/", i):
                        d -= 1; i += 2
                    else:
                        i += 1
                continue
            if c == '"' or (c == '#' and src.startswith('#"', i)):
                i = lex_string(i)
                continue
            if stop_at_paren:
                if c == "(":
                    depth += 1
                elif c == ")":
                    if depth == 0:
                        return i + 1
                    depth -= 1
            i += 1
        return i

    def lex_string(i):
        start = i
        hashes = 0
        while src[i] == "#":
            hashes += 1; i += 1
        multi = src.startswith('"""', i)
        q = '"""' if multi else '"'
        i += len(q)
        close = q + "#" * hashes
        esc = "\\" + "#" * hashes
        while i < n:
            if src.startswith(close, i):
                i += len(close)
                out.append((start, i, src[start:i], hashes))
                return i
            if src.startswith(esc, i):
                k = i + len(esc)
                if k < n and src[k] == "(":
                    i = lex_code(k + 1, True)
                    continue
                i = k + 1
                continue
            if not multi and src[i] == "\n":
                return i
            i += 1
        return i

    lex_code(0, False)
    return out


def wrap(path):
    src = open(path, encoding="utf-8").read()
    inserts = []
    skipped = []
    for start, end, text, hashes in literals(src):
        if hashes:
            continue
        body = text[3:-3] if text.startswith('"""') else text[1:-1]
        if not re.search(r"[A-Za-z]", re.sub(r"\\\([^)]*\)", "", body)):
            continue
        line_start = src.rfind("\n", 0, start) + 1
        before = src[line_start:start]
        if any(p.search(before) for p in SKIP_BEFORE):
            continue
        if IDENT.match(body) or body.startswith("-"):
            skipped.append(body)
            continue
        inserts.append((start, "tr("))
        inserts.append((end, ")"))
    for pos, s in sorted(inserts, key=lambda x: x[0], reverse=True):
        src = src[:pos] + s + src[pos:]
    open(path, "w", encoding="utf-8").write(src)
    return len(inserts) // 2, skipped


if __name__ == "__main__":
    total = 0
    words = set()
    for p in sys.argv[1:]:
        n, sk = wrap(p)
        total += n
        words.update(sk)
    print("wrapped", total)
    print("skipped words:", " ".join(sorted(words)))
