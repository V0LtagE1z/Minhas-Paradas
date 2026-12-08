#!/usr/bin/env bash
# setup.sh — pós-instalação: usuário + zsh (oh-my-zsh + powerlevel10k) e/ou fish (Oh My Fish) + dotfiles do repo Minhas-Paradas.
# O shell é escolhido no começo (--shell=zsh|fish|ambos; sem a opção o script pergunta, e sem terminal fica o zsh).
# O shell de login é o zsh, se ele estiver entre os escolhidos; só com fish, é o fish. Dotfiles do repo: só do zsh.
# Suporta: Termux (pkg), Debian/Ubuntu (apt), Fedora (dnf), openSUSE (zypper), Arch/CachyOS (pacman + paru),
# Alpine e postmarketOS (apk; musl, geralmente com OpenRC); Gentoo (emerge): só lista os pacotes, sem instalar
# e essas mesmas distros rodando dentro de proot (proot-distro): lá o script roda como root,
# sem paru, Kitty nem fontes (a fonte é a do próprio Termux); o sudo é instalado, mas só funciona se o proot honrar o setuid.
#
# Alpine/postmarketOS (apk): o gerenciador de pacotes, o init e a libc são coisas independentes. O script
# detecta cada uma (PM=apk, INIT_SYSTEM=openrc|systemd|dinit|none, LIBC=musl|glibc) e só aceita apk com musl
# e sem dinit. Wolfi (glibc, sem init) e Chimera (dinit, userland BSD) são recusados; FORCE_APK=1 ignora a recusa.
# Diferenças tratadas no Alpine:
#   - sem bash por padrão: o começo do script (POSIX) instala o bash via apk e se reexecuta; rode com "sh setup.sh";
#   - sem useradd/usermod/groupadd (pacote shadow) e sem sudo (instalados pelo script; "doas" serve para reexecutar);
#   - repositório community habilitado em /etc/apk/repositories (é onde estão fastfetch, zoxide, micro, fzf, kitty);
#   - musl não tem locale-gen: LANG/LC_MESSAGES vão para /etc/profile.d (o locale.conf é coisa do systemd);
#   - temas Minecraft (GRUB + Plymouth) pulados: o Alpine usa mkinitfs e syslinux/GRUB próprios, sem initramfs-tools/dracut.
#
# Distros de desktop: rode como root (ou com sudo). O script
#   0. no Arch e derivadas (pacman): garante core, extra e multilib habilitados no pacman.conf e liga Color e a
#      barra de progresso (ILoveCandy);
#      ranqueia os mirrors e atualiza o sistema (pacman -Syyu): rate-mirrors no Arch, Arch Linux ARM, EndeavourOS e Artix,
#      cachyos-rate-mirrors no CachyOS, pacman-mirrors no Manjaro; as demais derivadas ficam como estão;
#      só no Arch puro: instala os repositórios do CachyOS (script oficial cachyos-repo.sh);
#      no Fedora (dnf): liga downloads em paralelo no dnf.conf (Debian e Ubuntu não têm o que ranquear: veja o README);
#   1. instala os pacotes do sistema e gera os locales pt_BR.UTF-8 e en_US.UTF-8
#      (locale.conf: LANG=pt_BR.UTF-8, LC_MESSAGES=en_US.UTF-8);
#   2. cria o usuário "gustavo" (home /home/gustavo, shell zsh, grupos wheel/audio/video)
#      e troca o shell do root para zsh;
#   3. dá sudo a ele e pede a senha dele;
#   4. executa o setup tradicional (paru, oh-my-zsh, p10k, dotfiles, Kitty, wallpapers, fontes) COMO esse usuário;
#      os wallpapers do repo (pasta Wallpapers/) vão para Imagens/Wallpapers ou Pictures/Wallpapers, a que o usuário tiver.
# Distros em proot: rode como root. O script
#   1. ajusta o pacman (só se a distro usar pacman; no Arch Linux ARM ranqueia os mirrors) e instala os pacotes do sistema;
#   2. cria o usuário "gustavo" (home /home/gustavo, shell zsh, grupos wheel/audio/video), instala o sudo
#      para ele (o setuid pode não funcionar no proot: o script testa no fim e avisa) e troca o shell do root para zsh;
#   3. aplica os dotfiles de "Distro Proot" no root e executa o setup COMO esse usuário (via su).
# Termux: não cria usuário; roda o setup tradicional direto, como usuário normal. Antes de tudo faz
#   "pkg update" + "pkg upgrade", habilita x11-repo, root-repo e tur-repo e instala o termux-services.
#
# Distros de desktop, opcional: instala os temas Minecraft (GRUB: minegrub-world-sel-theme;
# Plymouth: minecraft-plymouth-theme). Pergunta no começo; --temas-minecraft / --sem-temas-minecraft
# respondem por você. Só funciona com GRUB; em Limine/systemd-boot só o Plymouth é instalado.
# No WSL (detectado sozinho) essa etapa é pulada: o Windows inicia o kernel, não há bootloader.
# No fim, em qualquer ambiente, pergunta se você quer encerrar a sessão (fecha o shell que chamou o script).
#
# Use --dry-run para ver o que seria feito sem alterar nada.
# Pode ser executado várias vezes sem quebrar nada.

# ─── Bootstrap do bash (Alpine e outras distros sem bash) ─────────────────────
# Este bloco é POSIX puro de propósito: no Alpine o "sh" é o ash do busybox e o resto do script usa
# recursos do bash ([[ ]], arrays, ${var,,}). O ash lê e executa um comando por vez, então ele chega
# aqui, instala o bash e passa a execução adiante sem nunca ler a sintaxe do bash lá embaixo.
# Com --dry-run e --help nada é instalado: o script só explica o que fazer.
if [ -z "${BASH_VERSION:-}" ]; then
  _self=$0
  if command -v bash >/dev/null 2>&1; then exec bash "$_self" "$@"; fi
  _install=1
  for _a in "$@"; do
    case $_a in --dry-run|-n|--help|-h) _install=0 ;; esac
  done
  if [ "$_install" = 0 ]; then
    echo "[!!] bash não encontrado, e --dry-run/--help precisam dele. Instale-o (no Alpine: apk add bash) e rode: bash $_self $*" >&2
    exit 1
  fi
  if ! command -v apk >/dev/null 2>&1; then
    echo "[erro] este script precisa do bash e não sei instalá-lo aqui. Instale o bash e rode: bash $_self" >&2
    exit 1
  fi
  echo "[!!] bash não encontrado; instalando com o apk..." >&2
  if [ "$(id -u)" -eq 0 ]; then apk add --no-cache bash
  elif command -v doas >/dev/null 2>&1; then doas apk add --no-cache bash
  elif command -v sudo >/dev/null 2>&1; then sudo apk add --no-cache bash
  else
    echo "[erro] sem root, doas nem sudo para instalar o bash. Rode como root (su -) ou: apk add bash" >&2
    exit 1
  fi || { echo "[erro] não consegui instalar o bash." >&2; exit 1; }
  exec bash "$_self" "$@"
fi

set -euo pipefail

# No Debian, "su" sem "-" não traz /usr/sbin no PATH (useradd, usermod, visudo).
export PATH="$PATH:/usr/local/sbin:/usr/sbin:/sbin"

# ─── Configuração ─────────────────────────────────────────────────────────────
REPO_DIR_USER="${REPO_DIR:-}"   # guarda se o REPO_DIR foi escolhido pelo usuário
REPO_URL="${REPO_URL:-https://github.com/V0LtagE1z/Minhas-Paradas.git}"
REPO_DIR="${REPO_DIR:-$HOME/Minhas-Paradas}"
# Dotfiles: por padrão o script baixa só os arquivos de que precisa de raw.githubusercontent.com (derivado do
# REPO_URL) e não clona o repo. DOTFILES_REF = branch, tag ou commit (padrão main; o menu.sh repassa o MENU_REF).
# DOTFILES_CLONE=1 (ou --clonar-repo) clona o repo em REPO_DIR, para quem quer editar os dotfiles e dar commit.
DOTFILES_REF="${DOTFILES_REF:-main}"
DOTFILES_CLONE="${DOTFILES_CLONE:-0}"

# Usuário criado nas distros de desktop e nas distros em proot.
# ATENÇÃO: o "Distro Proot/.zshrc" tem "gustavo" fixo (o root repassa a sessão com "su - gustavo").
# Com NEW_USER diferente de gustavo esse repasse falha e o root continua no próprio shell.
# Se um dia quiser usar outro nome, troque o "su - gustavo" nesse .zshrc.
NEW_USER="${NEW_USER:-gustavo}"
NEW_HOME="/home/$NEW_USER"
NEW_GROUPS=(wheel audio video)

# Mirrors, antes de instalar qualquer coisa: Arch, Arch Linux ARM, EndeavourOS, Artix (rate-mirrors), CachyOS
# (cachyos-rate-mirrors), Manjaro (pacman-mirrors) e, no Fedora, downloads em paralelo no dnf.conf.
# SKIP_MIRRORS=1 pula essa etapa; FORCE_MIRRORS=1 ranqueia de novo mesmo se já foi feito.
SKIP_MIRRORS="${SKIP_MIRRORS:-0}"
FORCE_MIRRORS="${FORCE_MIRRORS:-0}"
MIRRORLIST_FILE="${MIRRORLIST_FILE:-/etc/pacman.d/mirrorlist}"
CACHYOS_MIRRORLIST_FILE="${CACHYOS_MIRRORLIST_FILE:-/etc/pacman.d/cachyos-mirrorlist}"
DNF_CONF="${DNF_CONF:-/etc/dnf/dnf.conf}"
# O Arch Linux ARM não tem o pacote rate-mirrors: baixa o binário estático (musl) da release do GitHub.
# Versão fixa e sha256 conferido (o binário roda como root). Para atualizar: troque os três valores.
RATE_MIRRORS_VERSION="v0.34.1"
RATE_MIRRORS_SHA256_AARCH64="bc6ad71271af2118eee8a8feeb49a29b2127c706369a732517cf15007e1e276d"
RATE_MIRRORS_SHA256_X86_64="7c90c3f13a829b1493a7381dc4743e8b4a4d4774a41abd6e954d64deb9f47016"
RATE_MIRRORS="rate-mirrors"   # comando; vira o binário baixado quando o pacote não existe

# Arch e derivadas (desktop): deixa [core], [extra] e [multilib] habilitados no pacman.conf.
# SKIP_PACMAN_REPOS=1 pula a etapa. O Include das seções é PACMAN_MIRRORLIST_INCLUDE.
SKIP_PACMAN_REPOS="${SKIP_PACMAN_REPOS:-0}"
PACMAN_MIRRORLIST_INCLUDE="${PACMAN_MIRRORLIST_INCLUDE:-/etc/pacman.d/mirrorlist}"
PACMAN_REPOS_CHANGED=0   # 1 = o pacman.conf mudou e os bancos de dados ainda não foram sincronizados
PACMAN_SYNCED=0          # 1 = um pacman -Syu/-Syyu completo já rodou depois da última mudança

# Repositórios do CachyOS (script oficial cachyos-repo.sh, de https://github.com/CachyOS/linux-cachyos):
#   auto = só no Arch puro (ID=arch) em x86_64 (padrão); 1 = tenta em qualquer distro com pacman em x86_64
#   (menos no próprio CachyOS); 0 = pula. Também: --cachyos-repo e --sem-cachyos-repo.
CACHYOS_REPO="${CACHYOS_REPO:-auto}"
CACHYOS_REPO_URL="${CACHYOS_REPO_URL:-https://mirror.cachyos.org/cachyos-repo.tar.xz}"

# Kernel do CachyOS no Fedora (COPR bieszczaders, o mesmo que o README do linux-cachyos aponta):
#   ask = pergunta no fim da etapa de sistema (padrão; sem terminal a resposta é não); 1 = instala sem perguntar;
#   0 = pula. Também: --kernel-cachyos e --sem-kernel-cachyos.
#   CACHYOS_KERNEL_VARIANT: kernel-cachyos (padrão) | kernel-cachyos-lto | kernel-cachyos-lts |
#   kernel-cachyos-lts-lto | kernel-cachyos-rt | kernel-cachyos-server
CACHYOS_KERNEL="${CACHYOS_KERNEL:-ask}"
CACHYOS_KERNEL_VARIANT="${CACHYOS_KERNEL_VARIANT:-kernel-cachyos}"
LD_SO="${LD_SO:-/lib64/ld-linux-x86-64.so.2}"   # só para testes: quem informa os níveis x86-64 da CPU

# apk (Alpine e postmarketOS):
#   FORCE_APK=1       aceita apk mesmo em Wolfi/Chimera ou com glibc/dinit (sem garantia nenhuma);
#   SKIP_APK_REPOS=1  não mexe em /etc/apk/repositories (é lá que o community é habilitado);
#   FORCE_LIBC=musl|glibc e FORCE_INIT=systemd|openrc|dinit|none trocam a detecção (úteis para testar).
FORCE_APK="${FORCE_APK:-0}"
SKIP_APK_REPOS="${SKIP_APK_REPOS:-0}"
APK_REPOS_FILE="${APK_REPOS_FILE:-/etc/apk/repositories}"
APK_CACHE_DIR="${APK_CACHE_DIR:-/var/cache/apk}"
PROFILE_LOCALE_FILE="${PROFILE_LOCALE_FILE:-/etc/profile.d/10-setup-locale.sh}"
# O busybox não traz useradd/usermod/groupadd nem "passwd -S": isso vem do pacote shadow.
APK_EXTRA_PACKAGES=(shadow)
LIBC=""           # musl | glibc | unknown (preenchido por detect_libc)
INIT_SYSTEM=""    # systemd | openrc | dinit | none (preenchido por detect_init)
APK_ADD_FLAGS=()  # --no-cache quando o apk não tem diretório de cache (container, proot)

# Shell(s) a instalar: zsh (oh-my-zsh + powerlevel10k), fish (Oh My Fish) ou ambos.
#   ask (padrão) = pergunta no começo; sem terminal a resposta é zsh. Também: --shell=zsh|fish|ambos.
#   O shell de login (usuário e root) é o zsh, se estiver entre os escolhidos; só com fish, é o fish.
#   FISH_OMF_THEME: tema do Oh My Fish (padrão bobthefish; "default" mantém o tema que vem com ele).
#   FISH_OMF_PLUGINS: plugins do Oh My Fish a instalar, separados por espaço (padrão: nenhum). O fish já traz
#   autosuggestions, realce de sintaxe e busca no histórico, então os plugins do zsh não têm equivalente aqui.
SETUP_SHELL="${SETUP_SHELL:-ask}"
FISH_OMF_THEME="${FISH_OMF_THEME:-bobthefish}"
FISH_OMF_PLUGINS="${FISH_OMF_PLUGINS:-}"
OMF_INSTALL_URL="${OMF_INSTALL_URL:-https://raw.githubusercontent.com/oh-my-fish/oh-my-fish/master/bin/install}"

# Pacotes (o nome é igual em todos os gerenciadores; a exceção é o micro no zypper, tratada em pm_install). Adicione os outros aqui.
# O zsh sai da lista se você escolher só o fish, e o fish entra se escolher fish ou ambos (veja shell_packages).
PACKAGES=(zsh git curl fastfetch micro fzf zoxide)

# Pacotes só para distros de desktop (ignorados no Termux).
# fontconfig garante o fc-cache/fc-list usados na instalação das fontes.
DESKTOP_PACKAGES=(kitty fontconfig)

# Gentoo (emerge): o script não instala nada, só lista estes atoms. Pacote novo em PACKAGES precisa de uma linha aqui.
declare -A GENTOO_ATOM=([zsh]=app-shells/zsh [fish]=app-shells/fish [git]=dev-vcs/git [curl]=net-misc/curl [fastfetch]=app-misc/fastfetch
  [micro]=app-editors/micro [fzf]=app-shells/fzf [zoxide]=app-shells/zoxide [kitty]=x11-terms/kitty [fontconfig]=media-libs/fontconfig)

# Termux: primeiro o mirror mais rápido e "pkg update" + "pkg upgrade" (antes de qualquer outra coisa),
# depois os repositórios adicionais e por fim os pacotes extras.
#   SKIP_TERMUX_MIRROR=1   não mexe no mirror (o que você escolheu no termux-change-repo fica);
#   TERMUX_MIRROR_COUNT=3  quantos dos mirrors mais rápidos ficam no conjunto (o pkg troca sozinho se um cair);
#   SKIP_TERMUX_UPGRADE=1  pula o update/upgrade completo (só atualiza o índice, com "pkg update");
#   SKIP_TERMUX_REPOS=1    não habilita os repositórios adicionais;
#   SKIP_TERMUX_PROOT=1    não instala a distro do proot-distro (o pacote proot-distro continua sendo instalado);
#   TERMUX_PROOT_IMAGE     imagem OCI que o proot-distro instala (padrão: archlinux:latest, a imagem oficial do Arch, em
#                          x86_64; vazio em aarch64, onde vale o rootfs oficial do Arch Linux ARM, verificado). Se você
#                          definir, ela ganha do rootfs do ALARM e NÃO passa pela verificação de assinatura;
#   TERMUX_PROOT_NAME      nome do container local, o que você usa em "proot-distro login" (padrão: archlinuxarm em
#                          aarch64; archlinux em x86_64).
# O science-repo, o game-repo e o unstable-repo foram incorporados ao repositório principal do Termux
# (wiki do termux-packages, página Mirrors), então não são mais necessários.
# O tur-repo (Termux User Repository) NÃO é oficial: o Termux não dá suporte aos pacotes dele.
SKIP_TERMUX_MIRROR="${SKIP_TERMUX_MIRROR:-0}"
TERMUX_MIRROR_COUNT="${TERMUX_MIRROR_COUNT:-3}"
SKIP_TERMUX_UPGRADE="${SKIP_TERMUX_UPGRADE:-0}"
SKIP_TERMUX_REPOS="${SKIP_TERMUX_REPOS:-0}"
TERMUX_REPOS=(x11-repo root-repo tur-repo)
TERMUX_EXTRA_PACKAGES=(termux-services proot-distro iproute2 strace)
SKIP_TERMUX_PROOT="${SKIP_TERMUX_PROOT:-0}"
# Distros do proot-distro: por enquanto só o Arch (outras opções de distro virão depois, escolhidas por você).
#   aarch64 → Arch Linux ARM: o script baixa o rootfs OFICIAL do archlinuxarm.org por inteiro para uma pasta
#             temporária, confere a assinatura PGP com a chave fixada abaixo e só então manda o proot-distro
#             instalar o arquivo local. Sem assinatura válida, nada é instalado.
#   x86_64  → Arch Linux: imagem oficial archlinux:latest (só amd64), instalada pelo proot-distro como sempre
#             (ex.: Termux num emulador Android x86_64).
# O ALARM não é mais instalado a partir da imagem de terceiros danhunsaker/archlinuxarm (sem suporte a ARM).
# O http é o do site oficial: a integridade vem da assinatura PGP, não do transporte.
ALARM_ROOTFS_URL="http://os.archlinuxarm.org/os/ArchLinuxARM-aarch64-latest.tar.gz"
ALARM_KEY_FPR="68B3537F39A313B3E574D06777193F152BDBE6A6"   # Arch Linux ARM Build System (archlinuxarm.org/about/package-signing)
ALARM_KEYSERVERS=(hkps://keyserver.ubuntu.com hkps://keys.openpgp.org)
# shortcut: só aarch64 tem rootfs do ALARM aqui (armv7 existe no ALARM, mas não é tratado); outra CPU pula com aviso.
case ${UNAME_M:-$(uname -m 2>/dev/null || true)} in
  x86_64|amd64) _proot_img=archlinux:latest; _proot_name=archlinux ;;
  *)            _proot_img="";               _proot_name=archlinuxarm ;;
esac
TERMUX_PROOT_IMAGE="${TERMUX_PROOT_IMAGE:-$_proot_img}"
TERMUX_PROOT_NAME="${TERMUX_PROOT_NAME:-$_proot_name}"
unset _proot_img _proot_name
ALARM_TAR=""   # caminho do rootfs já verificado (preenchido por fetch_alarm_rootfs)

# Estrutura do repo: cada ambiente tem a sua subpasta com os próprios dotfiles.
DIR_TERMUX="Termux"
DIR_DISTRO="Distro Normal"
DIR_PROOT="Distro Proot"
DIR_KITTY=".config/kitty"
DIR_WALLPAPERS="Wallpapers"
WALLPAPER_EXT='\.(jpe?g|png|webp|gif|bmp|avif|tiff?)$'   # só estas extensões contam como wallpaper (sem diferenciar maiúsculas)

# Arquivos de cada subpasta que serão copiados para o $HOME.
DOTFILES_TERMUX=(.zshrc .p10k.zsh)
DOTFILES_DISTRO=(.zshrc .p10k.zsh .p10k-ascii.zsh)
DOTFILES_PROOT=(.zshrc .p10k.zsh)

# Caminhos/valores que podem ser sobrescritos por variável de ambiente (útil para testar).
OS_RELEASE_FILE="${OS_RELEASE_FILE:-}"
KERNEL_RELEASE="${KERNEL_RELEASE:-}"
ARCH_RELEASE_FILE="${ARCH_RELEASE_FILE:-/etc/arch-release}"
PROC_STATUS_FILE="${PROC_STATUS_FILE:-/proc/self/status}"
PROC_VERSION_FILE="${PROC_VERSION_FILE:-/proc/version}"
WSL_INTEROP_FILE="${WSL_INTEROP_FILE:-/proc/sys/fs/binfmt_misc/WSLInterop}"   # o WSL2 novo usa também o sufixo -late
WSL_RUN_DIR="${WSL_RUN_DIR:-/run/WSL}"
WSL_CONF_FILE="${WSL_CONF_FILE:-/etc/wsl.conf}"
# WSL: faz o WSL abrir direto como $NEW_USER (em vez de root) via [user] default= no wsl.conf.
# WSL_SET_DEFAULT_USER=0 não mexe no wsl.conf.
WSL_SET_DEFAULT_USER="${WSL_SET_DEFAULT_USER:-1}"
WSL_USER_CHANGED=0   # 1 = o wsl.conf mudou nesta execução (a distro precisa ser reiniciada pelo Windows)

# Locales do sistema (desktop e WSL): gera pt_BR e en_US e grava LANG/LC_MESSAGES no locale.conf.
# SKIP_LOCALES=1 pula a etapa. SYS_LANG e SYS_LC_MESSAGES trocam os valores.
SYS_LANG="${SYS_LANG:-pt_BR.UTF-8}"
SYS_LC_MESSAGES="${SYS_LC_MESSAGES:-en_US.UTF-8}"
LOCALE_CONF_FILE="${LOCALE_CONF_FILE:-/etc/locale.conf}"
LOCALE_DEFAULT_FILE="${LOCALE_DEFAULT_FILE:-/etc/default/locale}"   # Debian/Ubuntu
PACMAN_CONF="${PACMAN_CONF:-/etc/pacman.conf}"
ROOT_PREFIX="${ROOT_PREFIX:-}"   # só para testes: prefixo dos /etc e /usr/lib lidos por detect_zshrc_family
UNAME_O="${UNAME_O:-}"           # só para testes: substitui "uname -o" em detect_zshrc_termux

