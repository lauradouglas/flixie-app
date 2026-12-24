#!/usr/bin/env python3
"""Expire verified older Flixie IPA exports; dry-run unless --apply."""

import argparse
import datetime
import errno
import importlib.util
import json
import os
from pathlib import Path
import plistlib
import re
import shutil
import stat
import subprocess
import sys
import tempfile
import time
import zipfile


REPO = Path(__file__).resolve().parents[1]
APP_ID = '6779375028'
BUNDLE_ID = 'com.flixie.flixieApp'
MIN_AGE_SECONDS = 24 * 3600
MAX_INVENTORY_AGE = 15 * 60
KEEP_LATEST = 3
VERSION = r'\d+\.\d+(?:\.\d+)?'
FOLDER = re.compile(r'(' + VERSION + r')-(\d+)')
spec = importlib.util.spec_from_file_location('build_cache_cleanup', REPO / 'scripts/cleanup-build-caches.py')
cache_cleanup = importlib.util.module_from_spec(spec)
spec.loader.exec_module(cache_cleanup)


def version_key(value):
    if not isinstance(value, str) or not re.fullmatch(VERSION, value):
        raise ValueError('Unrecognized Apple marketing version')
    parts = tuple(int(part) for part in value.split('.'))
    return parts + (0,) * (3 - len(parts))


def timestamp(value):
    if not isinstance(value, str):
        raise ValueError('Apple inventory timestamp is missing')
    parsed = datetime.datetime.fromisoformat(value.replace('Z', '+00:00'))
    if parsed.tzinfo is None:
        raise ValueError('Apple inventory timestamps must include a timezone')
    return parsed.timestamp()


def validate_inventory(apple, now):
    if not isinstance(apple, dict):
        raise ValueError('Apple inventory must be an object')
    if (apple.get('app_id') != APP_ID or apple.get('bundle_id') != BUNDLE_ID
            or apple.get('complete') is not True):
        raise ValueError('Apple inventory is incomplete or belongs to another app')
    if not 0 <= now - timestamp(apple['checked_at']) < MAX_INVENTORY_AGE:
        raise ValueError('Apple inventory is stale or has a future timestamp')
    if (not isinstance(apple.get('versions'), list) or not apple['versions']
            or not isinstance(apple.get('builds'), list) or not apple['builds']):
        raise ValueError('Apple inventory must include store versions and uploaded builds')
    protected, unresolved, uploaded = set(), set(), {}
    for row in apple['versions']:
        if not isinstance(row, dict):
            raise ValueError('Apple store version metadata is malformed')
        version = version_key(row['version'])
        if not isinstance(row['state'], str) or not row['state']:
            raise ValueError('Apple store version has no state')
        build = row.get('build')
        if build is None or not re.fullmatch(r'\d+', str(build)):
            unresolved.add(version)
        else:
            # Keeping every App Store-associated build also preserves past
            # public releases, even when their state changes later.
            protected.add((version, str(build)))
    for row in apple['builds']:
        if not isinstance(row, dict):
            raise ValueError('Apple uploaded build metadata is malformed')
        version = version_key(row['version'])
        if row['platform'] != 'IOS':
            continue
        if not isinstance(row['state'], str) or not row['state']:
            raise ValueError('Apple uploaded build has no processing state')
        key = (version, str(row['build']))
        details = (row['state'], timestamp(row['uploaded_at']))
        if key in uploaded and uploaded[key] != details:
            raise ValueError('Apple returned conflicting build identities')
        uploaded[key] = details
    return protected, unresolved, uploaded


def fetch_inventory():
    command = ['bundle', 'exec', 'ruby', str(REPO / 'scripts/read-apple-cleanup-builds.rb')]
    result = subprocess.run(command, cwd=REPO, capture_output=True, text=True, timeout=240)
    if result.returncode:
        raise RuntimeError('Read-only Apple release lookup failed (exit %s)' % result.returncode)
    return json.loads(result.stdout)


