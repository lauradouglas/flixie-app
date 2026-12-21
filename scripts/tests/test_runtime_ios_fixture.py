import plistlib
import tempfile
import unittest
from pathlib import Path

from scripts.runtime_ios_fixture import demo_firebase_plist


class SimulatorConfigurationTest(unittest.TestCase):
    def test_restores_original_or_missing_config_on_failure(self):
        for existing in [None, b'local configuration']:
            with self.subTest(existing=existing), tempfile.TemporaryDirectory() as folder:
                root = Path(folder)
                runner = root / 'ios/Runner'
                runner.mkdir(parents=True)
                info = runner / 'Info.plist'
                original = plistlib.dumps({'CFBundleName': 'Fixture'})
                info.write_bytes(original)
                config = runner / 'GoogleService-Info.plist'
                if existing is not None:
                    config.write_bytes(existing)

                with self.assertRaisesRegex(RuntimeError, 'test interrupted'):
                    with demo_firebase_plist(root):
                        self.assertEqual(plistlib.loads(config.read_bytes())['PROJECT_ID'],
                                         'demo-flixie-review')
                        self.assertTrue(plistlib.loads(info.read_bytes())['FIREBASE_ANALYTICS_COLLECTION_DEACTIVATED'])
                        raise RuntimeError('test interrupted')

                self.assertEqual(info.read_bytes(), original)
                if existing is None:
                    self.assertFalse(config.exists())
                else:
                    self.assertEqual(config.read_bytes(), existing)
