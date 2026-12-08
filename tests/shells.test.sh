#!/usr/bin/env bash
# Teste da escolha de shell (zsh, fish ou ambos) no setup.sh, tudo em --dry-run: não instala nada e não usa a rede.
# Roda o setup.sh de verdade com um apt-get e um emerge falsos (um por vez) e um PATH sem os outros gerenciadores.
# Uso: bash tests/shells.test.sh
set -u
repo=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/apt" "$tmp/gentoo" "$tmp/home"; chmod 777 "$tmp" "$tmp/home"
for f in /usr/bin/*; do
  case ${f##*/} in apt-get|dnf|zypper|pacman|apk|emerge) ;; *) ln -s "$f" "$tmp/bin/" ;; esac
done
printf '#!/bin/sh\nexit 0\n' > "$tmp/apt/apt-get"; cp "$tmp/apt/apt-get" "$tmp/gentoo/emerge"; chmod +x "$tmp/apt/apt-get" "$tmp/gentoo/emerge"
cp "$repo/setup.sh" "$tmp/setup.sh"; chmod 755 "$tmp/setup.sh"

fail=0
run() {  # distro(apt|gentoo) args...; a saída fica em $out e o código de saída em $rc (sem terminal, sem cores)
  local d=$1; shift
  out=$(set -o pipefail; env HOME="$tmp/home" PATH="$tmp/$d:$tmp/bin" bash "$tmp/setup.sh" --dry-run --sem-encerrar --sem-temas-minecraft "$@" 2>&1 </dev/null | sed 's/\x1b\[[0-9;]*m//g'); rc=$?
}
has()   { grep -qF -- "$1" <<<"$out" || { echo "FALHOU: faltou \"$1\""; echo "$out" | tail -12; fail=1; }; }
hasnt() { ! grep -qF -- "$1" <<<"$out" || { echo "FALHOU: não devia ter \"$1\""; fail=1; }; }

# 1. Sem --shell e sem terminal: zsh, o comportamento de sempre (nada de fish).
run apt
has 'Shell(s): zsh (shell de login: zsh)'
has 'apt-get install -y zsh'; hasnt 'apt-get install -y fish'
has 'oh-my-zsh, powerlevel10k e plugins prontos'; hasnt 'Oh My Fish'; hasnt 'config.fish'

# 2. --shell=fish: fish no lugar do zsh, em todos os pontos (pacotes, usuário, root, frameworks, dotfiles).
run apt --shell=fish
has 'Shell(s): fish (shell de login: fish)'
has 'apt-get install -y fish'; hasnt 'apt-get install -y zsh'
has 'useradd -m -d /home/gustavo -s /usr/bin/fish'
has 'usermod -s /usr/bin/fish root'
has 'baixaria o instalador do Oh My Fish'
has "fish -c 'omf install bobthefish'"; has "fish -c 'omf theme bobthefish'"
has 'Distro%20Normal/config.fish'
has 'zsh não escolhido: dotfiles do zsh pulados'
hasnt 'oh-my-zsh'; hasnt '.p10k.zsh'; hasnt '.zshenv'; hasnt '/usr/bin/zsh'

# 3. --shell=ambos: os dois, e o zsh continua sendo o shell de login.
run apt --shell=ambos
has 'Shell(s): ambos (shell de login: zsh)'
has 'apt-get install -y zsh'; has 'apt-get install -y fish'
has 'useradd -m -d /home/gustavo -s /usr/bin/zsh'; has 'usermod -s /usr/bin/zsh root'
has 'oh-my-zsh, powerlevel10k e plugins prontos'; has 'baixaria o instalador do Oh My Fish'

# 4. Tema e plugins do Oh My Fish por variável: tema trocado, tema "default" sem instalar nada, plugin instalado.
out=$(env FISH_OMF_THEME=agnoster FISH_OMF_PLUGINS="fzf z" HOME="$tmp/home" PATH="$tmp/apt:$tmp/bin" bash "$tmp/setup.sh" --dry-run --shell=fish --sem-encerrar --sem-temas-minecraft 2>&1 </dev/null | sed 's/\x1b\[[0-9;]*m//g')
has "fish -c 'omf install agnoster'"; has "fish -c 'omf theme agnoster'"; has "fish -c 'omf install fzf'"; has "fish -c 'omf install z'"
hasnt 'bobthefish'
out=$(env FISH_OMF_THEME=default HOME="$tmp/home" PATH="$tmp/apt:$tmp/bin" bash "$tmp/setup.sh" --dry-run --shell=fish --sem-encerrar --sem-temas-minecraft 2>&1 </dev/null | sed 's/\x1b\[[0-9;]*m//g')
hasnt 'omf theme'; hasnt 'omf install'

# 5. Valor inválido (na opção ou na variável) é recusado.
run apt --shell=bash
[[ $rc != 0 ]] || { echo "FALHOU: --shell=bash devia falhar"; fail=1; }
has 'Shell inválido: bash'
out=$(env SETUP_SHELL=xyz HOME="$tmp/home" PATH="$tmp/apt:$tmp/bin" bash "$tmp/setup.sh" --dry-run 2>&1 </dev/null); rc=$?
[[ $rc != 0 ]] || { echo "FALHOU: SETUP_SHELL=xyz devia falhar"; fail=1; }

