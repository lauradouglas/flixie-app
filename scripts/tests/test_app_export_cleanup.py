import datetime
import importlib.util
import os
from pathlib import Path
import plistlib
import tempfile
import time
import unittest
from unittest.mock import Mock, patch
import zipfile


spec = importlib.util.spec_from_file_location(
    'app_export_cleanup', Path(__file__).resolve().parents[1] / 'cleanup-app-exports.py'
)
cleaner = importlib.util.module_from_spec(spec)
spec.loader.exec_module(cleaner)


class AppExportCleanupTest(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name).resolve() / 'ios'
        self.root.mkdir()
        # A future fixture clock makes real creation/ctime values old too.
        # No production clock or account is modified.
        self.now = time.time() + 72 * 3600
        self.paths = {}
        for build in range(101, 109):
            folder = self.root / ('2.0.1-%s' % build)
            folder.mkdir()
            path = folder / ('Flixie-2.0.1-%s.ipa' % build)
            self.write_ipa(path, '2.0.1', build)
            os.utime(path, (self.now - 48 * 3600, self.now - 48 * 3600))
            self.paths[build] = path
        self.apple = {'app_id': cleaner.APP_ID, 'bundle_id': cleaner.BUNDLE_ID,
                      'complete': True, 'checked_at': self.date(self.now - 60),
                      'versions': [{'version': '2.0.1', 'build': '102', 'state': 'READY_FOR_SALE'}],
                      'builds': [{'version': '2.0.1', 'build': str(build), 'platform': 'IOS',
                                  'state': 'VALID', 'uploaded_at': self.date(self.now - 48 * 3600)}
                                 for build in self.paths]}

    def date(self, value):
        return datetime.datetime.fromtimestamp(value, datetime.timezone.utc).isoformat()

    def write_ipa(self, path, version, build, bundle=cleaner.BUNDLE_ID):
        with zipfile.ZipFile(path, 'w') as archive:
            archive.writestr('Payload/Runner.app/Info.plist', plistlib.dumps({
                'CFBundleIdentifier': bundle, 'CFBundleShortVersionString': version,
                'CFBundleVersion': str(build),
            }))

    def run_cleanup(self, apply=False, process_reader=lambda: [], inventory_loader=None, reporter=lambda result: None):
        return cleaner.cleanup(self.root, apply=apply, now=self.now,
                               inventory_loader=inventory_loader or (lambda: self.apple),
                               process_reader=process_reader, reporter=reporter)

    def assert_error_preserves_exports(self):
        result = self.run_cleanup(apply=True)
        self.assertEqual(result['status'], 'error')
        self.assertEqual(result['removed'], [])
        self.assertTrue(all(path.exists() for path in self.paths.values()))

    def test_apply_removes_only_old_verified_exports_and_preserves_release_backups(self):
        backups = []
        for name in ['dSYMs.zip', 'source.tar.gz', 'manifest.json', 'screenshot.png']:
            path = self.paths[101].parent / name
            path.write_bytes(b'preserve')
            backups.append(path)
        archive = self.root.parent / 'Archives/Runner.xcarchive'
        archive.mkdir(parents=True)
        (archive / 'binary').write_bytes(b'preserve')
        result = self.run_cleanup(apply=True)
        self.assertEqual(result['status'], 'completed')
        self.assertEqual({Path(path).parent.name for path in result['removed']},
                         {'2.0.1-101', '2.0.1-103', '2.0.1-104', '2.0.1-105'})
        for build in [102, 106, 107, 108]:
            self.assertTrue(self.paths[build].exists())
        for path in backups + [archive / 'binary']:
            self.assertEqual(path.read_bytes(), b'preserve')

    def test_dry_run_lists_candidates_without_deleting(self):
        result = self.run_cleanup()
        self.assertEqual(len(result['planned']), 4)
        self.assertEqual(result['removed'], [])
        self.assertTrue(all(path.exists() for path in self.paths.values()))

    def test_submitted_and_historical_store_builds_are_preserved(self):
        for build, state in [(101, 'WAITING_FOR_REVIEW'), (103, 'REPLACED_WITH_NEW_VERSION'),
                             (104, 'REJECTED'), (105, 'PENDING_DEVELOPER_RELEASE')]:
            self.apple['versions'].append({'version': '2.0.1', 'build': str(build), 'state': state})
        self.assertEqual(self.run_cleanup(apply=True)['removed'], [])

    def test_unresolved_store_build_preserves_entire_marketing_version(self):
        self.apple['versions'][0]['build'] = None
        self.assertEqual(self.run_cleanup(apply=True)['removed'], [])

    def test_recently_modified_export_is_preserved(self):
        os.utime(self.paths[101], (self.now - 60, self.now - 60))
        self.assertNotIn(str(self.paths[101]), self.run_cleanup(apply=True)['removed'])

    def test_new_copy_with_old_mtime_is_preserved_by_creation_or_ctime(self):
        self.now = time.time()
        self.apple['checked_at'] = self.date(self.now - 60)
        for row in self.apple['builds']:
            row['uploaded_at'] = self.date(self.now - 48 * 3600)
        os.utime(self.paths[101], (self.now - 48 * 3600, self.now - 48 * 3600))
        result = self.run_cleanup(apply=True)
        self.assertTrue(self.paths[101].exists())
        retained = next(row for row in result['retained'] if row['path'] == str(self.paths[101]))
        self.assertIn('within 24 hours', retained['reason'])

    def test_recent_apple_upload_is_preserved(self):
        self.apple['builds'][0]['uploaded_at'] = self.date(self.now - 60)
        self.assertNotIn(str(self.paths[101]), self.run_cleanup(apply=True)['removed'])

    def test_missing_and_invalid_uploads_are_preserved(self):
        self.apple['builds'] = [row for row in self.apple['builds'] if row['build'] != '101']
        self.apple['builds'][1]['state'] = 'INVALID'
        result = self.run_cleanup(apply=True)
        for build in [101, 103]:
            self.assertNotIn(str(self.paths[build]), result['removed'])
            self.assertTrue(self.paths[build].exists())

    def test_same_build_number_for_other_marketing_version_is_preserved(self):
        self.apple['builds'][0]['version'] = '2.0.2'
        self.assertNotIn(str(self.paths[101]), self.run_cleanup(apply=True)['removed'])

    def test_wrong_platform_upload_is_preserved(self):
        self.apple['builds'][0]['platform'] = 'MAC_OS'
        self.assertNotIn(str(self.paths[101]), self.run_cleanup(apply=True)['removed'])

    def test_normalized_store_version_protects_equivalent_local_version(self):
        old = self.paths[101]
        folder = self.root / '2.0.0-101'
        old.parent.rename(folder)
        path = folder / old.name
        self.write_ipa(path, '2.0.0', 101)
        self.apple['versions'].append({'version': '2.0', 'build': '101', 'state': 'READY_FOR_SALE'})
        self.assertNotIn(str(path), self.run_cleanup(apply=True)['removed'])
        self.assertTrue(path.exists())

    def test_wrong_embedded_bundle_identifier_is_preserved(self):
        self.write_ipa(self.paths[101], '2.0.1', 101, bundle='unrelated.app')
        self.assertNotIn(str(self.paths[101]), self.run_cleanup(apply=True)['removed'])

    def test_wrong_embedded_build_number_is_preserved(self):
        self.write_ipa(self.paths[101], '2.0.1', 999)
        self.assertNotIn(str(self.paths[101]), self.run_cleanup(apply=True)['removed'])

    def test_wrong_embedded_marketing_version_is_preserved(self):
        self.write_ipa(self.paths[101], '2.0.2', 101)
        self.assertNotIn(str(self.paths[101]), self.run_cleanup(apply=True)['removed'])

    def test_corrupt_ipa_is_preserved(self):
        self.paths[101].write_bytes(b'not an IPA')
        self.assertNotIn(str(self.paths[101]), self.run_cleanup(apply=True)['removed'])

    def test_incomplete_inventory_stops_all_deletions(self):
        self.apple['complete'] = False
        self.assert_error_preserves_exports()

    def test_empty_store_version_list_stops_all_deletions(self):
        self.apple['versions'] = []
        self.assert_error_preserves_exports()

    def test_stale_inventory_stops_all_deletions(self):
        self.apple['checked_at'] = self.date(self.now - cleaner.MAX_INVENTORY_AGE - 1)
        self.assert_error_preserves_exports()

    def test_future_inventory_stops_all_deletions(self):
        self.apple['checked_at'] = self.date(self.now + 60)
        self.assert_error_preserves_exports()

    def test_wrong_apple_app_stops_all_deletions(self):
        self.apple['app_id'] = 'other'
        self.assert_error_preserves_exports()

    def test_conflicting_upload_records_stop_all_deletions(self):
        self.apple['builds'].append({**self.apple['builds'][0], 'state': 'INVALID'})
        self.assert_error_preserves_exports()

    def test_missing_upload_timestamp_stops_all_deletions(self):
        self.apple['builds'][0].pop('uploaded_at')
        self.assert_error_preserves_exports()

    def test_timezone_less_timestamp_stops_all_deletions(self):
        self.apple['checked_at'] = '2026-12-22T09:00:00'
        self.assert_error_preserves_exports()

    def test_inventory_expiring_before_deletion_preserves_exports(self):
        with patch.object(cleaner.time, 'time', side_effect=[self.now, self.now + cleaner.MAX_INVENTORY_AGE]):
            result = cleaner.cleanup(self.root, apply=True, inventory_loader=lambda: self.apple,
                                     process_reader=lambda: [])
        self.assertEqual(result['status'], 'error')
        self.assertEqual(result['removed'], [])
        self.assertTrue(all(path.exists() for path in self.paths.values()))

    def test_offline_apple_lookup_stops_all_deletions(self):
        result = self.run_cleanup(apply=True, inventory_loader=Mock(side_effect=RuntimeError('offline')))
        self.assertEqual(result['status'], 'error')
        self.assertEqual(result['phase'], 'apple_lookup')
        self.assertEqual(result['removed'], [])

    def test_active_build_skips_without_calling_apple(self):
        loader = Mock()
        result = self.run_cleanup(apply=True, process_reader=lambda: [{'pid': 1}], inventory_loader=loader)
        self.assertEqual(result['status'], 'skipped_active_build')
        self.assertEqual(result['removed'], [])
        loader.assert_not_called()

    def test_process_inspection_failure_stops_before_calling_apple(self):
        loader = Mock()
        result = self.run_cleanup(apply=True, process_reader=Mock(side_effect=PermissionError('denied')),
                                  inventory_loader=loader)
        self.assertEqual(result['status'], 'error')
        self.assertEqual(result['removed'], [])
        loader.assert_not_called()

    def test_build_starting_after_plan_stops_deletion(self):
        result = self.run_cleanup(apply=True, process_reader=Mock(side_effect=[[], [{'pid': 1}]]))
        self.assertEqual(result['status'], 'skipped_active_build')
        self.assertEqual(result['removed'], [])

    def test_build_starting_between_deletions_preserves_remaining_files(self):
        result = self.run_cleanup(apply=True, process_reader=Mock(side_effect=[[], [], [{'pid': 1}]]))
        self.assertEqual(result['status'], 'skipped_active_build')
        self.assertEqual(len(result['removed']), 1)
        self.assertTrue(self.paths[103].exists())

    def test_file_changed_after_planning_is_preserved(self):
        unlink = cleaner.unlink_ipa

        def change(root, row):
            if row['path'] == str(self.paths[101]):
                self.paths[101].write_bytes(b'new activity')
            return unlink(root, row)

        with patch.object(cleaner, 'unlink_ipa', side_effect=change):
            result = self.run_cleanup(apply=True)
        self.assertIn(str(self.paths[101]), result['skipped_changed'])
        self.assertEqual(self.paths[101].read_bytes(), b'new activity')

    def test_symlinked_ipa_does_not_delete_its_target(self):
        outside = self.root.parent / 'outside.ipa'
        outside.write_bytes(b'preserve')
        self.paths[101].unlink()
        self.paths[101].symlink_to(outside)
        self.run_cleanup(apply=True)
        self.assertEqual(outside.read_bytes(), b'preserve')

    def test_directory_replaced_by_link_cannot_redirect_deletion(self):
        unlink = cleaner.unlink_ipa
        outside = self.root.parent / 'outside'
        outside.mkdir()
        protected = outside / self.paths[101].name
        protected.write_bytes(b'preserve')

        def replace(root, row):
            if row['path'] == str(self.paths[101]):
                folder = self.paths[101].parent
                folder.rename(root / 'moved-cache')
                folder.symlink_to(outside, target_is_directory=True)
            return unlink(root, row)

        with patch.object(cleaner, 'unlink_ipa', side_effect=replace):
            result = self.run_cleanup(apply=True)
        self.assertIn(str(self.paths[101]), result['skipped_changed'])
        self.assertEqual(protected.read_bytes(), b'preserve')

    def test_symlinked_release_root_is_refused(self):
        link = self.root.parent / 'linked'
        link.symlink_to(self.root, target_is_directory=True)
        with self.assertRaises(ValueError):
            cleaner.cleanup(link, inventory_loader=lambda: self.apple, now=self.now)

    def test_missing_export_directory_does_not_call_apple(self):
        loader = Mock()
        result = cleaner.cleanup(self.root / 'missing', inventory_loader=loader, process_reader=lambda: [])
        self.assertEqual(result['status'], 'no_export_directory')
        loader.assert_not_called()

    def test_unwritable_audit_report_stops_before_first_deletion(self):
        result = self.run_cleanup(apply=True, reporter=Mock(side_effect=OSError('disk full')))
        self.assertEqual(result['status'], 'error')
        self.assertEqual(result['removed'], [])
        self.assertTrue(all(path.exists() for path in self.paths.values()))


if __name__ == '__main__':
    unittest.main()
