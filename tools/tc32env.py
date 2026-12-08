"""
tc32env.py -- run a command with the TC32 runtime DLLs on PATH.

CMake uses this as its compile and link launcher (RULE_LAUNCH_COMPILE and
RULE_LAUNCH_LINK) and for custom commands, because the TC32 binaries need
TC32_RUNTIME_DIR on PATH and a configure-time PATH change does not reach the
build tool.

    python tc32env.py --path=<TC32_RUNTIME_DIR> <program> [args...]
"""
import os
import subprocess
import sys

args = sys.argv[1:]
if not args or not args[0].startswith('--path=') or len(args) < 2:
    raise SystemExit(__doc__)
env = dict(os.environ)
env['PATH'] = os.path.normpath(args[0][len('--path='):]) + os.pathsep + env.get('PATH', '')
sys.exit(subprocess.call(args[1:], env=env))
