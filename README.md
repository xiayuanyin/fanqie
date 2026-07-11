# 番茄

一个只在本机运行的原生 macOS 番茄时钟。支持键盘活动自动开始、工作/休息时长设置、置顶完成弹框、菜单栏操作、短促音效和纯文本事件日志。

## 产品界面

![番茄主界面](docs/images/fanqie-main.jpeg)

## 运行

需要 macOS 13 或更高版本以及 Xcode Command Line Tools。

```sh
./scripts/package-app.sh
open dist/Fanqie.app
```

首次启动后，在主界面的“键盘感应”区域点击“授权”，并在“系统设置 > 隐私与安全性 > 输入监控”中允许“番茄”。授权变化后重新打开应用最可靠。打包脚本使用本机 ad-hoc 签名，每次重新打包都可能需要重新授权，因此请在最后一次打包后再开启输入监控。

输入监控只判断是否发生了按键，不读取或记录字符、键码和当前应用。锁屏、睡眠、显示器睡眠及用户会话失活时不会自动开始；鼠标活动始终不会触发。macOS 的 Secure Keyboard Entry 会阻止全局按键监听，此时仍可从主界面或菜单栏手动开始。

事件日志位于：

```text
~/Library/Application Support/Fanqie/events.log
```

## 开发验证

```sh
swift test
```

打包脚本会生成 release 可执行文件、应用图标和本机 ad-hoc 签名，最终应用固定在 `dist/Fanqie.app`。

## 许可证

[MIT](LICENSE)