# Temas Minecraft (só distros de desktop):
#   GRUB     -> Lxtharia/minegrub-world-sel-theme
#   Plymouth -> nikp123/minecraft-plymouth-theme
# MC_THEMES: ask (pergunta no começo; padrão), 1 (instala sem perguntar) ou 0 (pula).
# Também: --temas-minecraft e --sem-temas-minecraft.
MC_THEMES="${MC_THEMES:-ask}"
MC_GRUB_REPO="${MC_GRUB_REPO:-https://github.com/Lxtharia/minegrub-world-sel-theme.git}"
MC_PLYMOUTH_REPO="${MC_PLYMOUTH_REPO:-https://github.com/nikp123/minecraft-plymouth-theme.git}"
BOOT_DIR="${BOOT_DIR:-/boot}"
GRUB_DEFAULT_FILE="${GRUB_DEFAULT_FILE:-/etc/default/grub}"
GRUB_D_DIR="${GRUB_D_DIR:-/etc/grub.d}"
MKINITCPIO_CONF="${MKINITCPIO_CONF:-/etc/mkinitcpio.conf}"
MKINITCPIO_CONF_D="${MKINITCPIO_CONF_D:-/etc/mkinitcpio.conf.d}"
# Onde o install.sh do tema do Plymouth coloca as coisas (usado só pelo --reverter-temas).
PLYMOUTH_THEMES_DIR="${PLYMOUTH_THEMES_DIR:-/usr/share/plymouth/themes}"
MC_FONT_FILE="${MC_FONT_FILE:-/usr/share/fonts/OTF/Minecraft.otf}"
MC_FONTCONF_FILE="${MC_FONTCONF_FILE:-/etc/fonts/conf.d/00-minecraft.conf}"
DRACUT_CONF_D="${DRACUT_CONF_D:-/etc/dracut.conf.d}"
INITRAMFS_HOOKS_DIR="${INITRAMFS_HOOKS_DIR:-/usr/share/initramfs-tools/hooks}"
REVERT_MC=0   # 1 = --reverter-temas
MIRRORS_ONLY=0   # 1 = --mirrors (só reranqueia os mirrors; é o que o mirrors.sh chama)
DOTFILES_ONLY=0 # 1 = --dotfiles (só copia os dotfiles para o HOME de quem roda)
WALLPAPERS_ONLY=0 # 1 = --wallpapers (só copia os wallpapers para Imagens/Pictures de quem roda)
NO_EXIT=0        # 1 = --sem-encerrar (não pergunta se encerra a sessão; é o que o menu.sh usa)

# ─── Utilidades ───────────────────────────────────────────────────────────────
DRY_RUN="${DRY_RUN:-0}"   # 1 = só mostra o que seria feito (--dry-run)

# Em simulação o prefixo é [sim], para não parecer que algo foi feito de verdade.
log()  {
  if ((DRY_RUN)); then printf '\033[1;36m[sim]\033[0m %s\n' "$*"
  else printf '\033[1;32m[ok]\033[0m %s\n' "$*"; fi
}
warn() { printf '\033[1;33m[!!]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[erro]\033[0m %s\n' "$*" >&2; exit 1; }

# Executa o comando; em --dry-run só imprime.
run() {
  if ((DRY_RUN)); then
    local a
    printf '\033[1;36m[dry]\033[0m'
    for a in "$@"; do
      # Argumentos simples saem como estão; os demais entre aspas simples (mais legível que %q).
      if [[ $a =~ ^[A-Za-z0-9_@%+=:,./-]+$ ]]; then printf ' %s' "$a"
      elif [[ $a != *\'* ]]; then printf " '%s'" "$a"
      else printf ' %q' "$a"; fi
    done
    printf '\n'
    return 0
  fi
  "$@"
}

append_line() {  # linha arquivo — acrescenta ao final, com sudo se preciso
  local line=$1 file=$2
  if ((DRY_RUN)); then
    printf '\033[1;36m[dry]\033[0m echo %q >> %q\n' "$line" "$file"
  else
    printf '%s\n' "$line" | $SUDO tee -a "$file" >/dev/null
  fi
}

# Caminho de um shell (zsh ou fish) para usar como shell de login. O "command -v" pode devolver
# /usr/sbin/zsh (symlink para /usr/bin no Arch), que não está em /etc/shells e o
# chsh recusa. Prefere o caminho real e, se nenhum estiver listado, devolve o real.
shell_path() {  # nome
  local name=$1 found real p
  found=$(command -v "$name") || return 1
  real=$(readlink -f -- "$found" 2>/dev/null || echo "$found")
  for p in "$real" "$found" "/usr/bin/$name" "/bin/$name"; do
    if [[ -x $p ]] && grep -qxF "$p" /etc/shells 2>/dev/null; then
      printf '%s\n' "$p"; return 0
    fi
  done
  printf '%s\n' "$real"
}
zsh_shell_path() { shell_path zsh; }

# Escolha de shell (SETUP_SHELL já resolvido por decide_shell: zsh, fish ou ambos).
want_zsh()  { [[ $SETUP_SHELL == zsh  || $SETUP_SHELL == ambos ]]; }
want_fish() { [[ $SETUP_SHELL == fish || $SETUP_SHELL == ambos ]]; }
# Shell de login: o zsh, se estiver entre os escolhidos (o .zshrc do repo é o que tem o repasse e a atualização
# no proot); só com fish, o fish.
login_shell() { if want_zsh; then echo zsh; else echo fish; fi; }
login_shell_path() { shell_path "$(login_shell)"; }

# PACKAGES de acordo com a escolha: sem o zsh se for só fish, mais o fish se for fish ou ambos. Um por linha.
shell_packages() {
  local p
  for p in "${PACKAGES[@]}"; do
    if [[ $p == zsh ]] && ! want_zsh; then continue; fi
    printf '%s\n' "$p"
  done
  if want_fish; then printf 'fish\n'; fi
}

PM=""
SUDO="sudo"
ELEVATE="sudo"   # comando usado para reexecutar o script como root (no Alpine pode ser "doas")
FAILED=()
PROOT=0         # 1 = rodando dentro de um proot (ex.: proot-distro no Termux), qualquer distro
IS_ALARM=0      # 1 = Arch Linux ARM (só relevante junto com PROOT=1, para o keyring)
WSL=0           # 1 = rodando no WSL1/WSL2 (sem bootloader próprio: o Windows é quem inicia o kernel)
WSL_WHY=""      # o que levou a detectar o WSL (aparece no log)
USER_PHASE=0    # 1 = chamado pelo próprio script, já como o novo usuário (interno)
SCRIPT_PATH=$(readlink -f -- "${BASH_SOURCE[0]:-$0}" 2>/dev/null || true)

CLEANUP_FILES=()
CLEANUP_DIRS=()   # diretórios temporários (clones dos temas etc.)
cleanup() {
  local f
  for f in ${CLEANUP_FILES[@]+"${CLEANUP_FILES[@]}"}; do rm -f -- "$f"; done
  for f in ${CLEANUP_DIRS[@]+"${CLEANUP_DIRS[@]}"}; do rm -rf -- "$f"; done
  CLEANUP_FILES=()
  CLEANUP_DIRS=()
}
trap cleanup EXIT

usage() {
  cat <<EOF
Uso: bash setup.sh [--dry-run]

  --dry-run, -n           mostra o que seria feito (linhas [dry] e [sim]) sem alterar nada
  --temas-minecraft       instala os temas Minecraft (GRUB + Plymouth) sem perguntar (só desktop; no WSL é ignorado)
  --sem-temas-minecraft   não instala e não pergunta pelos temas Minecraft
  --reverter-temas        desfaz os temas Minecraft (GRUB + Plymouth) e sai; não faz mais nada
  --mirrors               só ranqueia os mirrors de novo (como FORCE_MIRRORS=1) e sai; o mesmo que bash mirrors.sh
  --dotfiles              só aplica os dotfiles (.zshrc, .p10k.zsh, config.fish, kitty.conf) no HOME de quem roda, com backup .bak; sem pacotes, sem usuário
  --wallpapers            só copia a pasta Wallpapers/ do repo para Imagens/Wallpapers ou Pictures/Wallpapers (a pasta de imagens que o sistema usa) de quem roda; não sobrescreve
  --clonar-repo           pega os dotfiles clonando o repo em REPO_DIR, em vez de baixar só os arquivos necessários
  --shell=zsh|fish|ambos  qual shell instalar (zsh: oh-my-zsh + powerlevel10k; fish: Oh My Fish); sem a opção, pergunta no começo (sem terminal: zsh)
  --cachyos-repo          instala os repositórios do CachyOS mesmo em derivadas fora da lista automática
  --sem-cachyos-repo      não instala os repositórios do CachyOS
  --kernel-cachyos        Fedora: instala o kernel do CachyOS (COPR) sem perguntar
  --sem-kernel-cachyos    Fedora: não instala o kernel do CachyOS e não pergunta
  --sem-encerrar          não pergunta se quer encerrar a sessão no fim (o menu.sh usa isto para voltar ao menu)
  --help, -h             mostra esta ajuda

No fim o script pergunta se você quer encerrar a sessão (fecha o shell que chamou o script).

Variáveis úteis: NEW_USER (padrão: gustavo), REPO_URL, REPO_DIR, DOTFILES_REF (branch/tag/commit dos dotfiles; padrão main), DOTFILES_CLONE=1,
                 SETUP_SHELL=zsh|fish|ambos|ask (o mesmo que --shell=; o shell de login é o zsh se ele estiver entre os escolhidos),
                 FISH_OMF_THEME (tema do Oh My Fish; padrão bobthefish; "default" mantém o do OMF), FISH_OMF_PLUGINS (plugins do OMF, separados por espaço; padrão nenhum),
                 FORCE_PROOT=1 (força o modo proot se a detecção falhar),
                 SKIP_TERMUX_PROOT=1 (Termux: não instala o Arch no proot-distro),
                 TERMUX_PROOT_IMAGE (Termux: imagem OCI do proot-distro; padrão archlinux:latest em x86_64; em aarch64 fica vazio e o script
                                     baixa o rootfs oficial do Arch Linux ARM e confere a assinatura PGP; se você definir, não há verificação),
                 TERMUX_PROOT_NAME (Termux: nome do container; padrão archlinuxarm em aarch64, archlinux em x86_64),
                 SKIP_LOCALES=1 (não gera os locales nem escreve o locale.conf; desktop e WSL),
                 FORCE_WSL=1 (força o modo WSL) ou FORCE_WSL=0 (desliga a detecção de WSL),
                 WSL_SET_DEFAULT_USER=0 (no WSL, não define $NEW_USER como usuário padrão no wsl.conf),
                 WSL_INSTALL_GUI=1 (no WSL, instala também Kitty e a fonte MesloLGS NF no Linux),
                 SKIP_MIRRORS=1 (não ranquear os mirrors: Arch, Arch Linux ARM, EndeavourOS, Artix, CachyOS, Manjaro; no Fedora, não mexer no dnf.conf),
                 FORCE_MIRRORS=1 (ranquear de novo mesmo se já foi feito),
                 SKIP_PACMAN_REPOS=1 (não mexer em core/extra/multilib no pacman.conf),
                 CACHYOS_REPO=auto|1|0 (repositórios do CachyOS: só Arch/EndeavourOS | forçar | pular),
                 CACHYOS_SEM_SNAPSHOT=1 (instala os repos do CachyOS mesmo sem poder tirar snapshot do snapper),
                 CACHYOS_KERNEL=ask|1|0 (kernel do CachyOS no Fedora: perguntar | instalar | pular),
                 CACHYOS_KERNEL_VARIANT=kernel-cachyos|kernel-cachyos-lto|kernel-cachyos-lts|kernel-cachyos-lts-lto|kernel-cachyos-rt|kernel-cachyos-server,
                 SKIP_APK_REPOS=1 (Alpine: não habilitar o repositório community em /etc/apk/repositories),
                 FORCE_APK=1 (aceita apk mesmo em Wolfi/Chimera ou com glibc/dinit; sem garantia de que funcione),
                 MC_THEMES=1|0 (o mesmo que --temas-minecraft / --sem-temas-minecraft; no Alpine é ignorado).

No Alpine, rode com "sh setup.sh": o bash é instalado sozinho pelo apk e o script se reexecuta.
EOF
}

parse_args() {
  local a
  for a in "$@"; do
    case $a in
      --dry-run|-n) DRY_RUN=1 ;;
      --user-phase) USER_PHASE=1 ;;   # interno
      --temas-minecraft)      MC_THEMES=1 ;;
      --sem-temas-minecraft)  MC_THEMES=0 ;;
      --reverter-temas)       REVERT_MC=1 ;;
      --mirrors)              MIRRORS_ONLY=1; FORCE_MIRRORS=1 ;;
      --dotfiles)             DOTFILES_ONLY=1 ;;
      --wallpapers)           WALLPAPERS_ONLY=1 ;;
      --clonar-repo)          DOTFILES_CLONE=1 ;;
      --shell=*)              SETUP_SHELL=${a#--shell=} ;;
      --sem-encerrar)         NO_EXIT=1 ;;
      --cachyos-repo)         CACHYOS_REPO=1 ;;
      --sem-cachyos-repo)     CACHYOS_REPO=0 ;;
      --kernel-cachyos)       CACHYOS_KERNEL=1 ;;
      --sem-kernel-cachyos)   CACHYOS_KERNEL=0 ;;
      -h|--help)    usage; exit 0 ;;
      *)            die "Opção desconhecida: $a (veja: bash setup.sh --help)" ;;
    esac
  done
}

# Detecta se está dentro de um proot (qualquer distro) e se a distro é o Arch Linux ARM.
# Critérios do proot, nesta ordem:
#   1. o nome do kernel traz "proot" (o proot-distro devolve algo como 6.17.0-PRoot-Distro
#      em "uname -r"; é o que aparece no fastfetch). Vale para qualquer distro;
#   2. Arch Linux ARM + processo rastreado por ptrace (TracerPid != 0). Só para o ALARM de
#      propósito: fora do proot um strace/gdb também dá TracerPid != 0.
# FORCE_PROOT=1 força o modo caso a detecção falhe (FORCE_ALARM_PROOT=1 também força, e marca ALARM).
detect_env() {
  local tracer arch f kernel

  # Algumas imagens (ex.: proot-distro do ALARM) não têm /etc/os-release; o arquivo
  # canônico é /usr/lib/os-release, então tentamos os dois.
  if [[ -z $OS_RELEASE_FILE ]]; then
    for f in /etc/os-release /usr/lib/os-release; do
      if [[ -r $f ]]; then OS_RELEASE_FILE=$f; break; fi
    done
  fi
  if [[ -n $OS_RELEASE_FILE ]] \
     && grep -qiE '^(ID="?archarm"?|NAME="?Arch Linux ARM)' "$OS_RELEASE_FILE" 2>/dev/null; then
    IS_ALARM=1
  fi
  # Segundo critério: Arch (tem /etc/arch-release) em CPU ARM só pode ser o ALARM,
  # já que o Arch oficial não tem build aarch64.
  arch=${UNAME_M:-$(uname -m 2>/dev/null || true)}
  if ((! IS_ALARM)) && [[ -e $ARCH_RELEASE_FILE ]] && [[ $arch == aarch64 || $arch == arm* ]]; then
    IS_ALARM=1
  fi

  if [[ ${FORCE_ALARM_PROOT:-0} == 1 ]]; then IS_ALARM=1; PROOT=1; return 0; fi
  if [[ ${FORCE_PROOT:-0} == 1 ]]; then PROOT=1; return 0; fi

  kernel=${KERNEL_RELEASE:-$(uname -r 2>/dev/null || true)}
  if [[ ${kernel,,} == *proot* ]]; then PROOT=1; return 0; fi

  # No proot cada processo é rastreado (ptrace) pelo próprio proot: TracerPid != 0.
  tracer=$(awk '/^TracerPid:/ {print $2}' "$PROC_STATUS_FILE" 2>/dev/null || true)
  if ((IS_ALARM)) && [[ -n $tracer && $tracer != 0 ]]; then
    PROOT=1
  fi
}

# Detecta o WSL (1 e 2). Ele não é uma VM comum: o Windows inicia o kernel direto, sem firmware,
# sem bootloader e sem tela de boot, então GRUB, Plymouth e initramfs não fazem sentido lá.
# Sinais, do mais para o menos confiável (qualquer um basta):
#   1. "microsoft" ou "wsl" no kernel (uname -r: 5.15.x-microsoft-standard-WSL2; WSL1: 4.4.0-xxxxx-Microsoft)
#      ou em /proc/version. Não depende de variável de ambiente, então sobrevive ao sudo/su;
#   2. systemd-detect-virt devolve "wsl" (systemd 253 ou mais novo);
#   3. /proc/sys/fs/binfmt_misc/WSLInterop (ou WSLInterop-late) e /run/WSL existem;
#   4. WSL_DISTRO_NAME / WSL_INTEROP (o sudo costuma apagá-las, por isso são o último critério).
# Kernel customizado (.wslconfig) que tire "microsoft" do nome ainda cai nos critérios 2 a 4.
# FORCE_WSL=1 força o modo; FORCE_WSL=0 desliga a detecção (saída de emergência contra falso positivo).
# Só vale para distro de desktop: Termux e proot decidem antes.
detect_wsl() {
  local kernel ver virt
  WSL=0; WSL_WHY=""
  case ${FORCE_WSL:-} in
    0) return 0 ;;
    1) WSL=1; WSL_WHY="FORCE_WSL=1"; return 0 ;;
  esac
  if ((PROOT)) || [[ $PM == pkg ]]; then return 0; fi

  kernel=${KERNEL_RELEASE:-$(uname -r 2>/dev/null || true)}
  ver=$(cat "$PROC_VERSION_FILE" 2>/dev/null || true)
  virt=""
  if command -v systemd-detect-virt >/dev/null 2>&1; then
    virt=$(systemd-detect-virt 2>/dev/null || true)
  fi

  if [[ ${kernel,,} == *microsoft* || ${kernel,,} == *wsl* ]]; then
    WSL_WHY="kernel \"$kernel\""
  elif [[ ${ver,,} == *microsoft* || ${ver,,} == *wsl* ]]; then
    WSL_WHY="$PROC_VERSION_FILE menciona Microsoft/WSL"
  elif [[ $virt == wsl ]]; then
    WSL_WHY="systemd-detect-virt: wsl"
  elif [[ -e $WSL_INTEROP_FILE || -e $WSL_INTEROP_FILE-late || -d $WSL_RUN_DIR ]]; then
    WSL_WHY="interop do WSL presente"
  elif [[ -n ${WSL_DISTRO_NAME:-} || -n ${WSL_INTEROP:-} ]]; then
    WSL_WHY="variáveis WSL_DISTRO_NAME/WSL_INTEROP"
  fi
  if [[ -n $WSL_WHY ]]; then WSL=1; fi
  return 0
}

# Ambiente gráfico de verdade? (distro de desktop; não Termux e não proot)
is_desktop() { [[ $PM != pkg && $PROOT != 1 ]]; }

# Máquina que inicia o próprio kernel por um bootloader (GRUB, Limine, systemd-boot...)?
# Distro de desktop fora do WSL. É o que decide GRUB, Plymouth, initramfs e snapshot de boot.
has_bootloader() { is_desktop && ((! WSL)); }

# Terminal e fontes do próprio Linux (Kitty, MesloLGS NF)? No WSL o terminal é do Windows (Windows
# Terminal etc.) e a fonte vem do Windows: instalar kitty/fontconfig/fontes aqui só ocupa espaço.
# WSL_INSTALL_GUI=1 instala mesmo assim (ex.: quem usa apps gráficos pelo WSLg).
has_linux_gui() { is_desktop && { ((! WSL)) || [[ ${WSL_INSTALL_GUI:-0} == 1 ]]; }; }

detect_pm() {
  # Dentro do proot as variáveis do Termux podem vazar: o proot decide antes do Termux.
  if ((PROOT)); then
    if ((IS_ALARM)); then log "Modo proot detectado (Arch Linux ARM)"
    else log "Modo proot detectado"; fi
  fi

  if ((PROOT && IS_ALARM)); then
    PM=pacman
  # Termux precisa ser checado antes do apt: ele também tem apt-get.
  elif ((! PROOT)) && [[ -n "${TERMUX_VERSION:-}" || "${PREFIX:-}" == *com.termux* ]]; then
    PM=pkg; SUDO=""
  elif command -v apt-get >/dev/null; then PM=apt
  # zypper antes do dnf: no openSUSE o dnf pode estar instalado, mas o gerenciador de verdade é o zypper.
  elif command -v zypper >/dev/null;  then PM=zypper
  elif command -v dnf >/dev/null;     then PM=dnf
  elif command -v pacman >/dev/null;  then PM=pacman
  # apk por último: Alpine e postmarketOS não têm nenhum dos outros. A decisão de aceitar ou recusar a
  # distro (Wolfi, Chimera...) vem depois, em apk_support_check, quando libc e init já foram detectados.
  elif command -v apk >/dev/null;     then PM=apk
  # Gentoo: não instalamos pacotes (gentoo_phase só os lista), então não precisa de sudo.
  elif command -v emerge >/dev/null;  then PM=emerge; SUDO=""
  else die "Gerenciador de pacotes não suportado."
  fi

  # Root não precisa de sudo; no proot o próprio script também não o usa (o sudo é só para o NEW_USER).
  if [[ $EUID -eq 0 ]] || ((PROOT)); then SUDO=""; fi
  if [[ -n $SUDO ]] && ! command -v sudo >/dev/null; then
    if [[ $PM == apk ]] && command -v doas >/dev/null; then
      # Alpine sem sudo mas com doas: o doas só reexecuta o script como root; o sudo é instalado depois.
      ELEVATE=doas; SUDO=doas
      log "sudo não encontrado; usando o doas para reexecutar o script como root"
    elif ((DRY_RUN)); then warn "sudo não encontrado (na simulação ele seria instalado)"
    else die "sudo não encontrado. Rode este script como root (su -)."
    fi
  fi
  log "Gerenciador detectado: $PM"
}

