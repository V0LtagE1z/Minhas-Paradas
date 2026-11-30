#!/usr/bin/env bash
# Backup-Restore.sh — restaura um backup do Backup_Termux.sh (tar + zstd) em cima do home e do usr do Termux.
# Uso: bash Backup-Restore.sh [--dry-run] [arquivo.tar.zst]
#   Sem arquivo: lista os termux_backup_*.tar.zst de ~/storage/shared/Documents (o mais novo primeiro) e pergunta qual.
#   --dry-run    confere o arquivo e a arquitetura e mostra o que faria, sem extrair nada
# Antes de tocar em qualquer coisa ele confere o arquivo inteiro (zstd -t: um arquivo truncado deixaria o usr pela metade e o
# Termux sem os binários) e a arquitetura do backup (uname -m; recusa se for outra). Depois pede confirmação.
# BACKUP_DIR (outra pasta), TERMUX_FILES e UNAME_M existem só para o teste.
# shortcut: não desfaz o que já foi instalado depois do backup (arquivos novos continuam lá) e não guarda o estado atual para
#   voltar atrás: se a extração falhar no meio, o Termux fica misturado. Upgrade: backup do estado atual antes de extrair.

set -u -o pipefail

TERMUX_FILES=${TERMUX_FILES:-/data/data/com.termux/files}
ARCH_M=${UNAME_M:-$(uname -m)}
INFO=termux-backup.info
DRY_RUN=0 BACKUP_FILE=""

log()  { echo "[ok] $*"; }
sim()  { echo "[sim] $*"; }
warn() { echo "[!!] $*" >&2; }
die()  { echo "[erro] $*" >&2; exit 1; }

while (($#)); do
  case $1 in
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,5p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) die "argumento desconhecido: $1 (veja --help)" ;;
    *) [[ -z $BACKUP_FILE ]] || die "só um arquivo por vez (recebi '$BACKUP_FILE' e '$1')"; BACKUP_FILE=$1 ;;
  esac
  shift
done

[[ -d $TERMUX_FILES ]] || die "não achei $TERMUX_FILES (isto roda dentro do Termux)"
if ! command -v zstd >/dev/null 2>&1; then
  if ((DRY_RUN)); then die "falta o zstd: pkg install zstd"; fi
  command -v pkg >/dev/null 2>&1 && pkg install -y zstd
  command -v zstd >/dev/null 2>&1 || die "falta o zstd: pkg install zstd"
fi
feed() { if command -v pv >/dev/null 2>&1; then pv -s "$(stat -c %s -- "$1")" -- "$1"; else cat -- "$1"; fi; }   # barra de progresso se houver pv

# ─── Qual backup ─────────────────────────────────────────────────────────────
if [[ -z $BACKUP_FILE ]]; then
  if [[ -z ${BACKUP_DIR:-} ]]; then
    [[ -d $HOME/storage/shared ]] || die "sem acesso ao armazenamento do celular: rode termux-setup-storage, aceite a permissão e tente de novo (ou passe o caminho do arquivo)"
    BACKUP_DIR=$HOME/storage/shared/Documents
  fi
  # O nome leva a data (AAAAMMDD_HHMMSS): ordem alfabética invertida = o mais novo primeiro.
  mapfile -t LIST < <(compgen -G "$BACKUP_DIR/termux_backup_*.tar.zst" | sort -r)
  ((${#LIST[@]})) || die "nenhum termux_backup_*.tar.zst em $BACKUP_DIR (passe o caminho do arquivo)"
  PICK=1
  if ((${#LIST[@]} > 1)); then
    echo "Backups em $BACKUP_DIR (o mais novo primeiro):"
    for i in "${!LIST[@]}"; do printf '  %d) %s  (%s)\n' $((i + 1)) "${LIST[i]##*/}" "$(du -h -- "${LIST[i]}" | cut -f1)"; done
    printf 'Qual restaurar? [1] '
    read -r PICK || PICK=1
    [[ -n $PICK ]] || PICK=1
    if ! [[ $PICK =~ ^[0-9]+$ ]] || ((PICK < 1 || PICK > ${#LIST[@]})); then die "escolha um número de 1 a ${#LIST[@]}"; fi
  fi
  BACKUP_FILE=${LIST[PICK - 1]}
fi
[[ -f $BACKUP_FILE ]] || die "não achei o arquivo $BACKUP_FILE"
echo "[..] backup escolhido: $BACKUP_FILE"

# ─── Conferências antes de tocar em qualquer coisa ───────────────────────────
echo "[..] conferindo o arquivo inteiro (zstd -t)"
feed "$BACKUP_FILE" | zstd -tq || die "o arquivo está corrompido ou truncado; nada foi restaurado"

# O termux-backup.info é o primeiro membro: ler só ele é rápido. Backup do script antigo não o tem (e o tar varreria o
# arquivo todo atrás dele), por isso o primeiro membro é conferido antes.
FIRST=$(zstd -dc -- "$BACKUP_FILE" 2>/dev/null | tar -tf - 2>/dev/null | head -n1)
BK_ARCH=""
if [[ $FIRST == "$INFO" ]]; then
  BK_ARCH=$(zstd -dc -- "$BACKUP_FILE" 2>/dev/null | tar -xOf - --occurrence=1 "$INFO" 2>/dev/null | sed -n 's/^arch=//p')
fi
if [[ -z $BK_ARCH ]]; then
  warn "este backup não registra a arquitetura (é de uma versão antiga do script): confirme que ele é deste aparelho ($ARCH_M)"
elif [[ $BK_ARCH != "$ARCH_M" ]]; then
  die "o backup é de $BK_ARCH e este Termux é $ARCH_M: restaurar deixaria o Termux sem binários que rodem; nada foi restaurado"
else
  log "arquitetura confere ($ARCH_M)"
fi

if ((DRY_RUN)); then
  sim "\$ pv/cat | zstd -dc | tar -xp --keep-directory-symlink --exclude=$INFO -C $TERMUX_FILES   (sobrescreve home e usr)"
  exit 0
fi

echo "[!!] Isto SOBRESCREVE arquivos em $TERMUX_FILES/home e $TERMUX_FILES/usr."
echo "     O que foi instalado depois do backup continua lá (nada é apagado)."
printf 'Continuar? (s/N) '
read -r ans || ans=n
[[ $ans == s || $ans == S ]] || { echo "Cancelado."; exit 0; }

echo "[..] restauração em curso"
feed "$BACKUP_FILE" | zstd -dc | tar -xp --keep-directory-symlink --exclude="$INFO" -C "$TERMUX_FILES"
rc=("${PIPESTATUS[@]}")
((rc[0] == 0 && rc[1] == 0 && rc[2] == 0)) || die "a restauração falhou (leitura ${rc[0]}, zstd ${rc[1]}, tar ${rc[2]}): o Termux pode estar com arquivos misturados"
log "restauração concluída"
echo "     Feche o Termux à força (force stop) e abra de novo para tudo carregar direito."
