#!/usr/bin/env bash
# The browser-tests check (GitHub: ci.yml's "Browser (chromium|firefox|webkit)", one job per browser): the
# release web build, served by the Playwright config's own web server, in Chromium, Firefox and WebKit.
#
# The image is Playwright's own, at the version tests/web/package-lock.json pins (@playwright/test), so the
# three browsers and their system libraries are already there: the workflow installed them with
# `npx playwright install --with-deps`, which needs root. The install below only fetches a browser when the
# image's do not match the harness (renovate.json moves the two together). Node is the image's (the
# workflow used Node 24).
#
# Every browser runs even when one fails, as the workflow's fail-fast: false matrix did; the check fails if
# any of them did. One Playwright run holds the three projects: its workers take tests of every browser, so
# one browser's last slow tests no longer leave the others' workers idle, and the web server starts once.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Flutter's archive is a .tar.xz, and Playwright's image has no xz; since 1.66 it has no python3 either, which
# ci/flutter-env.sh used in its place. So the interpreter is fetched, as in the .NET SDK image's checks.
# shellcheck source=ci/python.sh
source ci/python.sh
ensure_python3
# shellcheck source=ci/flutter-env.sh
source ci/flutter-env.sh

flutter pub get
(cd apps/chimera_gui && flutter build web --release --no-web-resources-cdn)

cd tests/web
npm ci
browsers=(chromium firefox webkit)
npx playwright install "${browsers[@]}"
# Playwright's workers default to half the host's processors, so half of what the check may use when the agent sets
# a limit (YGG_CPUS): each worker is a browser rendering the Flutter build against a 30-second test timeout, and
# YGG_CPUS is a ceiling the other checks running beside this one share, not a share of its own. With a worker per
# CPU, a busy agent left each browser a fraction of one and timed tests out in every browser.
workers=()
if [ -n "${YGG_CPUS:-}" ]; then
  workers=(--workers="$(((YGG_CPUS + 1) / 2))")
fi
npx playwright test "${workers[@]}" "${browsers[@]/#/--project=}"
