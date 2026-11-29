"""
Wrapper entry point: run MO2_MAIN as __main__, with shutil copies made
writable because the store files are 0444 and the app writes them later.
"""

import os
import shutil
import sys

_orig_copystat = shutil.copystat
_orig_copymode = shutil.copymode


def _add_write_bit(path):
    if os.path.islink(path):
        return
    try:
        os.chmod(path, os.stat(path).st_mode | 0o200)
    except OSError:
        pass


def copystat(src, dst, **kwargs):
    result = _orig_copystat(src, dst, **kwargs)
    _add_write_bit(dst)
    return result


def copymode(src, dst, **kwargs):
    result = _orig_copymode(src, dst, **kwargs)
    _add_write_bit(dst)
    return result


# copy, copy2 and copytree end in copystat or copymode; hook both.
shutil.copystat = copystat
shutil.copymode = copymode

script = os.environ["MO2_MAIN"]
sys.path.insert(0, os.path.dirname(script))

# click prints basename(sys.argv[0]) in usage, which would read "launcher.py".
sys.argv[0] = os.environ["MO2_PROG"]

# Not runpy.run_path: it would reset sys.argv[0] to the script path.
with open(script, "rb") as source:
    code = compile(source.read(), script, "exec")

exec(code, {"__name__": "__main__", "__file__": script})
