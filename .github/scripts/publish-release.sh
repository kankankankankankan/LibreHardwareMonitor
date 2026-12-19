#!/usr/bin/env bash
set -euo pipefail

asset_dir=${1:?Pass the directory containing the three release ZIP files.}
: "${GITHUB_REPOSITORY:?}"
: "${RELEASE_TAG:?}"
: "${RELEASE_TITLE:?}"
: "${RELEASE_PRERELEASE:?}"
: "${SOURCE_COMMIT:?}"
: "${PATCH_HASH:?}"

if [[ "$RELEASE_PRERELEASE" != true && "$RELEASE_PRERELEASE" != false ]]; then
  echo "::error::RELEASE_PRERELEASE must be true or false."
  exit 1
fi

shopt -s nullglob
assets=("$asset_dir"/*.zip)
if [[ ${#assets[@]} -ne 3 ]]; then
  echo "::error::Expected exactly three ZIP files in $asset_dir, found ${#assets[@]}."
  exit 1
fi

notes=$(printf 'Windows x64 简体中文构建，三个 ZIP 解压后均以 `LibreHardwareMonitor.exe` 启动。\n\n- 普通 Windows 10/11 x64 用户推荐下载 `LibreHardwareMonitor-Windows-x64-net472.zip`（WinForms，.NET Framework 4.7.2，兼容性最好）。\n- `LibreHardwareMonitor-Windows-x64-net10.zip` 为 WinForms .NET 10 版本，需要本机安装 .NET 10 Desktop Runtime。\n- `LibreHardwareMonitor-Avalonia-Windows-x64.zip` 为 Avalonia 界面，需要本机安装 .NET 10 Runtime。\n- 下载后请完整解压，并保留 `zh-CN` 子目录。\n\n源码提交：`%s`\n\n中文补丁 SHA-256：`%s`\n' "$SOURCE_COMMIT" "$PATCH_HASH")

existing_tags=$(gh api "repos/$GITHUB_REPOSITORY/releases?per_page=100" --paginate --jq '.[].tag_name')
if grep -Fxq "$RELEASE_TAG" <<< "$existing_tags"; then
  edit_args=(--repo "$GITHUB_REPOSITORY" --title "$RELEASE_TITLE" --notes "$notes")
  if [[ "$RELEASE_PRERELEASE" == true ]]; then
    edit_args+=(--prerelease)
  fi
  gh release edit "$RELEASE_TAG" "${edit_args[@]}"
  gh release upload "$RELEASE_TAG" "${assets[@]}" --repo "$GITHUB_REPOSITORY" --clobber
  printf 'Updated GitHub Release %s with %d archives.\n' "$RELEASE_TAG" "${#assets[@]}"
else
  create_args=(--repo "$GITHUB_REPOSITORY" --title "$RELEASE_TITLE" --notes "$notes" --target "$SOURCE_COMMIT")
  if [[ "$RELEASE_PRERELEASE" == true ]]; then
    create_args+=(--prerelease)
  fi
  gh release create "$RELEASE_TAG" "${assets[@]}" "${create_args[@]}"
  printf 'Published GitHub Release %s with %d archives.\n' "$RELEASE_TAG" "${#assets[@]}"
fi
