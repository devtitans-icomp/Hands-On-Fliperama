#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AOSP_ROOT="$(cd "$REPO_DIR/../.." && pwd)"
PATCHES_DIR="$REPO_DIR/patches"
PROJECT_LIST="$AOSP_ROOT/.repo/project.list"
SELF_REL_PATH="${REPO_DIR#"$AOSP_ROOT"/}"

default_jobs() {
  local cpus=4
  if command -v nproc >/dev/null 2>&1; then
    cpus="$(nproc)"
  fi
  if [ "$cpus" -gt 16 ]; then
    cpus=16
  elif [ "$cpus" -lt 1 ]; then
    cpus=1
  fi
  echo "$cpus"
}

JOBS="$(default_jobs)"
DRY_RUN=0
TARGETS=()

usage() {
  cat <<EOF
Uso: $(basename "$0") [opções] [caminho_do_projeto ...]

Varre repositórios nativos do AOSP em paralelo e exporta alterações locais
(incluindo commits locais sobre a revisão do manifest) como arquivos .patch em:
  device/Hands-On-Fliperama/patches/

Opções:
  -j, --jobs <N>    Número de workers em paralelo (padrão: $JOBS)
  -n, --dry-run     Não escreve nem remove arquivos: compara a árvore com os
                    patches versionados ([OK], [NOVO], [DESATUALIZADO], [ÓRFÃO]);
                    sai com 0 se tudo estiver em dia e com 1 se houver divergência
  -h, --help        Exibe esta ajuda

Exemplos:
  $(basename "$0")                            # Varre todos os projetos do AOSP em paralelo
  $(basename "$0") --dry-run                  # Valida se a árvore coincide com patches/
  $(basename "$0") external/minigbm           # Exporta/atualiza somente external/minigbm
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    -j|--jobs)
      if [ "$#" -lt 2 ] || ! [[ "$2" =~ ^[0-9]+$ ]] || [ "$2" -lt 1 ]; then
        echo "[ERRO] Valor inválido para $1 (informe um inteiro >= 1)." >&2
        exit 1
      fi
      JOBS="$2"
      shift 2
      ;;
    -n|--dry-run)
      DRY_RUN=1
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
      exit 2
      ;;
    *)
      TARGETS+=("$1")
      shift
      ;;
  esac
done

if [ ! -f "$PROJECT_LIST" ]; then
  echo "[ERRO] Arquivo $PROJECT_LIST não encontrado." >&2
  echo "Este repositório precisa estar em <AOSP_ROOT>/device/Hands-On-Fliperama após o 'repo sync'." >&2
  exit 1
fi

# Descobre a branch/tag ativa do manifest do AOSP para capturar também commits locais sobre ela
MANIFEST_BRANCH=""
if [ -d "$AOSP_ROOT/.repo/manifests" ]; then
  current_merge="$(git -C "$AOSP_ROOT/.repo/manifests" config --get branch.default.merge 2>/dev/null || true)"
  MANIFEST_BRANCH="${current_merge#refs/heads/}"
fi

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/fliperama-export-patches.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT

STAGE_PATCHES_DIR="$TMP_DIR/patches"
META_DIR="$TMP_DIR/meta"
ERR_DIR="$TMP_DIR/errors"
WARN_DIR="$TMP_DIR/warnings"
mkdir -p "$STAGE_PATCHES_DIR" "$META_DIR" "$ERR_DIR" "$WARN_DIR"

# Monta lista de projetos a inspecionar (todos do .repo/project.list ou somente os informados)
TARGET_MODE=0
TARGETS_FILE="$TMP_DIR/targets.list"
: > "$TARGETS_FILE"

if [ "${#TARGETS[@]}" -gt 0 ]; then
  TARGET_MODE=1
  for raw in "${TARGETS[@]}"; do
    proj="${raw#"$AOSP_ROOT"/}"
    proj="${proj#./}"
    proj="${proj%/}"
    if [ -z "$proj" ] || [ "$proj" = "$SELF_REL_PATH" ]; then
      echo "[AVISO] Ignorando alvo inválido ou próprio repositório: $raw" >&2
      continue
    fi
    if [ ! -e "$AOSP_ROOT/$proj/.git" ]; then
      echo "[ERRO] Diretório alvo não é um repositório Git válido no AOSP: $proj" >&2
      exit 1
    fi
    printf "%s\n" "$proj" >> "$TARGETS_FILE"
  done
  sort -u "$TARGETS_FILE" -o "$TARGETS_FILE"
else
  awk -v self="$SELF_REL_PATH" 'NF && $0 != self { print }' "$PROJECT_LIST" > "$TARGETS_FILE"
fi

# Worker executado por projeto (em paralelo via xargs)
WORKER_SCRIPT="$TMP_DIR/worker.sh"
cat > "$WORKER_SCRIPT" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

proj="$1"
proj_dir="$AOSP_ROOT/$proj"