# ─── apk: três eixos independentes (gerenciador, init, libc) ─────────────────
# "apk" não quer dizer OpenRC nem musl: Alpine e postmarketOS (apk + OpenRC + musl), Chimera (apk + dinit +
# musl, userland BSD) e Wolfi (apk + glibc, sem init: feito para container) usam o mesmo gerenciador.
# Por isso cada eixo é detectado à parte e o script decide pelo conjunto.
detect_libc() {
  local f out
  LIBC=""
  case ${FORCE_LIBC:-} in musl|glibc) LIBC=$FORCE_LIBC; return 0 ;; esac
  # "ldd --version" é do libc padrão do sistema: o musl imprime "musl libc" (e sai com 1), o glibc "GNU libc"/"GLIBC".
  # O pacote "musl" do Debian instala /lib/ld-musl-*.so.1 numa distro glibc, então o ldd vem antes dos arquivos.
  if [[ -z $ROOT_PREFIX ]] && command -v ldd >/dev/null 2>&1; then
    out=$(ldd --version 2>&1 || true)
    case ${out,,} in
      *musl*)              LIBC=musl;  return 0 ;;
      *glibc*|*"gnu libc"*) LIBC=glibc; return 0 ;;
    esac
  fi
  # Sem ldd: pelo carregador dinâmico. O Alpine com gcompat também tem ld-linux (um atalho), então o musl vem primeiro.
  for f in "$ROOT_PREFIX"/lib/ld-musl-*.so.1 "$ROOT_PREFIX"/usr/lib/ld-musl-*.so.1; do
    if [[ -e $f ]]; then LIBC=musl; return 0; fi
  done
  for f in "$ROOT_PREFIX"/lib64/ld-linux-*.so.* "$ROOT_PREFIX"/lib/ld-linux-*.so.* \
           "$ROOT_PREFIX"/lib/*/ld-linux-*.so.* "$ROOT_PREFIX"/usr/lib/ld-linux-*.so.* \
           "$ROOT_PREFIX"/usr/lib64/ld-linux-*.so.*; do
    if [[ -e $f ]]; then LIBC=glibc; return 0; fi
  done
  LIBC=unknown
}

detect_init() {
  INIT_SYSTEM=""
  case ${FORCE_INIT:-} in systemd|openrc|dinit|none) INIT_SYSTEM=$FORCE_INIT; return 0 ;; esac
  # No proot e no WSL sem systemd não há init de verdade para gerenciar serviços.
  if ((PROOT)); then INIT_SYSTEM=none; return 0; fi
  if   [[ -d $ROOT_PREFIX/run/systemd/system ]]; then INIT_SYSTEM=systemd
  elif [[ -d $ROOT_PREFIX/run/openrc ]] || command -v rc-service >/dev/null 2>&1; then INIT_SYSTEM=openrc
  elif command -v dinitctl >/dev/null 2>&1; then INIT_SYSTEM=dinit
  else INIT_SYSTEM=none
  fi
}

os_id_like() {  # imprime o ID_LIKE= do os-release em minúsculas, sem aspas (vazio se não achar)
  local f=${OS_RELEASE_FILE:-/etc/os-release}
  [[ -r $f ]] || f=/usr/lib/os-release
  [[ -r $f ]] || return 0
  sed -nE 's/^ID_LIKE="?([^"]*)"?[[:space:]]*$/\1/p' "$f" | head -1 | tr '[:upper:]' '[:lower:]'
}

# Só aceita apk com musl e sem dinit; FORCE_APK=1 ignora. Roda depois de detect_pm, detect_env e detect_libc/init.
apk_support_check() {
  [[ $PM == apk ]] || return 0
  local id like why=""
  id=$(os_id); like=$(os_id_like)
  case $id in
    wolfi)   why="o Wolfi usa glibc e não tem init (é feito para container, sem OpenRC)" ;;
    chimera) why="o Chimera usa dinit e um userland BSD (sem GNU coreutils), que quebra boa parte deste script" ;;
  esac
  if [[ -z $why && $LIBC == glibc ]]; then
    why="apk com glibc (estilo Wolfi): o script foi escrito para musl"
  fi
  if [[ -z $why && $INIT_SYSTEM == dinit ]]; then
    why="init dinit detectado: só OpenRC (ou sem init, no proot/WSL) é suportado com apk"
  fi
  if [[ -n $why ]]; then
    if [[ $FORCE_APK == 1 ]]; then
      warn "apk: $why; seguindo mesmo assim porque FORCE_APK=1"
    else
      die "apk não suportado nesta distro: $why. FORCE_APK=1 ignora esta recusa, sem garantia de que funcione."
    fi
  fi
  case " $id $like " in
    *" alpine "*|*" postmarketos "*) ;;
    *) warn "apk: '${id:-desconhecida}' não é Alpine nem postmarketOS; os caminhos do apk foram pensados para eles" ;;
  esac
  log "Sistema apk: init=$INIT_SYSTEM, libc=$LIBC, distro=${id:-?}"
  # Sem diretório de cache (container, proot) o "apk add" precisa de --no-cache para buscar o índice na hora.
  if [[ ! -d $ROOT_PREFIX$APK_CACHE_DIR && ! -e $ROOT_PREFIX/etc/apk/cache ]]; then
    APK_ADD_FLAGS=(--no-cache)
  fi
}

pm_update() {
  case $PM in
    pkg)    run pkg update -y ;;
    apt)    run $SUDO apt-get update ;;
    zypper) zypper_run refresh || warn "zypper refresh falhou (algum repositório fora do ar?); sigo com os metadados que já existem" ;;
    apk)
      # Com --no-cache (sem diretório de cache) o próprio "apk add" busca o índice; senão atualiza o índice local.
      if ((${#APK_ADD_FLAGS[@]} == 0)); then
        run $SUDO apk update || warn "apk update falhou (repositório fora do ar?); sigo com o índice que já existe"
      fi ;;
    *)      : ;;  # dnf atualiza metadados sozinho; no pacman evitamos -Sy isolado
  esac
}

# O zypper devolve códigos "informativos" (100+) mesmo quando a operação deu certo:
# 102/103 = reinício do sistema/dos serviços recomendado, 106 = algum repositório foi ignorado.
# Esses contam como sucesso. O 104 (pacote não encontrado) e os demais continuam sendo falha.
zypper_run() {
  local rc=0
  run $SUDO zypper --non-interactive "$@" || rc=$?
  case $rc in
    0|102|103|106) return 0 ;;
    *)             return "$rc" ;;
  esac
}

pm_install() {  # instala UM pacote
  local pkg=$1
  # No openSUSE o editor micro se chama micro-editor (o pacote "micro" não existe lá).
  [[ $PM == zypper && $pkg == micro ]] && pkg=micro-editor
  case $PM in
    pkg)    run pkg install -y "$pkg" ;;
    apt)    run $SUDO apt-get install -y "$pkg" ;;
    dnf)    run $SUDO dnf install -y "$pkg" ;;
    zypper) zypper_run install "$pkg" ;;
    pacman) run $SUDO pacman -S --needed --noconfirm "$pkg" ;;
    apk)    run $SUDO apk add ${APK_ADD_FLAGS[@]+"${APK_ADD_FLAGS[@]}"} "$pkg" ;;
  esac
}

# Só em --dry-run no apk: confere no índice local se os pacotes existem (apk add --simulate não instala nada).
# É informativo: sem root o apk pode recusar a simulação, e no --dry-run o community não foi habilitado de verdade.
apk_dry_check() {
  [[ $PM == apk ]] && ((DRY_RUN)) || return 0
  command -v apk >/dev/null 2>&1 || return 0
  local p miss=()
  for p in "$@"; do
    apk add --simulate "$p" >/dev/null 2>&1 || miss+=("$p")
  done
  if ((${#miss[@]})); then
    warn "apk add --simulate não resolveu: ${miss[*]} (índice local velho ou sem o community? rode 'apk update', ou ignore: a simulação não habilita o community nem roda como root)"
  else
    log "apk add --simulate: todos os pacotes resolvem no índice local"
  fi
}

install_packages() {
  local p
  local -a list
  mapfile -t list < <(shell_packages)
  # No Alpine: shadow (useradd/usermod/groupadd) vem antes de create_user.
  if [[ $PM == apk ]]; then list+=("${APK_EXTRA_PACKAGES[@]}"); fi
  apk_dry_check "${list[@]}"
  for p in "${list[@]}"; do
    if pm_install "$p"; then
      log "pacote: $p"
    else
      warn "falhou: $p"
      FAILED+=("$p")
    fi
  done
}

# ─── Termux: upgrade, repositórios e pacotes extras ───────────────────────────
# Roda antes de qualquer instalação: o Termux fica quebrado se você instala pacotes novos
# em cima de um sistema desatualizado (bibliotecas e binários de versões diferentes).
# O pkg NÃO escolhe o mirror mais rápido: ele só descarta os que não respondem e sorteia um (com peso),
# então dá para cair num mirror do outro lado do mundo. Aqui cada mirror que vem com o termux-tools
# (etc/termux/mirrors) é medido e os mais rápidos viram o conjunto em chosen_mirrors, o mesmo mecanismo
# do termux-change-repo. Os pacotes são assinados (termux-keyring): o mirror muda a velocidade, não a segurança.
# shortcut: mede só a latência + o arquivo Release (pequeno), não a banda; troque por download maior se precisar.
termux_mirror() {
  [[ $PM == pkg ]] || return 0
  if [[ $SKIP_TERMUX_MIRROR == 1 ]]; then log "Termux: escolha de mirror pulada (SKIP_TERMUX_MIRROR=1)"; return 0; fi
  local etc="${PREFIX:-/data/data/com.termux/files/usr}/etc/termux" dir f url t n=0
  dir="$etc/mirrors-setup"
  if [[ ! -d $etc/mirrors ]]; then
    warn "Termux: esta instalação não tem a pasta $etc/mirrors; mantenho o mirror atual"
    return 0
  fi
  if ((DRY_RUN)); then
    log "mediria cada mirror de $etc/mirrors e deixaria os $TERMUX_MIRROR_COUNT mais rápidos em $dir (chosen_mirrors aponta para lá)"
    run pkg --check-mirror update -y
    return 0
  fi
  log "Termux: medindo os mirrors em paralelo (até 5 s no total)..."
  # Em paralelo: em série, cada mirror fora do ar custava até 8 s e a etapa levava minutos (ou parecia travada).
  local tmp i=0 ranked; tmp=$(mktemp -d)
  while IFS= read -r f; do
    case $f in *.dpkg-old|*.dpkg-new|*~) continue ;; esac
    # O pkg também faz "source" desses arquivos (MAIN=, ROOT=, X11=, WEIGHT=); mesmo formato.
    url=$( . "$f" >/dev/null 2>&1; printf '%s' "${MAIN:-}" ) || url=""
    [[ $url == http*://* ]] || continue
    i=$((i + 1))
    ( t=$(curl -fsS -o /dev/null --connect-timeout 3 -m 5 -w '%{time_total}' "$url/dists/stable/Release" 2>/dev/null) \
        && printf '%s %s %s\n' "$t" "$url" "$f" > "$tmp/$i" ) &
  done < <(find -L "$etc/mirrors" -type f)
  wait
  # LC_ALL=C: com locale pt_BR o sort -n lê "0.123" com vírgula decimal e ordena errado.
  # O awk tira duplicatas por URL (a pasta mirrors tem links como "default" para um mirror que já está lá).
  ranked=$(cat "$tmp"/* 2>/dev/null | LC_ALL=C sort -n | awk '!seen[$2]++') || ranked=""
  rm -rf "$tmp"
  if [[ -z $ranked ]]; then
    warn "Termux: nenhum mirror respondeu na medição; mantenho o mirror atual"
    return 0
  fi
  rm -rf "$dir"; mkdir -p "$dir"
  while read -r t url f; do
    ((n++ < TERMUX_MIRROR_COUNT)) || break
    cp "$f" "$dir/"
    log "mirror: $(basename "$f") (${t}s)"
  done <<< "$ranked"
  ln -sfn "$dir" "$etc/chosen_mirrors"
  # --check-mirror: sem ele o pkg mantém o mirror atual enquanto ele responder (cache de 6 h) e ignora a troca.
  run pkg --check-mirror update -y || warn "pkg --check-mirror update falhou; o próximo passo (pkg update) vai mostrar o erro"
}

termux_upgrade() {
  [[ $PM == pkg ]] || return 0
  if [[ $SKIP_TERMUX_UPGRADE == 1 ]]; then
    log "Termux: pkg upgrade pulado (SKIP_TERMUX_UPGRADE=1); atualizando só o índice"
    pm_update
    return 0
  fi
  log "Termux: atualizando o sistema (pkg update + pkg upgrade) antes de tudo"
  run pkg update -y \
    || die "pkg update falhou. Se o mirror estiver fora do ar, rode termux-change-repo e execute o script de novo."
  # O pkg repassa os argumentos ao "apt full-upgrade". DEBIAN_FRONTEND=noninteractive só cobre o debconf: as
  # perguntas do dpkg sobre arquivos de configuração (openssl.cnf, sources.list, bash.bashrc...) exigem
  # --force-confdef/--force-confold, que mantêm os seus arquivos (e o sources.list com o mirror escolhido).
  run env DEBIAN_FRONTEND=noninteractive pkg upgrade -y \
    -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold \
    || die "pkg upgrade falhou. Resolva (veja a mensagem acima) e execute o script de novo; ele pode ser repetido."
}

termux_repos() {
  [[ $PM == pkg ]] || return 0
  if [[ $SKIP_TERMUX_REPOS == 1 ]]; then log "Termux: repositórios adicionais pulados (SKIP_TERMUX_REPOS=1)"; return 0; fi
  local r added=0
  for r in "${TERMUX_REPOS[@]}"; do
    if dpkg -s "$r" >/dev/null 2>&1; then
      log "repositório do Termux já habilitado: $r"
      continue
    fi
    if pm_install "$r"; then
      log "repositório do Termux: $r"
      added=1
    else
      warn "falhou: $r"
      FAILED+=("$r")
    fi
  done
  # Sem isso os pacotes dos repositórios novos não aparecem no próximo "pkg install".
  if ((added)); then
    run pkg update -y || warn "pkg update depois dos repositórios falhou; pacotes dos repositórios novos podem não ser encontrados"
  fi
}

termux_extra_packages() {
  [[ $PM == pkg ]] || return 0
  local p
  for p in "${TERMUX_EXTRA_PACKAGES[@]}"; do
    if pm_install "$p"; then
      log "pacote (Termux): $p"
    else
      warn "falhou: $p"
      FAILED+=("$p")
    fi
  done
  [[ " ${TERMUX_EXTRA_PACKAGES[*]} " == *" termux-services "* ]] \
    && log "termux-services: feche e abra o Termux de novo para o runit subir; depois use sv-enable <serviço>"
  return 0
}

# Confere a assinatura PGP (arquivo .sig separado) do rootfs do ALARM. A única âncora de confiança é o fingerprint
# fixado em ALARM_KEY_FPR: a chave vem de um keyserver, mas só vale se for exatamente essa, e a assinatura precisa
# ser boa, de chave não expirada nem revogada, e feita por ela. Num chaveiro temporário, sem tocar no seu ~/.gnupg.
# Devolve 1 em qualquer dúvida (sem gpg, sem a chave, assinatura que não bate).
verify_alarm_rootfs() {  # arquivo.tar.gz arquivo.sig diretório-temporário
  local tar=$1 sig=$2 gh=$3/gnupg ks st rc=1
  mkdir -m 700 "$gh" || return 1
  for ks in "${ALARM_KEYSERVERS[@]}"; do
    gpg --homedir "$gh" --batch --quiet --keyserver "$ks" --recv-keys "$ALARM_KEY_FPR" >/dev/null 2>&1 && break
  done
  if gpg --homedir "$gh" --batch --list-keys "$ALARM_KEY_FPR" >/dev/null 2>&1; then
    st=$(gpg --homedir "$gh" --batch --status-fd 1 --verify "$sig" "$tar" 2>/dev/null) || st=""
    if grep -q '^\[GNUPG:\] GOODSIG ' <<<"$st" \
       && ! grep -Eq '^\[GNUPG:\] (BADSIG|ERRSIG|EXPSIG|EXPKEYSIG|REVKEYSIG) ' <<<"$st" \
       && awk -v f="$ALARM_KEY_FPR" '$2=="VALIDSIG" && ($3==f || $NF==f) {ok=1} END{exit !ok}' <<<"$st"; then
      rc=0
    fi
  fi
  gpgconf --homedir "$gh" --kill all >/dev/null 2>&1 || true   # o dirmngr/gpg-agent não ficam rodando
  return $rc
}

# Baixa o rootfs OFICIAL do Arch Linux ARM (aarch64) e a assinatura para uma pasta temporária e confere a assinatura.
# Deixa o caminho do arquivo verificado em ALARM_TAR; devolve 1 (e apaga o download) se algo falhar.
# shortcut: o download recomeça do zero a cada execução (sem cache nem retomada); é um arquivo grande, use Wi-Fi.
fetch_alarm_rootfs() {
  local dir tar
  if ! command -v gpg >/dev/null 2>&1; then
    pm_install gnupg || { warn "não consegui instalar o gnupg, necessário para verificar a assinatura do rootfs"; return 1; }
  fi
  dir=$(mktemp -d); CLEANUP_DIRS+=("$dir")
  tar=$dir/ArchLinuxARM-aarch64-latest.tar.gz
  if ((DRY_RUN)); then
    run curl -fL --retry 3 --connect-timeout 20 -o "$tar" "$ALARM_ROOTFS_URL"
    run curl -fL --retry 3 --connect-timeout 20 -o "$tar.sig" "$ALARM_ROOTFS_URL.sig"
    log "(conferiria a assinatura PGP com a chave $ALARM_KEY_FPR, buscada num keyserver; sem assinatura válida nada seria instalado)"
    ALARM_TAR=$tar
    return 0
  fi
  log "Baixando o rootfs oficial do Arch Linux ARM (arquivo grande; use Wi-Fi)..."
  if ! curl -fL --retry 3 --connect-timeout 20 -o "$tar" "$ALARM_ROOTFS_URL" \
     || ! curl -fL --retry 3 --connect-timeout 20 -o "$tar.sig" "$ALARM_ROOTFS_URL.sig"; then
    warn "o download do rootfs ou da assinatura (.sig) falhou; nada foi instalado"
    rm -rf -- "$dir"; return 1
  fi
  log "Conferindo a assinatura PGP do rootfs (chave $ALARM_KEY_FPR)..."
  if ! verify_alarm_rootfs "$tar" "$tar.sig" "$dir"; then
    warn "a assinatura do rootfs NÃO foi confirmada (sem a chave no keyserver, download corrompido ou arquivo adulterado); nada foi instalado. Tente de novo; se persistir, não instale esse arquivo"
    rm -rf -- "$dir"; return 1
  fi
  log "Assinatura do rootfs confirmada"
  ALARM_TAR=$tar
}

# Instala o Arch no proot-distro (o proot-distro vem em TERMUX_EXTRA_PACKAGES): imagem OCI se TERMUX_PROOT_IMAGE estiver
# preenchida (padrão em x86_64) ou, em aarch64, o rootfs oficial do ALARM baixado e verificado antes.
# O proot-distro atual instala por imagem OCI (usuário/imagem:tag) ou por caminho de arquivo local (que começa com /),
# e aceita --name para o nome do container. Um tarball local não gera manifest.json: "proot-distro login" funciona,
# "reset" e "run" não.
# shortcut: "já instalado" = o nome aparece em "proot-distro list" ou existe a pasta do container; mude se o layout mudar.
termux_proot_distro() {
  [[ $PM == pkg ]] || return 0
  if [[ $SKIP_TERMUX_PROOT == 1 ]]; then log "Termux: distro do proot-distro pulada (SKIP_TERMUX_PROOT=1)"; return 0; fi
  local m=${UNAME_M:-$(uname -m 2>/dev/null || true)} src label
  if [[ -n $TERMUX_PROOT_IMAGE ]]; then label=$TERMUX_PROOT_IMAGE
  elif [[ $m == aarch64 || $m == arm64 ]]; then label="Arch Linux ARM (rootfs oficial)"
  else
    warn "proot-distro: sem distro para a arquitetura $m (só aarch64 tem o Arch Linux ARM e x86_64 o Arch); pulei"
    return 0
  fi
  if ((! DRY_RUN)); then
    if ! command -v proot-distro >/dev/null 2>&1; then
      warn "proot-distro não está instalado; pulo a instalação de $label"
      return 0
    fi
    if proot-distro list 2>/dev/null | grep -qw -- "$TERMUX_PROOT_NAME" \
       || [[ -d ${PREFIX:-/data/data/com.termux/files/usr}/var/lib/proot-distro/containers/$TERMUX_PROOT_NAME ]]; then
      log "proot-distro: $TERMUX_PROOT_NAME já instalado"
      return 0
    fi
  fi
  if [[ -n $TERMUX_PROOT_IMAGE ]]; then
    src=$TERMUX_PROOT_IMAGE
  elif ! fetch_alarm_rootfs; then
    FAILED+=("proot-distro:$label")
    return 0
  else
    src=$ALARM_TAR
  fi
  if run proot-distro install --name "$TERMUX_PROOT_NAME" "$src"; then
    log "proot-distro: $label instalado como $TERMUX_PROOT_NAME; entre com: proot-distro login $TERMUX_PROOT_NAME"
  else
    warn "falhou: proot-distro install $label (tente de novo)"
    FAILED+=("proot-distro:$label")
  fi
  # O rootfs baixado já está instalado; apaga o tarball agora para não ocupar o armazenamento do celular até o fim.
  [[ -z $TERMUX_PROOT_IMAGE && -n $ALARM_TAR ]] && rm -rf -- "${ALARM_TAR%/*}"
  return 0
}

install_desktop_packages() {
  is_desktop || return 0   # Kitty e fontconfig não se aplicam ao Termux nem ao proot
  if ! has_linux_gui; then
    log "WSL: ${DESKTOP_PACKAGES[*]} pulados (o terminal e a fonte são os do Windows; WSL_INSTALL_GUI=1 instala mesmo assim)"
    return 0
  fi
  local p
  apk_dry_check "${DESKTOP_PACKAGES[@]}"
  for p in "${DESKTOP_PACKAGES[@]}"; do
    if pm_install "$p"; then
      log "pacote (desktop): $p"
    else
      warn "falhou: $p"
      FAILED+=("$p")
    fi
  done
}

# ─── Mirrors (pacman) ─────────────────────────────────────────────────────────
# Cada distro usa a ferramenta que serve a ela. As outras derivadas (Garuda etc.) mantêm a mirrorlist: têm
# repositórios próprios e a lista do Arch não serve para elas.
#   Arch (ID=arch), Arch Linux ARM (IS_ALARM, desktop ou proot), EndeavourOS e Artix: rate-mirrors.
#   CachyOS: cachyos-rate-mirrors (mirrors_cachyos). Manjaro: pacman-mirrors --fasttrack (mirrors_manjaro).
# No Arch o rate-mirrors está no repo oficial [extra]; no ARM não, então vem o binário da release
# (download_rate_mirrors), que também é o plano B se o pacote não existir (ex.: Artix).
# Debian e Ubuntu ficam de fora: o rate-mirrors não lista subcomando para eles e o apt não tem o que reordenar
# sem trocar o mirror por um fixo (veja o README).

# Baixa o rate-mirrors da release do GitHub para um diretório temporário e deixa o caminho em RATE_MIRRORS.
# Só há binário para aarch64 e x86_64; outra CPU (ex.: armv7) segue com os mirrors atuais.
download_rate_mirrors() {
  local m=${UNAME_M:-$(uname -m 2>/dev/null || true)} sum url dir v=$RATE_MIRRORS_VERSION
  case $m in
    aarch64|arm64) m=aarch64; sum=$RATE_MIRRORS_SHA256_AARCH64 ;;
    x86_64)        sum=$RATE_MIRRORS_SHA256_X86_64 ;;
    *) warn "rate-mirrors: não há binário pronto para $m (só aarch64 e x86_64); seguindo com os mirrors atuais"; return 1 ;;
  esac
  url="https://github.com/westandskif/rate-mirrors/releases/download/$v/rate-mirrors-$v-$m-unknown-linux-musl.tar.gz"
  dir=$(mktemp -d); CLEANUP_DIRS+=("$dir")
  RATE_MIRRORS=$dir/rate_mirrors   # o binário da release se chama rate_mirrors (com _)
  if ((DRY_RUN)); then
    run curl -fsSL -o "$dir/rate-mirrors.tar.gz" "$url"
    log "(conferiria o sha256 $sum e extrairia o rate_mirrors)"
    return 0
  fi
  command -v curl >/dev/null && command -v tar >/dev/null && command -v sha256sum >/dev/null \
    || { warn "rate-mirrors: preciso de curl, tar e sha256sum para baixar o binário; seguindo com os mirrors atuais"; return 1; }
  log "Baixando o rate-mirrors $v ($m)..."
  if ! curl -fsSL -o "$dir/rate-mirrors.tar.gz" "$url"; then
    warn "rate-mirrors: o download falhou; seguindo com os mirrors atuais"; return 1
  fi
  if ! echo "$sum  $dir/rate-mirrors.tar.gz" | sha256sum -c --status; then
    warn "rate-mirrors: o sha256 do download não confere; não vou executá-lo. Seguindo com os mirrors atuais"; return 1
  fi
  tar -xzf "$dir/rate-mirrors.tar.gz" -C "$dir" --strip-components=1 \
    && [[ -x $RATE_MIRRORS ]] \
    || { warn "rate-mirrors: não consegui extrair o binário; seguindo com os mirrors atuais"; return 1; }
}

mirrors_backup_once() {  # arquivo... — guarda a versão original ao lado (arquivo.bak), uma única vez
  local f
  for f in "$@"; do
    if ((DRY_RUN)) || [[ -e $f && ! -e $f.bak ]]; then run $SUDO cp -a "$f" "$f.bak"; fi
  done
}

# Atualizar o banco sem atualizar os pacotes quebra o sistema; por isso -Syyu, nunca -Syy.
# Também garante que o paru seja compilado depois, contra a libalpm já atualizada.
mirrors_upgrade() {
  if ((DRY_RUN)); then run $SUDO pacman -Syyu --noconfirm; PACMAN_SYNCED=1; return 0; fi
  log "Atualizando o sistema a partir dos novos mirrors (pacman -Syyu)..."
  if ! $SUDO pacman -Syyu --noconfirm; then
    # No proot um rootfs de ARM antigo falha por motivos que o desktop não tem: só avisa, como o -Syu de prepare_proot_pacman.
    ((PROOT)) || die "pacman -Syyu falhou. Rode 'pacman -Syu' manualmente até funcionar e execute o script de novo."
    warn "pacman -Syyu falhou; os pacotes abaixo podem falhar"
    return 0
  fi
  PACMAN_SYNCED=1
  log "sistema atualizado (se o kernel mudou, reinicie no fim)"
}

# CachyOS: o cachyos-rate-mirrors é o script do próprio CachyOS (o mesmo do "Rank mirrors" do CachyOS Hello): um
# wrapper do rate-mirrors com opções fixas que ranqueia a lista do Arch e a cachyos-mirrorlist. Não aceita opções,
# por isso roda sem argumentos. As listas v3/v4 do pacman.conf derivam da cachyos-mirrorlist (ele cuida disso).
mirrors_cachyos() {
  if [[ $FORCE_MIRRORS != 1 ]] && grep -qE '^# ARGS: .*rate[-_]mirrors' "$CACHYOS_MIRRORLIST_FILE" 2>/dev/null; then
    log "mirrors: a cachyos-mirrorlist já foi gerada pelo rate-mirrors (FORCE_MIRRORS=1 para refazer)"; return 0
  fi
  if ! command -v cachyos-rate-mirrors >/dev/null; then
    run $SUDO pacman -S --needed --noconfirm cachyos-rate-mirrors \
      || { warn "mirrors: o cachyos-rate-mirrors não está instalado e não consegui instalá-lo; seguindo com os mirrors atuais"; return 0; }
  fi
  mirrors_backup_once "$MIRRORLIST_FILE" "$CACHYOS_MIRRORLIST_FILE"
  log "Ranqueando os mirrors do CachyOS e do Arch (cachyos-rate-mirrors; pode levar 1-2 minutos)..."
  if ! run $SUDO cachyos-rate-mirrors; then
    warn "o cachyos-rate-mirrors falhou; seguindo com os mirrors atuais (as cópias originais ficam em *.bak)"; return 0
  fi
  mirrors_upgrade
}

# Manjaro: a ferramenta oficial é o pacman-mirrors (já vem no sistema); --fasttrack N monta a lista com os N mais rápidos.
mirrors_manjaro() {
  if ((! DRY_RUN)) && ! command -v pacman-mirrors >/dev/null; then
    warn "mirrors: o pacman-mirrors não foi encontrado; seguindo com os mirrors atuais"; return 0
  fi
  mirrors_backup_once "$MIRRORLIST_FILE"
  log "Ranqueando os mirrors do Manjaro (pacman-mirrors --fasttrack 5)..."
  if ! run $SUDO pacman-mirrors --fasttrack 5; then
    warn "o pacman-mirrors falhou; seguindo com os mirrors atuais (a cópia original fica em $MIRRORLIST_FILE.bak)"; return 0
  fi
  mirrors_upgrade
}

optimize_mirrors() {
  [[ $PM == pacman ]] || return 0
  if [[ $SKIP_MIRRORS == 1 ]]; then log "mirrors: etapa pulada (SKIP_MIRRORS=1)"; return 0; fi

  # Arch: só https e --max-delay (idade máxima da sincronização, opção do subcomando "arch").
  # Arch Linux ARM: subcomando "archarm"; a lista oficial dele é toda http (os pacotes são assinados), então
  # --protocol https não deixaria nenhum mirror; --max-delay não existe nesse subcomando.
  # EndeavourOS: a /etc/pacman.d/mirrorlist dele é a do Arch, então o subcomando é o "arch"; a do repositório
  # [endeavouros] (endeavouros-mirrorlist) o próprio eos-rankmirrors já ranqueia, e o script não mexe nela.
  # Artix: subcomando "artix", que também aceita --max-delay (conferido no --help do binário v0.34.1); a
  # mirrorlist-arch (repositórios do Arch no Artix) não é tocada.
  local id sub=(arch --max-delay=21600) proto=(--protocol https)
  id=$(os_id)
  if ((IS_ALARM)); then
    sub=(archarm); proto=()
  else
    case $id in
      arch|endeavouros) ;;
      artix)    sub=(artix --max-delay=21600) ;;
      cachyos)  mirrors_cachyos; return 0 ;;
      manjaro)  mirrors_manjaro; return 0 ;;
      *) log "mirrors: '${id:-desconhecida}' mantém a mirrorlist atual (tratadas: Arch, Arch Linux ARM, CachyOS, EndeavourOS, Manjaro e Artix)"; return 0 ;;
    esac
  fi
  # O binário baixado se chama rate_mirrors (com _), então o cabeçalho "# ARGS:" pode trazer um dos dois nomes.
  if [[ $FORCE_MIRRORS != 1 ]] && grep -qE '^# ARGS: .*rate[-_]mirrors' "$MIRRORLIST_FILE" 2>/dev/null; then
    log "mirrors: a mirrorlist já foi gerada pelo rate-mirrors (FORCE_MIRRORS=1 para refazer)"; return 0
  fi

  if ((DRY_RUN)); then
    log "Ranquearia os mirrors com o rate-mirrors e atualizaria o sistema:"
    if ((IS_ALARM)); then download_rate_mirrors || return 0
    else run $SUDO pacman -S --needed --noconfirm rate-mirrors; fi
    run "$RATE_MIRRORS" --allow-root ${proto[@]+"${proto[@]}"} --save=/tmp/mirrorlist.novo "${sub[@]}"
    run $SUDO cp -a "$MIRRORLIST_FILE" "$MIRRORLIST_FILE.bak"
    run $SUDO install -m 644 /tmp/mirrorlist.novo "$MIRRORLIST_FILE"
    # -yy só se justifica logo após trocar de mirror, e SEMPRE junto com -u (senão é update parcial).
    run $SUDO pacman -Syyu --noconfirm
    PACMAN_SYNCED=1
    return 0
  fi

  if ! command -v rate-mirrors >/dev/null; then
    if ((IS_ALARM)); then
      download_rate_mirrors || return 0
    elif ! $SUDO pacman -S --needed --noconfirm rate-mirrors; then
      # Banco de dados antigo (404): atualiza o sistema inteiro, nunca só o banco (-Sy isolado = update parcial).
      warn "falha ao instalar o rate-mirrors; tentando com atualização completa do sistema"
      if ! $SUDO pacman -Syu --noconfirm rate-mirrors; then
        # Sem o pacote nos repositórios (ex.: Artix) ou sem rede para eles: o binário da release, com sha256 conferido.
        warn "não consegui instalar o rate-mirrors pelo pacman; tentando o binário da release"
        download_rate_mirrors || return 0
      fi
    fi
  fi

  log "Ranqueando os mirrors (pode levar 1-2 minutos)..."
  local tmp; tmp=$(mktemp)
  CLEANUP_FILES+=("$tmp")
  # --allow-root: esta fase roda como root. Opções gerais vêm antes do subcomando; --max-delay é do "arch".
  if ! "$RATE_MIRRORS" --allow-root ${proto[@]+"${proto[@]}"} --save="$tmp" "${sub[@]}" \
     || ! grep -q '^Server' "$tmp"; then
    warn "o rate-mirrors falhou; seguindo com os mirrors atuais"
    return 0
  fi

  # Backup: .bak; se já existir, .bak.1, .bak.2... (nunca sobrescreve um backup antigo)
  local bak="$MIRRORLIST_FILE.bak" n=0
  while [[ -e $bak ]]; do n=$((n + 1)); bak="$MIRRORLIST_FILE.bak.$n"; done
  $SUDO cp -a "$MIRRORLIST_FILE" "$bak"
  $SUDO install -m 644 "$tmp" "$MIRRORLIST_FILE"
  log "mirrorlist atualizada (backup: $bak)"

  mirrors_upgrade
}

# ─── Fedora (dnf): downloads em paralelo ──────────────────────────────────────
# O rate-mirrors não tem subcomando para o Fedora. O dnf escolhe os mirrors por metalink, então o script não
# reordena nada e também não liga o fastestmirror: com ele o dnf5 5.2.14 chegou a travar com crash no download
# (bugzilla 2381859, corrigido no 5.2.15). O ajuste seguro é baixar em paralelo (o padrão do dnf são 3 downloads).
# Respeita um max_parallel_downloads que você já tenha definido.
tune_dnf() {
  [[ $PM == dnf ]] || return 0
  if [[ $SKIP_MIRRORS == 1 ]]; then log "dnf: etapa pulada (SKIP_MIRRORS=1)"; return 0; fi
  if grep -qE '^[[:space:]]*max_parallel_downloads[[:space:]]*=' "$DNF_CONF" 2>/dev/null; then
    log "dnf: max_parallel_downloads já definido em $DNF_CONF; mantendo"; return 0
  fi
  log "dnf: 10 downloads em paralelo em $DNF_CONF (o padrão do dnf é 3)"
  if ((DRY_RUN)); then run $SUDO sed -i '/^\[main\]/a max_parallel_downloads=10' "$DNF_CONF"; return 0; fi
  if grep -q '^\[main\]' "$DNF_CONF" 2>/dev/null; then
    $SUDO sed -i '/^\[main\]/a max_parallel_downloads=10' "$DNF_CONF"
  else
    printf '[main]\nmax_parallel_downloads=10\n' | $SUDO tee -a "$DNF_CONF" >/dev/null
  fi
}

# ─── pacman.conf: core, extra e multilib (Arch e derivadas, desktop) ──────────
os_id() {  # imprime o ID= do os-release em minúsculas, sem aspas (vazio se não achar)
  local f=${OS_RELEASE_FILE:-/etc/os-release}
  [[ -r $f ]] || f=/usr/lib/os-release
  [[ -r $f ]] || return 0
  sed -nE 's/^ID="?([^"]*)"?[[:space:]]*$/\1/p' "$f" | head -1 | tr '[:upper:]' '[:lower:]'
}

# Garante que [core], [extra] e [multilib] existam, ativos e com uma fonte de mirrors:
#   - seção comentada (#[multilib])      -> descomenta o cabeçalho e o "#Include";
#   - seção ativa sem Include/Server     -> descomenta o "#Include" dela ou insere "Include = ...";
#   - seção ausente                      -> acrescenta no fim do arquivo.
# Seções que já têm Include ou Server ativos não são tocadas (roda quantas vezes quiser).
# A edição é feita numa cópia temporária; só substitui o pacman.conf se algo mudou.
pacman_conf_enable_repos() {  # arquivo-entrada → imprime o arquivo novo no stdout
  awk -v inc="$PACMAN_MIRRORLIST_INCLUDE" '
    function norm(s) { gsub(/[ \t\r]/, "", s); return s }
    function is_hdr(v)  { return v ~ /^\[[^]]+\]$/ }
    function is_chdr(v) { return v ~ /^#\[[^]]+\]$/ }
    { line[++n] = $0 }
    END {
      split("core extra multilib", repos, " ")
      for (r = 1; r <= 3; r++) {
        name = repos[r]; hdr = 0; chdr = 0
        for (i = 1; i <= n; i++) {
          v = norm(line[i])
          if (v == "[" name "]") { hdr = i; break }
          if (!chdr && v == "#[" name "]") chdr = i
        }
        if (!hdr && chdr) { line[chdr] = "[" name "]"; hdr = chdr }
        if (!hdr) {
          if (n > 0 && norm(line[n]) != "") line[++n] = ""
          line[++n] = "[" name "]"
          line[++n] = "Include = " inc
          continue
        }
        has = 0; cm = 0
        for (j = hdr + 1; j <= n; j++) {
          v = norm(line[j])
          if (is_hdr(v) || is_chdr(v)) break
          if (v ~ /^(Include|Server)=/) { has = 1; break }
          if (!cm && v ~ /^#Include=/) cm = j
        }
        if (!has) {
          if (cm) sub(/^[ \t]*#[ \t]*/, "", line[cm])
          else ins[hdr] = "Include = " inc
        }
      }
      for (i = 1; i <= n; i++) { print line[i]; if (i in ins) print ins[i] }
    }' "$1"
}

