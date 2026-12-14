"""Device-free checks. Every subprocess, including adb, is mocked."""
from contextlib import redirect_stderr, redirect_stdout
from hashlib import sha256
from io import StringIO
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

import android_check as check


class AndroidCheckTest(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.apk = Path(temp.name) / "sample.apk"
        self.apk.write_bytes(b"fixture")
        self.digest = sha256(b"fixture").hexdigest()
        self.calls = []
        self.responses = {
            "get-state": "device",
            "shell getprop ro.build.version.sdk": "34",
            "shell getprop ro.product.cpu.abilist": "arm64-v8a,armeabi-v7a",
            "shell getprop ro.opengles.version": "196610",
            "shell getprop ro.kernel.qemu": "1",
            "shell getprop ro.boot.qemu": "",
            "shell getprop ro.product.model": "Fixture",
            "shell getprop ro.build.version.release": "14",
            "shell am get-current-user": "10",
            f"shell pm list packages -u --user 10 {check.PACKAGE}": "",
            f"shell pm path --user 10 {check.PACKAGE}": "package:/data/app/~~X==/abc/base.apk",
            "shell toybox sha256sum /data/app/~~X==/abc/base.apk": self.digest + "  /data/app/~~X==/abc/base.apk",
            f"shell pidof {check.PACKAGE}": "1234",
            f"shell dumpsys activity activities {check.PACKAGE}":
                f"topResumedActivity=ActivityRecord{{abc u10 {check.PACKAGE}/com.godot.game.GodotApp t9}}",
        }
        self.badging = (f"package: name='{check.PACKAGE}' versionCode='4' versionName='0.2.0'\n"
                        "sdkVersion:'24'\n  uses-gl-es: '0x30000'\nnative-code: 'arm64-v8a'")
        self.args = [str(self.apk), "--sha256", self.digest]
        self.serial = ["--serial", "emulator-5554"]
        self.log = StringIO()

    def fake_run(self, *args):
        if args[0] == "apksigner":
            return "Signer #1 certificate SHA-256 digest: " + "b" * 64
        if args[0] == "aapt":
            return self.badging
        self.assertEqual(args[:3], ("adb", "-s", "emulator-5554"))
        command = " ".join(args[3:])
        self.calls.append(command)
        if args[3] == "install":
            self.assertEqual(args[4:7], ("-R", "--user", "10"))
            self.assertEqual(Path(args[7]).read_bytes(), self.apk.read_bytes())
            return "Performing Streamed Install\nSuccess"
        if command.startswith("shell am start -W"):
            self.assertTrue(command.endswith("-p " + check.PACKAGE))
            return "Status: ok\nComplete"
        return self.responses[command]

    def execute(self, *flags):
        with patch.object(check, "run", self.fake_run), patch.object(check.time, "sleep"), \
                redirect_stdout(self.log), redirect_stderr(self.log):
            return check.main(self.args + list(flags))

    def test_no_implicit_device(self):
        self.assertEqual(self.execute(), 0)
        with self.assertRaises(SystemExit):
            self.execute("--install-and-launch")
        self.assertFalse(self.calls)

    def test_untrusted_apk_never_touches_device(self):
        self.badging = self.badging.replace(check.PACKAGE, "other.package")
        self.assertEqual(self.execute(*self.serial), 1)
        self.args[-1] = "f" * 64
        self.assertEqual(self.execute(*self.serial), 1)
        self.assertIn("SHA-256 不匹配", self.log.getvalue())
        self.assertFalse(self.calls)

    def test_serial_only_is_read_only(self):
        self.assertEqual(self.execute(*self.serial), 0)
        self.assertTrue(all(c == "get-state" or c.startswith("shell getprop ") for c in self.calls))

    def test_reject_incompatible_or_existing_install(self):
        for key, value in [
            ("shell getprop ro.build.version.sdk", "23"),
            ("shell getprop ro.product.cpu.abilist", "armeabi-v7a"),
            ("shell getprop ro.opengles.version", "131072"),
            (f"shell pm list packages -u --user 10 {check.PACKAGE}", "package:" + check.PACKAGE),
        ]:
            with self.subTest(key=key), patch.dict(self.responses, {key: value}):
                self.assertEqual(self.execute(*self.serial, "--install-and-launch"), 1)
                self.assertFalse(any(c.startswith(("install", "shell am start")) for c in self.calls))

    def test_install_with_similarly_named_package(self):
        key = f"shell pm list packages -u --user 10 {check.PACKAGE}"
        self.responses[key] = f"package:{check.PACKAGE}.training"
        self.assertEqual(self.execute(*self.serial, "--install-and-launch"), 0)

    def test_unrecognized_package_listing_stops_install(self):
        key = f"shell pm list packages -u --user 10 {check.PACKAGE}"
        self.responses[key] = "Error: user not available"
        self.assertEqual(self.execute(*self.serial, "--install-and-launch"), 1)
        self.assertFalse(any(c.startswith("install") for c in self.calls))

    def test_wrong_installed_build_is_not_launched(self):
        self.responses["shell toybox sha256sum /data/app/~~X==/abc/base.apk"] = "0" * 64 + "  base.apk"
        self.assertEqual(self.execute(*self.serial, "--launch-installed"), 1)
        self.assertFalse(any(c.startswith(("install", "shell am start")) for c in self.calls))

    def test_wrong_foreground_is_not_a_pass(self):
        self.responses[f"shell dumpsys activity activities {check.PACKAGE}"] = "other"
        self.assertEqual(self.execute(*self.serial, "--launch-installed"), 1)
        self.assertIn("无法确认游戏仍处于前台", self.log.getvalue())

    def test_emulator_launch_not_hardware_acceptance(self):
        self.assertEqual(self.execute(*self.serial, "--install-and-launch"), 0)
        self.assertIn("模拟器", self.log.getvalue())
        self.assertIn("未验证真机", self.log.getvalue())
        self.assertEqual(sum(c.startswith("install") for c in self.calls), 1)


if __name__ == "__main__":
    unittest.main()
