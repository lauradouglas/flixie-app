#!/usr/bin/env python3
"""Expire isolated temporary Flixie Xcode caches; dry-run unless --apply."""

import argparse
from contextlib import contextmanager
import fcntl
import hashlib
import json
import os
from pathlib import Path
import plistlib
import re
import shlex
import shutil
import stat
import subprocess
import sys
import tempfile
import time


MIN_AGE_SECONDS = 24 * 60 * 60
KEEP_LATEST = 2
WORKSPACE = re.compile(
    r'/(?:private/)?tmp/flixie-[A-Za-z0-9][A-Za-z0-9._-]*'
    r'(?:/candidate[0-9]*)?/ios/Runner\.xcworkspace'
)
BUILD_TOOLS = {'xcodebuild', 'clang', 'clang++', 'swiftc', 'swift-frontend',
               'ibtool', 'actool'}


def read_only_xcode_query(command, arguments):
    """Version probes and the main source asset query do not compile caches."""
    if command not in {'actool', 'ibtool'}:
        return False
    try:
        argv = shlex.split(arguments)
    except ValueError:
        return False
    if argv[1:] == ['--version', '--output-format', 'xml1']:
        return True
    catalog = Path(__file__).resolve().parents[1] / 'ios/Runner/Assets.xcassets'
    return (command == 'actool' and len(argv) == 5
            and argv[1:4] == ['--print-asset-tag-combinations', '--output-format', 'xml1']
            and catalog.is_dir() and not catalog.is_symlink()
            and catalog.resolve() == catalog and Path(argv[4]) == catalog)


def active_builds():
    """Fail closed if process inspection is unavailable; omit command arguments."""
    result = subprocess.run(
        ['ps', '-axo', 'pid=,ucomm=,args='], capture_output=True, text=True,
        check=True,
    )
    builds = []
    for line in result.stdout.splitlines():
        fields = line.split(None, 2)
        if len(fields) != 3:
            continue
        pid, command, arguments = fields
        flutter = ('flutter_tools.snapshot' in arguments
                   and re.search(r'(?:^|\s)(?:build|run|test)(?:\s|$)', arguments))
        native = command in BUILD_TOOLS and not read_only_xcode_query(command, arguments)
        if native or flutter:
            builds.append({'pid': int(pid), 'command': command})
    return builds


def scan_cache(root, path):
    """Recognize isolated temporary Flixie caches without following links."""
    if root.is_symlink() or root.resolve() != root:
        raise RuntimeError('DerivedData must be a real directory, not a link')
    if (path.parent != root or not re.fullmatch(r'Runner-[a-z]+', path.name)
            or path.is_symlink() or not path.is_dir()):
        return None
    build = path / 'Build'
    info = path / 'info.plist'
    if (build.is_symlink() or not build.is_dir() or info.is_symlink()
            or not info.is_file() or info.stat().st_size > 65536):
        return None
    try:
        metadata = plistlib.loads(info.read_bytes())
    except (ValueError, plistlib.InvalidFileException):
        return None
    if not isinstance(metadata, dict):
        return None
    workspace = metadata.get('WorkspacePath', '')
    if not isinstance(workspace, str) or not WORKSPACE.fullmatch(workspace):
        return None
    initial = path.stat()
    newest_ns = max(initial.st_mtime_ns, initial.st_ctime_ns,
                    int(getattr(initial, 'st_birthtime', 0) * 1e9))
    size = 0
    digest = hashlib.sha256()

    def inspect(entry):
        nonlocal newest_ns, size
        metadata = entry.lstat()
        if metadata.st_dev != initial.st_dev:
            raise RuntimeError('Cache contains a different filesystem: ' + str(entry))
        newest_ns = max(newest_ns, metadata.st_mtime_ns, metadata.st_ctime_ns,
                        int(getattr(metadata, 'st_birthtime', 0) * 1e9))
        size += metadata.st_blocks * 512
        identity = (str(entry.relative_to(path)), metadata.st_mode,
                    metadata.st_ino, metadata.st_size, metadata.st_mtime_ns,
                    metadata.st_ctime_ns)
        digest.update(repr(identity).encode('utf-8', errors='surrogateescape'))

    def fail(error):
        raise error

    inspect(path)
    for parent, directories, files in os.walk(path, followlinks=False, onerror=fail):
        directories.sort()
        for name in sorted(directories + files):
            inspect(Path(parent) / name)
    return {'path': str(path), 'workspace': workspace, 'device': initial.st_dev,
            'inode': initial.st_ino, 'newest_change_ns': newest_ns,
            'estimated_bytes': size, 'fingerprint': digest.hexdigest()}


