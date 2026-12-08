"""
tc32build.py -- the Python build (no CMake) shared by the projects built on
tc32-common.

A library describes itself with a dict (its build.py's library() returns
one):

    name             short name, e.g. 'libzb'
    archive          archive file name, e.g. 'libzb.a'
    sources          glob patterns of the units to compile
    includes         the library's include directories, in search order
    public_includes  the directories a user of the library needs
    unit_flags       {unit: [extra options]}                      (optional)
    weaken           file of symbol names to weaken in the archive (optional)

Every path is relative to the directory the build runs in (its root), so a
library can describe itself wherever it is checked out: '.' when it is built
on its own, 'external/<name>' inside the firmware.

Object files go to <out>/<name>/obj/<unit>.o and the archive to
<out>/<name>/<archive>. A unit is recompiled when its object is missing,
when its command line changed, or when the unit or any header it read is
newer than the object.
"""
import argparse
import os
import posixpath
import shutil
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import fwenv  # noqa: E402

COMMON = fwenv.COMMON
read_list = fwenv.read_list


def join(*parts):
    """Join path parts with '/' and drop '.' components."""
    return posixpath.normpath(posixpath.join(*[str(p) for p in parts]))


def rel(path, root):
    """path relative to root if it is on the same drive, otherwise absolute."""
    try:
        return Path(os.path.relpath(path, root)).as_posix()
    except ValueError:
        return Path(path).resolve().as_posix()


def compile_flags(path=None):
    """The compiler options: from path, $TC32_COMPILE_FLAGS_FILE, or the
    default cmake/compile_flags.txt of tc32-common."""
    path = path or os.environ.get('TC32_COMPILE_FLAGS_FILE') or COMMON / 'cmake/compile_flags.txt'
    return read_list(path)


def sources(root, patterns):
    """The units matching the patterns under root, sorted. A pattern without
    wildcards must name an existing file."""
    found = set()
    for p in patterns:
        hits = list(Path(root).glob(p))
        if not hits and not any(c in p for c in '*?['):
            raise SystemExit('missing source: %s' % p)
        found |= {f.relative_to(root).as_posix() for f in hits}
    return sorted(found)


def _dep_paths(depfile):
    body = depfile.read_text().replace('\\\n', ' ')
    body = body.split(': ', 1)[1] if ': ' in body else ''
    return [Path(t) for t in body.split()]


def _stale(root, obj, dep, cmdfile, cmd):
    if not (obj.exists() and dep.exists() and cmdfile.exists()):
        return True
    if cmdfile.read_text() != '\n'.join(cmd):
        return True
    t = obj.stat().st_mtime
    for p in _dep_paths(dep):
        p = p if p.is_absolute() else root / p
        if not p.exists() or p.stat().st_mtime > t:
            return True
    return False


def compile_all(root, units, objdir, includes, flags, unit_flags=None, jobs=4):
    """Compile units (paths relative to root) into objdir. Returns the object
    paths, in the order of units, and the number of units recompiled."""
    root = Path(root)
    unit_flags = unit_flags or {}
    work, objs = [], []
    for src in units:
        obj = Path(objdir) / (src + '.o')
        dep, cmdfile = obj.with_suffix('.o.d'), obj.with_suffix('.o.cmd')
        cmd = [fwenv.tool('gcc'), '-c'] + flags + unit_flags.get(src, [])
        for d in includes:
            cmd += ['-I', d]
        cmd += ['-MD', '-MF', dep.as_posix(), src, '-o', obj.as_posix()]
        objs.append(obj)
        if _stale(root, root / obj, root / dep, root / cmdfile, cmd):
            work.append((obj, cmdfile, cmd))

    def one(item):
        obj, cmdfile, cmd = item
        (root / obj).parent.mkdir(parents=True, exist_ok=True)
        fwenv.run(cmd, cwd=root)
        (root / cmdfile).write_text('\n'.join(cmd))
    with ThreadPoolExecutor(max_workers=jobs) as pool:
        list(pool.map(one, work))
    return objs, len(work)


def build_library(root, lib, out, flags, jobs):
    """Compile and archive one library described by lib (see the module
    comment). Returns the archive's path, relative to root."""
    root = Path(root)
    units = sources(root, lib['sources'])
    base = Path(out) / lib['name']
    objs, rebuilt = compile_all(root, units, base / 'obj', lib['includes'], flags,
                                lib.get('unit_flags'), jobs)
    archive = base / lib['archive']
    if rebuilt or not (root / archive).exists():
        if (root / archive).exists():
            (root / archive).unlink()
        fwenv.run([fwenv.tool('ar'), 'rcs', archive.as_posix()] + [o.as_posix() for o in objs], cwd=root)
        if lib.get('weaken'):
            fwenv.run([fwenv.tool('objcopy'), '--weaken-symbols=' + lib['weaken'], archive.as_posix()],
                      cwd=root)
    print('%-10s %3d units, %3d compiled -> %s' % (lib['name'], len(units), rebuilt, archive.as_posix()),
          flush=True)
    return archive


def library_main(root, lib, doc):
    """Command line of a library's own build.py: build lib under root."""
    ap = argparse.ArgumentParser(description=doc.strip().splitlines()[0])
    ap.add_argument('--clean', action='store_true', help='remove the output directory first')
    ap.add_argument('-j', '--jobs', type=int, default=os.cpu_count() or 4)
    ap.add_argument('--out', default='build/python', help='output directory (default build/python)')
    a = ap.parse_args()
    fwenv.init(root)
    fwenv.check_compiler()
    if a.clean and (Path(root) / a.out).exists():
        shutil.rmtree(Path(root) / a.out)
    build_library(root, lib, a.out, compile_flags(), a.jobs)
    return 0
