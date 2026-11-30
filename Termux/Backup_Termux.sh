#!/usr/bin/env bash
# Backup_Termux.sh — backup (tar + zstd) do home e do usr do Termux, em ~/storage/shared/Documents.
# Uso: bash Backup_Termux.sh [--dry-run] [--nivel=N]
#   --dry-run   mostra o destino e o comando, sem gravar nada
#   --nivel=N   nível do zstd, de 1 a 19 (padrão 19; 12 poupa um celular fraco)
# O arquivo vai para termux_backup_AAAAMMDD_HHMMSS.tar.zst. Ele nasce como .partial e só ganha o nome final depois de passar
# no zstd -t: uma falha no meio nunca deixa um backup de aparência válida (o restore escolhe sempre o mais novo).
# O primeiro membro do tar (termux-backup.info) guarda a arquitetura (uname -m): o Backup-Restore.sh recusa restaurar
# numa arquitetura diferente, que deixaria o Termux sem um único binário que rode.
# BACKUP_DIR (outra pasta), TERMUX_FILES e UNAME_M existem só para o teste.
# shortcut: não é incremental nem retoma: refaz tudo. Se o processo morrer com kill -9, o .partial sobra (o trap não roda).

set -u -o pipefail

TERMUX_FILES=${TERMUX_FILES:-/data/data/com.termux/files}
ARCH_M=${UNAME_M:-$(uname -m)}
INFO=termux-backup.info
DRY_RUN=0 NIVEL=19

log()  { echo "[ok] $*"; }
sim()  { echo "[sim] $*"; }
warn() { echo "[!!] $*" >&2; }
die()  { echo "[erro] $*" >&2; exit 1; }

while (($#)); do
  case $1 in
    --dry-run) DRY_RUN=1 ;;
    --nivel=*) NIVEL=${1#*=}; [[ $NIVEL =~ ^([1-9]|1[0-9])$ ]] || die "--nivel vai de 1 a 19 (recebi '$NIVEL')" ;;
    -h|--help) sed -n '2,5p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "argumento desconhecido: $1 (veja --help)" ;;
  esac
  shift
done

# Sem o armazenamento do celular o mkdir -p criaria ~/storage/shared/Documents dentro do próprio Termux: o backup ficaria no
# mesmo lugar que se perde ao limpar os dados do app, que é justamente o que ele deveria proteger.
if [[ -z ${BACKUP_DIR:-} ]]; then
  [[ -d $HOME/storage/shared ]] || die "sem acesso ao armazenamento do celular: rode termux-setup-storage, aceite a permissão e tente de novo"
  BACKUP_DIR=$HOME/storage/shared/Documents
fi
[[ -d $TERMUX_FILES/home && -d $TERMUX_FILES/usr ]] || die "não achei home e usr em $TERMUX_FILES (isto roda dentro do Termux)"

if ! command -v zstd >/dev/null 2>&1; then
  if ((DRY_RUN)); then sim "falta o zstd: o backup de verdade o instalaria (pkg install -y zstd)"
  else
    command -v pkg >/dev/null 2>&1 && pkg install -y zstd
    command -v zstd >/dev/null 2>&1 || die "falta o zstd: pkg install zstd"
  fi
fi

OUT=$BACKUP_DIR/termux_backup_$(date +%Y%m%d_%H%M%S).tar.zst
PART=$OUT.partial META=""
trap '[[ -z $PART ]] || rm -f -- "$PART"; [[ -z $META ]] || rm -rf -- "$META"' EXIT

# O que fica de fora: o atalho para o armazenamento do celular (senão o tar copiaria o celular inteiro), o cache do home e os
# .deb baixados pelo apt. Só o CONTEÚDO sai (a pasta fica): um "*/cache/*" solto levaria junto arquivos de pacotes que têm
# uma pasta chamada cache (o lib/cache do npm, por exemplo).
EXCL=(--exclude=home/storage '--exclude=home/.cache/*' '--exclude=usr/var/cache/apt/archives/*.deb')

# O tamanho só alimenta a barra do pv (é aproximado); sem pv o backup roda igual, sem barra.
cd "$TERMUX_FILES" || die "não consegui entrar em $TERMUX_FILES"
TOTAL=$(du -sb --exclude=.cache home usr 2>/dev/null | awk '{s+=$1} END {print s+0}')
if command -v pv >/dev/null 2>&1; then PV=(pv -s "$TOTAL"); else PV=(cat); fi

if ((DRY_RUN)); then
  sim "destino: $OUT"
  sim "a ler: cerca de $((TOTAL / 1048576)) MiB (home e usr; sem home/storage, home/.cache e os .deb do apt), arquitetura $ARCH_M"
  printf -v EXQ '%q ' "${EXCL[@]}"   # entre aspas de shell: dá para copiar a linha sem o * virar glob
  sim "\$ tar -cp ${EXQ}-C $TERMUX_FILES home usr | ${PV[0]} | zstd -T0 -$NIVEL > $PART   (depois zstd -t e mv para o nome final)"
  exit 0
fi

mkdir -p -- "$BACKUP_DIR" || die "não consegui criar $BACKUP_DIR"
META=$(mktemp -d "${TMPDIR:-/tmp}/termux-backup.XXXXXX") || die "não consegui criar a pasta temporária"
printf 'arch=%s\ndata=%s\n' "$ARCH_M" "$(date +%Y-%m-%dT%H:%M:%S)" > "$META/$INFO"

echo "[..] backup em curso: $OUT"
tar -cp "${EXCL[@]}" -C "$META" "$INFO" -C "$TERMUX_FILES" home usr | "${PV[@]}" | zstd -q -T0 "-$NIVEL" > "$PART"
rc=("${PIPESTATUS[@]}")
# tar sai com 1 quando um arquivo muda enquanto é lido (o histórico do zsh, por exemplo): o arquivo vale. 2 ou mais é falha.
((rc[0] <= 1 && rc[1] == 0 && rc[2] == 0)) || die "o backup falhou (tar ${rc[0]}, leitura ${rc[1]}, zstd ${rc[2]}); nada foi guardado"
((rc[0] == 0)) || warn "alguns arquivos mudaram durante o backup (normal com o Termux aberto); o resto está inteiro"

echo "[..] conferindo o arquivo (zstd -t)"
zstd -tq "$PART" || die "o arquivo gerado não passou no zstd -t; nada foi guardado"
mv -- "$PART" "$OUT" && PART=""
log "backup concluído ($(du -h -- "$OUT" | cut -f1)): $OUT"
