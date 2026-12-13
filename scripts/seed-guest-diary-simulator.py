#!/usr/bin/env python3
"""Add two device-local examples to a dedicated Flixie test simulator only."""
import json
import subprocess
import sys

if len(sys.argv) != 2:
    raise SystemExit('Usage: python3 scripts/seed-guest-diary-simulator.py <dedicated-simulator-id>')
device = sys.argv[1]
devices = json.loads(subprocess.check_output(['xcrun', 'simctl', 'list', 'devices', '--json']))
match = next((d for group in devices['devices'].values() for d in group if d['udid'] == device), None)
if not match or match['state'] != 'Booted' or not any(word in match['name'] for word in ['Patrol', 'Screenshots']):
    raise SystemExit('Use a booted, dedicated Patrol or Screenshots simulator.')
bundle = 'com.flixie.flixieApp'
subprocess.run(['xcrun', 'simctl', 'get_app_container', device, bundle, 'data'], check=True, capture_output=True)
key = 'flutter.guest_diary_v1'
base = ['xcrun', 'simctl', 'spawn', device, 'defaults']
existing = subprocess.run(base + ['read', bundle, key], capture_output=True, text=True)
data = json.loads(existing.stdout) if existing.returncode == 0 else {'drafts': {}}
for identifier, movie, title, poster, rating, date, note in [
    ('e5354801-0d53-47ae-8471-549bf6d85ad1', 348, 'Alien', '/vfrQk5IPloGg1v9Rzbh2Eg3VGyM.jpg', 9, '2026-10-25', 'Still thinking about that final scene.'),
    ('e5354801-0d53-47ae-8471-549bf6d85ad2', 329, 'Jurassic Park', '/oU7Oq2kFAAlGqbU4VoAE36g4hoI.jpg', 8, '2026-10-27', 'A proper film-night favourite.'),
]:
    data.setdefault('drafts', {}).setdefault(identifier, {
        'id': identifier, 'movieId': movie, 'title': title, 'poster': poster,
        'rating': rating, 'date': date, 'note': note, 'logWatch': True,
        'recommended': True, 'owner': None, 'submitted': False,
    })
subprocess.run(base + ['write', bundle, key, '-string', json.dumps(data)], check=True, capture_output=True)
print('Two local example drafts are available; existing drafts were preserved.')
