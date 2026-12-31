import importlib.util
import os
from pathlib import Path
import plistlib
import subprocess
import tempfile
import time
import unittest
from unittest.mock import Mock, patch


spec = importlib.util.spec_from_file_location(
    'build_cache_cleanup', Path(__file__).resolve().parents[1] / 'cleanup-build-caches.py'
)
cleaner = importlib.util.module_from_spec(spec)
spec.loader.exec_module(cleaner)


class BuildCacheCleanupTest(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name).resolve() / 'DerivedData'
        self.root.mkdir()
        # A fixture clock that can age real creation/metadata-change times too.
        self.now = time.time() + 7 * 86400

    def cache(self, name, age_hours=72, workspace=None):
        path = self.root / ('Runner-' + name)
        (path / 'Build').mkdir(parents=True)
        (path / 'Build/object.o').write_text('regenerable build output')
        workspace = workspace or '/tmp/flixie-testflight-%s/ios/Runner.xcworkspace' % name
        (path / 'info.plist').write_bytes(plistlib.dumps({'WorkspacePath': workspace}))
        self.age(path, age_hours)
        return path

    def age(self, path, hours):
        stamp = self.now - hours * 3600
        for parent, directories, files in os.walk(path):
            for name in directories + files:
                os.utime(Path(parent) / name, (stamp, stamp), follow_symlinks=False)
        os.utime(path, (stamp, stamp))

    def candidates(self):
        oldest = self.cache('oldest', 96)
        self.cache('previous', 72)
        self.cache('latest', 48)
        return oldest

    def run_cleanup(self, apply=False, process_reader=lambda: []):
        return cleaner.cleanup(self.root, apply=apply, now=self.now,
                               process_reader=process_reader)

    def test_apply_removes_old_generated_cache_and_preserves_latest_two_and_projects(self):
        oldest = self.candidates()
        main = self.cache('main', workspace='/Users/example/flixie-app/ios/Runner.xcworkspace')
        archives = self.root.parent / 'Archives'
        archives.mkdir()
        (archives / 'release.ipa').write_text('preserve')
        result = self.run_cleanup(apply=True)
        self.assertEqual(result['removed'], [str(oldest)])
        self.assertFalse(oldest.exists())
        for path in [main, self.root / 'Runner-previous', self.root / 'Runner-latest',
                     archives / 'release.ipa']:
            self.assertTrue(path.exists(), str(path))

    def test_dry_run_plans_without_deleting(self):
        oldest = self.candidates()
        result = self.run_cleanup()
        self.assertEqual([row['path'] for row in result['planned']], [str(oldest)])
        self.assertEqual(result['removed'], [])
        self.assertTrue(oldest.exists())

    def test_new_temporary_layouts_expire_old_caches_and_keep_two_newest_globally(self):
        legacy = self.cache('legacy', 96)
        direct = self.cache('direct', 88, '/tmp/flixie-signup-native-213/ios/Runner.xcworkspace')
        candidate = self.cache('candidate', 72, '/tmp/flixie-82-testflight-7ac9491/candidate/ios/Runner.xcworkspace')
        numbered = self.cache('numbered', 48, '/tmp/flixie-episode-catch-up-20261222/candidate221/ios/Runner.xcworkspace')
        previous = self.cache('previous', 36, '/tmp/flixie-internal-20261223-qb1nmpVY/candidate/ios/Runner.xcworkspace')
        latest = self.cache('latest', 30, '/private/tmp/flixie-internal-main-20261223-CYbsxpzJ/candidate/ios/Runner.xcworkspace')
        main = self.cache('main', 200, '/Users/example/flixie-app/ios/Runner.xcworkspace')
        result = self.run_cleanup(apply=True)
        self.assertEqual(set(result['removed']), {str(path) for path in [legacy, direct, candidate, numbered]})
        for path in [previous, latest, main]:
            self.assertTrue(path.exists(), str(path))

    def test_recent_file_in_candidate_layout_preserves_that_cache(self):
        old = self.cache('old', 96, '/tmp/flixie-home-refresh-217-aad89caf/candidate/ios/Runner.xcworkspace')
        self.cache('previous', 72)
        self.cache('latest', 48)
        os.utime(old / 'Build/object.o', (self.now, self.now))
        result = self.run_cleanup(apply=True)
        self.assertNotIn(str(old), result['removed'])
        self.assertTrue(old.exists())

    def test_unrelated_or_deeply_nested_temporary_workspaces_are_preserved(self):
        workspaces = [
            '/tmp/unrelated/candidate/ios/Runner.xcworkspace',
            '/tmp/flixie-project/personal/candidate/ios/Runner.xcworkspace',
            '/tmp/flixie-project/candidate/../ios/Runner.xcworkspace',
            '/Users/example/flixie-project/candidate/ios/Runner.xcworkspace',
        ]
        for index, workspace in enumerate(workspaces):
            with self.subTest(workspace=workspace):
                path = self.cache(chr(ord('a') + index), 100, workspace)
                self.assertIsNone(cleaner.scan_cache(self.root, path))
                self.assertTrue(path.exists())

    def test_caches_younger_than_twenty_four_hours_are_kept_even_outside_latest_two(self):
        for name, hours in [('a', 3), ('b', 2), ('c', 1)]:
            self.cache(name, hours)
        self.assertEqual(self.run_cleanup(apply=True)['removed'], [])

    def test_recent_child_file_protects_older_cache(self):
        oldest = self.candidates()
        os.utime(oldest / 'Build/object.o', (self.now, self.now))
        result = self.run_cleanup(apply=True)
        self.assertTrue(oldest.exists())
        self.assertNotIn(str(oldest), result['removed'])

    def test_symlinked_cache_and_plist_are_ignored(self):
        target = self.cache('target')
        (self.root / 'Runner-link').symlink_to(target, target_is_directory=True)
        linked_info = self.cache('linkedinfo')
        (linked_info / 'info.plist').unlink()
        (linked_info / 'info.plist').symlink_to(target / 'info.plist')
        self.assertIsNone(cleaner.scan_cache(self.root, self.root / 'Runner-link'))
        self.assertIsNone(cleaner.scan_cache(self.root, linked_info))

    def test_symlink_inside_removed_cache_cannot_delete_external_file(self):
        oldest = self.candidates()
        outside = self.root.parent / 'personal-file'
        outside.write_text('preserve')
        (oldest / 'Build/link').symlink_to(outside)
        self.age(oldest, 96)
        self.run_cleanup(apply=True)
        self.assertFalse(oldest.exists())
        self.assertEqual(outside.read_text(), 'preserve')

    def test_unrecognized_workspace_and_invalid_plist_are_preserved(self):
        invalid = self.cache('invalid')
        (invalid / 'info.plist').write_bytes(b'not a plist')
        unrelated = self.cache('other', workspace='/tmp/unrelated/ios/Runner.xcworkspace')
        self.assertIsNone(cleaner.scan_cache(self.root, invalid))
        self.assertIsNone(cleaner.scan_cache(self.root, unrelated))

    def test_non_dictionary_plist_is_preserved(self):
        invalid = self.cache('invalid')
        (invalid / 'info.plist').write_bytes(plistlib.dumps(['unexpected metadata']))
        self.assertIsNone(cleaner.scan_cache(self.root, invalid))

    def test_overlapping_cleanup_cannot_acquire_lock(self):
        with cleaner.cleanup_lock():
            with self.assertRaises(BlockingIOError):
                with cleaner.cleanup_lock():
                    self.fail('Second cleanup acquired the lock')

    def test_active_build_skips_everything(self):
        oldest = self.candidates()
        result = self.run_cleanup(apply=True, process_reader=lambda: [{'pid': 1}])
        self.assertEqual(result['status'], 'skipped_active_build')
        self.assertTrue(oldest.exists())

    def test_build_starting_after_inventory_stops_deletion(self):
        oldest = self.candidates()
        result = self.run_cleanup(apply=True, process_reader=Mock(side_effect=[[], [{'pid': 1}]]))
        self.assertEqual(result['status'], 'skipped_active_build')
        self.assertTrue(oldest.exists())

    def test_cache_changed_after_inventory_is_preserved(self):
        oldest = self.candidates()
        original = cleaner.scan_cache
        calls = []

        def scan(root, path):
            if path == oldest:
                calls.append(path)
                if len(calls) == 2:
                    (path / 'Build/object.o').write_text('new build activity')
            return original(root, path)

        with patch.object(cleaner, 'scan_cache', side_effect=scan):
            result = self.run_cleanup(apply=True)
        self.assertEqual(result['skipped_changed'], [str(oldest)])
        self.assertTrue(oldest.exists())

    def test_symlinked_derived_data_root_is_refused(self):
        link = self.root.parent / 'linked-root'
        link.symlink_to(self.root, target_is_directory=True)
        with self.assertRaisesRegex(RuntimeError, 'not a link'):
            cleaner.plan_cleanup(link, self.now)

    def test_unavailable_process_inspection_fails_closed(self):
        oldest = self.candidates()
        with patch.object(cleaner.subprocess, 'run', side_effect=PermissionError('denied')):
            with self.assertRaises(PermissionError):
                cleaner.cleanup(self.root, apply=True, now=self.now)
        self.assertTrue(oldest.exists())

    def test_process_detection_ignores_idle_analyzer_and_reports_no_command_arguments(self):
        processes = '1 xcodebuild /tool/xcodebuild archive secret\n2 dart dart language-server\n3 dart dart flutter_tools.snapshot run -d device\n'
        with patch.object(cleaner.subprocess, 'run', return_value=subprocess.CompletedProcess([], 0, processes)):
            self.assertEqual(cleaner.active_builds(), [
                {'pid': 1, 'command': 'xcodebuild'}, {'pid': 3, 'command': 'dart'},
            ])

    def test_read_only_xcode_queries_do_not_block_but_real_compilation_does(self):
        catalog = Path(cleaner.__file__).resolve().parents[1] / 'ios/Runner/Assets.xcassets'
        processes = ('1 actool /tool/actool --version --output-format xml1\n'
                     '2 ibtool /tool/ibtool --version --output-format xml1\n'
                     '3 actool /tool/actool --print-asset-tag-combinations --output-format xml1 ' + str(catalog) + '\n'
                     '4 actool /tool/actool --compile /tmp/output /tmp/assets\n'
                     '5 swift-frontend /tool/swift-frontend -c source.swift\n')
        with patch.object(cleaner.subprocess, 'run', return_value=subprocess.CompletedProcess([], 0, processes)):
            self.assertEqual(cleaner.active_builds(), [
                {'pid': 4, 'command': 'actool'}, {'pid': 5, 'command': 'swift-frontend'}])

    def test_unknown_asset_query_and_malformed_arguments_still_block(self):
        self.assertFalse(cleaner.read_only_xcode_query('actool',
            '/tool/actool --print-asset-tag-combinations --output-format xml1 /tmp/assets'))
        self.assertFalse(cleaner.read_only_xcode_query('actool', '/tool/actool "unfinished'))

    def test_recently_created_cache_with_old_mtimes_is_preserved(self):
        oldest = self.candidates()
        actual_now = time.time()
        for parent, dirs, files in os.walk(oldest):
            for name in dirs + files:
                os.utime(Path(parent) / name, (actual_now - 96 * 3600,) * 2)
            os.utime(parent, (actual_now - 96 * 3600,) * 2)
        result = cleaner.cleanup(self.root, apply=True, now=actual_now, process_reader=lambda: [])
        self.assertTrue(oldest.exists())
        self.assertNotIn(str(oldest), result['removed'])


if __name__ == '__main__':
    unittest.main()
