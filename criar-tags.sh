#!/usr/bin/env bash
# criar-tags.sh: cria as tags git vX.Y.Z que ainda faltam, lendo o CHANGELOG.md.
# Cada versão tem, logo abaixo do título "## [X.Y.Z] - data", uma linha com "PR #N" ou com "commit `abc1234`".
# A tag (anotada) vai no commit de merge desse PR na main, ou no commit citado. Versão sem nenhum dos dois é ignorada.
# Uso: bash criar-tags.sh [--dry-run|-n] [--enviar]     (--enviar: git push origin --tags no fim)
# shortcut: só acha PR mesclado com o botão "Create a merge commit" ("Merge pull request #N from ..."); squash e rebase não, e a busca teria de mudar.
set -euo pipefail

DRY=0 ENVIAR=0
for a in "$@"; do
  case $a in
    --dry-run|-n) DRY=1 ;;
    --enviar) ENVIAR=1 ;;
    *) echo "[erro] opção desconhecida: $a (use --dry-run ou --enviar)" >&2; exit 2 ;;
  esac
done

cd "$(dirname "$0")"
[[ $(git rev-parse --is-shallow-repository) == false ]] || { echo "[erro] clone raso, sem os merges: rode git fetch --unshallow" >&2; exit 1; }
git rev-parse -q --verify main >/dev/null || { echo "[erro] não achei a branch main" >&2; exit 1; }

# uma linha "versão|tipo|id" por versão do CHANGELOG (tipo: pr, commit ou nada)
mapa=$(awk '
  /^## \[[0-9]+\.[0-9]+\.[0-9]+\]/ { v = $2; gsub(/[][]/, "", v); espera = 1; next }
  espera && NF {
    espera = 0
    if (match($0, /PR #[0-9]+/)) print v "|pr|" substr($0, RSTART + 4, RLENGTH - 4)
    else if (match($0, /commit `[0-9a-f]+`/)) print v "|commit|" substr($0, RSTART + 8, RLENGTH - 9)
    else print v "|nada|"
  }' CHANGELOG.md)

criadas=0 erros=0
while IFS='|' read -r v tipo id; do
  [[ -n $v ]] || continue
  tag="v$v"
  if git rev-parse -q --verify "refs/tags/$tag" >/dev/null; then echo "[ok] $tag já existe"; continue; fi
  c=
  case $tipo in
    pr) c=$(git log -1 --first-parent --format=%H --grep="^Merge pull request #$id from " main) ;;
    commit) c=$(git rev-parse -q --verify "$id^{commit}" || true)
            [[ -z $c ]] || git merge-base --is-ancestor "$c" main || c= ;;
    *) echo "[..] $tag: sem PR nem commit no CHANGELOG, ignorada"; continue ;;
  esac
  if [[ -z $c ]]; then
    echo "[!!] $tag: não achei o commit ($tipo $id) na main; mescle e rode de novo"; erros=1; continue
  fi
  if (( DRY )); then
    echo "[dry] criaria $tag em ${c:0:7}"
  else
    git tag -a "$tag" -m "Versão $v" "$c"
    echo "[ok] $tag criada em ${c:0:7}"; criadas=$((criadas + 1))
  fi
done <<< "$mapa"

if (( ENVIAR )); then
  if (( DRY )); then echo "[dry] git push origin --tags"; else git push origin --tags; fi
elif (( criadas )); then
  echo "[..] para enviar: bash criar-tags.sh --enviar   (ou git push origin --tags)"
fi
exit "$erros"
