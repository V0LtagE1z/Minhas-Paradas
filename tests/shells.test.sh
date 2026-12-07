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
has 'oh-my-zsh, powerlevel10k e plugins prontos'; hasnt 'Oh My Fish'; hasnt 'minhas-paradas.fish'

# 2. --shell=fish: fish no lugar do zsh, em todos os pontos (pacotes, usuário, root, frameworks, dotfiles).
run apt --shell=fish
has 'Shell(s): fish (shell de login: fish)'
has 'apt-get install -y fish'; hasnt 'apt-get install -y zsh'
has 'useradd -m -d /home/gustavo -s /usr/bin/fish'
has 'usermod -s /usr/bin/fish root'
has 'baixaria o instalador do Oh My Fish'
has "fish -c 'omf install bobthefish'"; has "fish -c 'omf theme bobthefish'"
has 'minhas-paradas.fish'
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
has 'zsh não escolhido: dotfiles do zsh pulados'; has 'minhas-paradas.fish'

# 9. De verdade (sem --dry-run, sem rede): --dotfiles --shell=fish cria o conf.d do fish e, na segunda vez, não o sobrescreve.
# Como root o script recusa a fase real; roda como "nobody" se houver o setpriv. FORCE_WSL=1 desliga o kitty.conf (que baixaria da rede).
U=()
if [[ $EUID -eq 0 ]]; then
  if command -v setpriv >/dev/null; then U=(setpriv --reuid=65534 --regid=65534 --clear-groups); else U=(skip); fi
fi
if [[ ${U[0]:-} == skip ]]; then
  echo "pulado: como root e sem setpriv não dá para rodar a fase real"
else
  mkdir -p "$tmp/home2"; chmod 777 "$tmp/home2"
  conf="$tmp/home2/.config/fish/conf.d/minhas-paradas.fish"
  real() { out=$(${U[@]+"${U[@]}"} env FORCE_WSL=1 HOME="$tmp/home2" PATH="$tmp/apt:$tmp/bin" bash "$tmp/setup.sh" --dotfiles --shell=fish 2>&1 </dev/null | sed 's/\x1b\[[0-9;]*m//g'); }
  real
  [[ -f $conf ]] || { echo "FALHOU: não criou $conf"; echo "$out" | tail -8; fail=1; }
  grep -q 'set -q EDITOR; or set -gx EDITOR micro' "$conf" 2>/dev/null || { echo "FALHOU: o conf.d do fish não define o EDITOR"; fail=1; }
  [[ ! -e $tmp/home2/.zshrc ]] || { echo "FALHOU: --shell=fish copiou o .zshrc"; fail=1; }
  echo '# editado por mim' >> "$conf" 2>/dev/null || true
  real
  has 'já existe, mantido'
  grep -q '# editado por mim' "$conf" 2>/dev/null || { echo "FALHOU: sobrescreveu o conf.d que já existia"; fail=1; }
fi

if ((fail)); then echo "tests/shells.test.sh: FALHOU"; exit 1; fi
echo "tests/shells.test.sh: OK"
