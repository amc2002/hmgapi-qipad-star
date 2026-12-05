"""Checks for tools/make-nemesis-package/livepatch/apply_patch.py on a small made-up class.

    python test/livepatch/test_apply_patch.py

The class below is written for this test: it has only the anchor lines apply_patch.py looks for, in the
order the stock class has them, and none of the stock code. One "ok" or "FAIL" line per check; exit 0 only
if every check passed.
"""
import os
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TOOL = os.path.join(ROOT, "tools", "make-nemesis-package", "livepatch", "apply_patch.py")
CLASS = "com/android/buttonsettings/CustomButtonSettingSWRC.smali"
SELF = "Lcom/android/buttonsettings/CustomButtonSettingSWRC;"

SAMPLE = "\n".join([
    ".class public " + SELF,
    ".super Ljava/lang/Object;",
    "",
    ".method private initList()V",
    "    .registers 11",
    "    const/4 v3, 0x0",
    '    .local v3, "isAdd":I',
    "    const v6, 0x7fffffff",
    "    if-le v3, v6, :cond_1",
    "    :cond_1",
    "    :cond_443",
    "    new-instance v6, Ljava/lang/StringBuilder;",
    "",
    "    invoke-direct {v6}, Ljava/lang/StringBuilder;-><init>()V",
    "",
    '    const-string v7, "list counts = "',
    "",
    "    invoke-virtual {v6, v7}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;",
    "",
    "    move-result-object v6",
    "",
    "    invoke-virtual {v6, v3}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;",
    "    return-void",
    ".end method",
    "",
    ".method protected onCreate(Landroid/os/Bundle;)V",
    "    .registers 5",
    "    :goto_57",
    "    invoke-direct {p0}, " + SELF + "->initUI()V",
    "    return-void",
    ".end method",
    "",
    ".method private onConfigurationChanged()V",
    "    .registers 2",
    "    invoke-direct {p0}, " + SELF + "->initUI()V",
    "    return-void",
    ".end method",
    "",
])

fails = 0


def check(name, cond):
    global fails
    print(("ok   " if cond else "FAIL ") + name)
    if not cond:
        fails += 1


def run(text, crlf=False):
    """(exit code, patched text or None, stderr) for one run of the tool on a tree holding `text`."""
    tmp = tempfile.mkdtemp(prefix="qipad-apply-")
    try:
        stock = os.path.join(tmp, "stock", "ButtonSettings_smali")
        os.makedirs(os.path.dirname(os.path.join(stock, CLASS)))
        data = text.replace("\n", "\r\n") if crlf else text
        with open(os.path.join(stock, CLASS), "w", encoding="utf-8", newline="") as f:
            f.write(data)
        with open(os.path.join(stock, "other.smali"), "w", encoding="utf-8", newline="") as f:
            f.write(".class LOther;\n")
        out = os.path.join(tmp, "patched", "ButtonSettings_smali")
        p = subprocess.run([sys.executable, TOOL, stock, out], capture_output=True, text=True)
        got = None
        if os.path.isfile(os.path.join(out, CLASS)):
            with open(os.path.join(out, CLASS), encoding="utf-8", newline="") as f:
                got = f.read()
            check_other = os.path.isfile(os.path.join(out, "other.smali"))
            if not check_other:
                got = "MISSING other.smali"
        return p.returncode, got, p.stderr
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


rc, got, err = run(SAMPLE)
check("the tool exits 0 on a class with every anchor", rc == 0)
got = got or ""
lines = got.split("\n")


def index(pred):
    for i, l in enumerate(lines):
        if pred(l):
            return i
    return -1


item = index(lambda l: l.strip() == "invoke-direct {p0}, " + SELF + "->addQiPadItem()V")
first_ui = index(lambda l: l.strip() == "invoke-direct {p0}, " + SELF + "->initUI()V")
check("onCreate calls addQiPadItem right before initUI", item >= 0 and item < first_ui
      and all(not l.strip() for l in lines[item + 1:first_ui]))
check("addQiPadItem is called once (not in onConfigurationChanged)", got.count("->addQiPadItem()V") == 1)
row = index(lambda l: "->addQiPadRow(I)I" in l)
label = index(lambda l: l.strip() == ":cond_443")
log = index(lambda l: l.strip() == 'const-string v7, "list counts = "')
check("initList calls addQiPadRow(v3) after the loop's exit label, before the log", label < row < log
      and lines[row].strip() == "invoke-direct {p0, v3}, " + SELF + "->addQiPadRow(I)I")
check("...and keeps the result in v3", "move-result v3" in [l.strip() for l in lines[row + 1:row + 3]])
check("initList's 0x7fffffff is written in decimal", "const v6, 2147483647" in got and "0x7fffffff" not in got)
check("the two methods are appended once each", got.count(".method private addQiPadItem()V") == 1
      and got.count(".method private addQiPadRow(I)I") == 1)
check("the appended methods carry no comment lines", not any(l.lstrip().startswith("#") for l in lines))
check("the row text and the action are there", '"Qi pad on/off"' in got and got.count('"qipad.star.toggle"') == 2)
check("the made-up title id is not a 0x7f value", "0x51690001" in got
      and not re.search(r"0x7f[0-9a-f]{6}", got.replace("0x7f0a000d", "").replace("0x7f020038", "")))
check("the stock lines are all still there, in order", [l for l in lines if l in SAMPLE.split("\n")
                                                       and "0x7fffffff" not in l][:6] ==
      [l for l in SAMPLE.split("\n") if "0x7fffffff" not in l][:6])

rc, got2, _ = run(SAMPLE, crlf=True)
check("CRLF in, CRLF out (porter deodex on Windows writes CRLF)", rc == 0 and got2 is not None
      and got2.count("\r\n") == got2.count("\n"))

rc, got3, err = run(SAMPLE.replace('"list counts = "', '"other text"'))
check("a missing anchor stops the tool and writes nothing", rc != 0 and got3 is None and "list counts" in err)

rc, got4, err = run(SAMPLE.replace("    :goto_57\n", "    :goto_57\n    invoke-direct {p0}, " + SELF + "->initUI()V\n"))
check("two initUI calls in onCreate stop the tool", rc != 0 and got4 is None)

rc, got5, err = run(SAMPLE.replace('.local v3, "isAdd":I', '.local v3, "other":I'))
check("v3 that is not isAdd stops the tool", rc != 0 and got5 is None)

rc, got6, err = run(SAMPLE.replace("const v6, 0x7fffffff", "const v6, 0x7fffffff\n    const v2, 0x7ffffffe"))
check("another non-resource 0x7f value in initList stops the tool", rc != 0 and got6 is None)

rc, got8, err = run(SAMPLE.replace("    :goto_57\n", "    :goto_57\n    const v1, 0x7ffffff0\n"))
check("a non-resource 0x7f value in onCreate stops the tool (porter ports onCreate too)", rc != 0 and got8 is None)

rc, got7, err = run(got)
check("an already patched class is refused", rc != 0 and got7 is None and "already patched" in err)

sys.exit(0 if fails == 0 else 1)
