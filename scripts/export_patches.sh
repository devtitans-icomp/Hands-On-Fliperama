#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AOSP_ROOT="$(cd "$REPO_DIR/../.." && pwd)"
PATCHES_DIR="$REPO_DIR/patches"
PROJECT_LIST="$AOSP_ROOT/.repo/project.list"

DRY_RUN=0

usage() {
  cat <<'EOF'
Uso: export_patches.sh [--dry-run]

Exporta as modificações feitas em repositórios nativos do AOSP para
device/Hands-On-Fliperama/patches/, de onde apply_patches.sh as reaplica
depois de um "repo sync --force-sync".

Opções:
  -n, --dry-run   Não escreve nada. Apenas lista as modificações encontradas
                  na árvore e compara cada uma com o patch já versionado:

                    [OK]            o patch versionado já descreve a modificação
                    [NOVO]          modificação sem patch correspondente
                    [DESATUALIZADO] o patch versionado difere da árvore
                    [ÓRFÃO]         patch versionado sem modificação na árvore

                  Sai com 0 se a árvore contiver apenas patches intencionais
                  (tudo [OK]) e com 1 se houver qualquer divergência.
  -h, --help      Mostra esta ajuda.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    -n|--dry-run) DRY_RUN=1 ;;
    -h|--help)    usage; exit 0 ;;
    *) echo "[ERRO] Opção desconhecida: $1"; echo; usage; exit 2 ;;
  esac
  shift
done

if [ ! -f "$PROJECT_LIST" ]; then
  echo "[ERRO] Arquivo $PROJECT_LIST não encontrado. Este repositório precisa estar em <AOSP_ROOT>/device/Hands-On-Fliperama."
  exit 1
fi

if [ "$DRY_RUN" -eq 0 ]; then
  mkdir -p "$PATCHES_DIR"
  rm -f "$PATCHES_DIR"/*.patch
else
  echo "== MODO --dry-run: nenhum arquivo será escrito ou removido =="
  echo ""
fi

exported=0
untracked_warnings=0
# Contadores do dry-run
n_ok=0
n_novo=0
n_desatualizado=0
# Patches que foram "casados" com alguma modificação da árvore (para achar órfãos).
vistos=""

while IFS= read -r proj; do
  [ -z "$proj" ] && continue
  proj_dir="$AOSP_ROOT/$proj"
  [ -d "$proj_dir" ] || continue

  # Captura alterações staged e unstaged em arquivos rastreados (ou marcados com git add -N)
  diff_content="$(git -C "$proj_dir" diff HEAD --binary 2>/dev/null || true)"
  if [ -n "$diff_content" ]; then
    patch_name="${proj//\//__}.patch"
    patch_file="$PATCHES_DIR/$patch_name"

    if [ "$DRY_RUN" -eq 1 ]; then
      vistos="$vistos $patch_name"
      if [ ! -f "$patch_file" ]; then
        echo "[NOVO]          $proj -> patches/$patch_name (ainda não versionado)"
        n_novo=$((n_novo + 1))
      elif printf "%s\n" "$diff_content" | cmp -s - "$patch_file"; then
        echo "[OK]            $proj -> patches/$patch_name"
        n_ok=$((n_ok + 1))
      else
        echo "[DESATUALIZADO] $proj -> patches/$patch_name (a árvore mudou desde a última exportação)"
        n_desatualizado=$((n_desatualizado + 1))
      fi
    else
      printf "%s\n" "$diff_content" > "$patch_file"
      echo "[EXPORTADO] $proj -> patches/$patch_name"
    fi
    exported=$((exported + 1))
  fi

  # Avisa se houver arquivos novos não rastreados dentro de um repo nativo do AOSP
  untracked="$(git -C "$proj_dir" ls-files --others --exclude-standard 2>/dev/null || true)"
  if [ -n "$untracked" ]; then
    echo "[AVISO] Arquivos não rastreados em '$proj' (não incluídos no patch):"
    echo "$untracked" | sed 's/^/        /'
    echo "        -> Se quiser incluí-los no patch, rode 'git -C $proj add -N <arquivo>' e reexecute este script."
    untracked_warnings=$((untracked_warnings + 1))
  fi
done < "$PROJECT_LIST"

echo ""

if [ "$DRY_RUN" -eq 1 ]; then
  # Patch versionado que não corresponde a nenhuma modificação da árvore.
  n_orfao=0
  shopt -s nullglob
  for f in "$PATCHES_DIR"/*.patch; do
    base="$(basename "$f")"
    case " $vistos " in
      *" $base "*) ;;
      *) echo "[ÓRFÃO]         patches/$base (nenhuma modificação correspondente na árvore)"
         n_orfao=$((n_orfao + 1)) ;;
    esac
  done
  shopt -u nullglob
  [ "$n_orfao" -gt 0 ] && echo ""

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

echo "Concluído: $exported patch(es) exportado(s) em $PATCHES_DIR."
if [ "$untracked_warnings" -gt 0 ]; then
  echo "Atenção: $untracked_warnings repositório(s) possuem arquivos não rastreados (veja avisos acima)."
fi
