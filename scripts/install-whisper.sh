#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
VENDOR_DIR="$ROOT_DIR/vendor"
MODEL_DIR="$HOME/whisper-models"

mkdir -p "$VENDOR_DIR" "$MODEL_DIR"

if [ ! -d "$VENDOR_DIR/whisper.cpp" ]; then
  git clone https://github.com/ggerganov/whisper.cpp.git "$VENDOR_DIR/whisper.cpp"
fi

cmake -S "$VENDOR_DIR/whisper.cpp" -B "$VENDOR_DIR/whisper.cpp/build"
cmake --build "$VENDOR_DIR/whisper.cpp/build" --config Release

if [ ! -f "$MODEL_DIR/ggml-small.bin" ]; then
  "$VENDOR_DIR/whisper.cpp/models/download-ggml-model.sh" small "$MODEL_DIR"
fi

echo "whisper-cli: $VENDOR_DIR/whisper.cpp/build/bin/whisper-cli"
echo "model: $MODEL_DIR/ggml-small.bin"
echo "运行前可设置："
echo "export WHISPER_CPP_BIN=$VENDOR_DIR/whisper.cpp/build/bin/whisper-cli"
echo "export WHISPER_MODEL=$MODEL_DIR/ggml-small.bin"
