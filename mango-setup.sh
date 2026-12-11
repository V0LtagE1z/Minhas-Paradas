#!/usr/bin/env bash
# mango-setup.sh — instala o MangoWC (compositor Wayland; o pacote se chama "mangowm") e as ferramentas que o config usa,
# e aplica .config/mango/config.conf em ~/.config/mango/. Rode a partir do repo (a config fica ao lado deste script).
#   Arch e derivadas: mangowm-git do AUR (paru ou yay); Fedora: pacote mangowm do repositório Terra;
#   Gentoo: só LISTA os passos (GURU), não roda o emerge; qualquer outra distro: só a config (--sem-sistema).
# shortcut: distros sem pacote do MangoWC (Debian/Ubuntu, openSUSE, Alpine) não compilam da fonte aqui: o build pede
#   wlroots 0.19 e scenefx 0.4 compilados à mão. Upgrade: compilar como o oxwm-setup.sh faz com o Zig.
# shortcut: o config.conf não é validado com o `mango -p`: a flag não consta na documentação que conferi, e o mango sem
#   ela abriria um compositor. Confira com `mango -h` na sua máquina.
set -euo pipefail

usage() {
    cat <<'EOF_USAGE'
Uso: bash mango-setup.sh [opções]

  --sem-sistema   só copia a config para ~/.config/mango/: sem pacotes e sem repositórios
  --dry-run, -n   mostra o que seria feito (linhas [dry]) sem alterar nada
EOF_USAGE
}

SKIP_SYS=0
DRY_RUN=0
for arg in "$@"; do
    case "$arg" in
        --sem-sistema) SKIP_SYS=1 ;;
        --dry-run | -n) DRY_RUN=1 ;;
        -h | --help) usage; exit 0 ;;
        *) echo "Opção desconhecida: $arg" >&2; usage >&2; exit 1 ;;
    esac
done

here="$(cd "$(dirname "$0")" && pwd)"
cfg="$here/.config/mango/config.conf"
dest="$HOME/.config/mango"
if [ ! -f "$cfg" ]; then
    echo "Erro: não achei $cfg (a pasta .config/mango tem de ficar ao lado deste script)." >&2
    exit 1
fi

family=other
os_release="${OS_RELEASE_FILE:-/etc/os-release}"   # mesmo nome do setup.sh (serve ao teste)
if [ -r "$os_release" ]; then
    . "$os_release"
    case " ${ID:-} ${ID_LIKE:-} " in
        *" arch "*) family=arch ;;
        *" fedora "* | *" rhel "*) family=fedora ;;
        *" gentoo "*) family=gentoo ;;
    esac
fi
if [ "$SKIP_SYS" -eq 0 ] && [ "$family" = other ]; then
    echo "Erro: só Arch, Fedora e Gentoo (e derivadas) têm pacote do MangoWC." >&2
    echo "Instale o MangoWC à mão e rode: bash mango-setup.sh --sem-sistema" >&2
    exit 1
fi

if ! command -v sudo >/dev/null 2>&1; then
    if [ "$(id -u)" -eq 0 ]; then
        sudo() { "$@"; }
    elif command -v doas >/dev/null 2>&1; then
        sudo() { doas "$@"; }
    fi
fi

# --dry-run: run() só imprime o comando (formato [dry] do setup.sh), em stderr.
run() {
    if [ "$DRY_RUN" -eq 1 ]; then
        printf '\033[1;36m[dry]\033[0m %s\n' "$*" >&2
        return 0
    fi
    "$@"
}

# O que os atalhos e o autostart do config.conf chamam (nomes do Arch). vscodium (SUPER+I) e claude-desktop (SUPER+C)
# não vêm dos repositórios oficiais: ficam por sua conta. O pm_has separa o que a distro não tem.
TOOLS=(
    kitty thunar firefox rofi rofi-emoji swaybg cliphist wl-clipboard
    grim slurp flameshot hyprpicker wf-recorder playerctl wireplumber
    brightnessctl swaylock wlogout pwvucontrol
)
native_name() {
    case "$family:$1" in
        fedora:thunar) echo Thunar ;;
        *) echo "$1" ;;
    esac
}
pm_has() {
    case "$family" in
        arch) pacman -Si "$1" ;;
        fedora) dnf -q info "$1" ;;
    esac >/dev/null 2>&1
}

