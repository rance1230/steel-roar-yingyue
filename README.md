# 钢铁咆哮 · 影月 SD

**0.7.1-sd / 47**　Android ARM64 · Godot 4.7.2 · GLES 3

[下载 APK、离线图鉴及工程复审包](https://github.com/rance1230/steel-roar-yingyue/releases/tag/v0.7.1) · [操作说明](game-071/README.md) · [16 关目标](checks/playthrough.csv) · [素材署名](game-071/assets/credits.txt)

机库右下「状态加点 / 战役出击」→「选关演习」可试玩全部关卡，保留主线进度。推荐第 11 关盾反引雷、第 13 关拦截密钥车、第 15 关时间残影双踏板。0.7.1 修复了重开或换关时遗留的导航标记。

## 开发与验证

用 Godot 导入 game-071/project.godot。仓库版移除了本机 Android 调试模板绝对路径，使用本机安装的对应版本导出模板。原始构建和复审记录在发行附件中。覆盖安装需要同一签名，签名密钥和手机存档未入库。

在 game-071 目录执行 `shasum -a 256 -c ../checks/patch-source.sha256` 校验源码。下载三个发行附件后，用根目录的 SHA256SUMS 校验。

[桌面验收记录](checks/patch-acceptance.json) 包含 13 套回归、384 局主线和 48 局初始配装对照。0.7.0 真机短测进入第 1、15 关。0.7.1 已保档升级，依约未启动新版，真机追击和持续帧率尚未验证。
