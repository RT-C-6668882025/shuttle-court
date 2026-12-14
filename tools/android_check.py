"""Verify one Shuttle Court APK. Device use and installation require explicit flags."""
import argparse
import hashlib
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time

PACKAGE = "com.dontforceit.shuttlecourt"


def require(condition, message):
    if not condition:
        raise ValueError(message)


def run(*args):
    result = subprocess.run(args, capture_output=True, timeout=120, text=True,
                            encoding="utf-8", errors="replace")
    if result.returncode:
        detail = (result.stderr or result.stdout).strip()
        if args[0] == "adb":
            detail = detail.replace(args[2], "<serial>")
        raise ValueError(f"{args[0]} 失败：{detail[:500]}")
    return result.stdout.strip()


def field(pattern, text, label):
    match = re.search(pattern, text, re.MULTILINE)
    require(match, f"未能确认{label}")
    return match.group(1)


def inspect_apk(apk, expected):
    with apk.open("rb") as source:
        digest = hashlib.file_digest(source, "sha256").hexdigest()
    require(digest == expected.lower(), f"SHA-256 不匹配，实际为 {digest}")
    print(f"APK SHA-256: {digest}")
    certs = run("apksigner", "verify", "--print-certs", str(apk))
    cert = field(r"^Signer #1 certificate SHA-256 digest: ([a-fA-F0-9]{64})$", certs, "签名证书")
    print(f"签名校验通过，证书 SHA-256: {cert}")
    info = run("aapt", "dump", "badging", str(apk))
    package = field(r"^package: name='([^']+)'", info, "包名")
    require(package == PACKAGE, f"包名不符：{package}")
    code = field(r"^package: .*versionCode='(\d+)'", info, "版本号")
    name = field(r"^package: .*versionName='([^']+)'", info, "版本名")
    sdk = int(field(r"^sdkVersion:'(\d+)'", info, "最低 API"))
    abis = re.findall(r"'([\w-]+)'", field(r"^native-code: (.+)$", info, "ABI"))
    gles = int(field(r"^\s*uses-gl-es: '(0x[0-9a-fA-F]+)'", info, "OpenGL ES 版本"), 16)
    print(f"{package} {name} ({code})，最低 API {sdk}，ABI {abis}，GLES {gles:#x}")
    return digest, sdk, abis, gles


def check_device(serial, apk, metadata, install, launch):
    digest, sdk, abis, gles = metadata

    def adb(*args):
        return run("adb", "-s", serial, *args)

    def shell(*args):
        return adb("shell", *args)

    def prop(key):
        return shell("getprop", key)

    require(adb("get-state") == "device", "设备未就绪")
    api = int(prop("ro.build.version.sdk"))
    supported = prop("ro.product.cpu.abilist").split(",")
    graphics = int(prop("ro.opengles.version"), 0)
    emulator = serial.startswith("emulator-") or "1" in (prop("ro.kernel.qemu"), prop("ro.boot.qemu"))
    kind = "模拟器" if emulator else "设备类型待人工确认"
    print(f"{kind}：{prop('ro.product.model')}，Android {prop('ro.build.version.release')}，"
          f"API {api}，ABI {supported}，GLES {graphics:#x}")
    require(api >= sdk, "设备 API 低于 APK 最低要求")
    require(set(abis).intersection(supported), "设备与 APK 没有共同 ABI")
    require(graphics >= gles, "设备 OpenGL ES 版本不足")
    if not (install or launch):
        print("仅检查环境，未安装或启动。")
        return

    user = shell("am", "get-current-user")
    require(re.fullmatch(r"\d+", user), "无法确认当前 Android 用户")
    if install:
        # -R prohibits replacement, including races after the package query.
        packages = shell("pm", "list", "packages", "-u", "--user", user, PACKAGE)
        entries = packages.splitlines()
        require(all(re.fullmatch(r"package:[A-Za-z0-9_.]+", entry) for entry in entries),
                "无法识别包清单；停止安装。")
        require(f"package:{PACKAGE}" not in entries, "已存在同名应用或保留数据；停止安装，不覆盖。")
        output = adb("install", "-R", "--user", user, str(apk))
        require("Success" in output.splitlines(), f"无法确认安装成功：{output[:500]}")
        print("安装成功。")

    path = shell("pm", "path", "--user", user, PACKAGE)
    match = re.fullmatch(r"package:(/[A-Za-z0-9./_+=~-]+/base\.apk)", path)
    require(match, "未找到单一已安装 base.apk，停止启动。")
    installed = shell("toybox", "sha256sum", match.group(1))
    require(installed.startswith(digest + " "), "已装 APK 与本次构建不一致，停止启动。")
    print("已装 APK 与本地 SHA-256 一致。")
    # Godot exports an activity alias; the underlying activity is not exported.
    start = shell("am", "start", "-W", "--user", user, "-a", "android.intent.action.MAIN",
                  "-c", "android.intent.category.LAUNCHER", "-p", PACKAGE)
    require(re.search(r"^Status:\s+ok\s*$", start, re.M), "未确认启动成功")
    time.sleep(5)
    require(shell("am", "get-current-user") == user, "当前 Android 用户已改变")
    require(shell("pidof", PACKAGE), "启动后未发现游戏进程")
    activities = shell("dumpsys", "activity", "activities", PACKAGE)
    foreground = rf"(?:mResumedActivity|topResumedActivity|ResumedActivity)\s*[:=].*\bu{user} {re.escape(PACKAGE)}/"
    require(re.search(foreground, activities), "无法确认游戏仍处于前台")
    print("启动检查通过：5 秒后进程存在且 Activity 在前台。未验证真机身份、画面或操作。")


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument("apk", type=Path)
    parser.add_argument("--sha256", required=True, help="同一构建的 APK SHA-256（64 位十六进制）")
    parser.add_argument("--serial", help="仅检查这个已授权的 ADB 设备，不自动选择")
    action = parser.add_mutually_exclusive_group()
    action.add_argument("--install-and-launch", action="store_true", help="全新安装并启动，不覆盖")
    action.add_argument("--launch-installed", action="store_true", help="验证已装包一致后启动，不安装")
    args = parser.parse_args(argv)
    if (args.install_and_launch or args.launch_installed) and not args.serial:
        parser.error("操作设备必须指定 --serial")
    if not re.fullmatch(r"[A-Fa-f0-9]{64}", args.sha256):
        parser.error("请输入 64 位 SHA-256")
    try:
        # Pass the same private snapshot to signature verification and installation.
        with tempfile.TemporaryDirectory() as temp:
            apk = Path(temp) / "shuttle-court.apk"
            shutil.copyfile(args.apk, apk)
            metadata = inspect_apk(apk, args.sha256)
            if args.serial:
                check_device(args.serial, apk, metadata, args.install_and_launch, args.launch_installed)
    except (OSError, ValueError, subprocess.TimeoutExpired) as exc:
        print("检查失败：" + ("命令超时" if isinstance(exc, subprocess.TimeoutExpired) else str(exc)),
              file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
