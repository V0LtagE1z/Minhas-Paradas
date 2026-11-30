#!/usr/bin/env bash
# Teste do Termux/Backup_Termux.sh e do Termux/Backup-Restore.sh: tar e zstd de verdade (e pv, se houver), numa árvore de
# mentira (TERMUX_FILES) dentro de um diretório temporário. Nada fora dele é lido ou escrito. Uso: bash tests/termux-backup.test.sh
set -u
here=$(dirname "$(readlink -f -- "${BASH_SOURCE[0]}")")
command -v zstd >/dev/null 2>&1 && command -v tar >/dev/null 2>&1 || { echo "termux-backup.test.sh: pulado (precisa de zstd e tar)"; exit 0; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
BK=$here/../Termux/Backup_Termux.sh RS=$here/../Termux/Backup-Restore.sh
tf=$tmp/files dest=$tmp/Documents HOME_T=$tmp/home
mkdir -p "$HOME_T" "$tmp/fake"
fail=0

runx() {  # [VAR=valor ...] comando... — o ambiente do Termux de mentira; stdin vem de $IN (padrão: vazio = fim da entrada); saída em $out e $rc
  out=$(env TERMUX_FILES="$tf" BACKUP_DIR="$dest" UNAME_M=aarch64 HOME="$HOME_T" TMPDIR="$tmp" "$@" 2>&1 <"${IN:-/dev/null}"); rc=$?
}
has()   { grep -qF -- "$1" <<<"$out" || { echo "FALHOU: faltou \"$1\""; echo "$out" | sed 's/^/    | /' | head -8; fail=1; }; }
hasnt() { ! grep -qF -- "$1" <<<"$out" || { echo "FALHOU: não devia ter \"$1\""; fail=1; }; }
rcis()  { [[ $rc == "$1" ]] || { echo "FALHOU: código $rc, esperava $1"; echo "$out" | sed 's/^/    | /' | head -8; fail=1; }; }
rcnot() { [[ $rc != 0 ]] || { echo "FALHOU: devia ter falhado (código 0)"; fail=1; }; }
marker() { cat "$tf/home/marker" 2>/dev/null; }
tree() {  # marcador — uma árvore nova do Termux: o que deve e o que não deve entrar no backup
  rm -rf "$tf"; mkdir -p "$tf/home/.cache" "$tf/home/storage" "$tf/usr/bin" "$tf/usr/var/cache/apt/archives" \
    "$tf/usr/lib/node_modules/npm/node_modules/make-fetch-happen/lib/cache"
  echo "$1" > "$tf/home/marker"; echo h > "$tf/home/.zshrc"; echo bin-"$1" > "$tf/usr/bin/tool"
  echo c > "$tf/home/.cache/junk"; echo p > "$tf/home/storage/foto.jpg"; echo d > "$tf/usr/var/cache/apt/archives/foo.deb"
  echo e > "$tf/usr/lib/node_modules/npm/node_modules/make-fetch-happen/lib/cache/entry.js"
}
members() { zstd -dc -- "$1" | tar -tf -; }
one() { ls "$dest"/termux_backup_*.tar.zst 2>/dev/null | head -1; }

# ── Backup ──
tree v1
runx bash "$BK" --dry-run
rcis 0; has '[sim] destino:'; has '--exclude=home/.cache/\*'; [[ ! -e $dest ]] || { echo "FALHOU: --dry-run criou $dest"; fail=1; }
runx bash "$BK" --nivel=0; rcnot; has '--nivel vai de 1 a 19'
runx bash "$BK" --bobagem; rcnot; has 'argumento desconhecido'
runx bash "$BK" --nivel=3
rcis 0; has '[ok] backup concluído'
f=$(one); [[ $f =~ /termux_backup_[0-9]{8}_[0-9]{6}\.tar\.zst$ ]] || { echo "FALHOU: nome do backup fora do padrão: $f"; fail=1; }
[[ -z $(ls "$dest" | grep -v '\.tar\.zst$') ]] || { echo "FALHOU: sobrou outra coisa em $dest: $(ls "$dest")"; fail=1; }   # nada de .partial
zstd -tq "$f" || { echo "FALHOU: o backup não passa no zstd -t"; fail=1; }
m=$(members "$f")
[[ $(head -1 <<<"$m") == termux-backup.info ]] || { echo "FALHOU: o primeiro membro devia ser o termux-backup.info"; fail=1; }
[[ $(zstd -dc -- "$f" | tar -xOf - termux-backup.info | sed -n 's/^arch=//p') == aarch64 ]] || { echo "FALHOU: o info devia trazer arch=aarch64"; fail=1; }
for want in home/marker home/.zshrc usr/bin/tool usr/lib/node_modules/npm/node_modules/make-fetch-happen/lib/cache/entry.js home/.cache/ usr/var/cache/apt/archives/; do
  grep -qxF "$want" <<<"$m" || { echo "FALHOU: faltou no backup: $want"; fail=1; }
done
for dont in home/.cache/junk home/storage home/storage/foto.jpg usr/var/cache/apt/archives/foo.deb; do
  ! grep -qxF "$dont" <<<"$m" || { echo "FALHOU: não devia estar no backup: $dont"; fail=1; }
done

# Sem o armazenamento do celular (BACKUP_DIR vazio = o padrão ~/storage/shared/Documents): recusa e não cria nada no home do Termux.
rm -rf "$dest"
runx BACKUP_DIR= bash "$BK"; rcnot; has 'termux-setup-storage'; [[ ! -e $HOME_T/storage ]] || { echo "FALHOU: criou ~/storage no home do Termux"; fail=1; }
mkdir -p "$HOME_T/storage/shared"
runx BACKUP_DIR= bash "$BK" --nivel=1; rcis 0
ls "$HOME_T"/storage/shared/Documents/termux_backup_*.tar.zst >/dev/null 2>&1 || { echo "FALHOU: o padrão devia ser ~/storage/shared/Documents"; fail=1; }
rm -rf "$HOME_T/storage"

# Falha no meio (zstd de mentira que morre): nenhum arquivo, nem .partial, e a mensagem diz que nada foi guardado.
rm -rf "$dest"; printf '#!/bin/sh\ncat >/dev/null; exit 3\n' > "$tmp/fake/zstd"; chmod +x "$tmp/fake/zstd"
runx PATH="$tmp/fake:$PATH" bash "$BK"; rcnot; has 'nada foi guardado'
[[ -z $(ls -A "$dest" 2>/dev/null) ]] || { echo "FALHOU: a falha deixou algo em $dest: $(ls -A "$dest")"; fail=1; }
rm -f "$tmp/fake/zstd"
# O tar falha (código 2) e o zstd ainda fecha um arquivo VÁLIDO, só que vazio (o que acontecia sem o pv): o zstd -t passa, então
# só o código do tar impede esse arquivo de virar "o backup mais novo". Já o código 1 do tar (arquivo mudou durante a leitura) vale.
realtar=$(command -v tar); rm -rf "$dest"
printf '#!/bin/sh\ncase "$*" in *-cp*) echo "tar: falha de mentira" >&2; exit 2 ;; *) exec %s "$@" ;; esac\n' "$realtar" > "$tmp/fake/tar"; chmod +x "$tmp/fake/tar"
runx PATH="$tmp/fake:$PATH" bash "$BK"; rcnot; has 'o backup falhou'; has 'nada foi guardado'
[[ -z $(ls -A "$dest" 2>/dev/null) ]] || { echo "FALHOU: tar com código 2 deixou algo em $dest: $(ls -A "$dest")"; fail=1; }
printf '#!/bin/sh\ncase "$*" in *-cp*) %s "$@"; exit 1 ;; *) exec %s "$@" ;; esac\n' "$realtar" "$realtar" > "$tmp/fake/tar"
runx PATH="$tmp/fake:$PATH" bash "$BK" --nivel=1; rcis 0; has 'mudaram durante o backup'; zstd -tq "$(one)" || { echo "FALHOU: tar com código 1 devia gerar backup válido"; fail=1; }
rm -f "$tmp/fake/tar"
# O zstd gera lixo e sai com 0: só o zstd -t do arquivo pronto percebe.
rm -rf "$dest"; printf '#!/bin/sh\ncase "$*" in *-t*) exit 1 ;; *) cat >/dev/null; echo lixo ;; esac\n' > "$tmp/fake/zstd"; chmod +x "$tmp/fake/zstd"
runx PATH="$tmp/fake:$PATH" bash "$BK"; rcnot; has 'não passou no zstd -t'
[[ -z $(ls -A "$dest" 2>/dev/null) ]] || { echo "FALHOU: arquivo que não passa no zstd -t foi guardado: $(ls -A "$dest")"; fail=1; }
rm -f "$tmp/fake/zstd"
# Ctrl+C no meio: o .partial some (o trap). Um zstd de mentira que dorme dá tempo de interromper.
printf '#!/bin/sh\ncat >/dev/null; sleep 30\n' > "$tmp/fake/zstd"; chmod +x "$tmp/fake/zstd"
env TERMUX_FILES="$tf" BACKUP_DIR="$dest" UNAME_M=aarch64 HOME="$HOME_T" TMPDIR="$tmp" PATH="$tmp/fake:$PATH" bash "$BK" >/dev/null 2>&1 </dev/null &
pid=$!; sleep 1.5; kill -INT "$pid" 2>/dev/null; kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; pkill -f "$tmp/fake/zstd" 2>/dev/null; sleep 0.3
ls "$dest" 2>/dev/null | grep -q partial && { echo "FALHOU: interromper deixou um .partial"; fail=1; }
rm -f "$tmp/fake/zstd"

# Sem pv o backup e o restore rodam do mesmo jeito (só sem a barra). PATH com só o que os scripts usam.
mkdir "$tmp/nopv"
for c in bash env uname tar zstd du awk date mktemp sed cut mkdir mv rm cat head stat sort ls tail; do ln -sf "$(command -v "$c")" "$tmp/nopv/$c"; done
rm -rf "$dest"; tree v1
runx PATH="$tmp/nopv" bash "$BK" --nivel=1; rcis 0; has '[ok] backup concluído'; zstd -tq "$(one)" || { echo "FALHOU: backup sem pv inválido"; fail=1; }
echo mudou > "$tf/home/marker"; IN=$tmp/in; printf 's\n' > "$IN"
runx PATH="$tmp/nopv" bash "$RS"; rcis 0; [[ $(marker) == v1 ]] || { echo "FALHOU: restore sem pv não restaurou ($(marker))"; fail=1; }
unset IN

# ── Restauração ──
# Dois backups com datas diferentes (o nome é o que ordena): o antigo (v1) e o novo (v2); depois o estado atual vira "estragado".
rm -rf "$dest"; tree v1; runx bash "$BK" --nivel=1; mv "$(one)" "$dest/termux_backup_20260101_000000.tar.zst"
tree v2; runx bash "$BK" --nivel=1; mv "$(ls "$dest"/termux_backup_*.tar.zst | grep -v 20260101)" "$dest/termux_backup_20260202_000000.tar.zst"
[[ $(ls "$dest" | wc -l) == 2 ]] || { echo "FALHOU: esperava 2 backups em $dest"; ls "$dest"; fail=1; }
: > "$dest/termux_backup_20990101_000000.tar.zst.partial"      # um .partial nunca é um backup: não entra na lista
bad() { tree estragado; }
IN=$tmp/in
bad; printf '\ns\n' > "$IN"; runx bash "$RS"                    # Enter = o mais novo
rcis 0; has '[ok] restauração concluída'; has '20260202_000000'; has '20260101_000000'; hasnt 'partial'; has 'arquitetura confere'
[[ $(marker) == v2 ]] || { echo "FALHOU: devia restaurar o mais novo (v2), ficou '$(marker)'"; fail=1; }
[[ $(cat "$tf/usr/bin/tool") == bin-v2 ]] || { echo "FALHOU: o usr não foi restaurado"; fail=1; }
[[ ! -e $tf/termux-backup.info ]] || { echo "FALHOU: o termux-backup.info vazou para o Termux"; fail=1; }
bad; printf '2\ns\n' > "$IN"; runx bash "$RS"; rcis 0; [[ $(marker) == v1 ]] || { echo "FALHOU: escolher o 2 devia restaurar o v1, ficou '$(marker)'"; fail=1; }
bad; printf '9\ns\n' > "$IN"; runx bash "$RS"; rcnot; has 'escolha um número de 1 a 2'; [[ $(marker) == estragado ]] || { echo "FALHOU: escolha inválida alterou o Termux"; fail=1; }
bad; printf '\nn\n' > "$IN"; runx bash "$RS"; rcis 0; has 'Cancelado'; [[ $(marker) == estragado ]] || { echo "FALHOU: o n alterou o Termux"; fail=1; }
bad; IN=/dev/null; runx bash "$RS"; rcis 0; has 'Cancelado'; [[ $(marker) == estragado ]] || { echo "FALHOU: sem resposta (fim da entrada) devia cancelar"; fail=1; }
IN=$tmp/in
# --dry-run: confere tudo, não extrai nem pergunta.
bad; runx bash "$RS" --dry-run; rcis 0; has '[sim]'; hasnt 'Continuar?'; [[ $(marker) == estragado ]] || { echo "FALHOU: --dry-run alterou o Termux"; fail=1; }
# A extração falha (tar de mentira com código 2) num arquivo íntegro: o script não pode dizer que concluiu.
printf '#!/bin/sh\ncase "$*" in *-xp*) cat >/dev/null; echo "tar: falha de mentira" >&2; exit 2 ;; *) exec %s "$@" ;; esac\n' "$realtar" > "$tmp/fake/tar"; chmod +x "$tmp/fake/tar"
printf 's\n' > "$IN"; runx PATH="$tmp/fake:$PATH" bash "$RS" "$dest/termux_backup_20260101_000000.tar.zst"
rcnot; has 'a restauração falhou'; hasnt 'restauração concluída'; rm -f "$tmp/fake/tar"
# Com o caminho do arquivo: sem lista.
old=$dest/termux_backup_20260101_000000.tar.zst
bad; printf 's\n' > "$IN"; runx bash "$RS" "$old"; rcis 0; hasnt 'Qual restaurar'; [[ $(marker) == v1 ]] || { echo "FALHOU: o arquivo do argumento não foi restaurado"; fail=1; }
runx bash "$RS" "$dest/nao-existe.tar.zst"; rcnot; has 'não achei o arquivo'
runx bash "$RS" "$old" "$old"; rcnot; has 'só um arquivo por vez'
# Arquitetura diferente: recusa antes de tocar em qualquer coisa.
bad; printf 's\n' > "$IN"; runx UNAME_M=x86_64 bash "$RS" "$old"
rcnot; has 'aarch64'; has 'x86_64'; has 'nada foi restaurado'; [[ $(marker) == estragado ]] || { echo "FALHOU: arquitetura errada alterou o Termux"; fail=1; }
# Arquivo truncado/corrompido: recusa antes de extrair (extrair um usr pela metade deixaria o Termux sem binários).
cut=$dest/corrompido.tar.zst; head -c $(( $(stat -c %s "$old") - 12 )) "$old" > "$cut"
bad; printf 's\n' > "$IN"; runx bash "$RS" "$cut"; rcnot; has 'corrompido ou truncado'; [[ $(marker) == estragado ]] || { echo "FALHOU: arquivo truncado alterou o Termux"; fail=1; }
printf 'isto nao e um zstd' > "$dest/lixo.tar.zst"; runx bash "$RS" "$dest/lixo.tar.zst"; rcnot; has 'corrompido ou truncado'
# Backup do script antigo (sem termux-backup.info): avisa que não dá para conferir a arquitetura e restaura se confirmar.
tree antigo; tar -cp -C "$tf" home usr | zstd -q -1 > "$dest/antigo.tar.zst"
bad; printf 's\n' > "$IN"; runx bash "$RS" "$dest/antigo.tar.zst"; rcis 0; has 'não registra a arquitetura'; [[ $(marker) == antigo ]] || { echo "FALHOU: backup antigo não foi restaurado"; fail=1; }
# Sem backup nenhum na pasta, e sem o armazenamento do celular.
mkdir "$tmp/vazio"; runx BACKUP_DIR="$tmp/vazio" bash "$RS"; rcnot; has 'nenhum termux_backup_'
runx BACKUP_DIR= bash "$RS"; rcnot; has 'termux-setup-storage'
unset IN

[[ $fail == 0 ]] && echo "termux-backup.test.sh: ok" || { echo "termux-backup.test.sh: FALHOU"; exit 1; }