install_mango() {
    local helper="" p n ok=() faltando=()
    echo
    echo "Vou fazer o seguinte:"
    case "$family" in
        arch) echo "  - instalar (pacman) as ferramentas do config que ainda faltam e o mangowm-git (AUR, com paru ou yay)" ;;
        fedora) echo "  - habilitar o repositório Terra (se ainda não estiver) e instalar o mangowm e as ferramentas do config" ;;
    esac
    echo "  - copiar a config para $dest"
    if [ "$DRY_RUN" -eq 0 ]; then
        read -r -p "Continuar? [s/N] " ans || ans=""
        [[ "$ans" =~ ^[sS]$ ]] || exit 0
    fi
    if [ "$family" = arch ] && ! command -v mango >/dev/null 2>&1; then
        for p in paru yay; do
            if command -v "$p" >/dev/null 2>&1; then helper="$p"; break; fi
        done
        if [ -z "$helper" ]; then
            echo "Erro: preciso de paru ou yay (o mangowm-git vem do AUR). O 'Setup completo' do menu instala o paru." >&2
            exit 1
        fi
    fi
    for p in "${TOOLS[@]}"; do
        n="$(native_name "$p")"
        if pm_has "$n"; then ok+=("$n"); else faltando+=("$p"); fi
    done
    case "$family" in
        arch)
            [ "${#ok[@]}" -eq 0 ] || run sudo pacman -S --needed "${ok[@]}"
            if [ -n "$helper" ]; then run "$helper" -S --needed mangowm-git; else echo "MangoWC já instalado."; fi
            ;;
        fedora)
            # Terra: https://terra.fyralabs.com — o $releasever fica literal de propósito (o dnf é quem o resolve)
            rpm -q terra-release >/dev/null 2>&1 \
                || run sudo dnf install -y --nogpgcheck --repofrompath 'terra,https://repos.fyralabs.com/terra$releasever' terra-release
            run sudo dnf install -y mangowm "${ok[@]}"
            ;;
    esac
    if [ "${#faltando[@]}" -gt 0 ]; then
        echo "Não achei nos repositórios (instale à mão se usar): ${faltando[*]}"
    fi
    echo "Sem pacote oficial: vscodium (SUPER+I) e claude-desktop (SUPER+C)."
}

list_gentoo() {
    cat <<'EOF_GENTOO'

Gentoo: o script não roda o emerge. Faça você, como root:
  emerge --ask --verbose eselect-repository
  eselect repository enable guru && emerge --sync guru
  echo 'gui-libs/scenefx ~amd64
gui-wm/mangowm ~amd64' > /etc/portage/package.accept_keywords/mango     # troque ~amd64 pela sua arquitetura
  emerge --ask --verbose gui-wm/mangowm
Ferramentas que o config usa (instale as que faltarem): kitty thunar firefox rofi rofi-emoji swaybg cliphist wl-clipboard
  grim slurp flameshot hyprpicker wf-recorder playerctl wireplumber brightnessctl swaylock wlogout pwvucontrol
EOF_GENTOO
}

if [ "$SKIP_SYS" -eq 0 ]; then
    case "$family" in
        gentoo) list_gentoo ;;
        *) install_mango ;;
    esac
fi

# Config: o arquivo que já existe e difere vira config.conf.bak-<data>_<hora>; igual ao do repo, fica como está.
run mkdir -p "$dest"
if [ -f "$dest/config.conf" ] && ! cmp -s "$cfg" "$dest/config.conf"; then
    run cp -- "$dest/config.conf" "$dest/config.conf.bak-$(date +%F_%H%M%S)"
fi
run cp -- "$cfg" "$dest/config.conf"

# O autostart do config usa o Wallpapers/Tom Clancy.jpg (o setup.sh copia a pasta Wallpapers/ para lá).
if [ ! -f "$HOME/Pictures/Wallpapers/Tom Clancy.jpg" ] && [ ! -f "$HOME/Imagens/Wallpapers/Tom Clancy.jpg" ]; then
    echo "Aviso: o config usa o wallpaper 'Tom Clancy.jpg' em Pictures/Wallpapers ou Imagens/Wallpapers e ele não está lá." >&2
    echo "       Copie com: bash setup.sh --wallpapers" >&2
fi

if [ "$DRY_RUN" -eq 1 ]; then
    echo
    echo "Dry-run: nada foi alterado."
    exit 0
fi
if [ "$SKIP_SYS" -eq 0 ] && [ "$family" != gentoo ] && ! command -v mango >/dev/null 2>&1; then
    echo "Aviso: o comando 'mango' não está no PATH; confira se o pacote foi instalado." >&2
fi
echo
echo "Pronto. Config em $dest/config.conf"
echo "Para entrar: escolha a sessão do Mango no login (se o seu gerenciador a listar) ou rode 'mango' num TTY."
