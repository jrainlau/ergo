#!/bin/bash
# 一次性生成稳定的自签名代码签名证书，让 macOS 把 TCC 权限（辅助功能、输入监控等）
# 绑定到一个跨构建不变的签名身份上。ad-hoc 签名的身份是二进制哈希，每次构建都变，
# 权限会反复失效；证书签名的身份是固定证书，授权一次即可长期使用。
#
# 只需要在自己的 Mac 上运行一次。脚本会：
#   1. 生成一张名为 "Ergo Self-Signed" 的证书（10 年有效期，仅用于代码签名）
#   2. 导入登录钥匙串并设为对 codeSign 可信
#   3. 导出 CI 需要的 p12 base64 和密码，打印出设置 GitHub Secrets 的步骤
#
# 注意：这张证书是本人自签的，不会被 Gatekeeper 信任，首次打开仍需解除隔离属性
# （安装脚本已经做了）。它只用于让权限授权持久化，不等于 Developer ID 签名。
set -euo pipefail

IDENTITY="Ergo Self-Signed"
REPO="${REPO:-jrainlau/ergo}"
KEYCHAIN="$HOME/Library/Keychains/login.keychain-db"
STORE="$HOME/.ergo-signing"
B64="$STORE/signing.p12.base64"
PASSFILE="$STORE/signing.password"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/ergo-signing.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

if security find-identity -v -p codesigning "$KEYCHAIN" 2>/dev/null | grep -q "$IDENTITY"; then
  echo "钥匙串中已存在签名身份：$IDENTITY"
else
  echo "正在生成自签名证书…"
  cat > "$WORK/openssl.cnf" <<EOF
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = $IDENTITY
[ext]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
EOF

  # 有效期 10 年，RSA 2048，仅允许 codeSigning。
  openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
    -keyout "$WORK/key.pem" -out "$WORK/cert.pem" -config "$WORK/openssl.cnf" >/dev/null 2>&1

  # 不要用 OpenSSL 3 的 -legacy（macOS 自带 LibreSSL 不支持）；显式指定旧式 PBE
  # 以兼容 macOS 钥匙串。
  P12_PASSWORD="$(openssl rand -base64 24 | tr -d '/+=')"
  openssl pkcs12 -export \
    -inkey "$WORK/key.pem" -in "$WORK/cert.pem" \
    -name "$IDENTITY" -out "$WORK/identity.p12" -passout pass:"$P12_PASSWORD"

  security import "$WORK/identity.p12" -k "$KEYCHAIN" -P "$P12_PASSWORD" \
    -A -T /usr/bin/codesign >/dev/null
  # 自签名证书默认不被信任，codesign 会认为它没有可用身份；设为 codeSign 的信任根。
  security add-trusted-cert -r trustRoot -p codeSign -k "$KEYCHAIN" "$WORK/cert.pem"

  mkdir -p "$STORE"
  chmod 700 "$STORE"
  base64 < "$WORK/identity.p12" | tr -d '\n' > "$B64"
  printf '%s' "$P12_PASSWORD" > "$PASSFILE"
  chmod 600 "$B64" "$PASSFILE"

  echo "已生成并导入签名身份：$IDENTITY"
fi

echo
echo "=== 本地验证 ==="
security find-identity -v -p codesigning "$KEYCHAIN" | grep "$IDENTITY"
echo

if [[ ! -f "$B64" || ! -f "$PASSFILE" ]]; then
  echo "没有找到 CI 用的证书导出文件（$B64 / $PASSFILE）。" >&2
  echo "如果证书是之前手动导入的，可以从钥匙串重新导出，或删除该身份后重跑本脚本。" >&2
  exit 1
fi

echo "=== 设置 GitHub Actions Secrets ==="
echo "仓库：https://github.com/$REPO/settings/secrets/actions"
echo "需要新建两个 secret："
echo "  SIGNING_P12_BASE64   ← 文件 $B64 的全部内容（单行，无换行）"
echo "  SIGNING_P12_PASSWORD ← 文件 $PASSFILE 的内容"
echo
echo "这两个文件包含私钥，请设置好 secrets 后删除 $STORE 目录。"
echo "CI 使用同一个 p12，所以每次构建得到的签名身份完全相同。"
echo
echo "=== 本地构建 ==="
echo "本地 Xcode / xcodebuild 构建会自动使用钥匙串里的这个身份（见 Config/Signing.local.xcconfig.example）。"
echo "第一次换成这个身份签名后，需要在 系统设置 › 隐私与安全性 里重新授权一次；"
echo "之后无论本地重建还是应用内更新，都不用再授权。"
