#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AOSP_ROOT="$(cd "$REPO_DIR/../.." && pwd)"
PATCHES_DIR="$REPO_DIR/patches"

MODE="apply"
TARGETS=()

usage() {
  cat <<EOF
Uso: $(basename "$0") [opções] [patch_ou_projeto ...]

Aplica, valida ou reverte os arquivos .patch de device/Hands-On-Fliperama/patches/
nos respectivos repositórios da árvore do AOSP.

Opções:
  -c, --check     Apenas valida os patches sem alterar nenhum arquivo
  -R, --revert    Reverte os patches aplicados (útil antes de 'repo sync')
  -h, --help      Exibe esta ajuda

Exemplos:
  $(basename "$0")                          # Aplica todos os patches (com pré-validação)
  $(basename "$0") --check                  # Verifica status/conflitos sem alterar nada
  $(basename "$0") --revert                 # Reverte todos os patches aplicados
  $(basename "$0") external/minigbm         # Atua somente no patch de external/minigbm
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    -c|--check)
      MODE="check"
      shift
      ;;
    -R|--revert)
      MODE="revert"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    --)
      shift
      while [ "$#" -gt 0 ]; do
        TARGETS+=("$1")
        shift
      done
      ;;
    -*)
      echo "[ERRO] Opção desconhecida: $1" >&2
      usage >&2
      exit 1
      ;;
    *)
      TARGETS+=("$1")
      shift
      ;;
  esac
done

if [ ! -d "$PATCHES_DIR" ]; then
  echo "[INFO] Pasta patches/ não encontrada. Nada para processar."
  exit 0
fi

# Resolve lista de arquivos .patch a processar
patches=()
if [ "${#TARGETS[@]}" -gt 0 ]; then
  for raw in "${TARGETS[@]}"; do
    if [ -f "$raw" ]; then
      patches+=("$raw")
    elif [ -f "$PATCHES_DIR/$raw" ]; then
      patches+=("$PATCHES_DIR/$raw")
    else
      norm="${raw#"$AOSP_ROOT"/}"
      norm="${norm#./}"
      norm="${norm%/}"
      candidate="$PATCHES_DIR/${norm//\//__}.patch"
      if [ -f "$candidate" ]; then
        patches+=("$candidate")
      else
        echo "[ERRO] Patch não encontrado para '$raw' (esperado: $candidate)." >&2
        exit 1
      fi
    fi
  done
else
  shopt -s nullglob
  patches=("$PATCHES_DIR"/*.patch)
  shopt -u nullglob
fi

if [ "${#patches[@]}" -eq 0 ]; then
  echo "[INFO] Nenhum arquivo .patch encontrado em $PATCHES_DIR."
  exit 0
fi

# Fase 1: Pré-validação completa (evita aplicar metade dos patches em caso de conflito)
to_process=()
skipped=0
errors=0

for patch_file in "${patches[@]}"; do
  patch_name="$(basename "$patch_file")"
  base="$(basename "$patch_file" .patch)"
  proj="${base//__/\/}"
  proj_dir="$AOSP_ROOT/$proj"

  if [ ! -s "$patch_file" ]; then
    echo "[ERRO] Arquivo de patch vazio: $patch_name" >&2
    errors=$((errors + 1))
    continue
  fi

  if [ ! -d "$proj_dir" ] || [ ! -e "$proj_dir/.git" ]; then
    echo "[ERRO] Repositório alvo não encontrado no AOSP: $proj (patch: $patch_name)" >&2
    errors=$((errors + 1))
    continue
  fi

  if [ "$MODE" = "revert" ]; then
    if git -C "$proj_dir" apply --reverse --check --whitespace=nowarn "$patch_file" 2>/dev/null; then
      to_process+=("$patch_file")
    elif git -C "$proj_dir" apply --check --whitespace=nowarn "$patch_file" 2>/dev/null; then
      echo "[OK - JÁ LIMPO]    $proj ($patch_name)"
      skipped=$((skipped + 1))
    else
      err_msg="$(git -C "$proj_dir" apply --reverse --check --whitespace=nowarn "$patch_file" 2>&1 || true)"
      echo "[ERRO] Não foi possível reverter $patch_name em $proj:" >&2
      printf "%s\n" "$err_msg" | sed 's/^/       /' >&2
      echo "       Verifique alterações locais com: git -C $proj status" >&2
      errors=$((errors + 1))
    fi
  else
    if git -C "$proj_dir" apply --reverse --check --whitespace=nowarn "$patch_file" 2>/dev/null; then
      echo "[OK - JÁ APLICADO] $proj ($patch_name)"
      skipped=$((skipped + 1))
    elif git -C "$proj_dir" apply --check --whitespace=nowarn "$patch_file" 2>/dev/null; then
      if [ "$MODE" = "check" ]; then
        echo "[PRONTO]           $proj ($patch_name)"
      fi
      to_process+=("$patch_file")
    else
      err_msg="$(git -C "$proj_dir" apply --check --whitespace=nowarn "$patch_file" 2>&1 || true)"
      echo "[ERRO] Conflito ao validar $patch_name em $proj:" >&2
      printf "%s\n" "$err_msg" | sed 's/^/       /' >&2
      dirty="$(git -C "$proj_dir" status --short 2>/dev/null || true)"
      if [ -n "$dirty" ]; then
        echo "       Arquivos modificados em $proj (pode haver uma versão antiga do patch aplicada):" >&2
        printf "%s\n" "$dirty" | sed 's/^/       /' >&2
        echo "       Dica: inspecione 'git -C $proj diff' ou limpe com 'git -C $proj checkout -- .' e tente novamente." >&2
      fi
      errors=$((errors + 1))
    fi
  fi
done

if [ "$errors" -gt 0 ]; then
  echo "" >&2
  echo "Abortado: $errors erro(s) na pré-validação. Nenhum repositório foi modificado." >&2
  exit 1
fi

if [ "$MODE" = "check" ]; then
  echo ""
  echo "Validação concluída: ${#to_process[@]} pronto(s) para aplicar, $skipped já aplicado(s)."
  exit 0
fi

# Fase 2: Execução (somente se todos os patches passaram na pré-validação)
processed=0
for patch_file in "${to_process[@]}"; do
  patch_name="$(basename "$patch_file")"
  base="$(basename "$patch_file" .patch)"
  proj="${base//__/\/}"
  proj_dir="$AOSP_ROOT/$proj"

  if [ "$MODE" = "revert" ]; then
    git -C "$proj_dir" apply --reverse --whitespace=nowarn "$patch_file"
    echo "[REVERTIDO]        $proj ($patch_name)"
  else
    git -C "$proj_dir" apply --whitespace=nowarn "$patch_file"
    echo "[APLICADO]         $proj ($patch_name)"
  fi
  processed=$((processed + 1))
done

echo ""
if [ "$MODE" = "revert" ]; then
  echo "Concluído: $processed revertido(s), $skipped já estava(m) limpo(s)."
else
  echo "Concluído: $processed aplicado(s), $skipped já estava(m) aplicado(s)."
fi