def file_identity(metadata):
    return [metadata.st_dev, metadata.st_ino, metadata.st_mode, metadata.st_size,
            metadata.st_mtime_ns, metadata.st_ctime_ns]


def verify_root(root):
    if root.is_symlink() or root.resolve() != root:
        raise ValueError('Release root must be a real directory, not a link')


def read_ipa_identity(file):
    with zipfile.ZipFile(file) as archive:
        matches = [name for name in archive.namelist()
                   if re.fullmatch(r'Payload/[^/]+\.app/Info\.plist', name)]
        if len(matches) != 1 or archive.getinfo(matches[0]).file_size > 1024 * 1024:
            raise ValueError('IPA application metadata is ambiguous or too large')
        info = plistlib.loads(archive.read(matches[0]))
    if not isinstance(info, dict) or info.get('CFBundleIdentifier') != BUNDLE_ID:
        raise ValueError('IPA does not identify the Flixie app')
    return version_key(info['CFBundleShortVersionString']), str(info['CFBundleVersion'])


def plan_cleanup(root, apple, now):
    verify_root(root)
    protected, unresolved, uploaded = validate_inventory(apple, now)
    files = []
    root_info = root.stat()
    for folder in sorted(root.iterdir()):
        match = FOLDER.fullmatch(folder.name)
        if not match or folder.is_symlink() or not folder.is_dir():
            continue
        for path in sorted(folder.glob('*.ipa')):
            if path.is_symlink() or not stat.S_ISREG(path.lstat().st_mode):
                continue
            if path.resolve() != path:
                continue
            files.append((path, version_key(match[1]), match[2]))
    newest = set(sorted({(int(build), version) for path, version, build in files}, reverse=True)[:KEEP_LATEST])
    remove, retain = [], []
    for path, version, build in files:
        metadata = path.stat()
        key = (version, build)
        last_change = max(metadata.st_mtime, metadata.st_ctime,
                          getattr(metadata, 'st_birthtime', 0))
        reason = None
        if key in protected or version in unresolved:
            reason = 'App Store release or review build'
        elif (int(build), version) in newest:
            reason = 'One of the three newest local builds'
        elif now - last_change < MIN_AGE_SECONDS:
            reason = 'Export changed or was created within 24 hours'
        elif key not in uploaded or uploaded[key][0] != 'VALID':
            reason = 'Exact Apple upload cannot be verified as VALID'
        elif now - uploaded[key][1] < MIN_AGE_SECONDS:
            reason = 'Apple upload is less than 24 hours old'
        if reason is None:
            try:
                with path.open('rb') as handle:
                    if read_ipa_identity(handle) != key:
                        raise ValueError('IPA identity does not match its release folder')
            except (ValueError, KeyError, OSError, zipfile.BadZipFile, plistlib.InvalidFileException):
                reason = 'IPA identity could not be verified'
        if reason:
            retain.append({'path': str(path), 'reason': reason})
        else:
            parent = path.parent.stat()
            remove.append({'path': str(path), 'version': list(version), 'build': build,
                           'identity': file_identity(metadata), 'bytes': metadata.st_size,
                           'directory_identity': [parent.st_dev, parent.st_ino],
                           'root_identity': [root_info.st_dev, root_info.st_ino]})
    return {'remove': remove, 'retain': retain}


