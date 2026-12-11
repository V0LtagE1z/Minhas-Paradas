#!/usr/bin/env bash
# Teste do mango-setup.sh: pacman, paru, dnf, rpm, sudo e mango de mentira, HOME numa pasta temporária, nada é instalado de verdade.
# Uso: bash tests/mango.test.sh
set -u
here=$(dirname "$(readlink -f -- "${BASH_SOURCE[0]}")")
repo=$here/..
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
fail=0
bad() { echo "FALHOU: $1"; fail=1; }

# PATH mínimo (o que o script usa) + as mentiras; sem paru/dnf/etc. eles não existem de verdade, mesmo que a máquina tenha.
mkdir "$tmp/min"
for c in bash env cmp cp mkdir date dirname cat; do ln -s "$(command -v $c)" "$tmp/min/$c"; done
fake() {  # nome [conteúdo extra] — comando de mentira que registra a chamada em $FAKE_LOG
  printf '#!/bin/sh\necho "%s $*" >> "$FAKE_LOG"\n%s\n' "$1" "${2:-}" > "$tmp/min/$1"; chmod +x "$tmp/min/$1"
}
log=$tmp/log
# O pacman de mentira acha todo pacote, menos o wlogout (para provar que o que falta só é listado, não derruba nada).
mkpacman() { fake pacman 'case "$1:$2" in -Si:wlogout) exit 1 ;; esac'; }
printf 'ID=arch\n'                > "$tmp/os-arch"
printf 'ID=cachyos\nID_LIKE=arch\n' > "$tmp/os-cachy"
printf 'ID=fedora\n'              > "$tmp/os-fedora"
printf 'ID=gentoo\n'              > "$tmp/os-gentoo"
printf 'ID=ubuntu\nID_LIKE=debian\n' > "$tmp/os-ubuntu"

