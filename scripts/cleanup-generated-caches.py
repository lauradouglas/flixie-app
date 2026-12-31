#!/usr/bin/env python3
"""Expire known unused generated caches and temporary dependencies; preview by default."""

import argparse
from dataclasses import dataclass
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import re
import shutil
import stat
import subprocess
import sys
import tempfile
import time
import uuid


REPO = Path(__file__).resolve().parents[1]
MIN_AGE_SECONDS = 24 * 3600
NATIVE_TOOLS = {'xcodebuild', 'clang', 'clang++', 'swiftc', 'swift-frontend',
                'ibtool', 'actool', 'SourceKitService', 'sourcekit-lsp'}
TEMP_LAYOUTS = {
    'node_modules': ('node', ('package.json',), ('package-lock.json', 'pnpm-lock.yaml', 'yarn.lock')),
    '.dart_tool': ('dart', ('pubspec.yaml', 'pubspec.lock'), ()),
    'ios/Pods': ('native', ('pubspec.yaml', 'ios/Podfile', 'ios/Podfile.lock'), ()),
    'build/app/intermediates': ('gradle', ('pubspec.yaml', 'pubspec.lock'), ()),
}
spec = importlib.util.spec_from_file_location('build_cache_cleanup', REPO / 'scripts/cleanup-build-caches.py')
cache_cleanup = importlib.util.module_from_spec(spec)
spec.loader.exec_module(cache_cleanup)


@dataclass(frozen=True)
class Target:
    path: Path
    category: str
    base: Path = None
    relative: str = None


def real_directory(path):
    return path.is_dir() and not path.is_symlink() and path.resolve() == path


def candidates(home, repo, temporary):
    """Bounded allowlist: never select a source root, release folder or device data."""
    fixed = {
        home / '.dartServer/.analysis-driver': 'dart',
        home / 'Library/Developer/Xcode/DerivedData/ModuleCache.noindex': 'native',
        home / 'Library/Developer/Xcode/DerivedData/SDKExplicitPrecompiledModules': 'native',
        home / '.npm/_cacache': 'npm',
        home / 'Library/Caches/CocoaPods': 'native',
        repo / 'build/ios_integ': 'native',
        repo / 'build/ios/Debug-iphonesimulator': 'native',
        repo / 'build/ios/iphonesimulator': 'native',
        repo / 'build/app/intermediates': 'gradle',
        repo / 'build/test_cache': 'dart',
    }
    gradle = home / '.gradle/caches'
    if real_directory(gradle):
        for version in sorted(gradle.iterdir()):
            if re.fullmatch(r'[0-9]+(?:\.[0-9]+){1,2}', version.name) and real_directory(version):
                fixed[version / 'transforms'] = 'gradle'
    for path, category in fixed.items():
        if real_directory(path):
            yield Target(path, category)
    if not real_directory(temporary):
        raise RuntimeError('Temporary root must be a real directory')
    for root in sorted(temporary.glob('flixie-*')):
        if not re.fullmatch(r'flixie-[A-Za-z0-9][A-Za-z0-9._-]*', root.name) or not real_directory(root):
            continue
        bases = [root] + [p for p in sorted(root.iterdir()) if real_directory(p)
                          and (p.name == 'flixie' or re.fullmatch(r'candidate[0-9]*', p.name))]
        for base in bases:
            for relative, (category, required, alternatives) in TEMP_LAYOUTS.items():
                path = base / relative
                if real_directory(path):
                    yield Target(path, category, base, relative)


