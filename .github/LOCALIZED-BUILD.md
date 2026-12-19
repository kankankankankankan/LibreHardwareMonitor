## 中文本地化自动构建

仓库地址：<https://github.com/kankankankankankan/LibreHardwareMonitor>。

本仓库以 [`LibreHardwareMonitor/LibreHardwareMonitor`](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor) 的 `825536d1f9fbee053c1bd93a3f43dc3d562bcf88` 为基线，保留官方源码，并在构建时应用简体中文补丁。不要向工作树预先应用补丁；否则构建任务应用到干净检出时可能失败。

默认分支推送和普通手动运行构建当前分支 head；定时运行或手动勾选 `check_upstream` 时检查官方最新稳定发行，并构建其对应源码。三套 Windows x64 程序解压后均以根目录的 `LibreHardwareMonitor.exe` 启动，并在构建时校验可执行文件和对应的 `zh-CN` 卫星资源程序集存在。

| 压缩包 | 界面与运行环境 | 建议 |
| --- | --- | --- |
| `LibreHardwareMonitor-Windows-x64-net472.zip` | WinForms，.NET Framework 4.7.2 | **推荐**。普通 Windows 10/11 x64 用户优先使用；系统通常已自带所需框架。 |
| `LibreHardwareMonitor-Windows-x64-net10.zip` | WinForms，.NET 10 | 需要另行安装 .NET 10 Desktop Runtime。 |
| `LibreHardwareMonitor-Avalonia-Windows-x64.zip` | Avalonia，.NET 10 | 需要另行安装 .NET 10 Runtime；适合想使用 Avalonia 界面的用户。 |

构建成功后，三套程序分别压缩为上述 ZIP，同时作为 Actions 产物上传并发布到 [Releases](https://github.com/kankankankankankan/LibreHardwareMonitor/releases)。默认分支构建标记为预发行版 `zh-CN-<提交短 SHA>`；未被基线覆盖的官方稳定发行构建标记为 `vX.Y.Z-zh-CN-<提交短 SHA>`。相同标签再次构建会更新发布说明并替换同名资产。跳过的已覆盖发行、已有产物或失败的构建不会创建或更新 Release。

更新上游失败时：如果发行已经被基线历史覆盖，任务会跳过；如果相同源码与补丁已有可下载产物，任务会跳过；如果中文补丁与该发行冲突，任务直接失败，不会上传残缺产物。更新 `.github/patches/zh-CN.patch` 后，下一个稳定发行可重新构建并生成新的产物名称。

请在全新克隆的仓库根目录离线验证源码选择和 Release 发布逻辑。类 Unix 环境需安装 Git、Bash、`jq` 和 `sha256sum`；测试夹具自建所需标签，不依赖克隆中已有的上游标签。

```sh
bash .github/scripts/test-select-localized-source.sh
bash .github/scripts/test-publish-release.sh
```

工作流已在 Windows 2022 云端 runner 成功编译和打包，并已从 Releases 下载核对三套 ZIP 的可执行文件及 `zh-CN` 资源。Windows 真机上的界面与硬件交互尚未验证。Releases 和 Actions 中是携带完整目录的 ZIP 程序包，不是安装器。