enable_pacman_repos() {
  [[ $PM == pacman ]] && is_desktop || return 0
  if [[ $SKIP_PACMAN_REPOS == 1 ]]; then log "pacman.conf: etapa pulada (SKIP_PACMAN_REPOS=1)"; return 0; fi
  local conf=$PACMAN_CONF id arch tmp
  id=$(os_id); arch=${UNAME_M:-$(uname -m 2>/dev/null || true)}
  if [[ $id == artix ]]; then
    log "pacman.conf: o Artix usa repositórios próprios ([system], [world]...); core/extra/multilib não foram alterados"
    return 0
  fi
  if [[ $arch != x86_64 ]]; then
    log "pacman.conf: $arch não tem multilib (só x86_64); core/extra/multilib não foram alterados"
    return 0
  fi
  [[ -r $conf ]] || { warn "$conf não encontrado; core/extra/multilib não foram ajustados"; return 0; }

  tmp=$(mktemp); CLEANUP_FILES+=("$tmp")
  if ! pacman_conf_enable_repos "$conf" >"$tmp" || [[ ! -s $tmp ]]; then
    warn "não consegui processar $conf; core/extra/multilib não foram ajustados"; return 0
  fi
  if cmp -s "$conf" "$tmp"; then
    log "pacman.conf: core, extra e multilib já estão habilitados"; return 0
  fi
  # Um Include para um arquivo que não existe quebra o pacman inteiro ("could not open file").
  if [[ ! -r $PACMAN_MIRRORLIST_INCLUDE ]]; then
    if ((DRY_RUN)); then warn "$PACMAN_MIRRORLIST_INCLUDE não existe aqui (na execução real o script não mexeria no $conf)"
    else
      warn "$PACMAN_MIRRORLIST_INCLUDE não existe; não vou apontar [core]/[extra]/[multilib] para ele. Ajuste PACMAN_MIRRORLIST_INCLUDE e rode de novo"
      return 0
    fi
  fi

  if ((DRY_RUN)); then
    log "pacman.conf: habilitaria core, extra e multilib (mudanças em $conf):"
    if command -v diff >/dev/null; then diff -u "$conf" "$tmp" | tail -n +3 | sed 's/^/    /' || true; fi
    PACMAN_REPOS_CHANGED=1
    return 0
  fi
  if [[ ! -e $conf.setup.bak ]]; then $SUDO cp -a "$conf" "$conf.setup.bak"; fi
  if ! $SUDO install -m 644 "$tmp" "$conf"; then
    warn "não consegui gravar $conf; core/extra/multilib não foram habilitados"; return 0
  fi
  PACMAN_REPOS_CHANGED=1
  log "pacman.conf: core, extra e multilib habilitados (backup: $conf.setup.bak)"
}

# Repositório novo sem banco de dados sincronizado: sincroniza e atualiza o sistema inteiro
# (nunca só -Sy, que é update parcial). Só roda se o pacman.conf mudou e ainda não houve -Syu/-Syyu.
sync_pacman_repos() {
  ((PACMAN_REPOS_CHANGED)) && ((! PACMAN_SYNCED)) || return 0
  log "Sincronizando os repositórios novos e atualizando o sistema (pacman -Syu)..."
  if run $SUDO pacman -Syu --noconfirm; then
    PACMAN_SYNCED=1; PACMAN_REPOS_CHANGED=0
  else
    warn "pacman -Syu falhou; rode 'pacman -Syu' manualmente depois"
  fi
}

# Cores e barra de progresso do pacman: liga Color e ILoveCandy (a barra em estilo Pac-Man) e desliga NoProgressBar.
# Algumas distros vêm com eles desligados. Usa conf_enable/conf_disable (definidos mais abaixo): descomentam a
# diretiva se ela existe, ou inserem em [options]. Roda no desktop e no proot; vale a partir do próximo pacman.
enable_pacman_visuals() {
  [[ $PM == pacman && -f $PACMAN_CONF ]] || return 0
  [[ -e $PACMAN_CONF.bak || -e $PACMAN_CONF.setup.bak ]] || run $SUDO cp -a "$PACMAN_CONF" "$PACMAN_CONF.setup.bak"
  conf_enable Color
  conf_enable ILoveCandy
  conf_disable NoProgressBar
}

# ─── apk: repositório community (Alpine e postmarketOS) ───────────────────────
# fastfetch, zoxide, micro, fzf e kitty ficam no "community", que pode estar comentado em
# /etc/apk/repositories (ou ausente). A regra é a mesma do pacman.conf acima:
#   - já existe um community ativo        -> não mexe;
#   - o community da MESMA release está comentado (#.../v3.22/community) -> descomenta só esse;
#   - não existe                          -> acrescenta o irmão do "main" ativo (.../v3.22/main -> .../v3.22/community).
# Nunca descomenta o community do "edge" por engano (misturar edge com uma release estável quebra o sistema).
# Sem um "main" ativo em URL (ex.: só /media/cdrom/apks) não há de onde derivar, e o script só avisa.
apk_repos_enable_community() {  # arquivo-entrada → imprime o arquivo novo no stdout
  awk '
    function trim(s) { gsub(/^[ \t\r]+|[ \t\r]+$/, "", s); return s }
    { line[++n] = $0 }
    END {
      for (i = 1; i <= n; i++) {
        t = trim(line[i])
        if (t == "" || substr(t, 1, 1) == "#") continue
        k = split(t, parts, /[ \t]+/)
        url = parts[k]
        if (url ~ /\/community$/) active = 1
        if (url ~ /\/main$/ && substr(t, 1, 1) != "@" && main == "") main = url
      }
      if (active || main == "") { for (i = 1; i <= n; i++) print line[i]; exit }
      comm = main; sub(/\/main$/, "/community", comm)
      for (i = 1; i <= n; i++) {
        t = trim(line[i])
        if (!done && substr(t, 1, 1) == "#" && trim(substr(t, 2)) == comm) { print comm; done = 1; continue }
        print line[i]
      }
      if (!done) print comm
    }' "$1"
}

enable_apk_repos() {
  [[ $PM == apk ]] || return 0
  if [[ $SKIP_APK_REPOS == 1 ]]; then log "apk: repositórios não alterados (SKIP_APK_REPOS=1)"; return 0; fi
  local conf=$APK_REPOS_FILE tmp
  [[ -r $conf ]] || { warn "$conf não encontrado; confira à mão se o repositório community está habilitado"; return 0; }

  tmp=$(mktemp); CLEANUP_FILES+=("$tmp")
  if ! apk_repos_enable_community "$conf" >"$tmp" || [[ ! -s $tmp ]]; then
    warn "não consegui processar $conf; o repositório community não foi ajustado"; return 0
  fi
  if cmp -s "$conf" "$tmp"; then
    if grep -qE '^[[:space:]]*[^#@[:space:]][^[:space:]]*/community[[:space:]]*$|^[[:space:]]*@[^[:space:]]+[[:space:]]+[^[:space:]]*/community[[:space:]]*$' "$conf"; then
      log "apk: o repositório community já está habilitado"
    else
      warn "apk: não achei um repositório main ativo em $conf para derivar o community; habilite-o à mão (fastfetch, zoxide, micro, fzf e kitty dependem dele)"
    fi
    return 0
  fi
  if ((DRY_RUN)); then
    log "apk: habilitaria o repositório community (mudanças em $conf):"
    if command -v diff >/dev/null; then diff -u "$conf" "$tmp" | tail -n +3 | sed 's/^/    /' || true; fi
    return 0
  fi
  if [[ ! -e $conf.setup.bak ]]; then $SUDO cp -a "$conf" "$conf.setup.bak"; fi
  if ! $SUDO install -m 644 "$tmp" "$conf"; then
    warn "não consegui gravar $conf; o repositório community não foi habilitado"; return 0
  fi
  log "apk: repositório community habilitado (backup: $conf.setup.bak)"
}

# ─── Repositórios do CachyOS (instalador oficial) ─────────────────────────────
# https://github.com/CachyOS/linux-cachyos — o mesmo que:
#   curl -O https://mirror.cachyos.org/cachyos-repo.tar.xz
#   tar xvf cachyos-repo.tar.xz && cd cachyos-repo && sudo ./cachyos-repo.sh
# O cachyos-repo.sh detecta o nível da CPU (x86-64-v3/v4/znver4) e mexe no pacman.conf sozinho.
# Roda com o terminal ligado, então qualquer pergunta dele chega até você.
#
# O cachyos-repo.sh troca o pacman pelo fork do CachyOS e o -Syu seguinte pode trocar boa parte do
# sistema por builds otimizadas (x86-64-v3/v4/znver4): difícil de desfazer. Por isso, logo antes de
# rodá-lo, o script tira um snapshot do snapper (config "root"). Sem snapper, sem a config "root"
# (ex.: raiz em ext4) ou se o snapshot falhar, pergunta se quer continuar (padrão: não; sem terminal
# a resposta é não e a etapa é pulada). CACHYOS_SEM_SNAPSHOT=1 continua sem perguntar.
CACHYOS_SEM_SNAPSHOT="${CACHYOS_SEM_SNAPSHOT:-0}"

snapper_ready() {  # snapper instalado e com a config "root"?
  command -v snapper >/dev/null || return 1
  snapper list-configs 2>/dev/null | grep -qE '^root[[:space:]]'
}

cachyos_snapshot_gate() {  # 0 = pode rodar o cachyos-repo.sh; 1 = pular a etapa
  if snapper_ready; then
    log "snapper: snapshot antes de instalar os repositórios do CachyOS"
    if run $SUDO snapper -c root create -d "setup.sh: antes dos repositórios do CachyOS"; then return 0; fi
    warn "snapper: o snapshot falhou"
  else
    warn "snapper: não está instalado ou não tem a config 'root' (raiz em btrfs com snapper); não dá para tirar snapshot"
  fi
  if [[ $CACHYOS_SEM_SNAPSHOT == 1 ]]; then warn "seguindo sem snapshot (CACHYOS_SEM_SNAPSHOT=1)"; return 0; fi
  if ((DRY_RUN)); then log "(sem snapshot: o script perguntaria se quer continuar mesmo assim)"; return 0; fi
  warn "o cachyos-repo.sh troca o pacman pelo fork do CachyOS e atualiza o sistema para pacotes otimizados; sem snapshot não há volta fácil"
  ask_yn "Continuar sem snapshot?" n
}

