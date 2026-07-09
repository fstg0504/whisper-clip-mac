# WhisperClip Mac

本项目是自用离线语音转文字菜单栏工具：按 `Option + Space` 开始录音，再按一次结束录音，调用本机 `whisper.cpp` 转成文字并写入剪切板。

## 功能

- macOS 菜单栏后台运行
- 全局快捷键 `Option + Space`
- 使用系统当前默认输入设备录音，戴蓝牙耳机时通常会使用蓝牙耳机麦克风
- 本地 `whisper.cpp` 转写，不上传云端
- 转写结果自动复制到剪切板

## 准备环境

1. 安装 Xcode 或 Command Line Tools。
2. 安装 CMake：`brew install cmake`。
3. 安装 whisper.cpp 和 small 模型：`bash scripts/install-whisper.sh`。

脚本会把模型下载到：

```bash
~/whisper-models/ggml-small.bin
```

## 运行

如果使用脚本安装的 whisper.cpp，先设置环境变量：

```bash
export WHISPER_CPP_BIN="$PWD/vendor/whisper.cpp/build/bin/whisper-cli"
export WHISPER_MODEL="$HOME/whisper-models/ggml-small.bin"
swift run
```

也可以把模型放到下面任一位置，应用会自动查找：

```bash
~/whisper-models/ggml-small.bin
~/whisper-models/ggml-base.bin
./models/ggml-small.bin
./models/ggml-base.bin
```

## 打包成 App

```bash
bash scripts/build-app.sh
open WhisperClip.app
```

第一次运行需要允许麦克风权限。如果 macOS 提示无法打开，可以右键 `WhisperClip.app` 选择打开。

## 复制到另一台 Mac

1. 复制整个项目目录，或只复制 `WhisperClip.app`。
2. 另一台 Mac 也需要有 `whisper-cli` 和模型文件。
3. 如果路径不同，启动前设置：

```bash
export WHISPER_CPP_BIN="/你的路径/whisper-cli"
export WHISPER_MODEL="$HOME/whisper-models/ggml-small.bin"
open WhisperClip.app
```

## 后续可加功能

- 设置界面修改快捷键
- 自动粘贴到当前输入框
- 菜单选择模型和语言
- 按住快捷键说话，松开自动转写