def plan_cleanup(root, now):
    if root.is_symlink() or root.resolve() != root:
        raise RuntimeError('DerivedData must be a real directory, not a link')
    if not root.exists():
        return {'remove': [], 'retain': []}
    caches = []
    for path in sorted(root.glob('Runner-*')):
        cache = scan_cache(root, path)
        if cache is not None:
            caches.append(cache)
    caches.sort(key=lambda cache: cache['newest_change_ns'], reverse=True)
    cutoff_ns = int((now - MIN_AGE_SECONDS) * 1e9)
    remove, retain = [], []
    for index, cache in enumerate(caches):
        if index < KEEP_LATEST or cache['newest_change_ns'] >= cutoff_ns:
            retain.append(cache)
        else:
            remove.append(cache)
    return {'remove': remove, 'retain': retain}


def cleanup(root, apply=False, now=None, process_reader=active_builds):
    before = shutil.disk_usage(root if root.exists() else root.parent)
    result = {'mode': 'apply' if apply else 'dry-run', 'removed': [],
              'skipped_changed': [], 'free_bytes_before': before.free}
    builds = process_reader()
    if builds:
        return {**result, 'status': 'skipped_active_build', 'active_builds': builds}
    plan = plan_cleanup(root, time.time() if now is None else now)
    result.update({'planned': plan['remove'], 'retained': plan['retain']})
    if apply:
        for cache in plan['remove']:
            path = Path(cache['path'])
            current = scan_cache(root, path)
            if current != cache:
                result['skipped_changed'].append(str(path))
                continue
            builds = process_reader()
            if builds:
                result.update({'status': 'skipped_active_build', 'active_builds': builds})
                break
            shutil.rmtree(path)
            result['removed'].append(str(path))
    after = shutil.disk_usage(root if root.exists() else root.parent)
    result.setdefault('status', 'completed' if apply else 'dry-run')
    result.update({'free_bytes_after': after.free,
                   'free_space_increase_bytes': after.free - before.free})
    return result


@contextmanager
def cleanup_lock():
    path = Path(tempfile.gettempdir()) / ('flixie-build-cache-cleanup-%s.lock' % os.getuid())
    descriptor = os.open(str(path), os.O_CREAT | os.O_RDWR | os.O_NOFOLLOW, 0o600)
    try:
        metadata = os.fstat(descriptor)
        if (not stat.S_ISREG(metadata.st_mode) or metadata.st_uid != os.getuid()
                or metadata.st_nlink != 1):
            raise RuntimeError('Unsafe cleanup lock file')
        fcntl.flock(descriptor, fcntl.LOCK_EX | fcntl.LOCK_NB)
        yield
    finally:
        os.close(descriptor)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--apply', action='store_true', help='Delete eligible generated caches')
    args = parser.parse_args()
    root = Path.home() / 'Library/Developer/Xcode/DerivedData'
    try:
        with cleanup_lock():
            result = cleanup(root, apply=args.apply)
    except BlockingIOError:
        result = {'status': 'skipped_already_running', 'removed': []}
    except (OSError, RuntimeError, subprocess.SubprocessError) as error:
        print(json.dumps({'status': 'error', 'error': str(error)}), file=sys.stderr)
        return 1
    print(json.dumps(result, indent=2))
    return 0


if __name__ == '__main__':
    sys.exit(main())
