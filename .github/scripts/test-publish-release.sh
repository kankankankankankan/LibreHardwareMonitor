#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd "$(dirname "$0")" && pwd)
scratch=$(mktemp -d)
trap 'rm -r -- "$scratch"' EXIT
mkdir "$scratch/assets" "$scratch/bin"
touch "$scratch/assets/one.zip" "$scratch/assets/two.zip" "$scratch/assets/three.zip"

tee "$scratch/bin/gh" >/dev/null <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
if [[ "$1" == api ]]; then
  [[ -n "${MOCK_EXISTING_TAG:-}" ]] && printf '%s\n' "$MOCK_EXISTING_TAG"
  exit 0
fi
printf '%s\n' "$*" >> "$MOCK_LOG"
MOCK
chmod +x "$scratch/bin/gh"

export PATH="$scratch/bin:$PATH"
export GITHUB_REPOSITORY=fixture/localized
export RELEASE_TAG=zh-CN-abcdef0
export RELEASE_TITLE='LibreHardwareMonitor 中文版 abcdef0'
export RELEASE_PRERELEASE=true
export SOURCE_COMMIT=abcdef0123456789abcdef0123456789abcdef01
export PATCH_HASH=0123456789abcdef

export MOCK_LOG="$scratch/create.log"
bash "$script_dir/publish-release.sh" "$scratch/assets"
grep -F 'release create zh-CN-abcdef0' "$MOCK_LOG"
grep -F -- '--prerelease' "$MOCK_LOG"
grep -F -- '--target abcdef0123456789abcdef0123456789abcdef01' "$MOCK_LOG"
grep -F 'LibreHardwareMonitor-Windows-x64-net472.zip' "$MOCK_LOG"

export MOCK_EXISTING_TAG="$RELEASE_TAG"
export MOCK_LOG="$scratch/update.log"
bash "$script_dir/publish-release.sh" "$scratch/assets"
grep -F 'release edit zh-CN-abcdef0' "$MOCK_LOG"
grep -F -- '--clobber' "$MOCK_LOG"

export RELEASE_PRERELEASE=false
export MOCK_EXISTING_TAG=''
export MOCK_LOG="$scratch/stable.log"
bash "$script_dir/publish-release.sh" "$scratch/assets"
if grep -Fq -- '--prerelease' "$MOCK_LOG"; then
  echo 'Stable release unexpectedly marked prerelease.' >&2
  exit 1
fi

export RELEASE_PRERELEASE=maybe
if bash "$script_dir/publish-release.sh" "$scratch/assets" >/dev/null 2>&1; then
  echo 'Invalid prerelease flag unexpectedly succeeded.' >&2
  exit 1
fi

printf 'PASS publish-release create, update, stable, invalid mode\n'
