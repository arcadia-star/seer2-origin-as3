#!/bin/sh
set -eu

OUT_DLL_PATH="out/Seer2CoreDLL.swc"
OUT_DLL_SWF_PATH="out/Seer2CoreDLL.swf"
PRIVATE_DLL_PATH_FILE=".private/cp_dll_path"

mkdir -p out

compc \
  -target-player 32 \
  -source-path src \
  -library-path lib/as3corelib.swc \
  -library-path lib/greensock-taomee.swc \
  -library-path lib/textLayout.swc \
  -output "$OUT_DLL_PATH" \
  -include-sources src \
  -warnings=false

# 使用 Python 内置 zipfile 提取 library.swf，添加 7 个零字节后做 zlib 压缩
# 避免依赖外部 unzip 静默失败导致写出 15 字节空包
python -c '
import sys, zipfile, zlib
swc_path, swf_path = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(swc_path, "r") as zf:
    raw = zf.read("library.swf")
if len(raw) < 1024 * 100:
    raise RuntimeError(f"library.swf unexpectedly small: {len(raw)} bytes")
out = b"\x00" * 7 + zlib.compress(raw)
with open(swf_path, "wb") as f:
    f.write(out)
print(f"Packed {swf_path}: {len(out)} bytes (raw library.swf: {len(raw)} bytes)")
' "$OUT_DLL_PATH" "$OUT_DLL_SWF_PATH"

if [ -f "$PRIVATE_DLL_PATH_FILE" ]; then
    mv "$OUT_DLL_SWF_PATH" "$(cat "$PRIVATE_DLL_PATH_FILE" | tr -d '\n\r')"
fi