setup_cachyos_repo() {
  [[ $PM == pacman ]] && is_desktop || return 0
  if [[ $CACHYOS_REPO == 0 ]]; then log "CachyOS: etapa pulada (--sem-cachyos-repo)"; return 0; fi
  local id arch
  id=$(os_id); arch=${UNAME_M:-$(uname -m 2>/dev/null || true)}
  if [[ $arch != x86_64 ]]; then
    log "CachyOS: os repositórios só existem para x86_64 (aqui: $arch); pulando"; return 0
  fi
  if [[ $id == cachyos ]]; then log "CachyOS: o sistema já é CachyOS; pulando"; return 0; fi
  if grep -qE '^[[:space:]]*\[cachyos' "$PACMAN_CONF" 2>/dev/null || [[ -e /etc/pacman.d/cachyos-mirrorlist ]]; then
    log "CachyOS: repositórios já configurados; pulando"; return 0
  fi
  if [[ $CACHYOS_REPO == auto ]]; then
    case $id in
      arch|endeavouros) ;;
      *) log "CachyOS: '${id:-desconhecida}' não é Arch nem EndeavourOS; pulando (--cachyos-repo ou CACHYOS_REPO=1 força)"; return 0 ;;
    esac
  else
    case $id in
      manjaro|artix) warn "CachyOS: '$id' tem repositórios próprios e não é suportado pelo CachyOS; seguindo porque foi forçado" ;;
    esac
  fi

  local missing=() c
  for c in curl tar xz; do command -v "$c" >/dev/null || missing+=("$c"); done
  if ((${#missing[@]})); then run $SUDO pacman -S --needed --noconfirm "${missing[@]}" || true; fi

  log "CachyOS: baixando e executando o instalador oficial dos repositórios (cachyos-repo.sh)..."
  if ((DRY_RUN)); then
    run curl -fL --retry 3 --connect-timeout 20 -o /tmp/cachyos-repo.XXXXXX/cachyos-repo.tar.xz "$CACHYOS_REPO_URL"
    run tar -xf /tmp/cachyos-repo.XXXXXX/cachyos-repo.tar.xz -C /tmp/cachyos-repo.XXXXXX
    cachyos_snapshot_gate || { log "CachyOS: pulado (sem snapshot)"; return 0; }
    log "(entraria na pasta cachyos-repo extraída e executaria:)"
    run $SUDO ./cachyos-repo.sh
    PACMAN_REPOS_CHANGED=1; PACMAN_SYNCED=0
    sync_pacman_repos
    return 0
  fi

  local tmp; tmp=$(mktemp -d); CLEANUP_DIRS+=("$tmp")
  if ! curl -fL --retry 3 --connect-timeout 20 -o "$tmp/cachyos-repo.tar.xz" "$CACHYOS_REPO_URL"; then
    warn "CachyOS: não consegui baixar $CACHYOS_REPO_URL; pulando"; FAILED+=("cachyos-repo"); return 0
  fi
  if ! tar -xf "$tmp/cachyos-repo.tar.xz" -C "$tmp" || [[ ! -f $tmp/cachyos-repo/cachyos-repo.sh ]]; then
    warn "CachyOS: o pacote baixado não tem cachyos-repo/cachyos-repo.sh; pulando"; FAILED+=("cachyos-repo"); return 0
  fi
  chmod +x "$tmp/cachyos-repo/cachyos-repo.sh"
  # Último ponto de volta: daqui em diante o pacman e o sistema inteiro mudam.
  cachyos_snapshot_gate || { log "CachyOS: pulado (sem snapshot)"; return 0; }
  if ! (cd "$tmp/cachyos-repo" && $SUDO ./cachyos-repo.sh); then
    warn "CachyOS: o cachyos-repo.sh terminou com erro; confira o $PACMAN_CONF"; FAILED+=("cachyos-repo"); return 0
  fi
  log "CachyOS: repositórios instalados"
  # O instalador troca/mexe em pacotes e no pacman.conf: um -Syu completo fecha o ciclo (sem nada a fazer, é rápido).
  PACMAN_REPOS_CHANGED=1; PACMAN_SYNCED=0
  sync_pacman_repos
}

# ─── Kernel do CachyOS no Fedora (COPR) ───────────────────────────────────────
# Mesmo que: sudo dnf copr enable bieszczaders/kernel-cachyos && sudo dnf install kernel-cachyos kernel-cachyos-devel-matched
# (variantes -lto vêm do COPR bieszczaders/kernel-cachyos-lto). Receita: https://github.com/CachyOS/copr-linux-cachyos
# O kernel novo entra ao lado do kernel do Fedora, que continua no menu do GRUB como saída de emergência.
setup_cachyos_kernel() {
  [[ $PM == dnf ]] && has_bootloader || return 0   # WSL e proot não escolhem kernel
  [[ $(os_id) == fedora ]] || { [[ $CACHYOS_KERNEL == 1 ]] && warn "kernel CachyOS: o COPR é só para Fedora (aqui: '$(os_id)'); pulando"; return 0; }
  if [[ $CACHYOS_KERNEL == 0 ]]; then log "kernel CachyOS: etapa pulada (--sem-kernel-cachyos)"; return 0; fi
  local arch=${UNAME_M:-$(uname -m 2>/dev/null || true)} var=$CACHYOS_KERNEL_VARIANT copr=bieszczaders/kernel-cachyos lvl=v3 plug
  if [[ $arch != x86_64 ]]; then log "kernel CachyOS: o COPR só tem x86_64 (aqui: $arch); pulando"; return 0; fi
  if [[ -e /run/ostree-booted ]]; then
    warn "kernel CachyOS: Silverblue/Kinoite (rpm-ostree) não é suportado por este script; veja o README do copr-linux-cachyos"; return 0
  fi
  case $var in
    kernel-cachyos|kernel-cachyos-lto|kernel-cachyos-rt) ;;
    kernel-cachyos-lts|kernel-cachyos-lts-lto|kernel-cachyos-server) lvl=v2 ;;   # o README só pede v2 nestas
    *) warn "kernel CachyOS: variante desconhecida '$var' (CACHYOS_KERNEL_VARIANT); pulando"; return 0 ;;
  esac
  if [[ $var == *-lto ]]; then copr=bieszczaders/kernel-cachyos-lto; fi
  if ! grep -q "x86-64-$lvl (supported" < <("$LD_SO" --help 2>/dev/null); then
    warn "kernel CachyOS: a CPU não mostra x86-64-$lvl como suportado, exigido por $var (confira: $LD_SO --help | grep supported); pulando"; return 0
  fi
  if [[ $CACHYOS_KERNEL != 1 ]] && command -v mokutil >/dev/null && grep -qi 'SecureBoot enabled' < <(mokutil --sb-state 2>/dev/null); then
    warn "kernel CachyOS: Secure Boot ligado; o README do COPR não cobre assinatura, então o kernel só inicia se a chave dele estiver no MOK. Pulando (CACHYOS_KERNEL=1 ou --kernel-cachyos ignora este aviso)"; return 0
  fi
  if [[ $CACHYOS_KERNEL == ask ]]; then
    if ((DRY_RUN)); then log "perguntaria: \"Instalar o kernel do CachyOS ($var)?\" (simulando sim)"
    elif ! ask_yn "Instalar o kernel do CachyOS ($var, COPR $copr)? O kernel do Fedora continua no menu do GRUB." n; then
      log "kernel CachyOS: pulado"; return 0
    fi
  fi

  # "dnf copr" vem de um plugin (dnf5-plugins no dnf5, dnf-plugins-core no dnf4).
  if ! dnf copr --help >/dev/null 2>&1; then
    plug=dnf-plugins-core
    if command -v dnf5 >/dev/null; then plug=dnf5-plugins; fi
    pm_install "$plug" || { warn "kernel CachyOS: não consegui instalar $plug; pulando"; FAILED+=("$plug"); return 0; }
  fi
  # Com SELinux ligado o kernel precisa poder carregar módulos (receita do README do COPR).
  if command -v getenforce >/dev/null && [[ $(getenforce 2>/dev/null) != Disabled ]]; then
    run $SUDO setsebool -P domain_kernel_load_modules on || warn "kernel CachyOS: setsebool falhou; rode: sudo setsebool -P domain_kernel_load_modules on"
  fi
  log "kernel CachyOS: habilitando o COPR $copr e instalando $var (e o $var-devel-matched)..."
  if ! { run $SUDO dnf copr enable -y "$copr" && run $SUDO dnf install -y "$var" "$var-devel-matched"; }; then
    warn "kernel CachyOS: a instalação falhou; o kernel do Fedora continua intacto"; FAILED+=("$var"); return 0
  fi
  if command -v lspci >/dev/null && grep -qi nvidia < <(lspci 2>/dev/null); then
    warn "NVIDIA: o COPR não suporta mais módulos NVIDIA pré-compilados (anúncio de 23/02/2026); use o RPM Fusion (akmod-nvidia) ou o Negativo17 e confira com 'modinfo nvidia' no kernel novo antes de depender dele"
  fi
  log "kernel CachyOS: instalado; reinicie e confira com 'uname -r' (o kernel antigo continua no menu do GRUB)"
}

# ─── pacman em proot (Arch Linux ARM e afins) ─────────────────────────────────
# No proot o kernel do Android não oferece Landlock/seccomp nem troca de usuário
# real, então o sandbox de download do pacman 7+ falha, e o CheckSpace não
# consegue descobrir os pontos de montagem.

pacman_version() {  # imprime "7.1" a partir de "Pacman v7.1.0"
  pacman --version 2>/dev/null | sed -nE 's/.*[Vv]([0-9]+)\.([0-9]+).*/\1.\2/p' | head -1
}

conf_enable() {  # ativa uma diretiva sem valor em [options] (descomenta ou insere)
  local opt=$1 conf=$PACMAN_CONF
  if grep -qE "^[[:space:]]*$opt[[:space:]]*$" "$conf"; then return 0; fi
  if grep -qE "^[[:space:]]*#[[:space:]]*$opt[[:space:]]*$" "$conf"; then
    run $SUDO sed -i -E "s/^[[:space:]]*#[[:space:]]*($opt)[[:space:]]*$/\1/" "$conf"
  else
    run $SUDO sed -i "/^\[options\]/a $opt" "$conf"
  fi
  log "pacman.conf: $opt ativado"
}

conf_disable() {  # comenta uma diretiva (com ou sem valor)
  local opt=$1 conf=$PACMAN_CONF
  if grep -qE "^[[:space:]]*$opt([[:space:]=]|$)" "$conf"; then
    run $SUDO sed -i -E "s/^([[:space:]]*$opt([[:space:]=]|$))/#\1/" "$conf"
    log "pacman.conf: $opt desativado"
  fi
}

patch_pacman_conf() {
  local conf=$PACMAN_CONF ver major minor
  [[ -f $conf ]] || { warn "$conf não encontrado"; return 0; }
  if [[ ! -e $conf.bak ]]; then run cp -a "$conf" "$conf.bak"; log "backup: $conf.bak"; fi

  conf_disable CheckSpace
  conf_disable DownloadUser

  # O nome da opção de sandbox depende da versão do pacman:
  #   7.0  -> DisableSandbox
  #   7.1+ -> DisableSandboxFilesystem e DisableSandboxSyscalls
  # Diretivas que o pacman.conf da distro já lista (comentadas) também são ativadas.
  local o
  for o in DisableSandbox DisableSandboxFilesystem DisableSandboxSyscalls; do
    if grep -qE "^[[:space:]]*#?[[:space:]]*$o[[:space:]]*$" "$conf"; then conf_enable "$o"; fi
  done

  ver=$(pacman_version || true)
  major=${ver%%.*}; minor=${ver##*.}
  if [[ -z $ver ]]; then
    warn "não consegui ler a versão do pacman; confira o sandbox em $conf"
  elif ((major > 7 || (major == 7 && minor >= 1))); then
    conf_enable DisableSandboxFilesystem
    conf_enable DisableSandboxSyscalls
  elif ((major == 7)); then
    conf_enable DisableSandbox
  fi
}

init_keyring() {
  if [[ -s /etc/pacman.d/gnupg/trustdb.gpg ]]; then return 0; fi
  local keyring=archlinux
  ((IS_ALARM)) && keyring=archlinuxarm
  log "Inicializando o chaveiro do pacman (pode demorar no proot)..."
  run $SUDO pacman-key --init || warn "pacman-key --init falhou"
  run $SUDO pacman-key --populate "$keyring" || warn "pacman-key --populate falhou"
}

gen_locales() {  # o .zshrc usa pt_BR.UTF-8 e en_US.UTF-8; rootfs mínimo costuma ter só uma
  command -v locale-gen >/dev/null || return 0
  local f=${LOCALE_GEN_FILE:-/etc/locale.gen} l changed=0
  [[ -f $f ]] || return 0
  for l in "pt_BR.UTF-8 UTF-8" "en_US.UTF-8 UTF-8"; do
    if grep -qE "^${l}\s*$" "$f"; then continue; fi
    if grep -qE "^#\s*${l}\s*$" "$f"; then
      run $SUDO sed -i -E "s/^#\s*(${l})\s*$/\1/" "$f"
    else
      append_line "$l" "$f"
    fi
    changed=1
  done
  if ((changed)); then run $SUDO locale-gen && log "locales pt_BR e en_US geradas" || warn "locale-gen falhou"; fi
}

# ─── Locales do sistema (desktop, WSL incluído) ───────────────────────────────
# Gera pt_BR.UTF-8 e en_US.UTF-8 e grava no locale.conf do sistema:
#   LANG=pt_BR.UTF-8 e LC_MESSAGES=en_US.UTF-8 (o mesmo que o .zshrc exporta, agora valendo para o sistema todo).
# Onde os locales vêm de cada distro:
#   Arch/Debian/Ubuntu: /etc/locale.gen + locale-gen (Debian/Ubuntu: pacote locales)
#   Fedora: pacotes glibc-langpack-en e glibc-langpack-pt (não tem locale-gen)
#   openSUSE: pacote glibc-locale
# Debian/Ubuntu leem /etc/default/locale no login, então ele também recebe as duas chaves.
# Só mexe nas chaves LANG e LC_MESSAGES: as outras linhas do arquivo ficam como estão.
have_locale() {  # ex.: have_locale pt_BR — o "locale -a" escreve pt_BR.utf8
  local list
  list=$(locale -a 2>/dev/null || true)   # sem pipe direto: com pipefail o grep -q daria 141 (SIGPIPE)
  grep -qiE "^$1\.utf-?8\$" <<<"$list"
}

set_locale_var() {  # arquivo CHAVE VALOR — troca a linha CHAVE= ou acrescenta no fim
  local f=$1 k=$2 v=$3
  if [[ -f $f ]] && grep -qE "^[[:space:]]*${k}=" "$f"; then
    run $SUDO sed -i -E "s|^[[:space:]]*${k}=.*|${k}=${v}|" "$f"
  else
    append_line "${k}=${v}" "$f"
  fi
}

write_locale_conf() {
  local f real files=("$LOCALE_CONF_FILE") seen=" "
  [[ $PM == apt ]] && files+=("$LOCALE_DEFAULT_FILE")
  for f in "${files[@]}"; do
    # /etc/locale.conf pode ser um link para /etc/default/locale: edita o arquivo real, uma vez só
    # (o sed -i trocaria o link por um arquivo comum).
    real=$(readlink -f -- "$f" 2>/dev/null || echo "$f")
    if [[ $seen == *" $real "* ]]; then continue; fi
    seen+="$real "
    if [[ -f $real && ! -e $real.setup.bak ]]; then run $SUDO cp -a "$real" "$real.setup.bak"; fi
    set_locale_var "$real" LANG "$SYS_LANG"
    set_locale_var "$real" LC_MESSAGES "$SYS_LC_MESSAGES"
    log "locale do sistema em $real: LANG=$SYS_LANG, LC_MESSAGES=$SYS_LC_MESSAGES"
  done
}

# musl não tem locale-gen nem arquivos de locale compilados: o setlocale() aceita "pt_BR.UTF-8" sem eles e o trata
# como C.UTF-8 (UTF-8 funciona; só não há ordenação/formatação por idioma). O pacote musl-locales traz o comando
# "locale" e as traduções de mensagens (LC_MESSAGES). O OpenRC não lê /etc/locale.conf (isso é do systemd): o valor
# vai para um script do /etc/profile.d, que o /etc/profile do Alpine (e o zprofile do pacote zsh) executa no login.
# O .zshrc do repo já exporta LANG/LC_MESSAGES; isto cobre o console e o ash antes de entrar no zsh.
apk_system_locales() {
  local f=$PROFILE_LOCALE_FILE content
  if pm_install musl-locales; then log "pacote (locales): musl-locales"
  else warn "falhou: musl-locales (só afeta as traduções de mensagens)"; fi
  content=$(printf '# gerado por setup.sh: locale do sistema (musl nao tem locale-gen; o OpenRC nao le o locale.conf)\nexport LANG=%s\nexport LC_MESSAGES=%s' "$SYS_LANG" "$SYS_LC_MESSAGES")
  if [[ -f $f && $(<"$f") == "$content" ]]; then log "locale do sistema já está em $f"; return 0; fi
  if ((DRY_RUN)); then
    log "gravaria $f com:"
    sed 's/^/    /' <<<"$content"
    return 0
  fi
  if [[ -f $f && ! -e $f.setup.bak ]]; then $SUDO cp -a "$f" "$f.setup.bak"; fi
  $SUDO mkdir -p "$(dirname "$f")"
  if printf '%s\n' "$content" | $SUDO tee "$f" >/dev/null && $SUDO chmod 644 "$f"; then
    log "locale do sistema em $f: LANG=$SYS_LANG, LC_MESSAGES=$SYS_LC_MESSAGES"
  else
    warn "não consegui gravar $f; defina LANG e LC_MESSAGES à mão (o .zshrc já os exporta nas sessões do zsh)"
  fi
}

system_locales() {
  is_desktop || return 0
  if [[ ${SKIP_LOCALES:-0} == 1 ]]; then log "locales: etapa pulada (SKIP_LOCALES=1)"; return 0; fi
  if [[ $PM == apk ]]; then apk_system_locales; return 0; fi
  local p pkgs=()
  case $PM in
    apt)    pkgs=(locales) ;;
    dnf)    pkgs=(glibc-langpack-en glibc-langpack-pt) ;;
    zypper) pkgs=(glibc-locale) ;;
  esac
  for p in ${pkgs[@]+"${pkgs[@]}"}; do
    if [[ $PM == apt ]]; then
      # o pacote locales usa debconf: sem terminal interativo não pode travar numa pergunta
      run $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y "$p" \
        && log "pacote (locales): $p" || warn "falhou: $p (os locales podem não ser gerados)"
    else
      pm_install "$p" && log "pacote (locales): $p" || warn "falhou: $p (os locales podem não ser gerados)"
    fi
  done
  gen_locales
  if ((DRY_RUN)); then
    log "confirmaria com 'locale -a' que pt_BR.UTF-8 e en_US.UTF-8 existem (e rodaria o locale-gen se faltar)"
  elif command -v locale-gen >/dev/null; then
    # gen_locales só roda o locale-gen quando mexe no locale.gen; aqui cobre o caso das linhas já ativas
    # mas os locales nunca gerados.
    if ! have_locale pt_BR || ! have_locale en_US; then
      run $SUDO locale-gen || warn "locale-gen falhou"
    fi
  fi
  if ((! DRY_RUN)) && command -v locale >/dev/null && { ! have_locale pt_BR || ! have_locale en_US; }; then
    warn "pt_BR.UTF-8 ou en_US.UTF-8 não aparece em 'locale -a'; o locale.conf foi escrito mesmo assim, confira depois"
  fi
  write_locale_conf
}

prepare_proot_pacman() {
  # Só para distros com pacman dentro de proot (Arch Linux ARM e afins).
  ((PROOT)) && [[ $PM == pacman ]] || return 0
  patch_pacman_conf
  enable_pacman_visuals
  init_keyring
  optimize_mirrors   # mirrors mais rápidos (ALARM, Arch e derivadas tratadas) antes do upgrade; já faz o -Syyu
  # Rootfs de ARM costuma ser antigo: -Sy sem -u causaria atualização parcial.
  if ((! PACMAN_SYNCED)); then
    log "Atualizando o sistema (pacman -Syu)..."
    run $SUDO pacman -Syu --noconfirm || warn "pacman -Syu falhou; os pacotes abaixo podem falhar"
  fi
  # O -Syu pode ter trazido um pacman mais novo, com outras opções de sandbox.
  patch_pacman_conf
}

# ─── Fase 1 (root, só desktop): usuário, grupos, shell, sudo, senha ───────────
install_sudoers() {  # nome-do-arquivo conteúdo — valida com visudo antes de instalar
  local name=$1 content=$2 tmp
  if ((DRY_RUN)); then
    log "instalaria /etc/sudoers.d/$name com: $content"
    return 0
  fi
  mkdir -p /etc/sudoers.d
  tmp=$(mktemp)
  printf '%s\n' "$content" > "$tmp"
  if ! visudo -cf "$tmp" >/dev/null; then
    rm -f "$tmp"
    die "sudoers inválido para $name; nada foi instalado."
  fi
  install -m 440 -o root -g root "$tmp" "/etc/sudoers.d/$name"
  rm -f "$tmp"
}

ensure_sudo() {
  command -v sudo >/dev/null && return 0
  log "sudo não encontrado; instalando"
  pm_install sudo || die "não consegui instalar o sudo"
  if ((! DRY_RUN)); then
    command -v visudo >/dev/null || die "visudo não encontrado após instalar o sudo"
  fi
}

create_user() {
  local sh_bin g groups=() csv sh_name
  sh_name=$(login_shell)   # zsh, ou fish se só o fish foi escolhido
  if ! sh_bin=$(login_shell_path); then
    if ((DRY_RUN)); then sh_bin=/usr/bin/$sh_name
    else die "$sh_name não foi instalado; não dá para defini-lo como shell de $NEW_USER."
    fi
  fi

  # O shell precisa estar em /etc/shells para ser aceito como shell de login.
  grep -qxF "$sh_bin" /etc/shells 2>/dev/null || append_line "$sh_bin" /etc/shells

  # Só usa grupos que existem; "wheel" não existe no Debian, então é criado.
  for g in "${NEW_GROUPS[@]}"; do
    if ! getent group "$g" >/dev/null; then
      if [[ $g == wheel ]]; then
        run groupadd wheel
        log "grupo criado: wheel"
      else
        warn "grupo $g não existe, pulando"
        continue
      fi
    fi
    groups+=("$g")
  done
  csv=$(IFS=,; echo "${groups[*]}")

  if id -u "$NEW_USER" >/dev/null 2>&1; then
    log "usuário $NEW_USER já existe; ajustando grupos e shell"
    if [[ -n $csv ]]; then run usermod -aG "$csv" "$NEW_USER"; fi
    run usermod -s "$sh_bin" "$NEW_USER"
    local cur_home; cur_home=$(getent passwd "$NEW_USER" | cut -d: -f6)
    [[ $cur_home == "$NEW_HOME" ]] || warn "home atual de $NEW_USER é $cur_home (esperado $NEW_HOME); não movi nada"
  else
    local -a uargs=(-m -d "$NEW_HOME" -s "$sh_bin")
    if [[ -n $csv ]]; then uargs+=(-G "$csv"); fi
    run useradd "${uargs[@]}" "$NEW_USER"
    log "usuário criado: $NEW_USER (home $NEW_HOME, shell $sh_bin, grupos ${csv:-nenhum})"
  fi
}

set_root_shell() {
  # O root também passa a usar o shell de login (o $NEW_USER já o recebe em create_user).
  local sh_bin cur sh_name
  sh_name=$(login_shell)
  if ! sh_bin=$(login_shell_path); then
    if ((DRY_RUN)); then sh_bin=/usr/bin/$sh_name
    else warn "$sh_name não encontrado; shell do root não alterado"; return 0
    fi
  fi
  grep -qxF "$sh_bin" /etc/shells 2>/dev/null || append_line "$sh_bin" /etc/shells
  cur=$(getent passwd root | cut -d: -f7)
  if [[ $cur == "$sh_bin" ]]; then log "shell do root já é $sh_bin"; return 0; fi
  run usermod -s "$sh_bin" root
  log "shell do root: $sh_bin"
}

configure_sudo() {
  # Drop-in próprio: funciona igual em Arch, Fedora e Debian, sem editar /etc/sudoers.
  install_sudoers "10-$NEW_USER" "$NEW_USER ALL=(ALL:ALL) ALL"
  grep -Eq '^[#@]includedir[[:space:]]+/etc/sudoers\.d' /etc/sudoers 2>/dev/null \
    || warn "/etc/sudoers não inclui /etc/sudoers.d (ou não foi encontrado); confira com visudo"
  log "sudo liberado para $NEW_USER"
}

set_password() {
  local st i
  if ((DRY_RUN)); then
    log "pediria a senha de $NEW_USER (passwd $NEW_USER), se ainda não estiver definida"
    return 0
  fi
  st=$(passwd -S "$NEW_USER" 2>/dev/null | awk '{print $2}' || true)
  if [[ $st == P ]]; then log "senha de $NEW_USER já definida; mantendo"; return 0; fi
  if [[ ! -t 0 ]]; then
    warn "sem terminal interativo; defina a senha depois com: passwd $NEW_USER"
    return 0
  fi
  echo "Defina a senha de $NEW_USER:"
  for i in 1 2 3; do
    if passwd "$NEW_USER"; then log "senha definida"; return 0; fi
    warn "tentativa $i/3 falhou"
  done
  warn "senha NÃO definida; rode: passwd $NEW_USER"
}

run_user_phase() {
  # No Arch o paru precisa de sudo sem senha durante o makepkg; removido logo depois.
  local need_tmp_sudo=0
  [[ $PM == pacman ]] && need_tmp_sudo=1

  if ((DRY_RUN)); then
    log "Fase do usuário $NEW_USER (simulada, home $NEW_HOME):"
    if ((need_tmp_sudo)); then
      install_sudoers "99-setup-tmp" "$NEW_USER ALL=(ALL:ALL) NOPASSWD: ALL"
    fi
    (
      HOME=$NEW_HOME
      [[ -n $REPO_DIR_USER ]] || REPO_DIR="$HOME/Minhas-Paradas"
      SUDO="sudo"
      run_user_steps
    )
    ((need_tmp_sudo)) && log "removeria /etc/sudoers.d/99-setup-tmp"
    return 0
  fi

  [[ -f $SCRIPT_PATH ]] || die "Não achei o arquivo do script. Salve-o em disco e rode: bash setup.sh"
  # Cópia legível pelo novo usuário (o original pode estar em /root).
  local tmp; tmp=$(mktemp)
  CLEANUP_FILES+=("$tmp")
  cp -- "$SCRIPT_PATH" "$tmp"
  chmod 755 "$tmp"

  if ((need_tmp_sudo)); then
    install_sudoers "99-setup-tmp" "$NEW_USER ALL=(ALL:ALL) NOPASSWD: ALL"
    CLEANUP_FILES+=("/etc/sudoers.d/99-setup-tmp")
  fi

  log "Executando o setup tradicional como $NEW_USER"
  (cd /tmp && sudo -H -u "$NEW_USER" env "REPO_URL=$REPO_URL" "DOTFILES_REF=$DOTFILES_REF" "DOTFILES_CLONE=$DOTFILES_CLONE" "WSL_INSTALL_GUI=${WSL_INSTALL_GUI:-0}" "SETUP_SHELL=$SETUP_SHELL" "FISH_OMF_THEME=$FISH_OMF_THEME" "FISH_OMF_PLUGINS=$FISH_OMF_PLUGINS" "OMF_INSTALL_URL=$OMF_INSTALL_URL" bash "$tmp" --user-phase) \
    || warn "a fase do usuário terminou com erro; rode de novo para tentar completar"
  cleanup
}