[ -e "$proj_dir/.git" ] || exit 0

safe_id="${proj//\//__}"

# Resolve referência base limpa do manifest (se existir), caindo para HEAD
base_ref="HEAD"
used_manifest_ref=0
if [ -n "${MANIFEST_BRANCH:-}" ]; then
  if git -C "$proj_dir" rev-parse --verify -q "refs/remotes/m/${MANIFEST_BRANCH}^{commit}" >/dev/null 2>&1; then
    base_ref="refs/remotes/m/${MANIFEST_BRANCH}^{commit}"
    used_manifest_ref=1
  fi
fi

tmp_patch="$STAGE_PATCHES_DIR/${safe_id}.patch"

# Flags fixas garantem patches portáveis independentemente do ~/.gitconfig do usuário
if ! git -C "$proj_dir" \
  -c diff.noprefix=false \
  -c diff.mnemonicPrefix=false \
  diff "$base_ref" --binary --no-ext-diff --no-color > "$tmp_patch" 2>"$ERR_DIR/${safe_id}.err"; then
  rm -f "$tmp_patch"
  exit 1
fi
rm -f "$ERR_DIR/${safe_id}.err"

if [ -s "$tmp_patch" ]; then
  if [[ "$proj" == *"__"* ]]; then
    printf "Caminho do projeto contém '__', incompatível com o esquema de nomes de patch: %s\n" "$proj" > "$ERR_DIR/${safe_id}.err"
    rm -f "$tmp_patch"
    exit 1
  fi

  extra_note=""
  if [ "$used_manifest_ref" -eq 1 ]; then
    head_sha="$(git -C "$proj_dir" rev-parse -q HEAD 2>/dev/null || true)"
    base_sha="$(git -C "$proj_dir" rev-parse -q "$base_ref" 2>/dev/null || true)"
    if [ -n "$head_sha" ] && [ -n "$base_sha" ] && [ "$head_sha" != "$base_sha" ]; then
      extra_note=" (inclui commits locais sobre m/${MANIFEST_BRANCH})"
    fi
  fi
  printf "%s\t%s\t%s\n" "$proj" "${safe_id}.patch" "$extra_note" > "$META_DIR/${safe_id}.meta"
else
  rm -f "$tmp_patch"
fi

# Detecta arquivos novos não rastreados (ignorados pelo git diff sem 'git add -N')
untracked="$(git -C "$proj_dir" ls-files --others --exclude-standard 2>/dev/null || true)"
if [ -n "$untracked" ]; then
  {
    printf "%s\n" "$proj"
    printf "%s\n" "$untracked"
  } > "$WARN_DIR/${safe_id}.warn"
fi
EOF
chmod +x "$WORKER_SCRIPT"

export AOSP_ROOT MANIFEST_BRANCH STAGE_PATCHES_DIR META_DIR ERR_DIR WARN_DIR

total_repos="$(wc -l < "$TARGETS_FILE" | tr -d ' ')"
if [ "$total_repos" -eq 0 ]; then
  echo "[INFO] Nenhum repositório para inspecionar."
  exit 0
fi

if [ "$DRY_RUN" -eq 1 ]; then
  echo "== MODO --dry-run: nenhum arquivo será escrito ou removido =="
fi
echo "Inspecionando $total_repos repositório(s) do AOSP (workers: $JOBS)..."