def activity():
    """Inspect processes and their open files/cwds; fail closed on inspection errors."""
    result = subprocess.run(['ps', '-axo', 'pid=,ucomm=,args='],
                            check=True, text=True, capture_output=True)
    processes = []
    for line in result.stdout.splitlines():
        fields = line.split(None, 2)
        if len(fields) != 3 or not fields[0].isdigit():
            raise RuntimeError('Incomplete process inventory')
        processes.append({'pid': int(fields[0]), 'command': fields[1], 'args': fields[2]})
    files = subprocess.run(['lsof', '-n', '-Fpn'], text=True, capture_output=True)
    if files.returncode != 0 or not files.stdout.strip() or files.stderr.strip():
        raise RuntimeError('Open-file inspection unavailable')
    handles, pid = [], None
    for line in files.stdout.splitlines():
        if line.startswith('p') and line[1:].isdigit():
            pid = int(line[1:])
        elif line.startswith('n') and pid is not None:
            handles.append((pid, line[1:]))
    if not processes or not handles:
        raise RuntimeError('Empty process or open-file inventory')
    return {'processes': processes, 'handles': handles}


def aliases(path):
    value = str(path)
    return {value, value.replace('/private/tmp/', '/tmp/', 1)}


def inside(value, path):
    return any(value == name or value.startswith(name + '/') for name in aliases(path))


def busy(target, current):
    pids = set()
    for row in current['processes']:
        command, args = row['command'], row['args']
        flutter = ('flutter_tools.snapshot' in args
                   and re.search(r'(?:^|\s)(?:build|run|test|drive|attach)(?:\s|$)', args))
        native = command in NATIVE_TOOLS and not cache_cleanup.read_only_xcode_query(command, args)
        gradle = command in {'gradle', 'gradlew'} or any(name in args for name in
                    ['GradleDaemon', 'GradleWorkerMain', 'GradleWrapperMain', 'GradleMain', 'KotlinCompileDaemon'])
        dart = (command in {'dart', 'dartvm', 'dartaotruntime', 'flutter_tester'}
                or 'analysis_server' in args or 'language-server' in args)
        install = (command.split()[0] in {'npm', 'npx', 'pnpm', 'yarn', 'bun'}
                   or any(name in args for name in ['npm-cli.js', 'npx-cli.js', 'pnpm.cjs', 'yarn.js'])
                   or re.search(r'\b(?:npm|npx|pnpm|yarn|bun)\s+(?:install|ci|update|exec|add)\b', args))
        pods = re.search(r'\bpod\s+(?:install|update)\b', args)
        if (target.category in {'native', 'gradle', 'dart'} and flutter
                or target.category == 'native' and (native or pods)
                or target.category == 'gradle' and gradle
                or target.category == 'dart' and dart
                or target.category in {'node', 'npm'} and install):
            pids.add(row['pid'])
        if target.base is not None and any(re.search(re.escape(name) + r'(?:/|[\s\x22\x27]|$)', args)
                                           for name in aliases(target.base)):
            pids.add(row['pid'])
    scope = target.base or target.path
    pids.update(pid for pid, name in current['handles'] if inside(name, scope))
    return sorted(pids)


def identity(path):
    return stat_identity(path.lstat())


def stat_identity(s):
    return (s.st_dev, s.st_ino, s.st_mode, s.st_size, s.st_mtime_ns, s.st_ctime_ns)


def latest_change(s):
    return max(s.st_mtime, s.st_ctime, getattr(s, 'st_birthtime', 0))


def project_snapshot(base, now):
    """Recent source edits also protect an old temporary checkout between commands."""
    excluded = {'.git', 'node_modules', '.dart_tool', 'build', 'ios/Pods', 'android/.gradle'}
    files = {str(base): identity(base)}

    def fail(error):
        raise error

    for parent, dirs, names in os.walk(base, followlinks=False, onerror=fail):
        dirs.sort()
        for name in sorted(dirs + names):
            path = Path(parent) / name
            relative = str(path.relative_to(base))
            if relative in excluded:
                if name in dirs:
                    dirs.remove(name)
                continue
            if now - latest_change(path.lstat()) < MIN_AGE_SECONDS:
                return {}, 'Temporary project source changed within 24 hours'
            files[str(path)] = identity(path)
    return files, None


