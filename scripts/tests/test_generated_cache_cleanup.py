import importlib.util
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time
import unittest
from unittest.mock import patch


spec = importlib.util.spec_from_file_location(
    'generated_cache_cleanup', Path(__file__).resolve().parents[1] / 'cleanup-generated-caches.py')
cleaner = importlib.util.module_from_spec(spec)
sys.modules[spec.name] = cleaner
spec.loader.exec_module(cleaner)
IDLE = {'processes': [], 'handles': []}


def process(command, args=None, pid=123):
    return {'processes': [{'pid': pid, 'command': command, 'args': args or command}], 'handles': []}


class GeneratedCacheCleanupTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name).resolve()
        self.home, self.repo, self.temporary = [self.root / name for name in ['home', 'repo', 'tmp']]
        for p in [self.home, self.repo, self.temporary]:
            p.mkdir()
        # All actual birth/metadata times are old relative to this fixture clock.
        self.now = time.time() + 7 * 86400

    def cache(self, path):
        path.mkdir(parents=True, exist_ok=True)
        (path / 'generated.bin').write_bytes(b'generated output')
        return path

    def checkout(self, name='flixie-old', relative='node_modules', folder=''):
        base = self.temporary / name / folder
        base.mkdir(parents=True, exist_ok=True)
        if relative == 'node_modules':
            for name in ['package.json', 'package-lock.json']:
                (base / name).write_text('{}')
        else:
            for name in ['pubspec.yaml', 'pubspec.lock', 'ios/Podfile', 'ios/Podfile.lock']:
                p = base / name
                p.parent.mkdir(parents=True, exist_ok=True)
                p.write_text('fixture')
        return base, self.cache(base / relative)

    def run_cleanup(self, apply=True, activity_reader=lambda: IDLE, **kwargs):
        return cleaner.cleanup(self.home, self.repo, self.temporary, apply, self.now,
                               activity_reader=activity_reader, **kwargs)

    def test_apply_removes_old_generated_data_but_preserves_sources_releases_and_devices(self):
        caches = [self.cache(self.home / '.gradle/caches/8.14.3/transforms'),
                  self.cache(self.home / 'Library/Developer/Xcode/DerivedData/ModuleCache.noindex'),
                  self.cache(self.repo / 'build/ios_integ')]
        base, modules = self.checkout()
        caches.append(modules)
        preserved = [base / 'src/index.ts', self.repo / 'lib/main.dart',
                     self.repo / 'build/releases/ios/2.0.1-123/source.tar.gz',
                     self.repo / 'build/releases/ios/2.0.1-123/dSYMs.zip',
                     self.repo / 'build/releases/ios/2.0.1-123/Flixie.ipa',
                     self.repo / 'build/store-screenshots/phone.png',
                     self.home / 'Library/Developer/Xcode/Archives/release.xcarchive/Info.plist',
                     self.home / 'Library/Developer/CoreSimulator/Devices/device/data',
                     self.home / '.android/avd/device.avd/userdata.img',
                     self.home / 'Music/song.m4a']
        for p in preserved:
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text('preserve exactly')
        result = self.run_cleanup()
        self.assertEqual(set(result['removed']), set(map(str, caches)))
        self.assertTrue(base.is_dir())
        for p in preserved:
            self.assertEqual(p.read_text(), 'preserve exactly')
        self.assertEqual((base / 'package-lock.json').read_text(), '{}')

    def test_dry_run_deletes_nothing(self):
        base, cache = self.checkout()
        result = self.run_cleanup(apply=False)
        self.assertEqual(result['removed'], [])
        self.assertEqual(result['planned'][0]['path'], str(cache))
        self.assertTrue(cache.is_dir())

    def test_recent_nested_file_preserves_entire_cache(self):
        path = self.cache(self.home / '.npm/_cacache')
        child = path / 'nested/recent'
        child.parent.mkdir()
        child.write_text('recent')
        os.utime(child, (self.now, self.now))
        self.assertEqual(self.run_cleanup()['removed'], [])
        self.assertTrue(path.exists())

    def test_recent_creation_or_metadata_change_preserves_backdated_files(self):
        path = self.cache(self.home / '.npm/_cacache')
        for p in [path / 'generated.bin', path]:
            os.utime(p, (time.time() - 7 * 86400,) * 2)
        self.now = time.time()
        self.assertEqual(self.run_cleanup()['removed'], [])
        self.assertTrue(path.exists())

    def test_active_node_checkout_preserved_and_inactive_checkout_cleaned(self):
        active, active_cache = self.checkout('flixie-active')
        inactive, inactive_cache = self.checkout('flixie-inactive')
        state = {'processes': [{'pid': 42, 'command': 'node', 'args': 'node server.js'}],
                 'handles': [(42, str(active))]}
        result = self.run_cleanup(activity_reader=lambda: state)
        self.assertEqual(result['removed'], [str(inactive_cache)])
        self.assertTrue(active_cache.exists())
        self.assertTrue((inactive / 'package.json').exists())

    def test_project_in_process_arguments_preserves_dependencies(self):
        base, cache = self.checkout()
        self.run_cleanup(activity_reader=lambda: process('node', 'node ' + str(base / 'src/server.js')))
        self.assertTrue(cache.exists())

    def test_recent_source_edit_protects_checkout_between_commands(self):
        base, cache = self.checkout()
        source = base / 'src/index.ts'
        source.parent.mkdir()
        source.write_text('recent source change')
        os.utime(source, (self.now, self.now))
        self.assertEqual(self.run_cleanup()['removed'], [])
        self.assertTrue(cache.exists())

    def test_open_file_preserves_fixed_cache(self):
        cache = self.cache(self.home / '.npm/_cacache')
        state = {'processes': [], 'handles': [(4, str(cache / 'generated.bin'))]}
        self.assertEqual(self.run_cleanup(activity_reader=lambda: state)['removed'], [])

    def test_flutter_test_keeps_dart_native_and_android_caches(self):
        caches = [self.cache(self.home / '.dartServer/.analysis-driver'),
                  self.cache(self.home / '.gradle/caches/8.14.3/transforms'),
                  self.cache(self.repo / 'build/ios/iphonesimulator')]
        self.run_cleanup(activity_reader=lambda: process('dartvm', 'dart flutter_tools.snapshot test --coverage'))
        self.assertTrue(all(p.exists() for p in caches))

    def test_language_server_keeps_analysis_and_temporary_dart_caches(self):
        analysis = self.cache(self.home / '.dartServer/.analysis-driver')
        base, dart = self.checkout(relative='.dart_tool')
        self.run_cleanup(activity_reader=lambda: process('dart', 'dart language-server --protocol lsp'))
        self.assertTrue(analysis.exists())
        self.assertTrue(dart.exists())

    def test_native_compiler_and_pod_install_keep_native_caches(self):
        for command, args in [('clang', 'clang source.c'), ('ruby', 'ruby /bin/pod install')]:
            with self.subTest(command=command):
                cache = self.cache(self.repo / 'build/ios_integ')
                self.run_cleanup(activity_reader=lambda: process(command, args))
                self.assertTrue(cache.exists())

    def test_read_only_version_query_does_not_protect_unused_module_cache(self):
        cache = self.cache(self.home / 'Library/Developer/Xcode/DerivedData/ModuleCache.noindex')
        result = self.run_cleanup(activity_reader=lambda: process('actool', '/tool/actool --version --output-format xml1'))
        self.assertIn(str(cache), result['removed'])

    def test_gradle_daemon_is_preserved_and_its_transforms_skipped(self):
        cache = self.cache(self.home / '.gradle/caches/8.14.3/transforms')
        self.run_cleanup(activity_reader=lambda: process('java', 'java GradleDaemon 8.14.3'))
        self.assertTrue(cache.exists())

    def test_npm_install_preserves_package_cache_and_temporary_modules(self):
        download = self.cache(self.home / '.npm/_cacache')
        base, modules = self.checkout()
        self.run_cleanup(activity_reader=lambda: process('npm', 'npm ci'))
        self.assertTrue(download.exists())
        self.assertTrue(modules.exists())

    def test_npm_cli_running_as_node_preserves_dependencies(self):
        base, cache = self.checkout()
        self.run_cleanup(activity_reader=lambda: process('node', 'node /tools/npm-cli.js ci'))
        self.assertTrue(cache.exists())

    def test_activity_starting_before_deletion_is_skipped(self):
        base, cache = self.checkout()
        calls = iter([IDLE, {'processes': [], 'handles': [(55, str(base))]}])
        result = self.run_cleanup(activity_reader=lambda: next(calls))
        self.assertEqual(result['removed'], [])
        self.assertTrue(cache.exists())

    def test_changed_child_after_inventory_is_not_deleted(self):
        base, cache = self.checkout()
        count = 0

        def reader():
            nonlocal count
            count += 1
            if count == 2:
                (cache / 'generated.bin').write_bytes(b'new build output')
            return IDLE

        self.assertEqual(self.run_cleanup(activity_reader=reader)['removed'], [])
        self.assertEqual((cache / 'generated.bin').read_bytes(), b'new build output')

    def test_manifest_changed_after_inventory_is_not_deleted(self):
        base, cache = self.checkout()
        count = 0

        def reader():
            nonlocal count
            count += 1
            if count == 2:
                (base / 'package-lock.json').write_text('{"updated":true}')
            return IDLE

        self.assertEqual(self.run_cleanup(activity_reader=reader)['removed'], [])
        self.assertTrue(cache.exists())

    def test_unavailable_inspection_stops_without_deleting(self):
        base, cache = self.checkout()
        with self.assertRaises(PermissionError):
            self.run_cleanup(activity_reader=lambda: (_ for _ in ()).throw(PermissionError('denied')))
        self.assertTrue(cache.exists())

    def test_missing_manifest_or_lockfile_preserves_dependencies(self):
        base, cache = self.checkout()
        (base / 'package-lock.json').unlink()
        self.assertEqual(self.run_cleanup()['removed'], [])
        self.assertTrue(cache.exists())

    def test_tracked_dependencies_are_never_deleted(self):
        base, cache = self.checkout()
        subprocess.run(['git', 'init', '-q', str(base)], check=True)
        subprocess.run(['git', '-C', str(base), 'add', 'node_modules/generated.bin'], check=True)
        self.assertEqual(self.run_cleanup()['removed'], [])
        self.assertTrue(cache.exists())

    def test_unrecognized_and_deeper_source_layouts_are_preserved(self):
        for name, folder in [('unrelated', ''), ('flixie-old', 'personal/candidate')]:
            base, cache = self.checkout(name, folder=folder)
            self.assertEqual(self.run_cleanup()['removed'], [])
            self.assertTrue(cache.exists())

    def test_supported_candidate_and_website_layouts_are_cleaned(self):
        for index, folder in enumerate(['candidate', 'candidate221', 'flixie']):
            base, cache = self.checkout('flixie-layout-' + str(index), folder=folder)
            self.assertIn(str(cache), self.run_cleanup()['removed'])
            self.assertTrue(base.exists())

    def test_linked_target_and_linked_ancestor_preserve_external_files(self):
        outside = self.cache(self.root / 'outside')
        base, cache = self.checkout()
        shutil = cleaner.shutil
        shutil.rmtree(cache)
        cache.symlink_to(outside, target_is_directory=True)
        self.assertEqual(self.run_cleanup()['removed'], [])
        self.assertTrue((outside / 'generated.bin').exists())
        (self.home / '.npm').symlink_to(self.root, target_is_directory=True)
        self.cache(self.root / '_cacache')
        self.assertEqual(self.run_cleanup()['removed'], [])

    def test_internal_link_does_not_delete_external_file(self):
        cache = self.cache(self.home / '.npm/_cacache')
        outside = self.root / 'personal'
        outside.write_text('keep')
        (cache / 'link').symlink_to(outside)
        self.assertIn(str(cache), self.run_cleanup()['removed'])
        self.assertEqual(outside.read_text(), 'keep')

    def test_release_backup_inside_cache_protects_entire_directory(self):
        for name in ['saved.ipa', 'source.tar.gz', 'dSYMs.zip', 'saved.xcarchive']:
            with self.subTest(name=name):
                cache = self.cache(self.repo / 'build/ios_integ')
                (cache / name).write_text('release backup')
                self.assertEqual(self.run_cleanup()['removed'], [])
                self.assertEqual((cache / name).read_text(), 'release backup')
                (cache / name).unlink()

    def test_report_keeps_only_last_run_and_never_follows_report_symlinks(self):
        cleaner.save_report(self.repo, {'run': 1})
        cleaner.save_report(self.repo, {'run': 2})
        report = self.repo / 'build/maintenance/generated-cache-cleanup'
        self.assertEqual([p.name for p in report.iterdir()], ['last-run.json'])
        self.assertIn('2', (report / 'last-run.json').read_text())
        cleaner.shutil.rmtree(report)
        report.symlink_to(self.root / 'outside', target_is_directory=True)
        with self.assertRaises((RuntimeError, OSError)):
            cleaner.save_report(self.repo, {'run': 3})

    def test_interrupted_deletion_keeps_pending_report_and_stops_next_apply(self):
        cache = self.cache(self.home / '.npm/_cacache')
        with patch.object(cleaner.shutil, 'rmtree', side_effect=OSError('interrupted')):
            with self.assertRaises(OSError):
                self.run_cleanup(report_writer=lambda result: cleaner.save_report(self.repo, result))
        with self.assertRaisesRegex(RuntimeError, 'interrupted cache removal'):
            cleaner.check_previous_run(self.repo)
        self.assertFalse(cache.exists())
        self.assertEqual(len(list(cache.parent.glob('.*.codex-generated-cache-*'))), 1)

    def test_new_cache_created_at_original_path_survives_detached_deletion(self):
        cache = self.cache(self.home / '.npm/_cacache')
        original = cleaner.shutil.rmtree

        def recreate_then_remove(stage):
            cache.mkdir()
            (cache / 'new-output').write_text('new build')
            original(stage)

        with patch.object(cleaner.shutil, 'rmtree', side_effect=recreate_then_remove):
            self.run_cleanup()
        self.assertEqual((cache / 'new-output').read_text(), 'new build')

    def test_process_and_open_file_inspection_fail_closed(self):
        for failure in [PermissionError('denied'), subprocess.CalledProcessError(1, 'lsof')]:
            with self.subTest(failure=failure), patch.object(cleaner.subprocess, 'run', side_effect=failure):
                with self.assertRaises((PermissionError, subprocess.CalledProcessError)):
                    cleaner.activity()

    def test_empty_or_failed_open_file_inventory_is_refused(self):
        ps = subprocess.CompletedProcess([], 0, '1 node node server.js\n')
        for returncode, output in [(0, ''), (1, 'p1\nn/path\n')]:
            with patch.object(cleaner.subprocess, 'run', side_effect=[
                    ps, subprocess.CompletedProcess([], returncode, output)]):
                with self.assertRaises(RuntimeError):
                    cleaner.activity()


if __name__ == '__main__':
    unittest.main()
