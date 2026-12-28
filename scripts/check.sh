#!/usr/bin/env bash
# One command for the whole gate: apply every automatic fix, then verify with no fixing.
# Covers the API (TypeScript) and the mobile app (Flutter). Verifying steps all run so one pass lists every failure.
set -u

cd "$(dirname "$0")/.."

failed_steps=()

run_step() {
  local title="$1"
  shift
  printf '\n\033[1m==> %s\033[0m\n' "$title"
  if ! "$@"; then
    failed_steps+=("$title")
  fi
}

api() { (cd api && "$@"); }
mobile() { (cd mobile && "$@"); }

# Every line of the app must run in a test. Generated code (*.g.dart) is left out.
mobile_coverage() {
  awk -F: '
    /^SF:/ { counted = $2 !~ /\.g\.dart$/ }
    counted && /^LF:/ { found += $2 }
    counted && /^LH:/ { hit += $2 }
    END {
      printf "Line coverage: %d of %d\n", hit, found
      exit hit != found
    }' mobile/coverage/lcov.info
}

# Fix pass. Prettier runs last so it has the final word on layout after ESLint rewrites code.
run_step "API ESLint fix" api pnpm exec eslint . --fix
run_step "API Prettier write" api pnpm run format
run_step "Dart format" mobile dart format .

# Verify pass.
run_step "API Prettier check" api pnpm run format:check
run_step "API ESLint" api pnpm run lint
run_step "API ESLint (Markdown)" api pnpm run lint:markdown
run_step "API TypeScript" api pnpm run check-types
run_step "API tests" api pnpm run test
run_step "API build" api pnpm run build
run_step "Dart format check" mobile dart format --set-exit-if-changed .
run_step "Flutter analyze" mobile flutter analyze
run_step "Flutter test" mobile flutter test --coverage
run_step "Flutter coverage" mobile_coverage

if [ "${#failed_steps[@]}" -gt 0 ]; then
  printf '\n\033[1;31mFailed steps:\033[0m\n'
  printf '  - %s\n' "${failed_steps[@]}"
  exit 1
fi

printf '\n\033[1;32mEvery step passed.\033[0m\n'