def unlink_ipa(root, row):
    """Bind deletion to the inspected directories and recheck the open IPA."""
    verify_root(root)
    path = Path(row['path'])
    if path.parent.parent != root or not FOLDER.fullmatch(path.parent.name) or path.suffix != '.ipa':
        raise ValueError('IPA is outside the exact release layout')
    flags = os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW
    root_fd = os.open(root, flags)
    try:
        info = os.fstat(root_fd)
        if [info.st_dev, info.st_ino] != row['root_identity']:
            return False
        directory_fd = os.open(path.parent.name, flags, dir_fd=root_fd)
        try:
            info = os.fstat(directory_fd)
            if [info.st_dev, info.st_ino] != row['directory_identity']:
                return False
            info = os.stat(path.name, dir_fd=directory_fd, follow_symlinks=False)
            if file_identity(info) != row['identity']:
                return False
            descriptor = os.open(path.name, os.O_RDONLY | os.O_NOFOLLOW, dir_fd=directory_fd)
            with os.fdopen(descriptor, 'rb') as handle:
                if file_identity(os.fstat(handle.fileno())) != row['identity']:
                    return False
                if read_ipa_identity(handle) != (tuple(row['version']), row['build']):
                    return False
                if file_identity(os.stat(path.name, dir_fd=directory_fd, follow_symlinks=False)) != row['identity']:
                    return False
                os.unlink(path.name, dir_fd=directory_fd)
            return True
        finally:
            os.close(directory_fd)
    except OSError as error:
        if error.errno in (errno.ENOENT, errno.ELOOP, errno.ENOTDIR):
            return False
        raise
    finally:
        os.close(root_fd)


def cleanup(root, apply=False, inventory_loader=fetch_inventory,
            process_reader=cache_cleanup.active_builds, now=None, reporter=lambda result: None):
    verify_root(root)
    disk_root = root if root.exists() else REPO
    before = shutil.disk_usage(disk_root).free
    result = {'mode': 'apply' if apply else 'dry-run', 'removed': [],
              'skipped_changed': [], 'free_bytes_before': before}
    phase = 'process_check'
    try:
        builds = process_reader()
        if builds:
            result.update({'status': 'skipped_active_build', 'active_builds': builds})
        elif not root.exists():
            result['status'] = 'no_export_directory'
        else:
            phase = 'apple_lookup'
            apple = inventory_loader()
            current_time = time.time() if now is None else now
            phase = 'inventory'
            plan = plan_cleanup(root, apple, current_time)
            result.update({'planned': plan['remove'], 'retained': plan['retain'],
                           'apple_checked_at': apple['checked_at']})
            if apply:
                reporter(result)
                phase = 'deletion'
                for row in plan['remove']:
                    validate_inventory(apple, time.time() if now is None else now)
                    builds = process_reader()
                    if builds:
                        result.update({'status': 'skipped_active_build', 'active_builds': builds})
                        break
                    if unlink_ipa(root, row):
                        result['removed'].append(row['path'])
                    else:
                        result['skipped_changed'].append(row['path'])
                    reporter(result)
            result.setdefault('status', 'completed' if apply else 'dry-run')
    except (OSError, ValueError, KeyError, TypeError, RuntimeError,
            zipfile.BadZipFile, plistlib.InvalidFileException, subprocess.SubprocessError) as error:
        result.update({'status': 'error', 'phase': phase, 'error': str(error)})
    after = shutil.disk_usage(disk_root).free
    result.update({'free_bytes_after': after, 'free_space_increase_bytes': after - before})
    return result


def save_report(result):
    folder = REPO / 'build/maintenance/app-export-cleanup'
    if folder.resolve() != folder:
        raise ValueError('Cleanup report directory must not follow links')
    folder.mkdir(parents=True, exist_ok=True)
    descriptor, name = tempfile.mkstemp(prefix='report-', suffix='.json', dir=folder)
    try:
        with os.fdopen(descriptor, 'w') as handle:
            json.dump(result, handle, indent=2)
            handle.write('\n')
        os.replace(name, folder / 'last-run.json')
    finally:
        if os.path.exists(name):
            os.unlink(name)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--apply', action='store_true', help='Remove eligible older IPA exports')
    args = parser.parse_args()
    result = {'removed': []}
    try:
        with cache_cleanup.cleanup_lock():
            result = cleanup(REPO / 'build/releases/ios', apply=args.apply,
                             reporter=save_report if args.apply else lambda result: None)
            if args.apply:
                save_report(result)
    except BlockingIOError:
        result = {'status': 'skipped_already_running', 'removed': []}
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError) as error:
        result.update({'status': 'error', 'error': str(error)})
    print(json.dumps(result, indent=2))
    return 1 if result['status'] == 'error' else 0


if __name__ == '__main__':
    sys.exit(main())
