# Freefall for Mac · 0.3.0 修订版 1

面向使用 Apple 芯片的 Mac，要求 macOS 14 或更高版本。项目包含本地构建脚本、中文说明与回归测试。此版本基于 [Freefall 0.3.0](https://github.com/walidboulanouar/freefall/tree/8fc22dd0255aebf05d1aa777dd2920ebdcdd472a)，为独立修订的源码版本。

**[下载 Mac 修订版源码 ZIP（11.9 MB）](https://raw.githubusercontent.com/song776/freefall-mac/566c9eca43559160596b159425af307573308fc1/Freefall-Mac-0.3.0-patch1.zip)** · [校验值](https://github.com/song776/freefall-mac/blob/566c9eca43559160596b159425af307573308fc1/SHA256SUMS)

[中文安装说明与测试结果](Freefall-Mac-0.3.0-patch1/README-中文.md) · [浏览完整源码](Freefall-Mac-0.3.0-patch1/) · [MIT 许可证](Freefall-Mac-0.3.0-patch1/LICENSE)

## 在 Mac 上开始使用

1. 下载上方 ZIP，解压后把整个文件夹放到准备长期保留的位置。
2. 打开 `Freefall-Mac-0.3.0-patch1`。按中文说明安装 Swift 6 命令行工具和 Python 3.13 或 uv。
3. 检查并双击 `Build-Freefall.command`。构建完成后，访达会选中 `app/build/Freefall.app`。
4. 首次打开可选 **See it work first** 体验模拟操作。启用实际操作前，请核对应用权限和数据接收方。

已有本地仓库时，也可以在仓库根目录用终端构建。

```bash
cd Freefall-Mac-0.3.0-patch1
/bin/bash ./Build-Freefall.command
```

## 主要修复

- 处理中文输入法快捷键冲突，保留连接期间再次发送的草稿。
- 用录音编号匹配语音识别错误，防止把下一段录音当成上一次指令。
- 保留输入文字中的中文引号和常见文件路径，修正布尔开关及部分模型服务的配置识别。
- 收紧任务数据库访问权限，保护原有录音和安装配置。

源码保留完整目录结构，便于核对原始压缩包。上游自动化配置位于源码子目录，不会自动注册为本仓库的 GitHub Actions 工作流。

验证在 Linux 上完成，覆盖 Python 后端、两个 Rust 模块和可移植 Swift 组件。完整的 macOS 图形应用、系统授权与签名仍需在 Mac 上验证。
