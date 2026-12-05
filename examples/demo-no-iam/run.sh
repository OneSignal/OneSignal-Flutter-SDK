#!/usr/bin/env bash
set -euo pipefail

ONESIGNAL_DISABLE_IN_APP_MESSAGES=true flutter run "$@"
