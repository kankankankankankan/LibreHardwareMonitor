## 中文本地化自动构建

仓库地址：<https://github.com/kankankankankankan/LibreHardwareMonitor-zh-CN>。

本仓库以 [`LibreHardwareMonitor/LibreHardwareMonitor`](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor) 的 `825536d1f9fbee053c1bd93a3f43dc3d562bcf88` 为基线，保留官方源码，并在构建时应用简体中文补丁。不要向工作树预先应用补丁；否则构建任务应用到干净检出时可能失败。

在 **Actions → Build localized LibreHardwareMonitor** 中下载本次运行的 `localized-*` 产物。默认分支推送和普通手动运行构建当前分支 head；定时运行或手动勾选 `check_upstream` 时检查官方最新稳定发行，并构建其对应源码。中文产物包括 WinForms 的 `net472`、`net10.0-windows` 和 Avalonia 的 `win-x64` 三套版本，并校验各自的 `zh-CN` 卫星资源程序集存在。

更新上游失败时：如果发行已经被基线历史覆盖，任务会跳过；如果相同源码与补丁已有可下载产物，任务会跳过；如果中文补丁与该发行冲突，任务直接失败，不会上传残缺产物。更新 `.github/patches/zh-CN.patch` 后，下一个稳定发行可重新构建并生成新的产物名称。

离线验证选择逻辑，可在安装 Git、Bash、`jq` 和 `sha256sum` 的类 Unix 环境运行：

```sh
bash .github/scripts/test-select-localized-source.sh
```

本仓库尚未完成 Windows runner 或 Windows 真机上的验收。Actions 中的产物是可供下载的程序目录，不是安装器。