def dependencies(target, now):
    if target.base is None:
        return {}, None
    base = target.base
    if not real_directory(base) or now - latest_change(base.stat()) < MIN_AGE_SECONDS:
        return {}, 'Temporary project created or changed within 24 hours'
    category, required, alternatives = TEMP_LAYOUTS[target.relative]
    files = [base / name for name in required]
    if alternatives:
        locks = [base / name for name in alternatives if (base / name).is_file()]
        if not locks:
            return {}, 'Dependency lockfile missing'
        files.extend(locks)
    if any(not p.is_file() or p.is_symlink() or p.resolve() != p for p in files):
        return {}, 'Dependency manifest missing or linked'
    if any(now - latest_change(p.stat()) < MIN_AGE_SECONDS for p in files):
        return {}, 'Dependency manifest changed within 24 hours'
    tracked = subprocess.run(['git', '-C', str(base), 'ls-files', '--', target.relative],
                             capture_output=True, text=True)
    if tracked.returncode and 'not a git repository' not in tracked.stderr:
        raise RuntimeError('Unable to verify generated dependencies are untracked')
    if tracked.stdout.strip():
        return {}, 'Contains tracked project files'
    return project_snapshot(base, now)


def release_backup(name):
    name = name.lower()
    return (name in {'releases', 'archives', 'source.tar.gz', 'dsyms.zip'}
            or name.endswith(('.ipa', '.xcarchive', '.dsym'))
            or ('source' in name and name.endswith(('.tar.gz', '.tgz')))
            or ('dsym' in name and name.endswith('.zip')))


def scan(path, now):
    """Fingerprint and age every entry; never follow internal symlinks."""
    if not real_directory(path):
        return None, 'Cache directory changed or is linked'
    device = path.stat().st_dev
    digest, size = hashlib.sha256(), 0

    def inspect(entry):
        nonlocal size
        s = entry.lstat()
        if s.st_dev != device:
            raise RuntimeError('Cache crosses filesystems')
        if not (stat.S_ISDIR(s.st_mode) or stat.S_ISREG(s.st_mode) or stat.S_ISLNK(s.st_mode)):
            return 'Cache contains a special file'
        if release_backup(entry.name):
            return 'Contains a release backup'
        if now - latest_change(s) < MIN_AGE_SECONDS:
            return 'Cache entry created or changed within 24 hours'
        digest.update(repr((str(entry.relative_to(path)), identity(entry))).encode('utf-8', errors='surrogateescape'))
        size += s.st_blocks * 512
        return None

    def fail(error):
        raise error

    reason = inspect(path)
    if reason:
        return None, reason
    for parent, dirs, files in os.walk(path, followlinks=False, onerror=fail):
        dirs.sort()
        for name in sorted(dirs + files):
            reason = inspect(Path(parent) / name)
            if reason:
                return None, reason
    parent = path.parent.stat()
    return {'identity': identity(path), 'parent': (parent.st_dev, parent.st_ino),
            'fingerprint': digest.hexdigest(), 'estimated_bytes': size}, None


def save_report(repo, result):
    directory = repo / 'build/maintenance/generated-cache-cleanup'
    if not real_directory(repo):
        raise RuntimeError('Project root must not be linked')
    part = repo
    for name in ['build', 'maintenance', 'generated-cache-cleanup']:
        part = part / name
        if part.is_symlink() or (part.exists() and not real_directory(part)):
            raise RuntimeError('Audit directory must not be linked')
        part.mkdir(exist_ok=True)
    descriptor, name = tempfile.mkstemp(prefix='.report-', dir=directory)
    try:
        with os.fdopen(descriptor, 'w') as handle:
            json.dump(result, handle, indent=2)
            handle.write('\n')
        os.replace(name, directory / 'last-run.json')
    finally:
        if os.path.exists(name):
            os.unlink(name)


def check_previous_run(repo):
    path = repo / 'build/maintenance/generated-cache-cleanup/last-run.json'
    if path.is_symlink() or (path.exists() and path.resolve() != path):
        raise RuntimeError('Previous audit report must not be linked')
    if path.exists():
        if not path.is_file() or path.stat().st_size > 4 * 1024 * 1024:
            raise RuntimeError('Previous audit report is invalid')
        previous = json.loads(path.read_text())
        if not isinstance(previous, dict):
            raise RuntimeError('Previous audit report is invalid')
        if previous.get('pending'):
            raise RuntimeError('An interrupted cache removal needs review; previous report preserved')


