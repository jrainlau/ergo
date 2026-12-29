#!/bin/zsh
# 用法：scripts/make-dmg.sh <Ergo.app 路径> <输出 dmg 路径>
# 生成带 “Applications” 快捷方式和 “安装 Ergo.command”（解除隔离）的 dmg。仅依赖系统自带的 hdiutil。
set -euo pipefail

APP="${1:?用法: make-dmg.sh <Ergo.app> <输出.dmg>}"
OUT="${2:?用法: make-dmg.sh <Ergo.app> <输出.dmg>}"

[[ -d "$APP" ]] || { echo "找不到 $APP" >&2; exit 1; }

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
cp -p "$(dirname "$0")/dmg/安装 Ergo.command" "$STAGE/"
chmod +x "$STAGE/安装 Ergo.command"

mkdir -p "$(dirname "$OUT")"
rm -f "$OUT"
hdiutil create -volname "Ergo" -srcfolder "$STAGE" -fs HFS+ -format UDZO -ov "$OUT" >/dev/null

# 兜底：macOS 27 预览版 runner 上 hdiutil create -format UDZO 偶发给零长度空块
# （comp_len == 0）写入越界 comp_off，导致 hdiutil verify / attach 报 108 损坏。
# 若校验失败则修正越界零长度块偏移为 0 后重新严格校验。
if ! hdiutil verify "$OUT" >/dev/null 2>&1; then
  python3 - "$OUT" <<'PY'
import plistlib, struct, sys

path = sys.argv[1]
data = bytearray(open(path, "rb").read())
k = data.rfind(b"koly")
if k < 0 or k + 512 != len(data):
    sys.exit("UDIF koly trailer not found")
hdr = bytearray(data[k : k + 512])
xml_off, xml_len = struct.unpack(">QQ", hdr[216:232])
pl = plistlib.loads(bytes(data[xml_off : xml_off + xml_len]))
patched = 0
for b in pl.get("resource-fork", {}).get("blkx", []):
    raw = bytearray(b["Data"])
    num_chunks = struct.unpack(">I", raw[200:204])[0]
    for c in range(num_chunks):
        off = 204 + c * 40
        _, _, _, _, comp_off, comp_len = struct.unpack(">IIQQQQ", raw[off : off + 40])
        if comp_len == 0 and comp_off > xml_off:
            struct.pack_into(">Q", raw, off + 24, 0)
            patched += 1
    b["Data"] = bytes(raw)
if patched == 0:
    sys.exit("DMG verification failed and no zero-length chunk offset anomaly found")
new_xml = plistlib.dumps(pl, fmt=plistlib.FMT_XML)
struct.pack_into(">QQ", hdr, 216, xml_off, len(new_xml))
with open(path, "wb") as f:
    f.write(data[:xml_off])
    f.write(new_xml)
    f.write(hdr)
print(f"已修正 {patched} 个越界零长度块偏移", file=sys.stderr)
PY
  hdiutil verify "$OUT" >/dev/null
fi

echo "已生成并校验 $OUT"
