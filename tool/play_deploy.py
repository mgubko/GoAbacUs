#!/usr/bin/env python3
"""Google Play upload for the manual deploy workflow (Play Developer API v3).

  play_deploy.py next-code --package com.example.app
      Prints the highest versionCode Play knows for the app (any bundle, APK
      or track release) plus one.
  play_deploy.py upload --package com.example.app --aab app.aab \
      --track internal|production --name "1.0.0 (42)"
      Uploads the bundle and makes it the only release on the track.

The service-account key comes from the PLAY_SERVICE_ACCOUNT_JSON environment
variable (the JSON file's content). Needs google-auth and requests.
"""

import argparse
import json
import os
import sys

from google.auth.transport.requests import AuthorizedSession
from google.oauth2 import service_account

API = 'https://androidpublisher.googleapis.com/androidpublisher/v3/applications'
UPLOAD = 'https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications'


class ApiError(Exception):
    def __init__(self, status, text):
        super().__init__(f'HTTP {status}: {text}')
        self.status = status
        self.text = text


def session():
    raw = os.environ.get('PLAY_SERVICE_ACCOUNT_JSON', '')
    if not raw:
        sys.exit('PLAY_SERVICE_ACCOUNT_JSON is empty')
    creds = service_account.Credentials.from_service_account_info(
        json.loads(raw), scopes=['https://www.googleapis.com/auth/androidpublisher']
    )
    return AuthorizedSession(creds)


def call(s, method, url, **kw):
    r = s.request(method, url, timeout=900, **kw)
    if r.status_code >= 400:
        raise ApiError(r.status_code, r.text)
    return r.json() if r.content else {}


def new_edit(s, pkg):
    try:
        return call(s, 'POST', f'{API}/{pkg}/edits')['id']
    except ApiError as e:
        if e.status in (403, 404):
            print(
                f'::error::Play refused {pkg}. Check that the app exists in Play Console, '
                'that its first AAB was uploaded by hand (the API cannot create an app), '
                'and that the service account is invited to it with release permissions.',
                file=sys.stderr,
            )
        raise


def next_code(s, pkg):
    edit = new_edit(s, pkg)
    try:
        base = f'{API}/{pkg}/edits/{edit}'
        codes = [int(b['versionCode']) for b in call(s, 'GET', f'{base}/bundles').get('bundles', [])]
        codes += [int(a['versionCode']) for a in call(s, 'GET', f'{base}/apks').get('apks', [])]
        for t in call(s, 'GET', f'{base}/tracks').get('tracks', []):
            for rel in t.get('releases', []):
                codes += [int(c) for c in rel.get('versionCodes', [])]
    finally:
        s.delete(f'{API}/{pkg}/edits/{edit}', timeout=60)
    return max(codes, default=0) + 1


def release(s, pkg, aab, track, name, status, priority=0):
    edit = new_edit(s, pkg)
    base = f'{API}/{pkg}/edits/{edit}'
    try:
        with open(aab, 'rb') as f:
            bundle = call(
                s,
                'POST',
                f'{UPLOAD}/{pkg}/edits/{edit}/bundles',
                params={'uploadType': 'media'},
                headers={'Content-Type': 'application/octet-stream'},
                data=f,
            )
        code = str(bundle['versionCode'])
        call(
            s,
            'PUT',
            f'{base}/tracks/{track}',
            json={
                'track': track,
                'releases': [
                    {
                        'name': name,
                        'versionCodes': [code],
                        'status': status,
                        # How hard the apps push this version (play_update).
                        'inAppUpdatePriority': priority,
                    }
                ],
            },
        )
        call(s, 'POST', f'{base}:commit')
        return code
    except Exception:
        s.delete(base, timeout=60)
        raise


def main():
    p = argparse.ArgumentParser()
    sub = p.add_subparsers(dest='cmd', required=True)
    n = sub.add_parser('next-code')
    n.add_argument('--package', required=True)
    u = sub.add_parser('upload')
    u.add_argument('--package', required=True)
    u.add_argument('--aab', required=True)
    u.add_argument('--track', required=True, choices=['internal', 'production'])
    u.add_argument('--name', required=True)
    u.add_argument('--priority', type=int, default=0, choices=range(6),
                   help='in-app update priority 0-5 (packages/play_update)')
    a = p.parse_args()

    s = session()
    if a.cmd == 'next-code':
        print(next_code(s, a.package))
        return

    status = 'completed'
    try:
        code = release(s, a.package, a.aab, a.track, a.name, status, a.priority)
    except ApiError as e:
        # An app that was never published accepts only draft releases.
        if 'draft' not in e.text.lower():
            raise
        status = 'draft'
        print('::warning::Play accepts only a draft release for this app (not published yet). '
              'Roll it out in Play Console.', file=sys.stderr)
        code = release(s, a.package, a.aab, a.track, a.name, status, a.priority)
    print(f'Uploaded {a.package} versionCode {code} to {a.track} ({status})')
    summary = os.environ.get('GITHUB_STEP_SUMMARY')
    if summary:
        with open(summary, 'a') as f:
            f.write(f'**{a.package}** {a.name} -> `{a.track}` track, release status `{status}`\n')


if __name__ == '__main__':
    main()
