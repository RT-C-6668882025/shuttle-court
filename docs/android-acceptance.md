# Android 安装与启动验收

验收对象是**同一提交的同一份 APK**，不是相同版本名。记录 Git 提交、Actions 运行链接、APK SHA-256 和下载地址。运行时从该次构建的 `SHA256SUMS` 取第一列（64 位），不要用本机下载文件重新算出的值代替预期值。Actions 下载的是 ZIP 时先解压，安装的是里面的 `shuttle-court.apk`。

准备 Python 3.11+、JDK、Android SDK Build Tools（`apksigner`、`aapt`）；连接设备还需 Platform Tools（`adb`）。把它们加入 PATH。在仓库根目录执行，替换下方的 `HASH` 和 `SERIAL`。

## 1. 默认不碰设备

```sh
python3 tools/android_check.py shuttle-court.apk --sha256 HASH
```

校验文件摘要、APK 签名和包名，输出签名证书指纹、版本、最低 API、架构和 OpenGL ES 要求。签名有效不代表发布者可信，须使用受信来源的构建和摘要。

## 2. 经许可后，仅检查指定设备

在目标机允许该电脑 USB 调试，解锁屏幕。用 `adb devices -l` 核对序列号。不要将序列号或未经脱敏的设备日志发到公开仓库。

```sh
python3 tools/android_check.py shuttle-court.apk --sha256 HASH --serial SERIAL
```

只读比对 API、系统实际支持的 ABI 与图形能力。模拟器只用于调试；未识别为模拟器也不等于确认是真机。

## 3. 二选一，须明确允许安装或启动

```sh
# 全新安装并启动，仅当前 Android 用户；已有同名应用或保留数据时停止
python3 tools/android_check.py shuttle-court.apk --sha256 HASH --serial SERIAL --install-and-launch

# 已通过手机文件管理器安装：核对同一 APK 后再启动，不安装
python3 tools/android_check.py shuttle-court.apk --sha256 HASH --serial SERIAL --launch-installed
```

脚本不卸载、不清数据、不覆盖。全新安装用 [Android 的 -R 禁止覆盖选项](https://android.googlesource.com/platform/frameworks/base/+/main/services/core/java/com/android/server/pm/PackageManagerShellCommand.java)；旧系统不支持时不要去掉保护选项重试。改用干净的测试设备手动安装，再选第二条。脚本会核对设备上 `base.apk` 的 SHA-256，通过桌面入口启动并在 5 秒后检查进程和前台 Activity。非零退出表示检查未通过或证据不足；即使后续检查失败，也不会自动回滚已完成的安装。

## 4. 如何记录“解析软件包时出现错误”

- 摘要不符或验签失败：停止安装，核实 APK 与校验文件来自同一次构建，排除下载不完整、误点 ZIP 或网页。
- API、ABI 或 GLES 不符：记录脚本显示的实际差异。v0.2.0 要求 API 24+、`arm64-v8a`、GLES 3.0；仅 CPU 为 64 位不能证明系统支持 64 位应用。
- 包管理器拒绝：保留原始错误码（如 `INSTALL_PARSE_FAILED_*`）。`INSTALL_FAILED_UPDATE_INCOMPATIBLE` 应核对旧版签名。v0.1.0 与 v0.2.0 证书不同，当前工作流每次生成调试密钥；这是覆盖安装风险，不能解释成已确定的首次安装失败原因。
- 启动检查未通过：分清“未安装”“已安装但摘要不符”“启动后退出”和“系统未提供足够前台信息”，不要统一记成解析错误。

**真机人工验收另记**：设备型号、Android 版本、实际安装入口、首屏与中文显示、第三人称是否看得到球、双指移动和选点、发球、入范围才可回击、回合计分及复位。按 [ROADMAP](../ROADMAP.md) 逐项记录证据和缺陷。脚本成功不代表真机或完整玩法验收通过。

工具自测（模拟 ADB，不访问设备）：`python3 tools/test_android_check.py -v`。
