#!/usr/bin/env bash
# Baixa o APK do emulador homologado (ver docs/alto-nivel/decisoes.md, AD-05).
# O APK nao e versionado no Git: 175 MB passa do limite de 100 MB do GitHub.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST_DIR="$REPO_DIR/packages/FliperamaRetroArch"

# Versao homologada na issue #7. Nao troque sem reabrir a homologacao.
VERSAO="1.22.2"
ARQUIVO="RetroArch_aarch64.apk"
URL="https://buildbot.libretro.com/stable/${VERSAO}/android/${ARQUIVO}"
SHA256="7bd5d208dfe93cc8e2ea6c04608948ce1a045980f160a58ca2d0993aa20ad213"

DEST="$DEST_DIR/$ARQUIVO"
mkdir -p "$DEST_DIR"

confere() {
  [ -f "$DEST" ] || return 1
  echo "$SHA256  $DEST" | sha256sum -c --status 2>/dev/null
}

if confere; then
  echo "[OK] $ARQUIVO $VERSAO ja esta em packages/FliperamaRetroArch/ e o checksum confere."
  exit 0
fi

if [ -f "$DEST" ]; then
  echo "[AVISO] $ARQUIVO existe mas o checksum NAO confere. Rebaixando."
  rm -f "$DEST"
fi

echo "[..] Baixando $ARQUIVO $VERSAO (175 MB) de buildbot.libretro.com"
curl -fSL --retry 3 --retry-delay 5 -o "$DEST.parcial" "$URL"
mv "$DEST.parcial" "$DEST"

if confere; then
  echo "[OK] Baixado e verificado: packages/FliperamaRetroArch/$ARQUIVO"
else
  echo "[ERRO] Checksum NAO confere com o homologado na #7."
  echo "       esperado: $SHA256"
  echo "       obtido:   $(sha256sum "$DEST" | cut -d' ' -f1)"
  echo "       O arquivo foi mantido para inspecao, mas NAO use neste estado."
  exit 1
fi