def remove_detached(path, snapshot, stage):
    descriptor = os.open(str(path.parent), os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
    try:
        parent = os.fstat(descriptor)
        current = os.stat(path.name, dir_fd=descriptor, follow_symlinks=False)
        if ((parent.st_dev, parent.st_ino) != snapshot['parent']
                or stat_identity(current) != snapshot['identity']):
            raise RuntimeError('Cache or parent changed immediately before removal')
        os.rename(path.name, stage.name, src_dir_fd=descriptor, dst_dir_fd=descriptor)
        if not real_directory(path.parent) or path.parent.stat().st_ino != parent.st_ino:
            raise RuntimeError('Cache parent changed after detaching cache')
        # rmtree does not traverse internal symlinks. The unique staged name
        # also leaves any newly recreated original cache untouched.
        shutil.rmtree(stage)
    finally:
        os.close(descriptor)


def cleanup(home, repo, temporary, apply=False, now=None, activity_reader=activity, report_writer=None):
    now = time.time() if now is None else now
    before = shutil.disk_usage(repo).free
    result = {'mode': 'apply' if apply else 'dry-run', 'status': 'completed' if apply else 'dry-run',
              'checked_at_unix': now, 'planned': [], 'removed': [], 'skipped': [], 'free_bytes_before': before}
    current = activity_reader()
    allowed = list(candidates(home, repo, temporary))
    for target in allowed:
        row = {'path': str(target.path), 'category': target.category}
        pids = busy(target, current)
        if pids:
            result['skipped'].append({**row, 'reason': 'Active project, tool or open file', 'pids': pids})
            continue
        sources, reason = dependencies(target, now)
        snapshot, reason = (None, reason) if reason else scan(target.path, now)
        if reason:
            result['skipped'].append({**row, 'reason': reason})
            continue
        result['planned'].append({**row, 'estimated_bytes': snapshot['estimated_bytes']})
        if not apply:
            continue
        # Refresh process/open-file inspection and the entire tree before every deletion.
        current = activity_reader()
        pids = busy(target, current)
        fresh_sources, reason = dependencies(target, now)
        fresh, reason = (None, reason) if reason else scan(target.path, now)
        if pids or reason or sources != fresh_sources or snapshot != fresh:
            result['skipped'].append({**row, 'reason': 'Activity or filesystem changed before removal', 'pids': pids})
            continue
        stage = target.path.with_name('.' + target.path.name + '.codex-generated-cache-' + uuid.uuid4().hex)
        result['pending'] = {**row, 'staging_path': str(stage)}
        if report_writer:
            report_writer(result)
        remove_detached(target.path, snapshot, stage)
        result['removed'].append(str(target.path))
        del result['pending']
        if report_writer:
            report_writer(result)
    result['free_bytes_after'] = shutil.disk_usage(repo).free
    result['free_space_increase_bytes'] = result['free_bytes_after'] - before
    if report_writer:
        report_writer(result)
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--apply', action='store_true', help='Remove only eligible unused generated caches')
    args = parser.parse_args()
    try:
        with cache_cleanup.cleanup_lock():
            if args.apply:
                check_previous_run(REPO)
            writer = (lambda result: save_report(REPO, result)) if args.apply else None
            result = cleanup(Path.home().resolve(), REPO, Path('/private/tmp'), args.apply, report_writer=writer)
    except BlockingIOError:
        result = {'status': 'skipped_already_running', 'removed': []}
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError) as error:
        print(json.dumps({'status': 'error', 'error': str(error)}), file=sys.stderr)
        return 1
    print(json.dumps(result, indent=2))
    return 0


if __name__ == '__main__':
    sys.exit(main())
