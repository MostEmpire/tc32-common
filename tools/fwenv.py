"""
fwenv.py -- the machine-specific settings and the TC32 tools, for the Python
side of a build.

Call init(project_root) once. Each setting is taken from the first of these
that has it: an environment variable of the same name; the environment file
(TC32_ENVIRONMENT_FILE if set, otherwise environment.txt in project_root, if
it exists). See environment.example.txt in this repository.

Every toolchain call goes through run(), which puts TC32_RUNTIME_DIR on PATH:
the TC32 binaries are MSYS programs and do not start without their DLLs.
"""
import os
import subprocess
from pathlib import Path

COMMON = Path(__file__).resolve().parents[1]
REQUIRED = ('TC32_TOOLCHAIN_DIR', 'TC32_RUNTIME_DIR')
ENV = {}
EXE = '.exe' if os.name == 'nt' else ''


def read_list(path):
    """Non-empty, non-comment lines of a text file."""
    lines = []
    for line in Path(path).read_text().splitlines():
        line = line.strip()
        if line and not line.startswith('#'):
            lines.append(line)
    return lines


def load(path):
    """Settings from the environment file at path (may be missing) and the
    process environment, which takes precedence."""
    env = {}
    if path and Path(path).exists():
        for line in read_list(path):
            name, sep, value = line.partition('=')
            if not sep:
                raise SystemExit('%s: not NAME=VALUE: %s' % (path, line))
            env[name.strip()] = value.strip()
    for name in REQUIRED + ('TC32_GCC_VERSION', 'PYTHON_EXECUTABLE'):
        if name in os.environ:
            env[name] = os.environ[name]
    for name in REQUIRED:
        if name not in env:
            raise SystemExit('%s is not set: give it as an environment variable or in %s '
                             '(see %s)' % (name, path, COMMON / 'environment.example.txt'))
    return env


def init(project_root):
    """Load the settings for the project whose top directory is project_root."""
    path = os.environ.get('TC32_ENVIRONMENT_FILE') or Path(project_root) / 'environment.txt'
    ENV.clear()
    ENV.update(load(path))
    return ENV


def tool(name):
    """Full path of tc32-elf-<name>."""
    return str(Path(ENV['TC32_TOOLCHAIN_DIR']) / ('tc32-elf-' + name + EXE))


def child_env():
    """The process environment with TC32_RUNTIME_DIR in front of PATH."""
    e = dict(os.environ)
    e['PATH'] = str(Path(ENV['TC32_RUNTIME_DIR'])) + os.pathsep + e.get('PATH', '')
    return e


def run(cmd, cwd=None, capture=True):
    """Run cmd with the runtime DLLs on PATH; stop the build on failure.
    Returns the standard output when capture is set."""
    r = subprocess.run([str(c) for c in cmd], cwd=cwd, env=child_env(),
                       capture_output=capture, text=True)
    if r.returncode:
        out = (r.stdout or '') + (r.stderr or '') if capture else ''
        raise SystemExit('command failed (%d): %s\n%s' % (r.returncode, ' '.join(map(str, cmd)), out))
    return r.stdout if capture else ''


def check_compiler():
    """Stop unless the compiler is the version in TC32_GCC_VERSION (if set)."""
    version = run([tool('gcc'), '-dumpversion']).strip()
    want = ENV.get('TC32_GCC_VERSION')
    if want and not version.startswith(want):
        raise SystemExit('expected TC32 GCC %s, found %s (%s)' % (want, version, tool('gcc')))
    return version
