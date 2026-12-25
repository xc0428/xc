# 轻票

iPhone 单账本，iOS 17+。SwiftUI、SwiftData 和 Swift Charts，无第三方运行时依赖，无注册、广告或云同步。账本按上海时区分月，人民币金额用 Int64 分保存。仅进度条、图表比例使用浮点数。

- 明细和图表共用月份，左右箭头切换，点年月回本月。左滑可确认删除流水。
- 中央加号记收入或支出。支持连续加减，按完成直接保存结果，单笔最多 999,999,999.99 元。记忆上次账户和各方向的分类。
- 资产预置现金、微信零钱、支付宝余额和储蓄卡。点账户设置期初余额，欠款勾选负值。余额包含该账户所有流水，账户名作为固定关联键。
- 我的按当前选中月份设置预算，输入 0 清除。CSV 导出所有月份的流水，含 UTF-8 BOM，金额为正数，方向单列。文件包含明文备注和账户名。期初余额和预算不在 CSV 中。
- 本版仅手工记账，未接入原设计中的截图、草稿、转账、导入和同步。卸载会清除本地数据，请提前导出。

## Mac 本地构建

使用 macOS 14+、Xcode 16 或更高版本和 Homebrew。首次启动 Xcode 完成组件和 iOS 模拟器安装。在仓库根目录运行：

```bash
brew install xcodegen
xcodegen generate
xcodebuild -project QingPiao.xcodeproj -scheme QingPiao -configuration Debug \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
open QingPiao.xcodeproj
```

选择 iPhone 模拟器按 ⌘R。真机运行时在 Signing & Capabilities 选择自己的 Team，使用可用的唯一 Bundle ID，并按设备提示启用开发者模式。工程由 project.yml 生成，长期配置改在 YAML 中，修改后重新生成。生成的工程不提交。

本机运行金额、日期和 SwiftData 内存读写检查：

```bash
mkdir -p build
xcrun --sdk macosx swiftc -parse-as-library -swift-version 5 -target "$(uname -m)-apple-macosx14.0" QingPiao/Ledger.swift Tests/Smoke.swift -o build/smoke
build/smoke
```

## GitHub Actions

将源码、project.yml、Tests 和 .github/workflows/build.yml 一起推到 GitHub。推送、拉取请求或在 Actions → Build QingPiao → Run workflow 手动触发。macos-15 安装 XcodeGen，生成共享 scheme，运行内存检查，执行关闭签名的 Release archive。工作流把归档里的应用放进 Payload/QingPiao.app，检查可执行文件、Info.plist 和 ZIP 完整性后上传。

成功后在运行页面 Artifacts 下载 QingPiao-unsigned，解压外层 ZIP 得到 QingPiao-unsigned.ipa。保留 IPA 本身。整个 CI 无需证书、Apple 账号或签名密钥。未签名 IPA 必须重新签名才能在普通 iPhone 上安装。

## Windows 侧载

1. 从自己仓库的成功构建下载上述 IPA。按 [Sideloadly 官网的 Windows 安装说明和 FAQ](https://sideloadly.io/) 安装网页版 iTunes、iCloud 与 Sideloadly，注意官网对 Microsoft Store 版本的兼容性说明。
2. 用 USB 连接 iPhone，解锁并信任自己的电脑。在 Sideloadly 选择设备，把 IPA 拖入窗口。
3. 输入用于开发签名的 Apple 账户，点 Start，按需完成认证。Sideloadly 是第三方工具，请先确认信任来源。不要把凭据填入仓库或 CI。
4. 按系统提示在“设置 → 通用 → VPN 与设备管理”信任自己的开发者身份。需要时在“设置 → 隐私与安全性 → 开发者模式”开启并重启确认，再打开轻票。
5. 免费账户签名通常有效 7 天，到期前刷新或重新签名。更新时保持签名账户和最终 Bundle ID 一致，先导出流水，再覆盖安装，避免先卸载。

## 手动验收

新安装后把现金期初设为 100 元，本月预算设为 50 元。用现金记餐饮 12.30 + 0.01、工资 20 元。应显示支出 12.31、收入 20.00、预算剩余 37.69、净资产 107.69，支出环图餐饮 100%。重启检查持久化，切换空月份查看空状态。备注加入逗号和双引号检查 CSV，删除餐饮后检查余额及预算回算。
