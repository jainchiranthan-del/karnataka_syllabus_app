#!/usr/bin/env bash
set -euo pipefail

FLUTTER_VERSION="${FLUTTER_VERSION:-3.32.5}"
CACHE_ROOT="${NETLIFY_CACHE_DIR:-${HOME}/.cache}"
FLUTTER_ROOT="${CACHE_ROOT}/kaedu-flutter-${FLUTTER_VERSION}"

if [[ ! -x "${FLUTTER_ROOT}/bin/flutter" ]]; then
  mkdir -p "${CACHE_ROOT}"
  git clone --depth 1 --branch "${FLUTTER_VERSION}" \
    https://github.com/flutter/flutter.git "${FLUTTER_ROOT}"
fi

export PATH="${FLUTTER_ROOT}/bin:${PATH}"
flutter config --no-analytics
flutter precache --web
flutter pub get --enforce-lockfile

: "${KAEdu_BACKEND_URL:?Set the KAEdu_BACKEND_URL build environment variable}"
flutter build web --release \
  --dart-define="KAEdu_BACKEND_URL=${KAEdu_BACKEND_URL}" \
  --dart-define="KAEdu_USE_NETLIFY_PROXY=true"
