#!/usr/bin/env python3
"""Capture the isolated production-screen preview with native simulator PNGs.

Useful when XCTest's live-test scheduler cannot settle a screen. The preview
reports decoded images, runtime errors and unexpected API calls before each PNG.
The existing Patrol tests remain the interaction regression harness.
"""
import argparse
import importlib.util
import json
import os
from pathlib import Path
import re
import secrets
import signal
import subprocess
import tempfile
import time
import urllib.request
import fcntl
import contextlib
import functools
import http.server
import threading
import platform as host_platform
import base64
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('capture', ROOT / 'scripts/store-screenshots.py')
capture = importlib.util.module_from_spec(spec)
spec.loader.exec_module(capture)


@contextlib.contextmanager
def avatar_assets(platform, port=0):
    """Serve only fictional capture artwork over the local simulator bridge."""
    directory = ROOT / 'design/store-screenshots'
    for name in ['cat', 'astronaut']:
        if not (directory / 'avatars' / f'{name}.png').is_file():
            raise ValueError(f'Missing fictional screenshot avatar: {name}')

    class Handler(http.server.SimpleHTTPRequestHandler):
        def log_message(self, *_):
            pass

    handler = functools.partial(Handler, directory=str(directory))
    server = http.server.ThreadingHTTPServer(('127.0.0.1', port), handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    host = '127.0.0.1' if platform == 'ios' else '10.0.2.2'
    previous = os.environ.get('FLIXIE_SCREENSHOT_ASSET_HOST')
    os.environ['FLIXIE_SCREENSHOT_ASSET_HOST'] = f'http://{host}:{server.server_port}'
    try:
        yield
    finally:
        server.shutdown()
        server.server_close()
        if previous is None:
            os.environ.pop('FLIXIE_SCREENSHOT_ASSET_HOST', None)
        else:
            os.environ['FLIXIE_SCREENSHOT_ASSET_HOST'] = previous


def native_control(pid, token, deadline):
    """Find this fixture process's authenticated server without stdout forwarding."""
    while time.monotonic() < deadline:
        sockets = subprocess.run(['lsof', '-nP', '-a', '-p', str(pid), '-iTCP',
                                  '-sTCP:LISTEN', '-Fn'], capture_output=True,
                                 text=True, timeout=10).stdout
        for port in set(re.findall(r'n127\.0\.0\.1:(\d+)', sockets)):
            control = f'http://127.0.0.1:{port}'
            probe = urllib.request.Request(control + '/scene', headers={
                'X-Flixie-Capture-Token': token})
            try:
                urllib.request.urlopen(probe, timeout=2).close()
            except urllib.error.HTTPError as error:
                # The fixture rejects GET with an empty response; VM-service
                # endpoints return their own nonempty authorization messages.
                if error.code == 403 and error.read() == b'':
                    return control
            except (OSError, TimeoutError):
                pass
        time.sleep(.2)
    raise TimeoutError('The native screenshot fixture did not expose its control server')


def capture_device(device_spec, locale='en-GB', platform='ios', screenshot_type='phoneScreenshots', selected_scene=None, application_binary=None, capture_token=None):
    prepare = capture.ios_device if platform == 'ios' else capture.android_device
    device, label = prepare(device_spec)
    display = density = forward = None
    if platform == 'android':
        for field in ['size', 'density']:
            previous = capture.run('adb', '-s', device, 'shell', 'wm', field)
            match = re.search(r'Override (?:size|density): ([0-9x]+)', previous)
            value = match.group(1) if match else 'reset'
            if field == 'size': display = value
            else: density = value
        capture.run('adb', '-s', device, 'shell', 'wm', 'size', device_spec['size'])
        capture.run('adb', '-s', device, 'shell', 'wm', 'density', str(device_spec['density']))
    token = capture_token or secrets.token_urlsafe(32)
    logs = ROOT / 'build/store-screenshots' / ('apple-refresh-2026-10-30' if locale == 'en-GB' else 'us-english-2026-10-30')
    logs.mkdir(parents=True, exist_ok=True)
    log_path = logs / f'{platform}-{screenshot_type}-{label}-preview.log'
    checks = []
    process = None
    try:
        readiness = logs / f'{platform}-{screenshot_type}-{label}-readiness.json'
        previous_checks = json.loads(readiness.read_text()) if selected_scene else []
        if selected_scene:
            capture.validate(platform, locale)
            if {item['scene'] for item in previous_checks} != set(capture.SCENES):
                raise ValueError('A focused recapture requires a complete readiness record')
        with tempfile.TemporaryDirectory(prefix='flixie-native-preview-') as temporary, log_path.open('w') as log:
            staging = Path(temporary)
            defines = [f'--dart-define=SCREENSHOT_TOKEN={token}',
                       f'--dart-define=SCREENSHOT_REGION={locale.split("-")[1]}',
                       f'--dart-define=SCREENSHOT_ASSET_HOST={os.environ["FLIXIE_SCREENSHOT_ASSET_HOST"]}']
            if platform == 'android':
                # Flutter's source-manifest launcher discovery does not support
                # this app's activity aliases. Build first so it reads the APK.
                subprocess.run(['flutter', 'build', 'apk', '--debug', '--no-pub',
                                '-t', 'tool/store_screenshot_preview.dart', *defines],
                               cwd=ROOT, stdout=log, stderr=subprocess.STDOUT,
                               check=True, timeout=1800)
            environment = dict(os.environ)
            control = None
            if platform == 'ios' and application_binary:
                capture.run('xcrun', 'simctl', 'install', device, str(application_binary), timeout=180)
                environment['SIMCTL_CHILD_SCREENSHOT_REGION'] = locale.split('-')[1]
                launched = capture.run('xcrun', 'simctl', 'launch', '--terminate-running-process',
                                       device, 'com.flixie.flixieApp', env=environment)
                pid = int(launched.rsplit(':', 1)[1].strip())
                control = native_control(pid, token, time.monotonic() + 90)
                log.write(f'Native fixture PID {pid}; control server discovered from its listening socket.\n')
                log.flush()
            else:
                command = ['flutter', 'run', '--no-pub', '-d', device,
                           '-t', 'tool/store_screenshot_preview.dart', *defines]
                process = subprocess.Popen(command, cwd=ROOT, stdout=log,
                                           stderr=subprocess.STDOUT, start_new_session=True,
                                           env=environment)
            deadline = time.monotonic() + 1800
            while control is None and time.monotonic() < deadline:
                match = re.search(r'FLIXIE_SCREENSHOT_CONTROL=(http://127\.0\.0\.1:\d+)', log_path.read_text())
                if match:
                    control = match.group(1)
                    if platform == 'android':
                        remote_port = control.rsplit(':', 1)[1]
                        forward = capture.run('adb', '-s', device, 'forward', 'tcp:0', 'tcp:' + remote_port)
                        control = 'http://127.0.0.1:' + forward
                    break
                if process.poll() is not None:
                    raise RuntimeError(f'Native preview failed to launch; see {log_path}')
                time.sleep(1)
            if control is None:
                raise TimeoutError(f'Native preview did not start; see {log_path}')
            print(f'Native preview ready: {label}', flush=True)
            screenshots = []
            for scene in ([selected_scene] if selected_scene else capture.SCENES):
                request = urllib.request.Request(control + '/scene', data=json.dumps({'scene': scene}).encode(), headers={
                    'Content-Type': 'application/json', 'X-Flixie-Capture-Token': token,
                }, method='POST')
                try:
                    with urllib.request.urlopen(request, timeout=180) as response:
                        result = json.load(response)
                except urllib.error.HTTPError as error:
                    raise RuntimeError(f'{scene}: {error.read().decode()}') from error
                if result['scene'] != scene or result.get('locale') != locale or result['errors'] or result['unexpectedRequests']:
                    raise RuntimeError(f'Invalid scene readiness: {result}')
                path = staging / f'{label}-{scene}.png'
                width, height = capture.capture(platform, device, path)
                screenshots.append({'scene': scene, 'file': path.name, 'width': width, 'height': height})
                checks.append(result)
                print(f'Saved {path.name} ({width} x {height})', flush=True)
            manifest = {'platform': platform, 'device': label, 'locale': locale,
                        'screenshot_type': screenshot_type,
                        'capture_mode': 'native-fixture-preview', 'screenshots': screenshots}
            publisher = capture.publish_selected if selected_scene else capture.publish
            publisher(staging, capture.image_directory(platform, locale, screenshot_type), manifest)
            if selected_scene:
                updates = {item['scene']: item for item in checks}
                checks = [updates.get(item['scene'], item) for item in previous_checks]
            readiness.write_text(json.dumps(checks, indent=2) + '\n')
    finally:
        if process is not None and process.poll() is None:
            os.killpg(process.pid, signal.SIGTERM)
            try:
                process.wait(timeout=15)
            except subprocess.TimeoutExpired:
                os.killpg(process.pid, signal.SIGKILL)
                process.wait()
        if platform == 'ios':
            capture.cleanup('xcrun', 'simctl', 'terminate', device, 'com.flixie.flixieApp')
            capture.cleanup('xcrun', 'simctl', 'status_bar', device, 'clear')
            capture.cleanup('xcrun', 'simctl', 'shutdown', device)
        else:
            capture.cleanup('adb', '-s', device, 'shell', 'am', 'force-stop', 'com.flixie.app')
            if forward: capture.cleanup('adb', '-s', device, 'forward', '--remove', 'tcp:' + forward)
            if display: capture.cleanup('adb', '-s', device, 'shell', 'wm', 'size', display)
            if density: capture.cleanup('adb', '-s', device, 'shell', 'wm', 'density', density)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--locale', choices=['en-GB', 'en-US'], default='en-GB')
    parser.add_argument('--all-locales', action='store_true', help='Build and capture each English locale')
    parser.add_argument('--reuse-binary', action='store_true', help='Reuse this checkout’s existing native capture build')
    parser.add_argument('--platform', choices=['ios', 'android'], default='ios')
    parser.add_argument('--android-type', choices=[*capture.ANDROID_TYPES, 'all'], default='all')
    parser.add_argument('--scene', choices=capture.SCENES)
    parser.add_argument('--kind', choices=['phone', 'tablet', 'all'], default='all')
    args = parser.parse_args()
    reused = {}
    if args.reuse_binary:
        if args.all_locales:
            parser.error('--reuse-binary requires one explicit locale')
        if args.platform != 'ios':
            parser.error('--reuse-binary currently supports iOS only')
        xcconfig = (ROOT / 'ios/Flutter/Generated.xcconfig').read_text()
        if 'tool/store_screenshot_preview.dart' not in xcconfig:
            raise ValueError('Existing binary is not a native store capture build')
        encoded = re.search(r'^DART_DEFINES=(.*)$', xcconfig, re.M).group(1)
        reused = dict(base64.b64decode(value).decode().split('=', 1)
                      for value in encoded.split(','))
        if reused.get('SCREENSHOT_REGION') != args.locale.split('-')[1]:
            raise ValueError('Existing capture binary was not compiled for the requested locale')
        host = urlparse(reused['SCREENSHOT_ASSET_HOST'])
        if host.hostname != '127.0.0.1' or not host.port:
            raise ValueError('Only the local capture asset server may be reused')
    if args.all_locales and args.platform != 'ios':
        parser.error('--all-locales currently supports iOS only')
    locales = ['en-GB', 'en-US'] if args.all_locales else [args.locale]
    config = json.loads((ROOT / 'fastlane/ScreenshotConfig.json').read_text())
    devices = config['ios']
    if args.kind != 'all':
        devices = [devices[0 if args.kind == 'phone' else 1]]
    lock_dir = ROOT / 'build/store-screenshots'
    lock_dir.mkdir(parents=True, exist_ok=True)
    with avatar_assets(args.platform, urlparse(reused['SCREENSHOT_ASSET_HOST']).port if reused else 0), (lock_dir / 'capture.lock').open('w') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        if args.platform == 'ios':
            token = reused['SCREENSHOT_TOKEN'] if reused else secrets.token_urlsafe(32)
            binary = ROOT / 'build/ios/iphonesimulator/Runner.app'
            for locale in locales:
                with tempfile.NamedTemporaryFile(mode='w', suffix='.xcconfig') as arch:
                    arch.write(f'ARCHS[sdk=iphonesimulator*] = {host_platform.machine()}\n')
                    arch.flush()
                    environment = dict(os.environ, XCODE_XCCONFIG_FILE=arch.name)
                    with (lock_dir / f'native-preview-{locale}.log').open('w') as log:
                        if reused:
                            log.write('Reusing the locale-verified native store capture binary.\n')
                        else:
                            subprocess.run(['flutter', 'build', 'ios', '--debug', '--simulator', '--no-pub',
                                            '-t', 'tool/store_screenshot_preview.dart',
                                            f'--dart-define=SCREENSHOT_REGION={locale.split("-")[1]}',
                                            f'--dart-define=SCREENSHOT_TOKEN={token}',
                                            f'--dart-define=SCREENSHOT_ASSET_HOST={os.environ["FLIXIE_SCREENSHOT_ASSET_HOST"]}'],
                                           cwd=ROOT, env=environment, stdout=log,
                                           stderr=subprocess.STDOUT, check=True, timeout=1800)
                for device in devices:
                    capture_device(device, locale, selected_scene=args.scene,
                                   application_binary=binary, capture_token=token)
        else:
            types = capture.ANDROID_TYPES if args.android_type == 'all' else [args.android_type]
            for kind in types:
                spec = config['android'] if kind == 'phoneScreenshots' else config['android_tablets'][kind]
                capture_device(spec, args.locale, 'android', kind, args.scene)
    for locale in locales:
        capture.validate(args.platform, locale)


if __name__ == '__main__':
    main()
