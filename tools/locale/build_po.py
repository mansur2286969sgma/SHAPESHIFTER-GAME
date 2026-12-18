"""Build locale/ru.po from ru_strings.py and report untranslated UI text.
Run: python3 tools/locale/build_po.py"""
import os, re, glob, sys
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
from ru_strings import RU

def esc(s):
    return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\t", "\\t")

bad = []
for k, v in RU.items():
    fk = re.findall(r"%[-0-9.]*[sdf%]", k); fv = re.findall(r"%[-0-9.]*[sdf%]", v)
    if fk != fv:
        bad.append((k, fk, fv))
if bad:
    for b in bad: print("FORMAT MISMATCH:", b)
    sys.exit(1)

out = ['msgid ""', 'msgstr ""', '"Content-Type: text/plain; charset=UTF-8\\n"', '"Language: ru\\n"', ""]
for k in sorted(RU):
    out += ['msgid "%s"' % esc(k), 'msgstr "%s"' % esc(RU[k]), ""]
os.makedirs(os.path.join(ROOT, "locale"), exist_ok=True)
open(os.path.join(ROOT, "locale", "ru.po"), "w", encoding="utf-8").write("\n".join(out))
print("wrote locale/ru.po with", len(RU), "strings")

# Coverage: visible text in scenes that has no translation
props = r'(text|hint_text|dialogue_line|npc_name|door_title|prompt_text|item_name)'
ignore = {"Name", "Dialogue text", "Feedback", "Hint text here", "Label"}
missing = set()
for f in glob.glob(os.path.join(ROOT, "scenes", "**", "*.tscn"), recursive=True):
    if "anim_viewer" in f: continue
    s = open(f, encoding="utf-8").read()
    for m in re.finditer(props + r' = "((?:[^"\\]|\\.)*)"', s, re.S):
        v = m.group(2).replace('\\n', '\n').replace('\\"', '"')
        if re.search("[A-Za-z]{2}", v) and v not in RU and v not in ignore and not re.match(r"^\d\n", v) and not v.startswith("["+"Human"):
            missing.add(v)
for v in sorted(missing): print("UNTRANSLATED:", repr(v))