# Executa workers em paralelo
if ! xargs -a "$TARGETS_FILE" -P "$JOBS" -I {} "$WORKER_SCRIPT" {}; then
  echo "" >&2
  echo "[ERRO] Falha durante a varredura de um ou mais repositórios:" >&2
  shopt -s nullglob
  for ef in "$ERR_DIR"/*.err; do
    echo "  - $(basename "$ef" .err): $(cat "$ef")" >&2
  done
  shopt -u nullglob
  echo "Nenhum arquivo em $PATCHES_DIR foi alterado." >&2
  exit 1
fi

shopt -s nullglob
meta_files=("$META_DIR"/*.meta)
warn_files=("$WARN_DIR"/*.warn)
shopt -u nullglob

# Função auxiliar para exibir avisos de arquivos novos não rastreados
print_untracked_warnings() {
  local count=0
  if [ "${#warn_files[@]}" -gt 0 ]; then
    echo ""
    for wf in $(printf "%s\n" "${warn_files[@]}" | sort); do
      local wproj
      wproj="$(head -n 1 "$wf")"
      echo "[AVISO] Arquivos não rastreados em '$wproj' (não incluídos no patch):"
      tail -n +2 "$wf" | sed 's/^/        /'
      echo "        -> Para incluí-los no patch, rode: git -C $wproj add -N <arquivo>"
      count=$((count + 1))
    done
  fi
  untracked_warnings="$count"
}

untracked_warnings=0

if [ "$DRY_RUN" -eq 1 ]; then
  n_ok=0
  n_novo=0
  n_desatualizado=0
  n_orfao=0
  vistos=""

  if [ "${#meta_files[@]}" -gt 0 ]; then
    while IFS=$'\t' read -r proj patch_name extra_note; do
      vistos="$vistos $patch_name"
      stage_file="$STAGE_PATCHES_DIR/$patch_name"
      existing_file="$PATCHES_DIR/$patch_name"
      if [ ! -f "$existing_file" ]; then
        echo "[NOVO]          $proj -> patches/$patch_name (ainda não versionado)$extra_note"
        n_novo=$((n_novo + 1))
      elif cmp -s "$stage_file" "$existing_file"; then
        echo "[OK]            $proj -> patches/$patch_name$extra_note"
        n_ok=$((n_ok + 1))
      else
        echo "[DESATUALIZADO] $proj -> patches/$patch_name (a árvore mudou desde a última exportação)$extra_note"
        n_desatualizado=$((n_desatualizado + 1))
      fi
    done < <(cat "${meta_files[@]}" | sort)
  fi

  # Detecta patches órfãos (versionados em patches/, mas sem modificação correspondente na árvore)
  if [ "$TARGET_MODE" -eq 1 ]; then
    while IFS= read -r proj; do
      [ -z "$proj" ] && continue
      patch_name="${proj//\//__}.patch"
      if [ -f "$PATCHES_DIR/$patch_name" ] && [ ! -f "$STAGE_PATCHES_DIR/$patch_name" ]; then
        echo "[ÓRFÃO]         patches/$patch_name (nenhuma modificação correspondente na árvore)"
        n_orfao=$((n_orfao + 1))
      fi
    done < "$TARGETS_FILE"
  else
    shopt -s nullglob
    for f in "$PATCHES_DIR"/*.patch; do
      base="$(basename "$f")"
      case " $vistos " in
        *" $base "*) ;;
        *)
          echo "[ÓRFÃO]         patches/$base (nenhuma modificação correspondente na árvore)"
          n_orfao=$((n_orfao + 1))
          ;;
      esac
    done
    shopt -u nullglob
  fi

  print_untracked_warnings

  echo ""
  echo "Resumo: $n_ok em dia, $n_novo novo(s), $n_desatualizado desatualizado(s), $n_orfao órfão(s)."
  if [ "$untracked_warnings" -gt 0 ]; then
    echo "Atenção: $untracked_warnings repositório(s) possuem arquivos não rastreados (veja avisos acima)."
  fi

  if [ "$n_novo" -eq 0 ] && [ "$n_desatualizado" -eq 0 ] && [ "$n_orfao" -eq 0 ]; then
    echo "Árvore limpa: contém apenas as modificações intencionais já versionadas em patches/."
    exit 0
  fi
  echo "Divergência encontrada. Rode 'scripts/export_patches.sh' (sem --dry-run) para sincronizar patches/."
  exit 1
fi

# Modo de escrita: aplica mudanças em patches/ somente após varredura bem-sucedida
exported=0
if [ "${#meta_files[@]}" -gt 0 ]; then
  while IFS=$'\t' read -r proj patch_name extra_note; do
    echo "[EXPORTADO] $proj -> patches/$patch_name$extra_note"
    exported=$((exported + 1))
  done < <(cat "${meta_files[@]}" | sort)
fi

removed=0
mkdir -p "$PATCHES_DIR"
if [ "$TARGET_MODE" -eq 1 ]; then
  while IFS= read -r proj; do
    [ -z "$proj" ] && continue
    patch_name="${proj//\//__}.patch"
    if [ -f "$STAGE_PATCHES_DIR/$patch_name" ]; then
      mv -f "$STAGE_PATCHES_DIR/$patch_name" "$PATCHES_DIR/$patch_name"
    elif [ -f "$PATCHES_DIR/$patch_name" ]; then
      rm -f "$PATCHES_DIR/$patch_name"
      echo "[REMOVIDO]  $proj -> patches/$patch_name (sem alterações locais)"
      removed=$((removed + 1))
    fi
  done < "$TARGETS_FILE"
else
  rm -f "$PATCHES_DIR"/*.patch
  shopt -s nullglob
  staged=("$STAGE_PATCHES_DIR"/*.patch)
  shopt -u nullglob
  if [ "${#staged[@]}" -gt 0 ]; then
    mv -f "${staged[@]}" "$PATCHES_DIR/"
  fi
fi

print_untracked_warnings

echo ""
if [ "$removed" -gt 0 ]; then
  echo "Concluído: $exported patch(es) exportado(s) e $removed removido(s) em $PATCHES_DIR."
else
  echo "Concluído: $exported patch(es) exportado(s) em $PATCHES_DIR."
fi

if [ "$untracked_warnings" -gt 0 ]; then
  echo "Atenção: $untracked_warnings repositório(s) possuem arquivos não rastreados (veja avisos acima)."
fi
