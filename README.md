# v2 — hefengfan 定制版（Android + Windows）

把 [2dust/v2rayNG](https://github.com/2dust/v2rayNG)（Android）和 [2dust/v2rayN](https://github.com/2dust/v2rayN)（Windows）
合并到同一个仓库，用 GitHub Actions 一键构建。构建时自动完成三件事：

1. **改名**：应用显示名 / 程序名统一为 `hefengfan`；
2. **内置订阅**：首启动即写入订阅并立即拉取节点，无需手动导入；
3. **自动签名**：Android 用 JKS 签名，Windows 用 PFX 代码签名，全部由仓库 Secrets 提供。

## 目录

```
.
├── .github/workflows/android.yml   # 拉取 v2rayNG → 打补丁 → 编译签名 APK
├── .github/workflows/windows.yml   # 拉取 v2rayN  → 打补丁 → 编译签名 ZIP
├── patches/android.patch           # 改名 + 内置订阅
├── patches/windows.patch           # 改名 + 内置订阅
└── scripts/                        # 本地生成签名材料的小脚本
```

仓库本身不保存上游代码，CI 会按 workflow 里固定的 tag 拉取上游源码再打补丁，
这样上游更新时只需要改 `patches/*.patch` 和 workflow 的默认 `ref`。

## 内置的订阅

订阅地址写在两个补丁里：

- Android：`V2rayNG/app/src/main/java/com/v2ray/ang/handler/PresetSubscription.kt`
- Windows：`v2rayN/ServiceLib/Manager/PresetSubscriptionManager.cs`

首次启动时会检查是否已存在同一地址的订阅，不存在则创建（备注 `hefengfan`、24 小时自动更新）并立即拉取一次节点。

## 触发构建

- **一键出包（推荐）**：Actions → `release-all` → Run workflow
  - `ref_android` / `ref_windows`：上游 tag，默认 `2.4.7` / `8.0.6`；
  - `release_tag`：Release 标签，留空自动生成 `hefengfan-年月日-时分`；
  - 跑完后两个平台的产物都会挂到同一个 Release 里，可直接下载。
- 单独构建：Actions → `build-android` / `build-windows` → Run workflow；
  - `release_tag`：填了会把本平台产物发布成同名 Release（APK / ZIP）。
- 自动：推送到 `main` 且改动了对应补丁或 workflow 时触发（只构建，不发 Release）。

产物：

- Android：`hefengfan_<version>_<abi>.apk`（含 universal，已签名）
- Windows：`hefengfan-win-x64.zip`（内含 `hefengfan.exe`，自包含运行时，无需安装 .NET）

## 需要的 Secrets

| 名称 | 说明 |
| --- | --- |
| `APP_KEYSTORE_BASE64` | Android 签名 JKS 的 base64 |
| `APP_KEYSTORE_PASSWORD` | JKS 密码 |
| `APP_KEYSTORE_ALIAS` | 密钥别名 |
| `APP_KEY_PASSWORD` | 密钥密码 |
| `WINDOWS_PFX_BASE64` | Windows 代码签名 PFX 的 base64（可选，缺省则跳过签名） |
| `WINDOWS_PFX_PASSWORD` | PFX 密码 |

本地生成签名材料：`bash scripts/make-signing-secrets.sh`（需要 JDK 与 openssl），
脚本会输出可直接 `gh secret set` 的 base64。

## 注意事项

- **包名未改**：Android 仍是 `com.v2ray.ang`，与原版共用；因为签名不同，安装前需要先卸载原版。
- **Windows 签名是自签名证书**：首次运行仍可能出现 SmartScreen 提示，除非你在系统里信任该证书；
  想要免提示需要购买代码签名证书，把 PFX 换成它即可。
- **升级**：应用内的“检查更新”指向上游官方版本，升级后会变成原版 v2rayN / v2rayNG，不需要时请忽略该入口。
- **许可证**：两个上游项目均为 GPL-3.0，分发构建产物时请同时提供对应源码
  （= 上游源码 + 本仓库补丁），并保留原作者的 LICENSE 与版权声明。
