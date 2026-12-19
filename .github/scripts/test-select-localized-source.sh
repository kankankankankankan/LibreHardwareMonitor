#!/usr/bin/env bash
set -euo pipefail

source_root=$(cd "$(dirname "$0")/../.." && pwd)
scratch=$(mktemp -d)
trap 'rm -r -- "$scratch"' EXIT
selector="$source_root/.github/scripts/select-localized-source.sh"
patch="$source_root/.github/patches/zh-CN.patch"

git clone -q --no-local --no-tags "$source_root" "$scratch/official"
baseline=825536d1f9fbee053c1bd93a3f43dc3d562bcf88
git -C "$scratch/official" switch -q --detach "$baseline"
git -C "$scratch/official" tag v0.9.6 "$baseline"
git -C "$scratch/official" -c user.name=Fixture -c user.email=fixture@example.invalid \
  commit --allow-empty -qm 'Compatible upstream candidate'
candidate=$(git -C "$scratch/official" rev-parse HEAD)
git -C "$scratch/official" -c user.name=Fixture -c user.email=fixture@example.invalid \
  tag -am 'Stable annotated release' v90.0.0 "$candidate"
git -C "$scratch/official" apply --index "$patch"
git -C "$scratch/official" -c user.name=Fixture -c user.email=fixture@example.invalid \
  commit -qm 'Candidate already changed the same files'
git -C "$scratch/official" tag v90.0.1
mkdir "$scratch/bin"
tee "$scratch/bin/gh" >/dev/null <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
case "$*" in
  *releases/latest*) jq -r "${*: -1}" <<< "$MOCK_RELEASE" ;;
  *actions/artifacts*) jq -r "${*: -1}" <<< "$MOCK_ARTIFACTS" ;;
  *) exit 98 ;;
esac
MOCK
chmod +x "$scratch/bin/gh"
export PATH="$scratch/bin:$PATH"
export GIT_CONFIG_COUNT=1
export GIT_CONFIG_KEY_0="url.file://$scratch/official.insteadOf"
export GIT_CONFIG_VALUE_0=https://github.com/LibreHardwareMonitor/LibreHardwareMonitor.git
export GITHUB_REPOSITORY=fixture/localized GITHUB_SHA="$baseline" GITHUB_RUN_ID=1 GITHUB_RUN_ATTEMPT=1

run_case() (
  label=$1 check=$2 expected=$3 outcome=$4
  export CHECK_UPSTREAM="$check" MOCK_RELEASE="$5"
  MOCK_ARTIFACTS='{"artifacts":[]}'
  if [[ $# -ge 6 ]]; then MOCK_ARTIFACTS=$6; fi
  export MOCK_ARTIFACTS
  git clone -q --no-local --no-tags "$source_root" "$scratch/$label"
  cd "$scratch/$label"
  git switch -q --detach "$baseline"
  mkdir -p .github/patches
  cp "$patch" .github/patches/
  git add -f .github/patches/zh-CN.patch
  git -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm 'Track localization patch'
  GITHUB_SHA=$(git rev-parse HEAD)
  if [[ "$label" == local-crlf ]]; then
    git config core.autocrlf true
    mv .github/patches/zh-CN.patch "$scratch/local-crlf.original"
    git checkout-index --all --force
    git ls-files --eol .github/patches/zh-CN.patch | grep -F 'w/crlf'
  fi
  export GITHUB_OUTPUT="$scratch/$label.outputs" GITHUB_STEP_SUMMARY="$scratch/$label.summary"
  if bash "$selector" >"$scratch/$label.log" 2>&1; then status=success; else status=failure; fi
  if [[ "$status" != "$expected" ]]; then
    cat "$scratch/$label.log" >&2
    exit 1
  fi
  case "$outcome" in
    local)
      grep -Fx 'path=.' "$GITHUB_OUTPUT"
      test -n "$(git diff --cached --name-only)"
      ;;
    new)
      grep -Fx 'path=upstream-source' "$GITHUB_OUTPUT"
      test "$(git -C upstream-source rev-parse HEAD)" = "$candidate"
      test -n "$(git -C upstream-source diff --cached --name-only)"
      ;;
    conflict)
      test ! -s "$GITHUB_OUTPUT"
      grep -F 'Chinese patch conflicts with official release' "$scratch/$label.log"
      ;;
    unstable)
      test ! -s "$GITHUB_OUTPUT"
      grep -F 'Expected an official non-draft' "$scratch/$label.log"
      ;;
    *)
      test ! -s "$GITHUB_OUTPUT"
      grep -F "$outcome" "$GITHUB_STEP_SUMMARY"
      ;;
  esac
  printf 'PASS %s\n' "$label"
)

stable='{"tag_name":"v90.0.0","draft":false,"prerelease":false}'
run_case local false success local '{}'
run_case local-crlf false success local '{}'
run_case covered true success 'already covered' '{"tag_name":"v0.9.6","draft":false,"prerelease":false}'
run_case compatible true success new "$stable"
run_case expired true success new "$stable" '{"artifacts":[{"name":"fixture","expired":true}]}'
run_case duplicate true success 'already has a downloadable build' "$stable" '{"artifacts":[{"name":"fixture","expired":false}]}'
run_case draft true failure unstable '{"tag_name":"v90.0.0","draft":true,"prerelease":false}'
run_case prerelease true failure unstable '{"tag_name":"v90.0.0","draft":false,"prerelease":true}'
run_case conflict true failure conflict '{"tag_name":"v90.0.1","draft":false,"prerelease":false}'
