#!/usr/bin/env bash
set -euo pipefail

upstream=LibreHardwareMonitor/LibreHardwareMonitor
remote="https://github.com/$upstream.git"
baseline=825536d1f9fbee053c1bd93a3f43dc3d562bcf88
patch_ref=HEAD:.github/patches/zh-CN.patch
patch_hash=$(git show "$patch_ref" | sha256sum)

apply_localization() {
  local destination=$1
  git show "$patch_ref" | git -C "$destination" apply --cached - &&
    git -C "$destination" checkout-index --all --force
}

if [[ "$CHECK_UPSTREAM" != true ]]; then
  [[ "$(git rev-parse HEAD)" == "$GITHUB_SHA" ]]
  [[ -z "$(git status --porcelain)" ]]
  apply_localization .
  short_sha=${GITHUB_SHA:0:7}
  {
    printf 'path=.\nartifact=localized-%s-%s-%s\n' "$GITHUB_SHA" "$GITHUB_RUN_ID" "$GITHUB_RUN_ATTEMPT"
    printf 'release_tag=zh-CN-%s\n' "$short_sha"
    printf 'release_title=LibreHardwareMonitor 中文版 %s\n' "$short_sha"
    printf 'release_prerelease=true\nsource_commit=%s\npatch_hash=%s\n' "$GITHUB_SHA" "${patch_hash%% *}"
  } >> "$GITHUB_OUTPUT"
  exit 0
fi

tag=$(gh api "repos/$upstream/releases/latest" \
  --jq 'select(.draft == false and .prerelease == false) | .tag_name')
if [[ ! "$tag" =~ ^[vV]?[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo '::error::Expected an official non-draft, non-prerelease release with a stable version tag.'
  exit 1
fi

ref="refs/tags/$tag"
advertised=$(git ls-remote --exit-code --refs "$remote" "$ref")
expected=${advertised%%$'\t'*}
[[ "$expected" =~ ^[0-9a-f]{40}$ && "$advertised" == "$expected"$'\t'"$ref" ]]

mkdir upstream-source
git -C upstream-source init -q
git -C upstream-source fetch --no-tags "$remote" "$ref:$ref" "$baseline"
if [[ "$(git -C upstream-source rev-parse "$ref")" != "$expected" ]]; then
  echo '::error::Official tag changed during source selection; retry after verifying upstream.'
  exit 1
fi
commit=$(git -C upstream-source rev-parse --verify "$ref^{commit}")
if git -C upstream-source merge-base --is-ancestor "$commit" "$baseline"; then
  printf 'Official release %s (%s) is already covered by the localization baseline.\n' "$tag" "$commit" >> "$GITHUB_STEP_SUMMARY"
  exit 0
else
  ancestry_status=$?
  [[ "$ancestry_status" == 1 ]] || exit "$ancestry_status"
fi

artifact="localized-upstream-$commit-${patch_hash%% *}"
existing=$(gh api --method GET --paginate "repos/$GITHUB_REPOSITORY/actions/artifacts" \
  -f name="$artifact" --jq '.artifacts[] | select(.expired == false) | .name')
if [[ -n "$existing" ]]; then
  printf 'Official release %s (%s) already has a downloadable build for this patch.\n' "$tag" "$commit" >> "$GITHUB_STEP_SUMMARY"
  exit 0
fi

git -C upstream-source switch --detach "$commit"
if ! apply_localization upstream-source; then
  echo "::error::Chinese patch conflicts with official release $tag ($commit). Update the patch; no build was published."
  exit 1
fi
short_commit=${commit:0:7}
{
  printf 'path=upstream-source\nartifact=%s\n' "$artifact"
  printf 'release_tag=%s-zh-CN-%s\n' "$tag" "$short_commit"
  printf 'release_title=LibreHardwareMonitor %s 中文版 %s\n' "$tag" "$short_commit"
  printf 'release_prerelease=false\nsource_commit=%s\npatch_hash=%s\n' "$commit" "${patch_hash%% *}"
} >> "$GITHUB_OUTPUT"
printf 'Building official release %s (%s), patch SHA-256 %s.\n' "$tag" "$commit" "${patch_hash%% *}" >> "$GITHUB_STEP_SUMMARY"