# WSL: o login automático no usuário novo é o [user] default= do /etc/wsl.conf. Mantém as outras
# seções e chaves do arquivo, troca (ou cria) só o default= da seção [user] e guarda a cópia original
# em wsl.conf.setup.bak (só na primeira vez). O WSL só lê o wsl.conf ao iniciar a distro: a mudança vale
# depois de "wsl --terminate <distro>" (ou "wsl --shutdown") rodado pelo Windows.
wsl_default_user() {
  ((WSL)) || return 0
  if [[ $WSL_SET_DEFAULT_USER != 1 ]]; then
    log "WSL: usuário padrão não alterado (WSL_SET_DEFAULT_USER=$WSL_SET_DEFAULT_USER)"
    return 0
  fi
  local conf=$WSL_CONF_FILE tmp
  tmp=$(mktemp); CLEANUP_FILES+=("$tmp")
  if [[ -f $conf ]]; then
    awk -v user="$NEW_USER" '
      function trim(s) { gsub(/^[ \t\r]+|[ \t\r]+$/, "", s); return s }
      { t = trim($0) }
      t ~ /^\[.*\]$/ {
        if (insec && !done) { print "default=" user; done = 1 }   # [user] acabou sem default=
        insec = (tolower(t) == "[user]"); if (insec) seen = 1
        print; next
      }
      insec && !done && t ~ /^default[ \t]*=/ { print "default=" user; done = 1; next }
      { print }
      END {
        if (insec && !done) print "default=" user
        else if (!seen) { if (NR > 0) print ""; print "[user]"; print "default=" user }
      }' "$conf" > "$tmp"
  else
    printf '[user]\ndefault=%s\n' "$NEW_USER" > "$tmp"
  fi
  if [[ -f $conf && $(<"$tmp") == "$(<"$conf")" ]]; then
    log "WSL: $conf já define o usuário padrão $NEW_USER"
    return 0
  fi
  if [[ -f $conf && ! -e $conf.setup.bak ]]; then run $SUDO cp -a "$conf" "$conf.setup.bak"; fi
  run $SUDO install -m 644 "$tmp" "$conf"
  log "WSL: $conf agora define [user] default=$NEW_USER"
  WSL_USER_CHANGED=1
}

# Avisa como aplicar a mudança do wsl.conf (o shell que está rodando o script continua sendo o antigo).
wsl_restart_hint() {
  ((WSL_USER_CHANGED)) || return 0
  log "WSL: para abrir já como $NEW_USER, reinicie a distro pelo Windows (PowerShell ou cmd): wsl --terminate ${WSL_DISTRO_NAME:-<nome-da-distro>}   (veja o nome em: wsl -l -v; ou use wsl --shutdown)"
  log "WSL: para entrar como root quando precisar: wsl -u root   (ou 'su -' / sudo de dentro do $NEW_USER)"
}

# WSL: a fonte do powerlevel10k precisa estar no Windows, que é quem desenha o terminal.
wsl_font_hint() {
  ((WSL)) && ! has_linux_gui || return 0
  log "WSL: instale a fonte MesloLGS NF no Windows (4 .ttf em github.com/romkatv/powerlevel10k-media: Regular, Bold, Italic e Bold Italic; clique direito > Instalar) e escolha-a no Windows Terminal: Configurações > a distro > Aparência > Tipo de fonte. Sem isso o prompt do p10k mostra glifos quebrados."
}

# --mirrors / mirrors.sh: só a etapa de mirrors, sem instalar nem mexer em mais nada (já com FORCE_MIRRORS=1).
mirrors_only() {
  if [[ $PM != pacman ]]; then
    log "mirrors: não há ranking para '$PM' (só pacman e Termux); nada a fazer"
    return 0
  fi
  optimize_mirrors
  ((DRY_RUN)) && log "Simulação concluída: nada foi alterado."
  return 0
}

system_phase() {
  enable_apk_repos     # Alpine/postmarketOS: repositório community, antes de qualquer pacote
  enable_pacman_repos  # Arch e derivadas: core/extra/multilib no pacman.conf, antes de qualquer pacote
  enable_pacman_visuals # Arch e derivadas: Color e barra de progresso (ILoveCandy) no pacman.conf
  optimize_mirrors     # Arch, ALARM, EndeavourOS, Artix, CachyOS, Manjaro: ranking de mirrors + atualização completa
  tune_dnf             # Fedora: downloads em paralelo no dnf.conf
  sync_pacman_repos    # se o pacman.conf mudou e nenhum -Syu rodou ainda
  setup_cachyos_repo   # Arch/EndeavourOS x86_64: repositórios do CachyOS (cachyos-repo.sh)
  pm_update
  install_packages
  install_desktop_packages
  system_locales
  ensure_sudo
  create_user
  set_root_shell
  configure_sudo
  set_password
  wsl_default_user || warn "WSL: não consegui definir $NEW_USER como usuário padrão em $WSL_CONF_FILE"
  run_user_phase
  # Por último: mexe no bootloader/initramfs e uma falha aqui não pode atrapalhar o setup principal.
  # O kernel vem antes dos temas: o dracut do tema do Plymouth regenera o initramfs de todos os kernels.
  setup_cachyos_kernel || warn "o kernel do CachyOS não foi concluído"
  minecraft_themes|| warn "os temas Minecraft não foram concluídos"
}

# ─── Proot (qualquer distro): como root; o setup do NEW_USER roda com "su" ─────
# O root usa "su" sem senha. O NEW_USER recebe o sudo, mas o proot pode não honrar o setuid:
# check_proot_sudo testa de verdade e avisa.
run_user_phase_proot() {
  if ((DRY_RUN)); then
    log "Fase do usuário $NEW_USER (simulada, home $NEW_HOME, via su):"
    (
      HOME=$NEW_HOME
      [[ -n $REPO_DIR_USER ]] || REPO_DIR="$HOME/Minhas-Paradas"
      run_user_steps
    )
    return 0
  fi

  [[ -f $SCRIPT_PATH ]] || die "Não achei o arquivo do script. Salve-o em disco e rode: bash setup.sh"
  # Cópia legível pelo novo usuário (o original pode estar em /root).
  local tmp; tmp=$(mktemp)
  CLEANUP_FILES+=("$tmp")
  cp -- "$SCRIPT_PATH" "$tmp"
  chmod 755 "$tmp"

  log "Executando o setup como $NEW_USER (su)"
  # -s /bin/bash: o shell de login dele é o zsh, que interpretaria o comando de outro jeito.
  su -l -s /bin/bash "$NEW_USER" -c \
    "cd /tmp && env REPO_URL=$(printf '%q' "$REPO_URL") DOTFILES_REF=$(printf '%q' "$DOTFILES_REF") DOTFILES_CLONE=$DOTFILES_CLONE FORCE_PROOT=1 FORCE_ALARM_PROOT=${FORCE_ALARM_PROOT:-0} SETUP_SHELL=$SETUP_SHELL FISH_OMF_THEME=$(printf '%q' "$FISH_OMF_THEME") FISH_OMF_PLUGINS=$(printf '%q' "$FISH_OMF_PLUGINS") OMF_INSTALL_URL=$(printf '%q' "$OMF_INSTALL_URL") bash $(printf '%q' "$tmp") --user-phase" \
    || warn "a fase do usuário terminou com erro; rode de novo para tentar completar"
  cleanup
}

# Simula a detecção do "Distro Proot/.zshrc" (função _detect_update_family): qual
# gerenciador o .zshrc do root vai usar quando você aceitar "atualizar o sistema".
# MANTENHA EM SINCRONIA com aquele .zshrc (mesma ordem: os-release → marcadores → PATH).
# Preenche UPDATE_FAMILY e UPDATE_FAMILY_SRC; retorna 1 se não reconhecer a distro.
UPDATE_FAMILY=""
UPDATE_FAMILY_SRC=""
detect_zshrc_family() {
  local f key val id="" id_like="" src="" w m pm
  UPDATE_FAMILY=""; UPDATE_FAMILY_SRC=""

  # os-release: /etc é o usual; /usr/lib é o canônico (o ALARM de proot pode só ter este).
  for f in "$ROOT_PREFIX/etc/os-release" "$ROOT_PREFIX/usr/lib/os-release"; do
    [[ -r $f ]] || continue
    while IFS='=' read -r key val || [[ -n $key ]]; do
      val=${val//\"/}
      val=${val//\'/}
      case $key in
        ID)      id=$val ;;
        ID_LIKE) id_like=$val ;;
      esac
    done < "$f"
    if [[ -n $id || -n $id_like ]]; then src=$f; break; fi
  done

  # ${id,,}: minúsculas; sem aspas de propósito, para separar o ID_LIKE em palavras.
  for w in ${id,,} ${id_like,,}; do
    case $w in
      arch|archarm|archlinux32|manjaro|manjaro-arm|endeavouros|artix|parabola) UPDATE_FAMILY=pacman ;;
      ubuntu|debian|raspbian|kali|linuxmint)                                   UPDATE_FAMILY=apt ;;
      fedora|rhel|centos|rocky|almalinux)                                      UPDATE_FAMILY=dnf ;;
      opensuse*|suse|sles)                                                     UPDATE_FAMILY=zypper ;;
      alpine)                                                                  UPDATE_FAMILY=apk ;;
      *) continue ;;
    esac
    UPDATE_FAMILY_SRC="ID/ID_LIKE \"$w\" em ${src#"$ROOT_PREFIX"}"
    return 0
  done

  for m in arch-release:pacman debian_version:apt fedora-release:dnf redhat-release:dnf \
           SuSE-release:zypper SUSE-brand:zypper alpine-release:apk; do
    if [[ -e $ROOT_PREFIX/etc/${m%%:*} ]]; then
      UPDATE_FAMILY=${m##*:}
      UPDATE_FAMILY_SRC="arquivo /etc/${m%%:*} (sem ID reconhecível no os-release)"
      return 0
    fi
  done

  for pm in pacman:pacman apt-get:apt dnf:dnf zypper:zypper apk:apk; do
    if command -v "${pm%%:*}" >/dev/null 2>&1; then
      UPDATE_FAMILY=${pm##*:}
      UPDATE_FAMILY_SRC="comando ${pm%%:*} no PATH (sem os-release nem marcadores)"
      return 0
    fi
  done

  return 1
}

report_zshrc_family() {
  if detect_zshrc_family; then
    log "o .zshrc do root vai atualizar o sistema via '$UPDATE_FAMILY' (detectado por: $UPDATE_FAMILY_SRC)"
  else
    warn "o .zshrc do root NÃO reconheceria esta distro (sem os-release, marcadores nem gerenciador conhecido) e pularia a atualização"
  fi
}

# Simula o teste "isso é Termux?" do "Distro Proot/.zshrc" (função _zshrc_is_termux).
# As variáveis do Termux ($TERMUX_VERSION, $PREFIX) podem vazar para dentro do proot; se o
# .zshrc confiasse só nelas, o root cairia no ramo do Termux (pkg update) e nunca atualizaria.
# MANTENHA EM SINCRONIA com aquele .zshrc (mesma ordem de critérios).
# Retorna 0 se o .zshrc trataria o ambiente como Termux, 1 se como distro; o motivo
# fica em ZSHRC_TERMUX_SRC.
ZSHRC_TERMUX_SRC=""
detect_zshrc_termux() {
  local kernel os f
  ZSHRC_TERMUX_SRC=""

  if [[ -z ${TERMUX_VERSION:-} && ${PREFIX:-} != *com.termux* ]]; then
    ZSHRC_TERMUX_SRC="sem variáveis do Termux (TERMUX_VERSION/PREFIX)"
    return 1
  fi

  kernel=${KERNEL_RELEASE:-$(uname -r 2>/dev/null || true)}
  kernel=${kernel,,}
  os=${UNAME_O:-$(uname -o 2>/dev/null || true)}

  if [[ $kernel == *proot* ]]; then
    ZSHRC_TERMUX_SRC="kernel de proot (\"$kernel\"): as variáveis do Termux vazaram para dentro da distro"
    return 1
  fi
  if [[ $os == Android ]]; then
    ZSHRC_TERMUX_SRC="uname -o = Android"
    return 0
  fi
  for f in etc/os-release usr/lib/os-release etc/arch-release etc/debian_version \
           etc/fedora-release etc/redhat-release etc/SuSE-release etc/SUSE-brand \
           etc/alpine-release; do
    if [[ -e $ROOT_PREFIX/$f ]]; then
      ZSHRC_TERMUX_SRC="há /$f: as variáveis do Termux vazaram para dentro da distro"
      return 1
    fi
  done
  if command -v pkg >/dev/null 2>&1; then
    ZSHRC_TERMUX_SRC="sem sinais de distro e com 'pkg' no PATH"
    return 0
  fi
  ZSHRC_TERMUX_SRC="variáveis do Termux, mas sem 'pkg' no PATH"
  return 1
}

report_zshrc_termux() {
  if detect_zshrc_termux; then
    warn "o .zshrc do root trataria este proot como TERMUX (rodaria 'pkg update', que não existe aqui) e NÃO atualizaria o sistema; motivo: $ZSHRC_TERMUX_SRC"
  else
    log "o .zshrc do root trata este ambiente como distro Linux, não como Termux ($ZSHRC_TERMUX_SRC)"
  fi
}

# O setuid pode não funcionar no proot (o sudo instala mas não executa); testa como o NEW_USER e avisa.
# "-n": sem senha, para não travar; "a password is required" já prova que o sudo executou como root.
check_proot_sudo() {
  if ((DRY_RUN)); then log "testaria se o sudo executa para $NEW_USER (su -c 'sudo -n true')"; return 0; fi
  local out
  if out=$(su -l -s /bin/bash "$NEW_USER" -c 'LC_ALL=C sudo -n true' 2>&1) || [[ $out == *"a password is required"* ]]; then
    log "sudo funciona para $NEW_USER"
  else
    warn "o sudo NÃO executa para $NEW_USER neste proot (${out//$'\n'/ }). O proot não honra o setuid: para comandos de root abra uma sessão como root (proot-distro login <distro>, sem --user)."
  fi
  return 0
}

proot_phase() {
  if ((DRY_RUN)); then report_zshrc_termux; report_zshrc_family; fi
  prepare_proot_pacman
  enable_apk_repos     # proot-distro do Alpine: community habilitado antes de instalar
  pm_update
  install_packages
  gen_locales
  ensure_sudo
  create_user
  set_root_shell
  configure_sudo
  set_password
  check_proot_sudo
  # Root: dotfiles de "Distro Proot" (o .zshrc dele repassa a sessão para o NEW_USER).
  run_user_steps
  run_user_phase_proot
}

# ─── Setup tradicional (roda como o próprio usuário, ou como root no proot) ───
# O paru precisa não só existir, mas executar: um binário ligado a uma libalpm antiga
# existe no PATH e morre com "libalpm.so.15: cannot open shared object file".
paru_ok() { command -v paru >/dev/null && paru --version >/dev/null 2>&1; }

install_paru() {
  if ((PROOT)); then log "proot: paru não é necessário, pulando"; return 0; fi
  [[ $PM == pacman ]] || return 0
  if paru_ok; then log "paru já instalado e funcionando"; return 0; fi
  if command -v paru >/dev/null; then
    warn "paru instalado mas quebrado (provável libalpm diferente da do pacman); recompilando"
  fi

  if ((DRY_RUN)); then
    run $SUDO pacman -S --needed --noconfirm paru
    log "(se o repositório não tiver o paru: removeria o paru-bin, se houver, e compilaria o paru do AUR com makepkg)"
    return 0
  fi

  # CachyOS e alguns repos já trazem o paru pronto.
  if $SUDO pacman -S --needed --noconfirm paru 2>/dev/null && paru_ok; then
    log "paru instalado via repositório"; return 0
  fi

  # O paru-bin é pré-compilado e fica para trás quando o pacman muda a versão da libalpm.
  # Compilamos o paru do fonte e removemos o paru-bin antes (os dois conflitam).
  if pacman -Qq paru-bin >/dev/null 2>&1; then
    log "removendo o paru-bin (conflita com o paru e está quebrado)"
    $SUDO pacman -Rn --noconfirm paru-bin
  fi

  log "Compilando o paru a partir do AUR (leva alguns minutos)..."
  $SUDO pacman -S --needed --noconfirm base-devel git
  local tmp; tmp=$(mktemp -d)
  git clone --depth=1 https://aur.archlinux.org/paru.git "$tmp/paru"
  (cd "$tmp/paru" && makepkg -si --noconfirm)
  rm -rf "$tmp"
  paru_ok || die "o paru foi compilado mas não executa; verifique com: ldd /usr/bin/paru"
  log "paru instalado"
}

clone_or_update() {  # url destino
  if [[ -d $2/.git ]]; then
    run git -C "$2" pull --ff-only --quiet || warn "não consegui atualizar $2"
  else
    run git clone --depth=1 "$1" "$2"
  fi
}

install_zsh_stack() {
  local zsh_dir="$HOME/.oh-my-zsh"
  local custom="${ZSH_CUSTOM:-$zsh_dir/custom}"
  # Clonamos direto em vez de usar o instalador oficial: ele sobrescreveria
  # o .zshrc e trocaria de shell no meio do script.
  clone_or_update https://github.com/ohmyzsh/ohmyzsh.git "$zsh_dir"

  # O .zshrc do repo carrega o tema com: source ~/powerlevel10k/powerlevel10k.zsh-theme
  clone_or_update https://github.com/romkatv/powerlevel10k.git "$HOME/powerlevel10k"

  # Plugins usados no plugins=(...) do .zshrc (git, fzf, history e dirhistory já vêm com o OMZ).
  clone_or_update https://github.com/zsh-users/zsh-autosuggestions.git            "$custom/plugins/zsh-autosuggestions"
  clone_or_update https://github.com/zdharma-continuum/fast-syntax-highlighting.git "$custom/plugins/fast-syntax-highlighting"
  clone_or_update https://github.com/zsh-users/zsh-history-substring-search.git    "$custom/plugins/zsh-history-substring-search"
  log "oh-my-zsh, powerlevel10k e plugins prontos"
}

# Oh My Fish pelo instalador oficial (ele escreve conf.d/omf.fish e não mexe no config.fish), sem abrir um fish novo
# no fim (--noninteractive). Tema e plugins vão por "omf install"; o que já está no bundle do OMF é pulado.
# shortcut: se o OMF já está instalado, não roda "omf update"; rode você quando quiser.
install_fish_stack() {
  local omf_dir="${XDG_DATA_HOME:-$HOME/.local/share}/omf" omf_cfg="${XDG_CONFIG_HOME:-$HOME/.config}/omf"
  local tmp name plugins=()
  if [[ ! -d $omf_dir ]]; then
    if ((DRY_RUN)); then
      log "baixaria o instalador do Oh My Fish ($OMF_INSTALL_URL) e o rodaria com o fish"
      run fish '<instalador>' --noninteractive
    elif ! command -v fish >/dev/null 2>&1; then
      warn "fish não encontrado; instale-o e rode de novo para o Oh My Fish"; FAILED+=("oh-my-fish"); return 0
    else
      tmp=$(mktemp); CLEANUP_FILES+=("$tmp")
      if ! fetch_file "$OMF_INSTALL_URL" "$tmp" || [[ ! -s $tmp ]]; then
        warn "não consegui baixar $OMF_INSTALL_URL"; FAILED+=("oh-my-fish"); return 0
      fi
      if ! fish "$tmp" --noninteractive; then
        warn "o instalador do Oh My Fish falhou; rode de novo para tentar completar"; FAILED+=("oh-my-fish"); return 0
      fi
    fi
  else
    log "Oh My Fish já instalado em $omf_dir"
  fi

  # Tema e plugins. Os nomes vêm de variável de ambiente e vão para um "fish -c": só aceita letras, números e . _ / : -
  read -ra plugins <<<"$FISH_OMF_PLUGINS"
  [[ -z $FISH_OMF_THEME || $FISH_OMF_THEME == default ]] || omf_install theme "$FISH_OMF_THEME" "$omf_cfg"
  for name in ${plugins[@]+"${plugins[@]}"}; do omf_install package "$name" "$omf_cfg"; done
  if [[ -n $FISH_OMF_THEME && $FISH_OMF_THEME != default && $(cat "$omf_cfg/theme" 2>/dev/null || true) != "$FISH_OMF_THEME" ]]; then
    run fish -c "omf theme $FISH_OMF_THEME" || warn "não consegui ativar o tema $FISH_OMF_THEME; rode: omf theme $FISH_OMF_THEME"
  fi
  log "Oh My Fish pronto"
}

omf_install() {  # theme|package nome pasta-de-config-do-omf
  local type=$1 name=$2 cfg=$3
  if [[ ! $name =~ ^[A-Za-z0-9._/:-]+$ ]]; then warn "nome inválido para o Oh My Fish, ignorado: $name"; return 0; fi
  if grep -qxF "$type $name" "$cfg/bundle" 2>/dev/null; then log "Oh My Fish: $name já instalado"; return 0; fi
  if ! run fish -c "omf install $name"; then
    warn "não consegui instalar $name no Oh My Fish; rode: omf install $name"; FAILED+=("omf $name")
  fi
}

# Config do fish. Distro normal: o config.fish do repo ("Distro Normal/config.fish", porte do .zshrc) vai para
# ~/.config/fish/config.fish, com backup .bak se o seu for diferente (igual ao .zshrc). Termux e proot não têm
# config.fish no repo (o .zshrc deles faz detecção de ambiente e atualização do sistema, que não foi portada):
# lá o script cria só um arquivo próprio em conf.d (EDITOR/VISUAL=micro, zoxide e fzf), que nunca é sobrescrito.
deploy_fish_config() {
  local dir="${XDG_CONFIG_HOME:-$HOME/.config}/fish"
  if [[ $PM != pkg ]] && ! ((PROOT)); then
    dotfiles_prepare
    run mkdir -p "$dir"
    if dotfile_src "$DIR_DISTRO/config.fish"; then backup_and_copy "$DOT_SRC" "$dir/config.fish"; fi
    return 0
  fi
  local conf="$dir/conf.d/minhas-paradas.fish"
  if [[ -e $conf ]]; then log "$conf já existe, mantido"; return 0; fi
  if ((DRY_RUN)); then log "criaria $conf (EDITOR/VISUAL=micro, zoxide e fzf)"; return 0; fi
  mkdir -p "${conf%/*}"
  cat > "$conf" <<'EOF'
# adicionado por setup.sh (Minhas-Paradas); apague ou edite à vontade
set -q EDITOR; or set -gx EDITOR micro
set -q VISUAL; or set -gx VISUAL micro
if type -q zoxide
    zoxide init fish | source
end
# "fzf --fish" existe a partir do fzf 0.48; em versão mais velha o bloco é ignorado
if type -q fzf; and fzf --fish >/dev/null 2>&1
    fzf --fish | source
end
EOF
  log "criado: $conf"
}

backup_and_copy() {  # origem destino
  local src=$1 dst=$2
  if [[ ! -f $src ]]; then
    if ((DRY_RUN)); then
      log "copiaria $src -> $dst (com backup se for diferente)"
      return 0
    fi
    warn "$src não existe no repo, pulando"; return 0
  fi

  if [[ -e $dst ]]; then
    if cmp -s "$src" "$dst"; then log "$dst já é igual ao do repo"; return 0; fi
    # .bak; se já existir, .bak.1, .bak.2... (nunca sobrescreve um backup antigo)
    local bak="$dst.bak" n=0
    while [[ -e $bak ]]; do n=$((n + 1)); bak="$dst.bak.$n"; done
    run cp -a "$dst" "$bak"
    log "backup: $bak"
  fi
  run cp "$src" "$dst"
  log "copiado: $dst"
}

# ─── Dotfiles: de onde vêm ────────────────────────────────────────────────────
# https://github.com/USUARIO/REPO(.git) → https://raw.githubusercontent.com/USUARIO/REPO/<ref>. Outro host: falha.
raw_base() {
  [[ $REPO_URL =~ ^https://github\.com/([^/]+/[^/]+)$ ]] || return 1
  printf 'https://raw.githubusercontent.com/%s/%s\n' "${BASH_REMATCH[1]%.git}" "$DOTFILES_REF"
}

fetch_file() {  # url destino — curl, ou wget se não houver curl
  if   command -v curl >/dev/null 2>&1; then curl -fsSL --retry 3 --connect-timeout 20 -o "$2" "$1"
  elif command -v wget >/dev/null 2>&1; then wget -q -O "$2" "$1"
  else return 127; fi
}

# Decide uma vez: DOT_BASE preenchido = baixar arquivo por arquivo; vazio = repo clonado em REPO_DIR (o git sempre
# está instalado a esta altura). Cai no clone com DOTFILES_CLONE=1, REPO_URL fora do GitHub ou sem curl/wget.
DOT_READY=0; DOT_BASE=""; DOT_TMP=""; DOT_SRC=""
dotfiles_prepare() {
  ((DOT_READY)) && return 0
  DOT_READY=1
  if [[ $DOTFILES_CLONE != 1 ]]; then
    if ! DOT_BASE=$(raw_base); then log "REPO_URL não é do GitHub: clonando o repo para pegar os dotfiles"
    elif ! command -v curl >/dev/null 2>&1 && ! command -v wget >/dev/null 2>&1; then
      DOT_BASE=""; log "sem curl nem wget: clonando o repo para pegar os dotfiles"
    fi
  fi
  [[ -n $DOT_BASE ]] || clone_or_update "$REPO_URL" "$REPO_DIR"
}

# "Subpasta/arquivo" → DOT_SRC = de onde copiar (arquivo local, ou a URL em simulação). Não usa $(...): a pasta
# temporária e o FAILED precisam valer no shell principal. Devolve 1 se o download falhou.
dotfile_src() {
  local rel=$1 url
  if [[ -z $DOT_BASE ]]; then DOT_SRC="$REPO_DIR/$rel"; return 0; fi
  url="$DOT_BASE/${rel// /%20}"
  if ((DRY_RUN)); then DOT_SRC=$url; return 0; fi
  if [[ -z $DOT_TMP ]]; then DOT_TMP=$(mktemp -d); CLEANUP_DIRS+=("$DOT_TMP"); fi
  DOT_SRC="$DOT_TMP/${rel//[\/ ]/_}"
  if fetch_file "$url" "$DOT_SRC" && [[ -s $DOT_SRC ]]; then return 0; fi
  warn "não consegui baixar $url"; FAILED+=("dotfile $rel")
  return 1
}

deploy_dotfiles() {
  # Os dotfiles do repo são do zsh (.zshrc e .p10k.zsh); só com fish eles não servem para nada.
  if ! want_zsh; then log "zsh não escolhido: dotfiles do zsh pulados (o fish usa o config.fish, aplicado por deploy_fish_config)"; return 0; fi
  dotfiles_prepare

  # Termux, proot e distro normal têm dotfiles diferentes, cada um na sua subpasta.
  local sub f
  local -a files
  if [[ $PM == pkg ]]; then
    sub=$DIR_TERMUX;  files=("${DOTFILES_TERMUX[@]}")
  elif ((PROOT)); then
    sub=$DIR_PROOT;   files=("${DOTFILES_PROOT[@]}")
  else
    sub=$DIR_DISTRO;  files=("${DOTFILES_DISTRO[@]}")
  fi

  log "Aplicando dotfiles de: $sub/"
  for f in "${files[@]}"; do
    if dotfile_src "$sub/$f"; then backup_and_copy "$DOT_SRC" "$HOME/$f"; fi
  done
}

deploy_kitty() {
  has_linux_gui || return 0   # Kitty só em distro de desktop (não Termux, não proot, não WSL)
  run mkdir -p "$HOME/.config/kitty"
  dotfiles_prepare
  if dotfile_src "$DIR_KITTY/kitty.conf"; then backup_and_copy "$DOT_SRC" "$HOME/.config/kitty/kitty.conf"; fi
}

# Pasta de imagens do usuário: a do XDG, se já configurada (sem configuração o xdg-user-dir devolve o próprio $HOME);
# senão Imagens ou Pictures, a que existir; senão Imagens se o sistema está em português (o locale que este script grava),
# ou Pictures. Assim não cria Pictures num sistema pt_BR, onde o xdg-user-dirs criaria Imagens no primeiro login.
pictures_dir() {
  local d l
  d=$(xdg-user-dir PICTURES 2>/dev/null || true); d=${d%/}
  if [[ -n $d && $d != "${HOME%/}" ]]; then printf '%s\n' "$d"; return 0; fi
  if [[ -d $HOME/Imagens ]]; then printf '%s\n' "$HOME/Imagens"; return 0; fi
  if [[ -d $HOME/Pictures ]]; then printf '%s\n' "$HOME/Pictures"; return 0; fi
  l=$(sed -n 's/^\(export \)\{0,1\}LANG=//p' "$LOCALE_CONF_FILE" "$LOCALE_DEFAULT_FILE" "$PROFILE_LOCALE_FILE" 2>/dev/null \
      | tr -d "\"'" | head -n1 || true)
  l=${l:-${LC_ALL:-${LANG:-}}}
  if [[ $l == pt* ]]; then printf '%s\n' "$HOME/Imagens"; else printf '%s\n' "$HOME/Pictures"; fi
}

# Nomes das imagens da pasta Wallpapers/ do repo, um por linha. Com o repo clonado lê a pasta; senão pergunta à API
# do GitHub (os dotfiles não clonam, então não há como saber os nomes sem listar).
# shortcut: sem jq, o nome sai da linha "name" do JSON; nome com aspas ou barra invertida não funciona, e a API sem
#   token tem limite de 60 consultas por hora por IP, upgrade: jq / token, ou clonar com --clonar-repo.
wallpaper_names() {
  local slug json
  if [[ -z $DOT_BASE ]]; then
    local f n
    for f in "$REPO_DIR/$DIR_WALLPAPERS"/*; do   # arquivo comum cujo nome, em minúsculas, termina numa extensão de imagem
      n=${f##*/}
      if [[ -f $f && ${n,,} =~ $WALLPAPER_EXT ]]; then printf '%s\n' "$n"; fi
    done
    return 0
  fi
  [[ $REPO_URL =~ ^https://github\.com/([^/]+/[^/]+)$ ]] || return 1
  slug=${BASH_REMATCH[1]%.git}
  json=$(fetch_file "https://api.github.com/repos/$slug/contents/$DIR_WALLPAPERS?ref=$DOTFILES_REF" /dev/stdout) || return 1
  { sed -n 's/^ *"name": *"\(.*\)",$/\1/p' <<<"$json" | grep -iE "$WALLPAPER_EXT"; } || true
}

# Copia as imagens da pasta Wallpapers/ do repo para <Imagens|Pictures>/Wallpapers. Só em desktop com interface gráfica.
# Não sobrescreve uma imagem que já existe (pode ser sua, com o mesmo nome).
deploy_wallpapers() {
  if ! has_linux_gui; then
    ((WALLPAPERS_ONLY)) && log "wallpapers só em distro de desktop com interface gráfica; nada feito"
    return 0
  fi
  local dest names n
  dest="$(pictures_dir)/Wallpapers"
  dotfiles_prepare
  if ((DRY_RUN)); then log "baixaria as imagens de $DIR_WALLPAPERS/ do repo para $dest"; return 0; fi
  if ! names=$(wallpaper_names); then
    warn "não consegui listar $DIR_WALLPAPERS/ no repo (sem rede ou limite da API do GitHub?)"; FAILED+=("wallpapers"); return 0
  fi
  [[ -n $names ]] || { warn "nenhuma imagem em $DIR_WALLPAPERS/ no repo"; return 0; }
  run mkdir -p "$dest"
  while IFS= read -r n; do
    if [[ -e $dest/$n ]]; then log "$dest/$n já existe, mantido"; continue; fi
    if dotfile_src "$DIR_WALLPAPERS/$n"; then run cp "$DOT_SRC" "$dest/$n"; log "wallpaper: $dest/$n"; fi
  done <<<"$names"
}

ensure_editor() {
  want_zsh || return 0   # no fish o EDITOR vem do config.fish (deploy_fish_config)
  # Vai no ~/.zshenv (e não no .zshrc) para o .zshrc continuar idêntico ao do repo.
  # Se você preferir manter isso no repo, ponha o export no .zshrc e apague esta função.
  local f
  for f in "$HOME/.zshenv" "$HOME/.zshrc"; do
    if grep -qE '^[[:space:]]*(export[[:space:]]+)?(EDITOR|VISUAL)=' "$f" 2>/dev/null; then
      return 0
    fi
  done
  if ((DRY_RUN)); then log "definiria EDITOR/VISUAL=micro em ~/.zshenv"; return 0; fi
  printf '\n# adicionado por setup.sh\nexport EDITOR=micro\nexport VISUAL=micro\n' >> "$HOME/.zshenv"
  log "EDITOR/VISUAL=micro definido em ~/.zshenv"
}

set_default_shell() {
  # Distros de desktop e proot: o shell do novo usuário e o do root já foram definidos
  # com usermod (o chsh pede PAM/senha e não funciona bem no proot).
  if is_desktop || ((PROOT)); then return 0; fi
  local sh_bin sh_name
  sh_name=$(login_shell)
  sh_bin=$(login_shell_path) || { warn "$sh_name não encontrado, pulando chsh"; return 0; }
  if [[ ${SHELL:-} == "$sh_bin" ]]; then return 0; fi
  if [[ $PM != pkg ]]; then
    # O chsh só aceita shells listados em /etc/shells.
    grep -qxF "$sh_bin" /etc/shells 2>/dev/null || append_line "$sh_bin" /etc/shells
  fi
  if [[ $PM == pkg ]]; then
    run chsh -s "$sh_name" || warn "falhou; rode: chsh -s $sh_name"
  else
    run chsh -s "$sh_bin" || warn "falhou; rode: chsh -s $sh_bin"
  fi
}

termux_font() {
  [[ $PM == pkg ]] || return 0
  local font="$HOME/.termux/font.ttf"
  if [[ -f $font ]]; then return 0; fi   # não sobrescreve fonte já escolhida
  if ((DRY_RUN)); then log "baixaria a fonte MesloLGS NF Regular para $font"; return 0; fi
  mkdir -p "$HOME/.termux"
  if curl -fsSL -o "$font" \
      "https://github.com/romkatv/powerlevel10k-media/raw/master/MesloLGS%20NF%20Regular.ttf"; then
    termux-reload-settings || true
    log "fonte MesloLGS NF instalada no Termux"
  else
    rm -f "$font"
    warn "não consegui baixar a fonte; o powerlevel10k vai mostrar glifos quebrados"
  fi
}

desktop_fonts() {
  has_linux_gui || return 0   # no Termux a fonte é tratada em termux_font; no proot vale a do Termux; no WSL, a do Windows
  local dir="$HOME/.local/share/fonts/MesloLGS-NF"
  local base="https://github.com/romkatv/powerlevel10k-media/raw/master"
  local style file tmp installed=0 failed=0

  if ((DRY_RUN)); then
    for style in "Regular" "Bold" "Italic" "Bold Italic"; do
      file="MesloLGS NF $style.ttf"
      if [[ -s $dir/$file ]]; then continue; fi
      log "baixaria: $file para $dir"
    done
    run fc-cache -f "$HOME/.local/share/fonts"
    return 0
  fi

  mkdir -p "$dir"
  for style in "Regular" "Bold" "Italic" "Bold Italic"; do
    file="MesloLGS NF $style.ttf"
    if [[ -s $dir/$file ]]; then continue; fi   # já instalada
    tmp=$(mktemp)
    if curl -fsSL -o "$tmp" "$base/${file// /%20}"; then
      chmod 644 "$tmp"
      mv "$tmp" "$dir/$file"
      installed=$((installed + 1))
    else
      rm -f "$tmp"
      failed=$((failed + 1))
      warn "não consegui baixar: $file"
    fi
  done
  if ((installed > 0)); then
    log "MesloLGS NF: $installed arquivo(s) novo(s) em $dir"
  elif ((failed == 0)); then
    log "MesloLGS NF já instalada"
  fi

  # Atualiza o cache mesmo quando nada foi baixado agora (ex.: rodada anterior interrompida).
  if command -v fc-cache >/dev/null; then
    fc-cache -f "$HOME/.local/share/fonts" || warn "fc-cache falhou"
    # Sem -q de propósito: com pipefail, o grep -q sai no 1º match, o fc-list leva SIGPIPE (141) e o if dá falso negativo.
    if fc-list | grep -i "MesloLGS NF" >/dev/null; then
      log "fonte reconhecida pelo fontconfig"
    else
      warn "MesloLGS NF não apareceu no fc-list; reinicie a sessão ou rode: fc-cache -f"
    fi
  else
    warn "fc-cache não encontrado (instale o fontconfig); a fonte pode não aparecer até um novo login"
  fi
}

run_user_steps() {
  install_paru
  if want_zsh; then install_zsh_stack; fi
  if want_fish; then install_fish_stack; deploy_fish_config; fi
  deploy_dotfiles
  deploy_kitty
  deploy_wallpapers
  ensure_editor
  set_default_shell
  termux_font
  desktop_fonts
}

print_failed() {
  if ((${#FAILED[@]})); then
    warn "Pacotes que não foram instalados: ${FAILED[*]}"
  fi
  return 0
}

hint_p10k() {
  want_zsh || return 0
  [[ -f $HOME/.p10k.zsh ]] || log "Sem .p10k.zsh no repo: rode 'p10k configure' na primeira abertura."
  return 0
}

# ─── Perguntas (s/N) ──────────────────────────────────────────────────────────
# Pergunta sim/não lendo do terminal (/dev/tty), mesmo com o stdin redirecionado.
# Resposta vazia = padrão ($2: s ou n). Sem terminal, devolve o padrão sem perguntar.
ask_yn() {  # pergunta [s|n]
  local q=$1 def=${2:-n} ans="" hint="[s/N]"
  [[ $def == s ]] && hint="[S/n]"
  { : </dev/tty; } 2>/dev/null || { [[ $def == s ]]; return; }
  printf '%s %s ' "$q" "$hint" >&2
  { read -r ans </dev/tty; } 2>/dev/null || ans=""
  case ${ans,,} in
    s|sim|y|yes)  return 0 ;;
    n|nao|não|no) return 1 ;;
    *)            [[ $def == s ]] ;;
  esac
}

# ─── Escolha do shell ─────────────────────────────────────────────────────────
# Resolve SETUP_SHELL para zsh, fish ou ambos. "ask" pergunta (de /dev/tty); sem terminal, no --dry-run e nos
# modos que não instalam shell (--dotfiles, --wallpapers, --mirrors, --reverter-temas e a fase interna do
# usuário, que recebe a escolha por variável) a resposta é zsh, o comportamento de sempre.
decide_shell() {
  local ans=""
  case ${SETUP_SHELL,,} in
    zsh|fish) SETUP_SHELL=${SETUP_SHELL,,} ;;
    ambos|both|zsh+fish) SETUP_SHELL=ambos ;;
    ask)
      SETUP_SHELL=zsh
      if ((DRY_RUN)); then
        log "perguntaria qual shell instalar (zsh, fish ou ambos); simulando zsh (use --shell=fish ou --shell=ambos para simular os outros)"
      elif ! ((DOTFILES_ONLY || WALLPAPERS_ONLY || MIRRORS_ONLY || REVERT_MC || USER_PHASE)) && { : </dev/tty; } 2>/dev/null; then
        printf 'Qual shell instalar?\n  1) zsh  (oh-my-zsh + powerlevel10k)\n  2) fish (Oh My Fish)\n  3) ambos (o zsh fica como shell de login)\nEscolha [1]: ' >&2
        { read -r ans </dev/tty; } 2>/dev/null || ans=""
        case ${ans,,} in
          2|fish)         SETUP_SHELL=fish ;;
          3|ambos|both)   SETUP_SHELL=ambos ;;
        esac
      fi ;;
    *) die "Shell inválido: $SETUP_SHELL (use --shell=zsh, --shell=fish ou --shell=ambos)" ;;
  esac
  # No proot o .zshrc do root faz o repasse para $NEW_USER e a atualização do sistema: o zsh precisa continuar lá.
  if ((PROOT)) && [[ $SETUP_SHELL == fish ]]; then
    warn "proot: o .zshrc do root (repasse para $NEW_USER e atualização do sistema) precisa do zsh; instalando os dois"
    SETUP_SHELL=ambos
  fi
  ((USER_PHASE)) || log "Shell(s): $SETUP_SHELL (shell de login: $(login_shell))"
}

