"""Make the patched ButtonSettings smali tree for the NEMESIS LivePatch pack.

    python apply_patch.py <stock ButtonSettings_smali dir> <out patched ButtonSettings_smali dir>

Copies the stock tree (deodexed on the build machine from the unit's /system/app/ButtonSettings.odex with
`porter deodex`; it stays there, never in this repository) and makes three edits to
com/android/buttonsettings/CustomButtonSettingSWRC.smali:
  1. onCreate: a call to addQiPadItem() just before its call to initUI()
  2. initList: after the stock rows (the label before the "list counts = " log line), isAdd = addQiPadRow(isAdd)
  3. our two methods (qipad_methods.smali, next to this script) appended to the class
Each anchor must be found exactly once, or the script stops without writing anything.
"""
import os
import re
import shutil
import sys

CLASS = "com/android/buttonsettings/CustomButtonSettingSWRC.smali"
SELF = "Lcom/android/buttonsettings/CustomButtonSettingSWRC;"
INIT_UI = "invoke-direct {p0}, " + SELF + "->initUI()V"
CALL_ITEM = "    invoke-direct {p0}, " + SELF + "->addQiPadItem()V"
CALL_ROW = "    invoke-direct {p0, v3}, " + SELF + "->addQiPadRow(I)I\n\n    move-result v3"
MARK = "addQiPad"


def die(msg):
    sys.stderr.write("apply_patch: " + msg + "\n")
    sys.exit(1)


def method_span(lines, header):
    """(start, end) line indexes of the method whose .method line is exactly `header`."""
    starts = [i for i, l in enumerate(lines) if l.rstrip() == header]
    if len(starts) != 1:
        die("expected one '%s', found %d" % (header, len(starts)))
    s = starts[0]
    for e in range(s + 1, len(lines)):
        if lines[e].strip() == ".end method":
            return s, e
    die("no .end method after '%s'" % header)


def patch(text, methods):
    if MARK in text:
        die("the class is already patched")
    lines = text.split("\n")

    # 1. onCreate: before its one call to initUI()
    s, e = method_span(lines, ".method protected onCreate(Landroid/os/Bundle;)V")
    hits = [i for i in range(s, e) if lines[i].strip() == INIT_UI]
    if len(hits) != 1:
        die("onCreate: expected one initUI() call, found %d" % len(hits))
    one = hits[0]

    # 2. initList: the label right before the "list counts = " log (the loop's exit), and v3 must be "isAdd"
    s, e = method_span(lines, ".method private initList()V")
    hits = [i for i in range(s, e) if lines[i].strip() == 'const-string v7, "list counts = "']
    if len(hits) != 1:
        die("initList: expected one 'list counts = ' line, found %d" % len(hits))
    label = None
    for i in range(hits[0] - 1, max(s, hits[0] - 12), -1):
        if re.match(r"^\s*:cond_[0-9a-f]+\s*$", lines[i]):
            label = i
            break
    if label is None:
        die("initList: no label just before the 'list counts = ' log")
    if not any(l.strip() == '.local v3, "isAdd":I' for l in lines[s:e]):
        die('initList: v3 is not "isAdd" in this build')
    if not any(re.match(r"^\s*invoke-virtual \{v6, v3\}, Ljava/lang/StringBuilder;->append\(I\)", l)
               for l in lines[label:hits[0] + 14]):
        die("initList: the 'list counts = ' log does not print v3")
    two = label

    # 2b. initList: porter reads any 0x7f + 6 hex digits in a method it ports as a resource id, and stops the
    # port when the apk has no such resource. initList's int range check loads Integer.MAX_VALUE as 0x7fffffff;
    # the same constant in decimal assembles to the same instruction and is not read as a resource.
    maxv = [i for i in range(s, e) if re.match(r"^\s*const v\d+, 0x7fffffff\s*$", lines[i])]
    if len(maxv) != 1:
        die("initList: expected one 'const vN, 0x7fffffff', found %d" % len(maxv))
    lines[maxv[0]] = lines[maxv[0]].replace("0x7fffffff", "2147483647")
    # porter ports both edited methods: neither may hold another 0x7f value that is not a resource id
    # (this app's resource types are 0x01-0x0f, so its ids start 0x7f0; porter's port check has the last word)
    for name, (ms, me) in (("onCreate", method_span(lines, ".method protected onCreate(Landroid/os/Bundle;)V")),
                           ("initList", (s, e))):
        rest = [l.strip() for l in lines[ms:me] if re.search(r"(?<![A-Za-z0-9_])0x7f[0-9a-f]{6}(?![A-Za-z0-9_])", l)
                and not re.search(r"0x7f0[0-9a-f]{5}", l)]
        if rest:
            die("%s: 0x7f values that are not resource ids: %s" % (name, rest))

    # insert from the bottom up so the earlier index stays valid
    for at, add in sorted([(two + 1, ["", CALL_ROW]), (one, [CALL_ITEM, ""])], reverse=True):
        lines[at:at] = add
    out = "\n".join(lines).rstrip("\n") + "\n\n" + methods.strip("\n") + "\n"
    return out


def main():
    if len(sys.argv) != 3:
        die("usage: apply_patch.py <stock ButtonSettings_smali> <out ButtonSettings_smali>")
    stock, out = sys.argv[1], sys.argv[2]
    src = os.path.join(stock, CLASS)
    if not os.path.isfile(src):
        die("no %s in %s" % (CLASS, stock))
    if os.path.exists(out):
        die("%s exists; remove it first" % out)
    here = os.path.dirname(os.path.abspath(__file__))
    with open(os.path.join(here, "qipad_methods.smali"), encoding="utf-8") as f:
        # comments stay in the repo copy; the pack gets plain smali, as baksmali writes it
        methods = "\n".join(l for l in f.read().split("\n") if not l.lstrip().startswith("#"))
    with open(src, encoding="utf-8", newline="") as f:
        text = f.read()
    # porter deodex on Windows writes CRLF line ends: edit with LF, then keep the stock file's line ends
    crlf = "\r\n" in text
    patched = patch(text.replace("\r\n", "\n"), methods)
    if crlf:
        patched = patched.replace("\n", "\r\n")
    shutil.copytree(stock, out)
    with open(os.path.join(out, CLASS), "w", encoding="utf-8", newline="") as f:
        f.write(patched)
    print("patched %s -> %s" % (CLASS, out))


if __name__ == "__main__":
    main()
