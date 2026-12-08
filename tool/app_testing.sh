#!/usr/bin/env bash
# Builds the APK and runs app_testing/ with the Firebase App Testing agent.
# Each test on each device counts against the monthly quota.
#
#   tool/app_testing.sh                      signed-out tests only
#   TEST_USERNAME=... TEST_PASSWORD_FILE=... tool/app_testing.sh
#
# Extra arguments go to the CLI, e.g. --test-name-pattern 'catalogue'.
set -euo pipefail
cd "$(dirname "$0")/.."

app_id=1:622954274334:android:20a98bb6eddc98fbf5580f
# A physical arm64 device: the APK is arm64 only and AR needs a real camera stack.
devices=${TEST_DEVICES:-model=tokay,version=36,locale=fr,orientation=portrait}

flutter build apk --release --dart-define-from-file=config/env.json

args=(--app="$app_id" --test-dir=app_testing --test-devices="$devices")
if [[ -n "${TEST_USERNAME:-}" ]]; then
  args+=(--test-username="$TEST_USERNAME"
    --test-password-file="${TEST_PASSWORD_FILE:?set TEST_PASSWORD_FILE too}")
else
  args+=(--test-file-pattern='guest')
fi

firebase apptesting:execute "${args[@]}" "$@" build/app/outputs/flutter-apk/app-release.apk