# ─── Encerrar a sessão no fim ─────────────────────────────────────────────────
# Um "exit" dentro do script só encerraria o próprio script: o shell que o chamou
# continuaria aberto. Por isso a sessão é encerrada mandando SIGHUP para o shell
# interativo que está acima do script (pulando sudo/su/env no meio do caminho).
# Imprime o PID desse shell; retorna 1 se não achar um shell com segurança.
find_parent_shell() {
  local pid=$$ ppid comm args
  while :; do
    ppid=$(awk '/^PPid:/ {print $2}' "/proc/$pid/status" 2>/dev/null) || return 1
    [[ $ppid =~ ^[0-9]+$ ]] && ((ppid > 1)) || return 1
    comm=$(cat "/proc/$ppid/comm" 2>/dev/null) || return 1
    case $comm in
      sudo|su|doas|env|timeout) ;;   # intermediários: continua subindo
      bash|zsh|sh|ash|dash|ksh|fish)   # ash: shell padrão do root no Alpine (busybox)
        args=$(tr '\0' ' ' < "/proc/$ppid/cmdline" 2>/dev/null) || args=""
        # um shell que só está rodando este script (ex.: sh -c "bash setup.sh") não é a sessão
        if [[ -z $SCRIPT_PATH || $args != *"${SCRIPT_PATH##*/}"* ]]; then
          printf '%s\n' "$ppid"; return 0
        fi ;;
      *) return 1 ;;
    esac
    pid=$ppid
  done
}

# $1 = mensagem de aviso, mostrada quando a pessoa NÃO quer encerrar a sessão
# (ou quando não dá para perguntar/encerrar).
finish_session() {
  local msg=$1 target
  if ((NO_EXIT)); then log "$msg"; return 0; fi   # chamado pelo menu.sh: fechar o shell acima fecharia o menu
  if ((DRY_RUN)); then
    log "perguntaria: \"Deseja encerrar a sessão?\" (sim = fecha o shell que chamou o script; não = mostra o aviso final)"
    return 0
  fi
  if ask_yn "Deseja encerrar a sessão? (sim = fecha este shell/terminal)" n; then
    if target=$(find_parent_shell); then
      log "Encerrando a sessão..."
      cleanup
      kill -HUP "$target" 2>/dev/null || true
      exit 0
    fi
    warn "não consegui identificar com segurança o shell que chamou o script; digite 'exit' ou feche o terminal."
  fi
  log "$msg"
}

# ─── Temas Minecraft (só desktop) ─────────────────────────────────────────────
# GRUB: minegrub-world-sel-theme (Lxtharia). Plymouth: minecraft-plymouth-theme (nikp123).
# Mexe no bootloader e no initramfs, por isso só roda se a pessoa aceitar (pergunta no
# começo ou --temas-minecraft). Antes disso tira um snapshot do snapper, se existir, e
# guarda a versão original de cada arquivo alterado em <arquivo>.mc.bak (só na primeira vez).
MC_NEED_MKCONFIG=0
GRUB_OK=0
GRUB_DIR=""; GRUB_CFG=""; GRUB_MKCONFIG=""

decide_minecraft_themes() {
  # WSL: sem bootloader nem tela de boot, não há o que tematizar (e o initramfs nem é usado).
  if ((WSL)); then
    if [[ $MC_THEMES == 1 ]]; then
      warn "WSL: --temas-minecraft ignorado (o Windows inicia o kernel; não existe GRUB nem Plymouth aqui)"
    fi
    MC_THEMES=0
    return 0
  fi
  is_desktop || { MC_THEMES=0; return 0; }
  # Alpine/postmarketOS: initramfs é do mkinitfs (sem hook de plymouth do mkinitcpio, initramfs-tools ou dracut) e o
  # bootloader costuma ser syslinux/GRUB próprio, então o install.sh do tema de Plymouth não tem onde se encaixar.
  if [[ $PM == apk ]]; then
    if [[ $MC_THEMES == 1 ]]; then
      warn "apk: --temas-minecraft ignorado (o Alpine usa mkinitfs, e os temas foram escritos para mkinitcpio, initramfs-tools e dracut)"
    else
      log "apk: temas Minecraft pulados (o Alpine usa mkinitfs, sem os ganchos de mkinitcpio, initramfs-tools ou dracut)"
    fi
    MC_THEMES=0
    return 0
  fi
  case $MC_THEMES in 1|0) return 0 ;; esac
  if ((DRY_RUN)); then
    log "perguntaria: \"Instalar os temas Minecraft (GRUB + Plymouth)?\" (simulando sim)"
    MC_THEMES=1; return 0
  fi
  if ask_yn "Instalar os temas Minecraft (GRUB + Plymouth)? Altera o bootloader e o initramfs." n; then
    MC_THEMES=1
  else
    MC_THEMES=0
  fi
}

mc_backup() {  # arquivo — guarda a versão original uma única vez (arquivo.mc.bak)
  local f=$1
  [[ -e $f && ! -e $f.mc.bak ]] || return 0
  run $SUDO cp -a "$f" "$f.mc.bak"
  # O grub-mkconfig executa tudo que for executável em /etc/grub.d, backup incluído, e isso
  # duplicaria as entradas do menu. O cp -a preserva o modo, então tira a permissão de execução.
  run $SUDO chmod a-x "$f.mc.bak"
}