# 6. Proot: o .zshrc do root faz o repasse para o usuário e a atualização, então só fish vira ambos.
out=$(env FORCE_PROOT=1 HOME="$tmp/home" PATH="$tmp/apt:$tmp/bin" bash "$tmp/setup.sh" --dry-run --shell=fish --sem-encerrar 2>&1 </dev/null | sed 's/\x1b\[[0-9;]*m//g')
has 'precisa do zsh; instalando os dois'; has 'Shell(s): ambos (shell de login: zsh)'

# 7. Gentoo: a lista de atoms acompanha a escolha, e a mensagem final cita o shell de login.
run gentoo --shell=fish
has 'emerge -avn dev-vcs/git net-misc/curl app-misc/fastfetch app-editors/micro app-shells/fzf app-shells/zoxide app-shells/fish '; hasnt 'app-shells/zsh'
has 'chsh -s $(command -v fish)'
run gentoo --shell=ambos
has 'emerge -avn app-shells/zsh dev-vcs/git net-misc/curl app-misc/fastfetch app-editors/micro app-shells/fzf app-shells/zoxide app-shells/fish '
has 'chsh -s $(command -v zsh)'
run gentoo
has 'emerge -avn app-shells/zsh dev-vcs/git net-misc/curl app-misc/fastfetch app-editors/micro app-shells/fzf app-shells/zoxide '; hasnt 'app-shells/fish'

# 8. --dotfiles com fish: só a config do fish (os dotfiles do zsh não se aplicam).
run apt --shell=fish --dotfiles
has 'zsh não escolhido: dotfiles do zsh pulados'; has 'config.fish'

# 9. De verdade (sem --dry-run, sem rede): --dotfiles --shell=fish aplica o config.fish do repo (um repo git local faz o papel
# do GitHub), com backup .bak do que já existia, e na segunda vez não faz nada. Como root o script recusa a fase real; roda
# como "nobody" se houver o setpriv. FORCE_WSL=1 desliga o kitty.conf (que baixaria da rede).
U=()
if [[ $EUID -eq 0 ]]; then
  if command -v setpriv >/dev/null; then U=(setpriv --reuid=65534 --regid=65534 --clear-groups); else U=(skip); fi
fi
if [[ ${U[0]:-} == skip ]]; then
  echo "pulado: como root e sem setpriv não dá para rodar a fase real"
else
  mkdir -p "$tmp/home2/.config/fish" "$tmp/fakerepo/Distro Normal"; chmod -R 777 "$tmp/home2" "$tmp/fakerepo"
  cp "$repo/Distro Normal/config.fish" "$tmp/fakerepo/Distro Normal/"
  git -C "$tmp/fakerepo" init -q && git -C "$tmp/fakerepo" add -A \
    && git -C "$tmp/fakerepo" -c user.name=t -c user.email=t@t commit -q -m t || { echo "FALHOU: não montou o repo de teste"; fail=1; }
  chmod -R a+rX "$tmp/fakerepo"; [[ $EUID -ne 0 ]] || chown -R 65534:65534 "$tmp/fakerepo"   # o git recusa clonar repo de outro dono
  conf="$tmp/home2/.config/fish/config.fish"
  echo '# o meu config antigo' > "$conf"; chmod 666 "$conf"
  real() { out=$(${U[@]+"${U[@]}"} env FORCE_WSL=1 HOME="$tmp/home2" PATH="$tmp/apt:$tmp/bin" REPO_URL="file://$tmp/fakerepo" REPO_DIR="$tmp/home2/repo" \
    bash "$tmp/setup.sh" --dotfiles --shell=fish 2>&1 </dev/null | sed 's/\x1b\[[0-9;]*m//g'); }
  real
  has 'copiado:'
  grep -q 'zoxide init fish --cmd cd' "$conf" 2>/dev/null || { echo "FALHOU: o config.fish do repo não foi aplicado"; echo "$out" | tail -8; fail=1; }
  grep -q 'set -g fish_greeting' "$conf" 2>/dev/null || { echo "FALHOU: faltou o fish_greeting no config.fish"; fail=1; }
  grep -q '# o meu config antigo' "$conf.bak" 2>/dev/null || { echo "FALHOU: não guardou o config.fish antigo em .bak"; fail=1; }
  [[ ! -e $tmp/home2/.config/fish/conf.d/minhas-paradas.fish ]] || { echo "FALHOU: criou o conf.d além do config.fish"; fail=1; }
  [[ ! -e $tmp/home2/.zshrc ]] || { echo "FALHOU: --shell=fish copiou o .zshrc"; fail=1; }
  real
  has 'já é igual ao do repo'
  [[ ! -e $conf.bak.1 ]] || { echo "FALHOU: fez outro backup sem mudança"; fail=1; }
  # o fish aceita o arquivo: sem erro de sintaxe e com a saudação vazia (só se o fish estiver instalado)
  if command -v fish >/dev/null; then
    fish -n "$repo/Distro Normal/config.fish" || { echo "FALHOU: config.fish com erro de sintaxe"; fail=1; }
    g=$(HOME="$tmp/home2" XDG_CONFIG_HOME="$tmp/home2/.config" fish -ic 'echo "[$fish_greeting][$EDITOR][$LC_MESSAGES]"' 2>&1)
    [[ $g == *'[][micro][en_US.UTF-8]'* ]] || { echo "FALHOU: fish -ic devolveu: $g"; fail=1; }
  fi
fi

if ((fail)); then echo "tests/shells.test.sh: FALHOU"; exit 1; fi
echo "tests/shells.test.sh: OK"
