# Copies the widget package and adds i18n stand-ins, so that `qml` can render it
import re, shutil, sys, pathlib
src = pathlib.Path(sys.argv[1]); dst = pathlib.Path(sys.argv[2])
shutil.rmtree(dst, ignore_errors=True); shutil.copytree(src, dst)
shim = '''
    function __fmt(s, a) { return s.replace(/%(\\d)/g, (m, n) => a[n - 1]); }
    function i18n(s, ...a) { return __fmt(s, a); }
    function i18nc(c, s, ...a) { return __fmt(s, a); }
    function i18np(s, p, n, ...a) { return __fmt(n === 1 ? s : p, [n, ...a]); }
'''
for f in (dst / "contents/ui").rglob("*.qml"):
    t = f.read_text()
    # after the opening brace of the root object (first line ending in "{" at column 0)
    m = re.search(r'^\S[^\n]*\{\n', t, re.M)
    f.write_text(t[:m.end()] + shim + t[m.end():])
shutil.copy(pathlib.Path(__file__).with_name("Preview.qml"), dst / "contents/ui/Preview.qml")
