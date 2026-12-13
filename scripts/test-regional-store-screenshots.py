#!/usr/bin/env python3
"""Locale isolation and exact US presentation-copy regressions."""
import importlib.util
import unittest
from pathlib import Path

def load(name, filename):
    spec = importlib.util.spec_from_file_location(name, Path(__file__).with_name(filename))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module

capture = load('regional_capture', 'store-screenshots.py')
presentation = load('regional_presentation', 'prepare-store-screenshots.py')

class RegionalScreenshotsTest(unittest.TestCase):
    def tearDown(self):
        presentation.LOCALE = 'en-GB'

    def test_raw_and_manifest_locales_are_isolated(self):
        for platform in ['ios', 'android']:
            self.assertNotEqual(capture.image_directory(platform, 'en-GB'), capture.image_directory(platform, 'en-US'))
            self.assertNotEqual(capture.manifest_directory(platform), capture.manifest_directory(platform, locale='en-US'))
            self.assertNotIn(capture.manifest_directory(platform), capture.manifest_directory(platform, locale='en-US').parents)

    def test_us_copy_preserves_film_and_approved_logging_message(self):
        presentation.LOCALE = 'en-US'
        config = presentation.configuration()
        copy = ' '.join(item['headline'] + ' ' + item['supporting_text'] for item in config['screens'])
        self.assertIn('film', copy)
        self.assertNotIn('favourite', copy)
        self.assertNotIn('movie', copy.lower())
        self.assertEqual(config['screens'][1]['scene'], '02-diary')
        self.assertEqual(config['screens'][1]['supporting_text'],
                         'Rate, recommend and save your favorites.\nHelp Flixie get to know your taste.')

    def test_both_regions_keep_discovery_and_external_streaming_clear(self):
        for locale in ['en-GB', 'en-US']:
            with self.subTest(locale=locale):
                presentation.LOCALE = locale
                first = presentation.configuration()['screens'][0]
                self.assertEqual(first['headline'], 'Find tonight’s\nfilm.')
                self.assertEqual(first['supporting_text'],
                                 'Personal film picks for your night.\nWatch through your chosen service.')

    def test_preparing_us_does_not_replace_uk_output(self):
        for platform in ['ios', 'android']:
            presentation.LOCALE = 'en-GB'
            uk = presentation.output_directory(platform)
            presentation.LOCALE = 'en-US'
            us = presentation.output_directory(platform)
            self.assertNotEqual(us, uk)
            self.assertNotIn(uk, us.parents)

if __name__ == '__main__':
    unittest.main()
