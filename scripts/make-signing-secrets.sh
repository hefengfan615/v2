#!/usr/bin/env bash
# 生成本仓库 CI 需要的签名材料，并打印 gh secret set 命令。
# 用法: bash scripts/make-signing-secrets.sh [输出目录]
set -euo pipefail

OUT_DIR="${1:-./signing}"
ALIAS="hefengfan"
DNAME="CN=hefengfan, OU=hefengfan, O=hefengfan, L=Shanghai, ST=Shanghai, C=CN"

mkdir -p "$OUT_DIR"
STORE_PASS=$(openssl rand -base64 24 | tr -dc 'A-Za-z0-9' | head -c 24)
PFX_PASS=$(openssl rand -base64 24 | tr -dc 'A-Za-z0-9' | head -c 24)

keytool -genkeypair -v \
  -keystore "$OUT_DIR/hefengfan.jks" -alias "$ALIAS" \
  -keyalg RSA -keysize 2048 -validity 36500 -storetype JKS \
  -storepass "$STORE_PASS" -keypass "$STORE_PASS" -dname "$DNAME"

openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
  -keyout "$OUT_DIR/hefengfan.key" -out "$OUT_DIR/hefengfan.crt" -subj "/CN=hefengfan/O=hefengfan/C=CN" \
  -addext "extendedKeyUsage=codeSigning"
openssl pkcs12 -export -out "$OUT_DIR/hefengfan.pfx" \
  -inkey "$OUT_DIR/hefengfan.key" -in "$OUT_DIR/hefengfan.crt" -passout "pass:$PFX_PASS"

openssl base64 -in "$OUT_DIR/hefengfan.jks" -out "$OUT_DIR/hefengfan.jks.b64"
openssl base64 -in "$OUT_DIR/hefengfan.pfx" -out "$OUT_DIR/hefengfan.pfx.b64"

cat <<EOF
签名材料已生成在 $OUT_DIR，请自行备份（丢失后无法覆盖升级已安装的 APK）。

gh secret set APP_KEYSTORE_BASE64 < "$OUT_DIR/hefengfan.jks.b64"
gh secret set APP_KEYSTORE_PASSWORD --body "$STORE_PASS"
gh secret set APP_KEYSTORE_ALIAS --body "$ALIAS"
gh secret set APP_KEY_PASSWORD --body "$STORE_PASS"
gh secret set WINDOWS_PFX_BASE64 < "$OUT_DIR/hefengfan.pfx.b64"
gh secret set WINDOWS_PFX_PASSWORD --body "$PFX_PASS"
EOF
