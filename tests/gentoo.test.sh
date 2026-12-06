#!/usr/bin/env bash
# Teste do suporte ao Gentoo (emerge) no setup.sh: o script só lista os atoms e aplica a parte do usuário.
# Roda o setup.sh de verdade com um emerge falso e um PATH sem apt-get, dnf, zypper, pacman, apk, git nem curl.
# Uso: bash tests/gentoo.test.sh
set -u
repo=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/fake" "$tmp/home"; chmod 777 "$tmp" "$tmp/home"
for f in /usr/bin/*; do
  case ${f##*/} in apt-get|dnf|zypper|pacman|apk|emerge|git|curl) ;; *) ln -s "$f" "$tmp/bin/" ;; esac
done
printf '#!/bin/sh\nexit 0\n' > "$tmp/fake/emerge"; chmod +x "$tmp/fake/emerge"
# Cópia legível por qualquer usuário: o repo pode estar numa pasta 700 que o "nobody" não consegue abrir.
cp "$repo/setup.sh" "$tmp/setup.sh"; chmod 755 "$tmp/setup.sh"

fail=0
U=()   # como root o script recusa a fase real; para testá-la, roda como "nobody" se houver o setpriv
if [[ $EUID -eq 0 ]] && command -v setpriv >/dev/null; then U=(setpriv --reuid=65534 --regid=65534 --clear-groups); fi
run() {  # args do setup.sh; a saída fica em $out e o código de saída em $rc
  out=$(${U[@]+"${U[@]}"} env HOME="$tmp/home" PATH="$tmp/fake:$tmp/bin" bash "$tmp/setup.sh" "$@" 2>&1 </dev/null); rc=$?
}
has()   { grep -qF -- "$1" <<<"$out" || { echo "FALHOU: faltou \"$1\""; echo "$out" | tail -12; fail=1; }; }
hasnt() { ! grep -qF -- "$1" <<<"$out" || { echo "FALHOU: não devia ter \"$1\""; fail=1; }; }

# 1. Simulação: reconhece o emerge e lista os atoms (desktop = com kitty e fontconfig), sem pedir sudo nem usuário novo.
run --dry-run
[[ $rc == 0 ]] || { echo "FALHOU: --dry-run saiu com $rc"; fail=1; }
has 'Gerenciador detectado: emerge'
has 'emerge --ask --noreplace app-shells/zsh dev-vcs/git net-misc/curl app-misc/fastfetch app-editors/micro app-shells/fzf app-shells/zoxide x11-terms/kitty media-libs/fontconfig'
has 'oh-my-zsh, powerlevel10k e plugins prontos'
has 'Aplicando dotfiles de: Distro Normal/'
hasnt 'sudo não encontrado'; hasnt 'useradd'; hasnt 'grub'

# 2. Fase real sem git/curl: avisa, lista os atoms e não escreve nada no HOME.
if [[ $EUID -ne 0 || ${#U[@]} -gt 0 ]]; then
  run
  [[ $rc == 0 ]] || { echo "FALHOU: sem git/curl saiu com $rc"; fail=1; }
  has 'falta git curl'
  has 'emerge --ask --noreplace'
  [[ -z $(ls -A "$tmp/home") ]] || { echo "FALHOU: escreveu no HOME sem git/curl: $(ls -A "$tmp/home")"; fail=1; }
else
  echo "(pulei a fase real: como root e sem setpriv o script recusa de propósito)"
fi

# 3. Como root a fase real é recusada (o script é do usuário, não do sistema).
if [[ $EUID -eq 0 ]]; then
  out=$(env HOME="$tmp/home" PATH="$tmp/fake:$tmp/bin" bash "$tmp/setup.sh" 2>&1 </dev/null); rc=$?
  [[ $rc != 0 ]] || { echo "FALHOU: aceitou rodar como root"; fail=1; }
  has 'rode como usuário normal'
fi

# 4. Opções que não fazem sentido no Gentoo são recusadas.
run --mirrors;          [[ $rc != 0 ]] || { echo "FALHOU: --mirrors devia falhar"; fail=1; }; has 'não se aplicam ao Gentoo'
run --reverter-temas;   [[ $rc != 0 ]] || { echo "FALHOU: --reverter-temas devia falhar"; fail=1; }

# 5. Sem emerge continua recusando (a mensagem antiga não pode sumir).
rm "$tmp/fake/emerge"
run --dry-run
[[ $rc != 0 ]] || { echo "FALHOU: sem gerenciador devia falhar"; fail=1; }
has 'Gerenciador de pacotes não suportado'

((fail)) && { echo "gentoo.test.sh: FALHOU"; exit 1; }
echo "gentoo.test.sh: OK"
