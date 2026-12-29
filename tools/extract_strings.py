"""Lists every translatable text in the game: each string literal written as tr("...").

The key is the text the way the game looks it up: the English, with %@ where each \\( ) value goes and % doubled.
Writes tools/strings_en.json (a sorted list of keys). With --check LANG.json it reports keys that are
missing from that translation, keys it has that the game no longer uses, and translations whose %@ count is wrong.

Usage: python3 tools/extract_strings.py [--check TownSimulator/Resources/Lang/pt-BR.json ...]
"""
import glob
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from wrap_strings import literals  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]


def unescape(s):
    out = []
    i = 0
    while i < len(s):
        c = s[i]
        if c == "\\" and i + 1 < len(s):
            n = s[i + 1]
            if n == "u" and s.startswith("{", i + 2):
                j = s.index("}", i)
                out.append(chr(int(s[i + 3:j], 16)))
                i = j + 1
                continue
            out.append({"n": "\n", "t": "\t", "0": "\0", '"': '"', "'": "'", "\\": "\\"}.get(n, n))
            i += 2
            continue
        out.append(c)
        i += 1
    return "".join(out)


def key_of(text):
    multi = text.startswith('"""')
    body = text[3:-3] if multi else text[1:-1]
    if multi:
        # Swift removes the first newline, the indentation of the closing delimiter, and the last newline.
        lines = body.split("\n")
        indent = lines[-1]
        lines = lines[1:-1]
        lines = [l[len(indent):] if l.startswith(indent) else l.lstrip() for l in lines]
        body = "\n".join(lines)
        body = re.sub(r"\\\n", "", body)  # a backslash at the end of a line joins it with the next
    # Replace each \( ... ) with a placeholder, minding nested parentheses and strings.
    out = []
    i = 0
    while i < len(body):
        if body.startswith("\\(", i):
            depth = 0
            j = i + 2
            in_str = False
            while j < len(body):
                ch = body[j]
                if in_str:
                    if ch == "\\":
                        j += 2
                        continue
                    if ch == '"':
                        in_str = False
                elif ch == '"':
                    in_str = True
                elif ch == "(":
                    depth += 1
                elif ch == ")":
                    if depth == 0:
                        break
                    depth -= 1
                j += 1
            out.append("\x00")
            i = j + 1
            continue
        if body[i] == "\\":
            out.append(body[i:i + 2])
            if body.startswith("\\u{", i):
                k = body.index("}", i)
                out[-1] = body[i:k + 1]
                i = k + 1
                continue
            i += 2
            continue
        out.append(body[i])
        i += 1
    key = unescape("".join(out)).replace("%", "%%").replace("\x00", "%@")
    return key


def extract():
    keys = set()
    for path in glob.glob(str(ROOT / "TownSimulator/**/*.swift"), recursive=True):
        src = open(path, encoding="utf-8").read()
        for start, end, text, hashes in literals(src):
            if hashes or not src[:start].endswith("tr("):
                continue
            keys.add(key_of(text))
    return sorted(keys)


if __name__ == "__main__":
    keys = extract()
    (ROOT / "tools/strings_en.json").write_text(json.dumps(keys, ensure_ascii=False, indent=1) + "\n")
    print(len(keys), "keys")
    bad = False
    args = sys.argv[1:]
    if args and args[0] == "--check":
        for path in args[1:]:
            table = json.loads(Path(path).read_text())
            missing = [k for k in keys if k not in table]
            unused = [k for k in table if k not in keys]
            wrong = [k for k, v in table.items() if k in keys and
                     len(re.findall(r"%@", k)) != len(re.findall(r"%(?:\d+\$)?@", v))]
            print(f"{path}: {len(table)} translated, {len(missing)} missing, {len(unused)} unused, {len(wrong)} with the wrong number of %@")
            for k in wrong[:20]:
                print("  wrong %@:", k)
            bad = bad or bool(wrong)
    sys.exit(1 if bad else 0)
