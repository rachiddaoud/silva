#!/usr/bin/env bash
# Deploy Silva to store backends from the command line.
#
# Usage:
#   ./scripts/deploy.sh           # Android + iOS (build both; upload when secrets exist)
#   ./scripts/deploy.sh android   # Android only
#   ./scripts/deploy.sh ios       # iOS only
#
# Environment (optional):
#   PLAY_STORE_JSON_KEY     Absolute or repo-relative path to Google Play service account JSON
#   PLAY_TRACK              Play track: internal | alpha | beta | production (default: internal)
#   PLAY_RELEASE_STATUS     Google Play release status: draft | completed | inProgress | halted
#                             Default: draft (required while the Play listing is still a "draft app";
#                             otherwise Google returns: only releases with status draft may be created).
#                             After the app is published, set PLAY_RELEASE_STATUS=completed in
#                             secrets/deploy.env to roll out uploads without a manual Play Console step.
#   APP_STORE_CONNECT_API_KEY_PATH   Path to Fastlane-format App Store Connect API key JSON
#   DEPLOY_SKIP_UPLOAD=1    Build only, do not call fastlane upload
#
# Secrets layout (gitignored `secrets/`):
#   secrets/key.properties              Android signing (required for release AAB)
#   secrets/upload-keystore-play.jks    Android keystore (path set in key.properties)
#   secrets/<play>.json                 Google Play service account JSON (or set PLAY_STORE_JSON_KEY)
#   secrets/app-store-connect-api-key.json   ASC API key JSON for Fastlane (or APP_STORE_CONNECT_API_KEY_PATH)
#                                             Used by fastlane lane ios_beta (see fastlane/Fastfile)

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m'

info() { echo -e "${BLUE}$*${NC}"; }
ok() { echo -e "${GREEN}$*${NC}"; }
warn() { echo -e "${YELLOW}$*${NC}"; }
err() { echo -e "${RED}$*${NC}" >&2; }

usage() {
  err "Usage: $0 [android|ios]"
  err "  (no argument)  — build and deploy Android and iOS"
  err "  android        — Android only"
  err "  ios            — iOS only"
  exit 1
}

RAW_TARGET="${1:-all}"
TARGET="$(printf '%s' "$RAW_TARGET" | tr '[:upper:]' '[:lower:]')"

DO_ANDROID=0
DO_IOS=0

case "$TARGET" in
  all|both|"") DO_ANDROID=1; DO_IOS=1 ;;
  android) DO_ANDROID=1 ;;
  ios) DO_IOS=1 ;;
  *) usage ;;
esac

export BUNDLE_PATH="${BUNDLE_PATH:-$REPO_ROOT/vendor/bundle}"
export BUNDLE_USER_HOME="${BUNDLE_USER_HOME:-$REPO_ROOT/.bundle_home}"

if [[ -f "$REPO_ROOT/secrets/deploy.env" ]]; then
  # shellcheck source=/dev/null
  set -a
  source "$REPO_ROOT/secrets/deploy.env"
  set +a
fi

bundle_install() {
  info "== Bundler: install gems (fastlane)"
  bundle install
}

flutter_prepare() {
  info "== Flutter: pub get"
  flutter pub get
}