reset() {  # [instalar...] — HOME limpo, log vazio e só os comandos de mentira pedidos
  rm -rf "${tmp:?}/home" "$log"; mkdir -p "$tmp/home"; : > "$log"
  find "$tmp/min" -type f -o -type l | while read -r f; do case ${f##*/} in bash|env|cmp|cp|mkdir|date|dirname|cat) ;; *) rm -f "$f" ;; esac; done
  fake sudo 'exec "$@"'
  local c
  for c in "$@"; do
    case $c in
      pacman) mkpacman ;;
      paru|dnf|emerge) fake "$c" ;;
      rpm) fake rpm 'exit 1' ;;        # terra-release ainda não instalado
      mango) fake mango ;;
    esac
  done
}
run() {  # os [entrada] [-- opções] — roda o script; a entrada (padrão "s") responde ao "Continuar?"; saída em $out, código em $rc
  local os=$1 in=s; shift
  if (($#)) && [[ $1 != -- ]]; then in=$1; shift; fi
  if (($#)) && [[ $1 == -- ]]; then shift; fi
  out=$(printf '%s\n' "$in" | env -i HOME="$tmp/home" PATH="$tmp/min" FAKE_LOG="$log" OS_RELEASE_FILE="$tmp/os-$os" "$tmp/min/bash" "$repo/mango-setup.sh" "$@" 2>&1); rc=$?
}
has()   { grep -qF -- "$1" <<<"$out" || bad "faltou \"$1\" na saída"; }
hasnt() { ! grep -qF -- "$1" <<<"$out" || bad "não devia ter \"$1\" na saída"; }
cfgok() { cmp -s "$repo/.config/mango/config.conf" "$tmp/home/.config/mango/config.conf" || bad "$1: o config.conf não foi copiado igual ao do repo"; }

# Arch --dry-run: mostra pacman e paru, sem o que o pacman não tem; só consulta (-Si); não escreve nada.
reset pacman paru; run arch s -- --dry-run
[[ $rc == 0 ]] || bad "arch dry-run saiu com $rc: $out"
has 'sudo pacman -S --needed kitty thunar'; has 'swaylock'; hasnt 'wlogout pwvucontrol'; has 'paru -S --needed mangowm-git'; has 'Dry-run'
has 'Não achei nos repositórios (instale à mão se usar): wlogout'; has 'vscodium'
[[ -z $(grep -v '^pacman -Si ' "$log") ]] || bad "dry-run só devia consultar o pacman (-Si), chamou: $(grep -v '^pacman -Si ' "$log" | tr '\n' '|')"
[[ -z $(ls -A "$tmp/home") ]] || bad "dry-run não devia escrever nada no HOME"

# Arch de verdade: pacman depois paru, config copiada. Derivada (CachyOS) vale o mesmo.
reset pacman paru; run arch
[[ $rc == 0 ]] || bad "arch saiu com $rc: $out"
[[ $(grep -c '^pacman -S --needed' "$log") == 1 && $(grep -c '^paru -S --needed mangowm-git$' "$log") == 1 ]] || bad "arch: devia chamar pacman -S e paru -S uma vez cada: $(tr '\n' '|' < "$log")"
[[ $(grep -n -E '^(pacman -S --needed|paru)' "$log" | head -1) == *'pacman -S'* ]] || bad "arch: o pacman devia vir antes do paru"
cfgok arch; has 'Pronto'; has 'Aviso: o config usa o wallpaper'
reset pacman paru; run cachy; [[ $rc == 0 ]] && grep -q '^paru -S --needed mangowm-git$' "$log" || bad "derivada do Arch devia usar o paru também"

# Responder "n" ao "Continuar?" não faz nada.
reset pacman paru; run arch n
[[ $rc == 0 && -z $(grep -v '^pacman -Si ' "$log") && -z $(ls -A "$tmp/home") ]] || bad "responder n não devia instalar nem copiar nada"

# MangoWC já instalado: não chama o paru. Sem paru nem yay: erro claro, nada instalado nem copiado.
reset pacman paru mango; run arch
[[ $rc == 0 ]] && ! grep -q '^paru' "$log" && has 'MangoWC já instalado' || bad "com o mango instalado não devia chamar o paru"
reset pacman; run arch
[[ $rc == 1 ]] && has 'paru ou yay' || bad "sem helper devia sair com 1 e avisar (saiu com $rc)"
[[ -z $(grep -v '^pacman -Si ' "$log") && -z $(ls -A "$tmp/home") ]] || bad "sem helper nada devia ser instalado nem copiado"

# Segunda rodada com o config igual: sem backup. Config diferente: vira config.conf.bak-<data>.
reset pacman paru; run arch; run arch
[[ -z $(ls "$tmp/home/.config/mango" | grep bak) ]] || bad "config igual ao do repo não devia gerar backup"
echo 'meu config' > "$tmp/home/.config/mango/config.conf"; run arch
bak=$(ls "$tmp/home/.config/mango"/config.conf.bak-* 2>/dev/null | head -1)
[[ -n $bak && $(cat "$bak") == 'meu config' ]] || bad "o config antigo devia virar backup"; cfgok "arch com backup"

# --sem-sistema: só a config, em qualquer distro (inclusive uma sem pacote do Mango), e sem perguntar nada.
for os in arch ubuntu; do
  reset pacman paru; run "$os" '' -- --sem-sistema
  [[ $rc == 0 && ! -s $log ]] || bad "$os --sem-sistema não devia chamar nenhum comando ($rc: $(tr '\n' '|' < "$log"))"
  cfgok "$os --sem-sistema"
done

# Fedora: habilita o Terra (literal $releasever) se faltar e instala mangowm com o nome do Fedora (Thunar).
reset dnf rpm; run fedora s -- --dry-run
[[ $rc == 0 ]] || bad "fedora dry-run saiu com $rc: $out"
has 'sudo dnf install -y --nogpgcheck --repofrompath terra,https://repos.fyralabs.com/terra$releasever terra-release'
has 'sudo dnf install -y mangowm'; has 'Thunar'
reset dnf; fake rpm 'exit 0'; run fedora s -- --dry-run; hasnt 'terra-release'; has 'sudo dnf install -y mangowm'   # Terra já habilitado

# Gentoo: só lista os passos (GURU), nunca roda o emerge; a config é aplicada.
reset emerge; run gentoo
[[ $rc == 0 && ! -s $log ]] || bad "gentoo não devia rodar nenhum comando ($rc: $(tr '\n' '|' < "$log"))"
has 'gui-wm/mangowm'; has 'eselect repository enable guru'; has 'gui-libs/scenefx'; cfgok gentoo

# Distro sem pacote do Mango: erro claro, nada copiado; opção desconhecida também falha.
reset; run ubuntu
[[ $rc == 1 ]] && has 'só Arch, Fedora e Gentoo' && [[ -z $(ls -A "$tmp/home") ]] || bad "ubuntu sem --sem-sistema devia sair com 1 sem copiar nada"
reset; run arch s -- --nada; [[ $rc == 1 ]] && has 'Opção desconhecida' || bad "opção desconhecida devia sair com 1"

# O wallpaper que o autostart usa: o aviso some quando o arquivo existe.
reset pacman paru; mkdir -p "$tmp/home/Pictures/Wallpapers"; : > "$tmp/home/Pictures/Wallpapers/Tom Clancy.jpg"; run arch; hasnt 'Aviso: o config usa o wallpaper'
[[ -f $repo/Wallpapers/Tom\ Clancy.jpg ]] || bad "o repo devia ter Wallpapers/Tom Clancy.jpg (o config.conf usa)"

[[ $fail == 0 ]] && echo "mango-setup.sh: tudo certo" || exit 1