# Versões antigas deste script deixavam os .mc.bak de /etc/grub.d executáveis (veja acima).
# Corrige os que já existem. Retorna 0 se mudou algo (aí o grub.cfg precisa ser regenerado).
mc_defuse_grub_d_backups() {
  local f fixed=1
  for f in "$GRUB_D_DIR"/*.mc.bak; do
    [[ -f $f && -x $f ]] || continue
    run $SUDO chmod a-x "$f"
    log "GRUB: $f deixou de ser executável (o grub-mkconfig o executaria e duplicaria entradas do menu)"
    fixed=0
  done
  return $fixed
}

mc_clone() {  # url destino
  run git clone --depth 1 --quiet "$1" "$2" && return 0
  warn "não consegui clonar $1"
  return 1
}

mc_snapshot() {
  snapper_ready || return 0
  log "snapper: snapshot antes de mexer no bootloader/initramfs"
  run $SUDO snapper -c root create -d "setup.sh: antes dos temas Minecraft" \
    || warn "o snapshot falhou; seguindo sem ele"
}

# Define CHAVE=VALOR em /etc/default/grub (troca a linha ativa ou acrescenta no fim).
grub_set() {  # chave valor
  local key=$1 val=$2 f=$GRUB_DEFAULT_FILE
  if grep -qxF "$key=$val" "$f" 2>/dev/null; then return 0; fi
  if grep -qE "^$key=" "$f" 2>/dev/null; then
    run $SUDO sed -i -E "s|^$key=.*|$key=$val|" "$f"
  else
    append_line "$key=$val" "$f"
  fi
}

# GRUB só é usado se existir /etc/default/grub, a pasta /boot/grub (ou grub2) e o grub-mkconfig.
# O tema não funciona em Limine/systemd-boot.
mc_detect_grub() {
  local pref
  GRUB_DIR=""; GRUB_CFG=""; GRUB_MKCONFIG=""
  [[ -f $GRUB_DEFAULT_FILE ]] || return 1
  if   [[ -d $BOOT_DIR/grub  ]]; then pref=grub     # Arch, Debian, Ubuntu
  elif [[ -d $BOOT_DIR/grub2 ]]; then pref=grub2    # Fedora
  else return 1; fi
  GRUB_DIR=$BOOT_DIR/$pref
  GRUB_CFG=$GRUB_DIR/grub.cfg
  GRUB_MKCONFIG=$pref-mkconfig
  command -v "$GRUB_MKCONFIG" >/dev/null
}

# Os dois patches opcionais do tema (ícone da entrada UEFI e do submenu "Advanced options").
# As expressões do sed são as do install_theme.sh do tema. Rodar de novo não duplica nada.
# Atualizações do pacote do GRUB podem desfazer isso: rode o script de novo para reaplicar.
mc_patch_grub_icons() {
  local f expr
  f=$GRUB_D_DIR/30_uefi-firmware
  if [[ -f $f ]] && ! grep -q -- '--class uefi' "$f"; then
    mc_backup "$f"
    expr='/--class uefi/!s#(menuentry '\''\$LABEL'\'')(.*)$#\1 --class uefi \2#'
    run $SUDO sed -i -E "$expr" "$f"
    log "GRUB: ícone da entrada UEFI (30_uefi-firmware)"
  fi
  f=$GRUB_D_DIR/10_linux
  if [[ -f $f ]] && ! grep -q -- '--class submenu' "$f"; then
    mc_backup "$f"
    expr='/--class submenu/!s#(gettext_printf "Advanced options for %s" "\$\{OS\}" \| grub_quote\)'\'' )\s*(.*)$#\1 --class submenu \2#'
    run $SUDO sed -i -E "$expr" "$f"
    log "GRUB: ícone do submenu Advanced options (10_linux)"
  fi
}

mc_grub_theme() {  # pasta do clone
  local src=$1 tdir=$GRUB_DIR/themes/minegrub-world-selection
  log "GRUB: instalando o tema minegrub-world-selection em $GRUB_DIR/themes"
  run $SUDO mkdir -p "$GRUB_DIR/themes"
  run $SUDO cp -ru "$src/minegrub-world-selection" "$GRUB_DIR/themes/"
  mc_backup "$GRUB_DEFAULT_FILE"
  grub_set GRUB_TERMINAL_OUTPUT gfxterm
  grub_set GRUB_TIMEOUT_STYLE menu      # o tema só aparece com o menu visível
  grub_set GRUB_THEME "$tdir/theme.txt"
  mc_patch_grub_icons
  MC_NEED_MKCONFIG=1
}

# mkinitcpio (Arch): o hook plymouth vem logo depois de udev (ou systemd).
mc_mkinitcpio_hook() {
  [[ -f $MKINITCPIO_CONF ]] || return 0   # apt usa initramfs-tools e dnf usa dracut: o install.sh do tema cuida deles
  if grep -qE '^[[:space:]]*HOOKS=\(.*\bplymouth\b' "$MKINITCPIO_CONF"; then return 0; fi
  if ! grep -qE '^[[:space:]]*HOOKS=\(.*\b(udev|systemd)\b' "$MKINITCPIO_CONF"; then
    warn "não achei 'udev' nem 'systemd' no HOOKS de $MKINITCPIO_CONF; adicione o hook 'plymouth' à mão, logo depois deles"
    return 0
  fi
  mc_backup "$MKINITCPIO_CONF"
  run $SUDO sed -i -E 's/^([[:space:]]*HOOKS=\(.*\b(udev|systemd)\b)/\1 plymouth/' "$MKINITCPIO_CONF"
  log "mkinitcpio: hook plymouth adicionado ao HOOKS"
  local d
  for d in "$MKINITCPIO_CONF_D"/*.conf; do
    if [[ -f $d ]] && grep -qE '^[[:space:]]*HOOKS=' "$d"; then
      warn "$d também define HOOKS e passa por cima do $MKINITCPIO_CONF; confira se 'plymouth' está lá"
    fi
  done
}

# O Plymouth só aparece com "splash" (e "quiet", para as mensagens do kernel não taparem a tela).
mc_splash_cmdline() {
  local f=$GRUB_DEFAULT_FILE w
  if [[ $PM == dnf ]]; then
    log "Fedora: o 'rhgb quiet' padrão já aciona o Plymouth; linha de comando do kernel mantida"
    return 0
  fi
  if ((! GRUB_OK)); then
    warn "bootloader sem GRUB: adicione 'quiet splash' à linha de comando do kernel no seu bootloader"
    return 0
  fi
  if ! grep -qE '^GRUB_CMDLINE_LINUX_DEFAULT=' "$f"; then
    mc_backup "$f"
    append_line 'GRUB_CMDLINE_LINUX_DEFAULT="quiet splash"' "$f"
    log "GRUB: GRUB_CMDLINE_LINUX_DEFAULT=\"quiet splash\""
    MC_NEED_MKCONFIG=1
    return 0
  fi
  for w in quiet splash; do
    if grep -E '^GRUB_CMDLINE_LINUX_DEFAULT=' "$f" | tail -1 | grep -qE "[\"' ]$w([\"' ]|\$)"; then continue; fi
    mc_backup "$f"
    run $SUDO sed -i -E "s/^(GRUB_CMDLINE_LINUX_DEFAULT=([\"']))(.*)\\2[[:space:]]*\$/\\1\\3 $w\\2/" "$f"
    log "GRUB: '$w' acrescentado a GRUB_CMDLINE_LINUX_DEFAULT"
    MC_NEED_MKCONFIG=1
  done
}

mc_plymouth_theme() {  # pasta do clone
  local src=$1 p shim="" pathenv=() pk=(plymouth imagemagick)
  [[ $PM == dnf || $PM == zypper ]] && pk=(plymouth plymouth-plugin-script ImageMagick)
  for p in "${pk[@]}"; do
    if ! pm_install "$p"; then
      warn "falhou: $p (tema do Plymouth pulado)"
      return 1
    fi
  done
  # Debian/Ubuntu: o plugin de texto fica num pacote à parte, quando existe.
  if [[ $PM == apt ]] && apt-cache show plymouth-label >/dev/null 2>&1; then
    pm_install plymouth-label || warn "não consegui instalar o plymouth-label (só afeta o texto da tela de senha)"
  fi
  # O install.sh do tema exige o comando "magick" (ImageMagick 7); o 6 só tem "convert".
  if ((! DRY_RUN)) && ! command -v magick >/dev/null && command -v convert >/dev/null; then
    shim=$(mktemp -d); CLEANUP_DIRS+=("$shim")
    printf '#!/bin/sh\nexec convert "$@"\n' > "$shim/magick"
    chmod 755 "$shim/magick"
    pathenv=("PATH=$shim:$PATH")
    log "ImageMagick sem 'magick': usando 'convert' no lugar"
  fi
  log "Plymouth: instalando o tema mc"
  if ! run $SUDO env ${pathenv[@]+"${pathenv[@]}"} bash -c 'cd "$1" && exec bash ./install.sh' _ "$src"; then
    warn "o install.sh do tema falhou; Plymouth não foi configurado"
    return 1
  fi
  mc_mkinitcpio_hook
  mc_splash_cmdline
  log "Plymouth: definindo o tema mc e regenerando o initramfs (pode demorar)"
  if [[ $PM == pacman ]] && command -v mkinitcpio >/dev/null; then
    # No Arch o initramfs é refeito direto pelo mkinitcpio (não dependemos do -R do plymouth).
    if ! run $SUDO plymouth-set-default-theme mc || ! run $SUDO mkinitcpio -P; then
      warn "falhou; rode: plymouth-set-default-theme mc && mkinitcpio -P"
      return 1
    fi
  elif ! run $SUDO plymouth-set-default-theme -R mc; then   # apt: update-initramfs; dnf: dracut
    warn "plymouth-set-default-theme falhou; rode: plymouth-set-default-theme -R mc"
    return 1
  fi
}

minecraft_themes() {
  [[ $MC_THEMES == 1 ]] && has_bootloader || return 0
  if ((! DRY_RUN)); then
    command -v git >/dev/null || { warn "git não encontrado; temas Minecraft pulados"; return 1; }
  fi
  local tmp
  log "Temas Minecraft: GRUB (minegrub-world-selection) + Plymouth (mc)"
  GRUB_OK=0
  mc_detect_grub && GRUB_OK=1
  if ((GRUB_OK)) && mc_defuse_grub_d_backups; then MC_NEED_MKCONFIG=1; fi
  mc_snapshot
  tmp=$(mktemp -d); CLEANUP_DIRS+=("$tmp")

  if ((GRUB_OK)); then
    if mc_clone "$MC_GRUB_REPO" "$tmp/grub"; then mc_grub_theme "$tmp/grub"; fi
  else
    warn "GRUB não detectado (precisa de $GRUB_DEFAULT_FILE, $BOOT_DIR/grub ou grub2 e grub-mkconfig); tema do GRUB pulado. Ele não funciona em Limine/systemd-boot."
  fi

  if mc_clone "$MC_PLYMOUTH_REPO" "$tmp/plymouth"; then
    mc_plymouth_theme "$tmp/plymouth" || warn "o tema do Plymouth não foi concluído"
  fi

  if ((MC_NEED_MKCONFIG)); then
    log "GRUB: regenerando $GRUB_CFG"
    run $SUDO "$GRUB_MKCONFIG" -o "$GRUB_CFG" \
      || warn "falhou; rode: $GRUB_MKCONFIG -o $GRUB_CFG"
  fi
  cleanup
  log "Temas Minecraft concluídos. Para reverter, rode: bash setup.sh --reverter-temas"
}

# ─── Reverter os temas Minecraft (--reverter-temas) ───────────────────────────
# Só mexe no que os arquivos <arquivo>.mc.bak indicam que o script alterou:
#   - /etc/default/grub volta para a cópia original (.mc.bak);
#   - 30_uefi-firmware, 10_linux e mkinitcpio.conf têm só o trecho do tema removido (não voltam
#     para a cópia velha, para não desfazer uma atualização do pacote que veio depois);
#   - o tema do GRUB e os arquivos do tema do Plymouth são apagados e o tema padrão do Plymouth é resetado.
# No fim regenera o GRUB e o initramfs. Os pacotes plymouth e imagemagick continuam instalados.
mc_unpatch() {  # arquivo expressão-sed descrição — desfaz um patch do tema (só se houver .mc.bak)
  local f=$1 expr=$2 what=$3
  [[ -e $f.mc.bak ]] || return 1
  run $SUDO sed -i -E "$expr" "$f"
  run $SUDO rm -f "$f.mc.bak"
  log "revertido: $what ($f)"
}

revert_minecraft_themes() {
  local f d need_mkconfig=0 need_initramfs=0 found=0 current
  mc_detect_grub || true   # só para saber GRUB_DIR/GRUB_MKCONFIG; a falta do GRUB não impede o resto

  # O que existe para desfazer?
  for f in "$GRUB_DEFAULT_FILE" "$GRUB_D_DIR/30_uefi-firmware" "$GRUB_D_DIR/10_linux" "$MKINITCPIO_CONF"; do
    [[ -e $f.mc.bak ]] && found=1
  done
  for d in "$BOOT_DIR/grub/themes/minegrub-world-selection" "$BOOT_DIR/grub2/themes/minegrub-world-selection" \
           "$PLYMOUTH_THEMES_DIR/mc"; do
    [[ -d $d ]] && found=1
  done
  if ((! found)); then
    log "Nenhum vestígio dos temas Minecraft encontrado (sem .mc.bak nem pastas dos temas); nada a reverter."
    return 0
  fi

  log "Vai desfazer os temas Minecraft: restaura $GRUB_DEFAULT_FILE a partir de .mc.bak (edições feitas nele depois"
  log "da instalação dos temas voltam ao que era), remove os patches do GRUB/mkinitcpio, apaga os temas e regenera GRUB e initramfs."
  if ((! DRY_RUN)) && ! ask_yn "Reverter os temas Minecraft agora?" n; then
    log "Nada foi alterado."
    return 0
  fi
  mc_snapshot

  # 1. GRUB: arquivo de configuração original
  if [[ -e $GRUB_DEFAULT_FILE.mc.bak ]]; then
    run $SUDO cp -a "$GRUB_DEFAULT_FILE.mc.bak" "$GRUB_DEFAULT_FILE"
    run $SUDO rm -f "$GRUB_DEFAULT_FILE.mc.bak"
    log "revertido: $GRUB_DEFAULT_FILE"
    need_mkconfig=1
  fi
  # 2. GRUB: patches de ícone (o inverso exato do que o mc_patch_grub_icons faz)
  mc_unpatch "$GRUB_D_DIR/30_uefi-firmware" "s/(menuentry '\\\$LABEL') --class uefi /\\1/" "ícone da entrada UEFI" \
    && need_mkconfig=1
  mc_unpatch "$GRUB_D_DIR/10_linux" "s/ --class submenu //" "ícone do submenu Advanced options" \
    && need_mkconfig=1
  # 3. GRUB: o tema em si
  for d in "$BOOT_DIR/grub/themes/minegrub-world-selection" "$BOOT_DIR/grub2/themes/minegrub-world-selection"; do
    if [[ -d $d ]]; then
      run $SUDO rm -rf "$d"
      log "removido: $d"
      need_mkconfig=1
    fi
  done

  # 4. Plymouth: volta ao tema padrão antes de apagar o tema mc
  if command -v plymouth-set-default-theme >/dev/null; then
    current=$(plymouth-set-default-theme 2>/dev/null || true)
    if [[ $current == mc ]] || ((DRY_RUN)); then
      run $SUDO plymouth-set-default-theme --reset || warn "não consegui resetar o tema do Plymouth; rode: plymouth-set-default-theme --reset"
      need_initramfs=1
    fi
  fi
  # 5. mkinitcpio: tira o hook plymouth que o script colocou
  mc_unpatch "$MKINITCPIO_CONF" 's/^([[:space:]]*HOOKS=\(.*) plymouth\b/\1/' "hook plymouth do HOOKS" \
    && need_initramfs=1
  # 6. Plymouth: arquivos do tema, da fonte e dos hooks do initramfs
  for f in "$PLYMOUTH_THEMES_DIR/mc" "$MC_FONT_FILE" "$MC_FONTCONF_FILE" \
           "$DRACUT_CONF_D/99-minecraft-plymouth.conf" "$MKINITCPIO_CONF_D/99-minecraft-plymouth.conf" \
           "$INITRAMFS_HOOKS_DIR/minecraft-font-hook"; do
    if [[ -e $f ]]; then
      run $SUDO rm -rf "$f"
      log "removido: $f"
      need_initramfs=1
    fi
  done

  # 7. Regenerar
  if ((need_initramfs)); then
    log "Regenerando o initramfs (pode demorar)"
    if   [[ $PM == pacman ]] && command -v mkinitcpio >/dev/null; then run $SUDO mkinitcpio -P || warn "falhou; rode: mkinitcpio -P"
    elif [[ $PM == apt ]];    then run $SUDO update-initramfs -u -k all || warn "falhou; rode: update-initramfs -u -k all"
    elif [[ $PM == dnf || $PM == zypper ]]; then run $SUDO dracut -f --regenerate-all || warn "falhou; rode: dracut -f --regenerate-all"
    else warn "regenere o initramfs à mão"; fi
  fi
  if ((need_mkconfig)); then
    if [[ -n $GRUB_MKCONFIG ]] && command -v "$GRUB_MKCONFIG" >/dev/null; then
      log "GRUB: regenerando $GRUB_CFG"
      run $SUDO "$GRUB_MKCONFIG" -o "$GRUB_CFG" || warn "falhou; rode: $GRUB_MKCONFIG -o $GRUB_CFG"
    else
      warn "grub-mkconfig não encontrado; regenere o grub.cfg à mão"
    fi
  fi
  log "Temas Minecraft revertidos."
}

# ─── Gentoo (emerge) ──────────────────────────────────────────────────────────
# O script não roda o emerge (USE flags, keywords e world são decisão sua): lista os atoms e aplica só a parte
# do usuário (oh-my-zsh, powerlevel10k, plugins, dotfiles, wallpapers, fontes). Sem criar usuário, locale, sudo nem bootloader.
# shortcut: não confere se o atom existe na sua árvore nem se já está instalado; rode "emerge -pv" na lista para ver.
gentoo_phase() {
  ((MIRRORS_ONLY || REVERT_MC)) && die "--mirrors e --reverter-temas não se aplicam ao Gentoo."
  [[ $EUID -ne 0 ]] || ((DRY_RUN)) || die "No Gentoo rode como usuário normal: o script só lista os pacotes e aplica o setup no seu HOME."
  local p t atoms=() missing=()
  local -a list
  mapfile -t list < <(shell_packages)
  has_linux_gui && list+=("${DESKTOP_PACKAGES[@]}")
  for p in "${list[@]}"; do
    if [[ -n ${GENTOO_ATOM[$p]:-} ]]; then atoms+=("${GENTOO_ATOM[$p]}")
    else warn "sem atom do Gentoo para '$p' (acrescente em GENTOO_ATOM)"; fi
  done
  log "Gentoo: o script não roda o emerge. Instale como root:"
  printf '\n  emerge -avn %s\n\n' "${atoms[*]}"
  for t in git curl; do command -v "$t" >/dev/null 2>&1 || missing+=("$t"); done
  if ((${#missing[@]} && ! DRY_RUN)); then
    warn "falta ${missing[*]}: instale os pacotes acima e rode o script de novo (nada foi aplicado)"
    return 0
  fi
  run_user_steps
  echo
  print_failed
  ((DRY_RUN)) && log "Simulação concluída: nada foi alterado."
  hint_p10k
  finish_session "Pronto. Se o $(login_shell) ainda não for o seu shell: chsh -s \$(command -v $(login_shell)). Depois abra um novo terminal."
}

# ─── Execução ─────────────────────────────────────────────────────────────────
main() {
  parse_args "$@"
  ((DRY_RUN)) && log "MODO SIMULAÇÃO: nada será alterado no sistema"

  [[ $NEW_USER =~ ^[a-z_][a-z0-9_-]*$ ]] || die "Nome de usuário inválido: $NEW_USER"

  detect_env
  detect_pm
  if [[ $PM == apk ]]; then   # gerenciador, init e libc são coisas diferentes: veja apk_support_check
    detect_libc
    detect_init
    apk_support_check
  fi
  detect_wsl
  if ((WSL)); then
    log "WSL detectado ($WSL_WHY): sem bootloader próprio, então GRUB, Plymouth e initramfs (temas Minecraft) serão pulados"
  fi

  if ((REVERT_MC)) && ! is_desktop; then die "--reverter-temas só vale para distros de desktop (os temas não são instalados no Termux nem no proot)."; fi

  decide_shell   # zsh, fish ou ambos: pergunta já no começo (antes de pedir sudo), para você não precisar ficar olhando o resto

  # --dotfiles: só copia os dotfiles e o kitty.conf para o HOME de quem roda. Sem pacotes, usuário nem sudo:
  # supõe zsh, oh-my-zsh e powerlevel10k já instalados (o setup completo faz isso).
  # --wallpapers: só copia os wallpapers para Imagens/Pictures de quem roda (sozinho, ou junto com --dotfiles).
  if ((DOTFILES_ONLY || WALLPAPERS_ONLY)); then
    if [[ $EUID -eq 0 ]] && ((! PROOT && ! DRY_RUN)); then die "--dotfiles e --wallpapers aplicam no HOME de quem roda: rode como usuário normal (no proot, pode ser root)."; fi
    if ((DOTFILES_ONLY)); then
      deploy_dotfiles; deploy_kitty
      if want_fish; then deploy_fish_config; fi
    fi
    if ((WALLPAPERS_ONLY)); then deploy_wallpapers; fi
    echo
    print_failed
    ((DRY_RUN)) && log "Simulação concluída: nada foi alterado."
    if ((DOTFILES_ONLY)); then hint_p10k; fi
    return 0
  fi

  if [[ $PM == emerge ]]; then gentoo_phase; return 0; fi

  # Fase 2 (interna): chamada pelo próprio script, já como o novo usuário (desktop ou proot).
  if ((USER_PHASE)); then
    [[ $EUID -ne 0 ]] || die "A fase do usuário não pode rodar como root."
    run_user_steps
    hint_p10k
    return 0
  fi

  # Termux: usuário único, sem criar conta.
  if [[ $PM == pkg ]]; then
    [[ $EUID -ne 0 ]] || die "Rode como usuário normal no Termux; root não é aceito."
    termux_mirror            # antes de tudo: mirror mais rápido, para o upgrade já baixar dele
    if ((MIRRORS_ONLY)); then return 0; fi
    termux_upgrade          # pkg update + pkg upgrade
    termux_repos             # x11-repo, root-repo, tur-repo
    install_packages
    termux_extra_packages    # termux-services, proot-distro
    termux_proot_distro      # aarch64: Arch Linux ARM (rootfs oficial, assinatura verificada); x86_64: Arch (imagem oficial)
    run_user_steps
    echo
    print_failed
    hint_p10k
    finish_session "Pronto. Abra um novo terminal ou rode: exec $(login_shell)"
    return 0
  fi

  # Proot (qualquer distro): roda como root, cria o NEW_USER sem sudo e aplica o setup nos dois.
  if ((PROOT)); then
    if ((! DRY_RUN)); then
      [[ $EUID -eq 0 ]] || die "No proot, rode como root (ex.: proot-distro login <distro>); o script cria o usuário $NEW_USER."
      [[ -f $SCRIPT_PATH ]] || die "Salve o script em disco e rode: bash setup.sh"
    fi
    if ((MIRRORS_ONLY)); then mirrors_only; return 0; fi
    proot_phase
    echo
    print_failed
    ((DRY_RUN)) && log "Simulação concluída: nada foi alterado."
    finish_session "Pronto. Abra um novo shell do root (ele pergunta se quer atualizar e entra como $NEW_USER) ou rode: su - $NEW_USER"
    return 0
  fi

  # Distros de desktop, fase 1: precisa de root.
  if [[ $EUID -ne 0 ]]; then
    if ((DRY_RUN)); then
      log "reexecutaria com $ELEVATE; simulando como root"
      SUDO=""
    else
      [[ -f $SCRIPT_PATH ]] || die "Salve o script em disco e rode: bash setup.sh"
      log "Reexecutando com $ELEVATE"
      exec "$ELEVATE" env "REPO_URL=$REPO_URL" "DOTFILES_REF=$DOTFILES_REF" "DOTFILES_CLONE=$DOTFILES_CLONE" "NEW_USER=$NEW_USER" "MC_THEMES=$MC_THEMES" "SKIP_PACMAN_REPOS=$SKIP_PACMAN_REPOS" "SKIP_MIRRORS=$SKIP_MIRRORS" "FORCE_MIRRORS=$FORCE_MIRRORS" "CACHYOS_REPO=$CACHYOS_REPO" "CACHYOS_SEM_SNAPSHOT=$CACHYOS_SEM_SNAPSHOT" "CACHYOS_KERNEL=$CACHYOS_KERNEL" "CACHYOS_KERNEL_VARIANT=$CACHYOS_KERNEL_VARIANT" "PACMAN_MIRRORLIST_INCLUDE=$PACMAN_MIRRORLIST_INCLUDE" "FORCE_APK=$FORCE_APK" "SKIP_APK_REPOS=$SKIP_APK_REPOS" "FORCE_LIBC=${FORCE_LIBC:-}" "FORCE_INIT=${FORCE_INIT:-}" "WSL_DISTRO_NAME=${WSL_DISTRO_NAME:-}" "SKIP_LOCALES=${SKIP_LOCALES:-0}" "WSL_INSTALL_GUI=${WSL_INSTALL_GUI:-0}" "WSL_SET_DEFAULT_USER=$WSL_SET_DEFAULT_USER" "SETUP_SHELL=$SETUP_SHELL" "FISH_OMF_THEME=$FISH_OMF_THEME" "FISH_OMF_PLUGINS=$FISH_OMF_PLUGINS" "OMF_INSTALL_URL=$OMF_INSTALL_URL" bash "$SCRIPT_PATH" "$@"
    fi
  fi
  if ((! DRY_RUN)); then
    [[ -f $SCRIPT_PATH ]] || die "Salve o script em disco e rode: bash setup.sh"
  fi

  if ((MIRRORS_ONLY)); then mirrors_only; return 0; fi

  if ((REVERT_MC)); then
    revert_minecraft_themes
    ((DRY_RUN)) && log "Simulação concluída: nada foi alterado."
    return 0
  fi

  decide_minecraft_themes   # pergunta já no começo, para você não precisar ficar olhando o resto
  system_phase

  echo
  print_failed
  ((DRY_RUN)) && log "Simulação concluída: nada foi alterado."
  wsl_restart_hint
  wsl_font_hint
  finish_session "Pronto. Entre como $NEW_USER (faça login ou rode: su - $NEW_USER)."
}

main "$@"