resolve_play_json() {
  if [[ -n "${PLAY_STORE_JSON_KEY:-}" ]]; then
    local p="$PLAY_STORE_JSON_KEY"
    if [[ ! "$p" = /* ]]; then
      p="$REPO_ROOT/$p"
    fi
    if [[ -f "$p" ]]; then
      echo "$p"
      return
    fi
  fi
  local def="$REPO_ROOT/secrets/google-play-service-account.json"
  if [[ -f "$def" ]]; then
    echo "$def"
    return
  fi
  local shopt
  shopt=$(shopt -p nullglob)
  shopt -s nullglob
  local candidates=()
  local f
  for f in "$REPO_ROOT"/secrets/*.json; do
    [[ -f "$f" ]] || continue
    case "$(basename "$f")" in
      app-store-connect-api-key.json) continue ;;
    esac
    candidates+=( "$f" )
  done
  eval "$shopt"
  if [[ "${#candidates[@]}" -eq 1 ]]; then
    echo "${candidates[0]}"
    return
  fi
  if [[ "${#candidates[@]}" -gt 1 ]]; then
    err "Multiple Google Play JSON candidates in secrets/ (after excluding app-store-connect-api-key.json)."
    err "Rename to secrets/google-play-service-account.json or set PLAY_STORE_JSON_KEY."
    exit 1
  fi
  echo ""
}

resolve_asc_api_json() {
  if [[ -n "${APP_STORE_CONNECT_API_KEY_PATH:-}" ]]; then
    local p="$APP_STORE_CONNECT_API_KEY_PATH"
    if [[ ! "$p" = /* ]]; then
      p="$REPO_ROOT/$p"
    fi
    if [[ -f "$p" ]]; then
      echo "$p"
      return
    fi
  fi
  local def="$REPO_ROOT/secrets/app-store-connect-api-key.json"
  if [[ -f "$def" ]]; then
    echo "$def"
    return
  fi
  echo ""
}

find_ipa() {
  local shopt
  shopt=$(shopt -p nullglob)
  shopt -s nullglob
  local ipas=( "$REPO_ROOT"/build/ios/ipa/*.ipa )
  eval "$shopt"
  if [[ "${#ipas[@]}" -eq 0 ]]; then
    echo ""
    return
  fi
  echo "${ipas[0]}"
}

deploy_android() {
  info "======== Android ========"
  if [[ ! -f "$REPO_ROOT/secrets/key.properties" ]]; then
    err "Missing $REPO_ROOT/secrets/key.properties (Android release signing)."
    exit 1
  fi

  flutter_prepare
  info "== Flutter: build app bundle (release)"
  flutter build appbundle --release

  local aab="$REPO_ROOT/build/app/outputs/bundle/release/app-release.aab"
  if [[ ! -f "$aab" ]]; then
    err "Expected AAB not found: $aab"
    exit 1
  fi
  ok "Built: $aab"

  if [[ "${DEPLOY_SKIP_UPLOAD:-0}" == "1" ]]; then
    warn "DEPLOY_SKIP_UPLOAD=1 — skipping Google Play upload."
    return
  fi

  local play_json
  play_json="$(resolve_play_json)"
  if [[ -z "$play_json" ]]; then
    warn "No Google Play service account JSON found."
    warn "Set PLAY_STORE_JSON_KEY or add exactly one secrets/*.json, or secrets/google-play-service-account.json"
    warn "Skipping Play Store upload."
    return
  fi

  local track="${PLAY_TRACK:-internal}"
  local release_status="${PLAY_RELEASE_STATUS:-}"
  if [[ -z "$release_status" ]]; then
    release_status="draft"
  fi
  info "== Fastlane: upload to Play (track=$track release_status=$release_status)"
  bundle exec fastlane supply \
    --aab "$aab" \
    --package_name com.rachid.silva \
    --track "$track" \
    --release_status "$release_status" \
    --json_key "$play_json" \
    --skip_upload_metadata \
    --skip_upload_changelogs \
    --skip_upload_images \
    --skip_upload_screenshots

  ok "Google Play upload finished."
}

deploy_ios() {
  info "======== iOS ========"
  flutter_prepare
  info "== Flutter: build IPA (release)"
  flutter build ipa --release

  local ipa
  ipa="$(find_ipa)"
  if [[ -z "$ipa" || ! -f "$ipa" ]]; then
    err "No IPA found under build/ios/ipa/. Check Xcode signing / flutter build ipa output."
    exit 1
  fi
  ok "Built: $ipa"

  if [[ "${DEPLOY_SKIP_UPLOAD:-0}" == "1" ]]; then
    warn "DEPLOY_SKIP_UPLOAD=1 — skipping TestFlight upload."
    return
  fi

  local asc_json
  asc_json="$(resolve_asc_api_json)"
  if [[ -z "$asc_json" ]]; then
    warn "No App Store Connect API key JSON found."
    warn "Add secrets/app-store-connect-api-key.json (Fastlane format) or set APP_STORE_CONNECT_API_KEY_PATH."
    warn "Skipping TestFlight upload. Upload the IPA manually from Transporter or Xcode Organizer."
    return
  fi

  info "== Fastlane: ios_beta (upload IPA to TestFlight)"
  APP_STORE_CONNECT_API_KEY_PATH="$asc_json" bundle exec fastlane ios_beta

  ok "TestFlight upload finished."
}

command -v flutter >/dev/null 2>&1 || { err "flutter not found in PATH"; exit 1; }
command -v bundle >/dev/null 2>&1 || { err "bundle (Ruby Bundler) not found in PATH"; exit 1; }

bundle_install

if [[ "$DO_ANDROID" -eq 1 ]]; then
  deploy_android
fi

if [[ "$DO_IOS" -eq 1 ]]; then
  deploy_ios
fi

ok "Deploy script completed."
