#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AOSP_ROOT="$(cd "$REPO_DIR/../.." && pwd)"
MANIFESTS_SRC_DIR="$REPO_DIR/manifests"
LOCAL_MANIFESTS_DIR="$AOSP_ROOT/.repo/local_manifests"
EXPECTED_BRANCH="android-14.0.0_r67"
MANAGED_MANIFESTS=(
  "manifest_brcm_rpi.xml"
  "remove_projects.xml"
)

usage() {
  cat <<EOF
Uso: $(basename "$0") [-h|--help]

Copia os manifests da Raspberry Pi 4 (Raspberry Vanilla) para:
  <AOSP_ROOT>/.repo/local_manifests/
EOF
}

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
  usage
  exit 0
fi

if [ "$#" -gt 0 ]; then
  echo "[ERRO] Argumento desconhecido: $1" >&2
  usage >&2
  exit 1
fi

if [ ! -d "$AOSP_ROOT/.repo" ]; then
  echo "[ERRO] Diretório .repo não encontrado em: $AOSP_ROOT" >&2
  echo "Execute na raiz do AOSP primeiro:" >&2
  echo "  repo init -u https://android.googlesource.com/platform/manifest -b $EXPECTED_BRANCH --depth=1" >&2
  exit 1
fi

# Verifica se a base do AOSP está inicializada na tag/branch esperada
if [ -d "$AOSP_ROOT/.repo/manifests" ]; then
  current_merge="$(git -C "$AOSP_ROOT/.repo/manifests" config --get branch.default.merge 2>/dev/null || true)"
  current_branch="${current_merge#refs/heads/}"
  if [ -n "$current_branch" ] && [ "$current_branch" != "$EXPECTED_BRANCH" ]; then
    echo "[AVISO] AOSP inicializado em '$current_branch', mas este projeto espera '$EXPECTED_BRANCH'." >&2
    echo "        Para alinhar a base antes do sync, rode na raiz do AOSP:" >&2
    echo "          repo init -u https://android.googlesource.com/platform/manifest -b $EXPECTED_BRANCH --depth=1" >&2
    echo "" >&2
  fi
fi

# Garante que os arquivos de origem existem antes de copiar
for mf in "${MANAGED_MANIFESTS[@]}"; do
  if [ ! -f "$MANIFESTS_SRC_DIR/$mf" ]; then
    echo "[ERRO] Manifest esperado não encontrado em: $MANIFESTS_SRC_DIR/$mf" >&2
    exit 1
  fi
done

mkdir -p "$LOCAL_MANIFESTS_DIR"

for mf in "${MANAGED_MANIFESTS[@]}"; do
  src="$MANIFESTS_SRC_DIR/$mf"
  dst="$LOCAL_MANIFESTS_DIR/$mf"
  if [ -f "$dst" ] && cmp -s "$src" "$dst"; then
    echo "[OK - JÁ IGUAL] $mf"
  elif [ -f "$dst" ]; then
    cp -f "$src" "$dst"
    echo "[ATUALIZADO]    $mf"
  else
    cp -f "$src" "$dst"
    echo "[COPIADO]       $mf"
  fi
done

# Alerta sobre manifests extras em .repo/local_manifests/ que podem conflitar no repo sync
shopt -s nullglob
extra_xmls=()
for existing in "$LOCAL_MANIFESTS_DIR"/*.xml; do
  name="$(basename "$existing")"
  is_managed=0
  for mf in "${MANAGED_MANIFESTS[@]}"; do
    if [ "$name" = "$mf" ]; then
      is_managed=1
      break
    fi
  done
  if [ "$is_managed" -eq 0 ]; then
    extra_xmls+=("$name")
  fi
done
shopt -u nullglob

if [ "${#extra_xmls[@]}" -gt 0 ]; then
  echo ""
  echo "[AVISO] Existem XMLs extras em $LOCAL_MANIFESTS_DIR que não são gerenciados por este repo:"
  for ex in "${extra_xmls[@]}"; do
    echo "        - $ex"
  done
  echo "        Verifique se eles não causam conflito de projetos duplicados no 'repo sync'."
fi

echo ""
echo "Manifests ativos em $LOCAL_MANIFESTS_DIR:"
ls -la "$LOCAL_MANIFESTS_DIR"
echo ""
echo "Próximo passo (na raiz $AOSP_ROOT):"
echo "  repo sync -c --no-tags --no-clone-bundle --force-sync -j8"
