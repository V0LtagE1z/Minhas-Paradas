# Só Quero Facilitar Ae

### Pumba Lá Pumba

Meus dotfiles de terminal em um script que monta tudo em uma máquina nova, seja uma distro Linux ou o Termux.

### Uso rápido
```
curl -fsSL https://raw.githubusercontent.com/V0LtagE1z/Minhas-Paradas/main/menu.sh | bash
```
### Uso rápido para outras branches
```
curl -fsSL https://raw.githubusercontent.com/V0LtagE1z/Minhas-Paradas/<branch>/menu.sh | MENU_REF=<branch> bash
```

## Conteúdo

| Caminho | Para que serve |
| ------- | -------------- |
| `setup.sh` | O script principal: cria o usuário `gustavo`, instala pacotes, locales, o shell que você escolher (zsh com oh-my-zsh e powerlevel10k, fish com Oh My Fish, ou os dois; veja "Shell: zsh, fish ou ambos"), Kitty e fontes, aplica os dotfiles e copia os wallpapers. Funciona em distros de desktop, WSL, proot e Termux (veja "Gerenciadores e ambientes") |
| `mirrors.sh` | Ranqueia os mirrors de novo, quando você quiser, sem refazer o resto. É só um atalho para `bash setup.sh --mirrors` (veja "Ranquear os mirrors de novo") |
| `menu.sh` | Menu em tela cheia (TUI) com um menu pai (**Instalação e configuração** e **Backup**): detecta o sistema, mostra só o que funciona nele (ou tudo, com o que não funciona em vermelho fraco), tem submenus de opções (simular, repos, driver...) para o setup, a NVIDIA e a tela **Gerenciadores de janela** (OXWM, Caelestia e MangoWC), pede "Tem certeza", executa o script e volta ao menu; também reinicia, desliga (não no Termux nem no proot) e fecha o terminal; roda também sem clonar, por `curl ... \| bash`, baixando só o script do item escolhido (veja "Menu") |
| `backup-disco.sh` | Limpa o sistema, faz o backup bit a bit de um disco inteiro (`ddrescue` + `zstd`, no live boot) e restaura. Interativo, escolhe os discos por número com modelo e serial; é o passo a passo do guia de backup de SSD (veja "Backup de discos") |
| `criar-tags.sh` | Cria as tags git `vX.Y.Z` que faltam, lendo o `CHANGELOG.md` (a tag vai no commit de merge do PR citado em cada versão). Com `--enviar`, também dá o `git push origin --tags` (veja "Versões e tags") |
| `tests/criar-tags.test.sh` | Teste do `criar-tags.sh` num repo git temporário com merges falsos e um CHANGELOG de mentira: a tag certa de cada versão (o PR #5 não cai no #50), commit citado, PR ainda não mesclado, `--dry-run`, segunda execução, `--enviar` para um remoto local e clone raso; não usa a rede nem mexe no repo de verdade |
| `tests/backup-disco.test.sh` | Teste do `backup-disco.sh` com `lsblk`, `findmnt`, `ddrescue`, `zstd`, `dd` e `snapper` de mentira que só registram as chamadas: confere a ordem do guia, as travas (disco montado ou com swap, FAT32, log antigo, setores ruins, destino menor, caminho digitado, ids do snapper) e o `--dry-run`; não toca em nenhum disco |
| `tests/termux-backup.test.sh` | Teste do `Backup_Termux.sh` e do `Backup-Restore.sh` com `tar` e `zstd` de verdade (e `pv`, se houver) numa árvore de Termux de mentira num diretório temporário: o que entra e o que fica de fora, `.partial` nunca fica, arquitetura, arquivo truncado, escolha do backup, confirmação e `--dry-run`; nada fora do diretório temporário é lido ou escrito |
| `tests/menu.test.sh` | Teste do `menu.sh` com scripts de mentira, teclas lidas de um arquivo e um `curl` de mentira (rota sem clone); confere também que a caixa fica centrada; não altera o sistema |
| `tests/mango.test.sh` | Teste do `mango-setup.sh` com `pacman`, `paru`, `dnf`, `rpm` e `sudo` de mentira num `HOME` temporário (Arch e derivada, Fedora com e sem o Terra, Gentoo sem rodar o `emerge`, distro sem pacote, `--sem-sistema`, `--dry-run`, backup do config, aviso do wallpaper); não instala nada |
| `tests/caelestia.test.sh` | Teste do `caelestia-setup.sh` com `pacman`, `paru` e `caelestia` de mentira num `HOME` temporário (ordem das chamadas, backup, `--so-atalhos`, erros) e dos dois `.lua`, carregados com o `lupa` (Python) contra uma API `hl` de mentira; não instala nada |
| `tests/alarm-rootfs.test.sh` | Teste da instalação do Arch no `proot-distro` (Termux) com um GnuPG de verdade e chaves de teste: só instala o rootfs do Arch Linux ARM com assinatura válida da chave fixada; recusa arquivo adulterado, assinatura de outra chave, chave expirada, `.sig` ausente e keyserver fora do ar; confere também x86_64, arquitetura sem suporte, `--dry-run` e a limpeza do download. O keyserver, o `curl` e o `proot-distro` são de mentira; não usa a rede |
| `tests/dotfiles.test.sh` | Teste do `setup.sh --dotfiles` e `--wallpapers` com um `curl` de mentira que serve os arquivos desta pasta: confere as URLs, o que é baixado, o backup `.bak`, a pasta dos wallpapers (Imagens ou Pictures) e os erros; roda num `HOME` temporário |
| `tests/gentoo.test.sh` | Teste do suporte ao Gentoo no `setup.sh`, com um `emerge` de mentira e um `PATH` sem `apt-get`, `dnf`, `zypper`, `pacman`, `apk`, `git` e `curl`: a lista de atoms do `--dry-run`, o aviso e o HOME intacto quando falta `git`/`curl`, a recusa de rodar como root e de `--mirrors`/`--reverter-temas`, e a mensagem antiga sem `emerge`; não instala nada |
| `tests/shells.test.sh` | Teste da escolha de shell no `setup.sh`, em `--dry-run` com um `apt-get` e um `emerge` de mentira: só zsh (o padrão, sem mudança), só fish (pacotes, `useradd`, shell do root, Oh My Fish, tema e plugins, dotfiles do zsh pulados), ambos (o zsh fica como shell de login), valor inválido, o proot que promove fish a ambos e a lista de atoms do Gentoo; mais uma execução real e offline de `--dotfiles --shell=fish` que aplica o `config.fish` do repo (um repo git local faz o papel do GitHub), guarda o antigo em `.bak`, não repete o backup na segunda rodada e abre o fish com o arquivo (como `nobody`, via `setpriv`, se o teste roda como root); não usa a rede |
| `tests/oxwm-zig.test.sh` | Teste do `oxwm-setup.sh`: `--dry-run` em cada família de distro e arquitetura (URL e SHA-256 do tarball, commit fixado do OXWM, aviso de atualização antes de qualquer instalação, ordem dos passos, nada de AUR) e execução de verdade com `curl`, `sudo`, `git` e `pacman` de mentira numa pasta temporária (`OXWM_PREFIX`; o `git` de mentira também responde ao `ls-remote`): instala o Zig, compila com o caminho completo mesmo com outro `zig` no `PATH`, não baixa de novo e aborta com SHA-256 errado; não usa a rede nem escreve fora da pasta temporária |
| `tests/nvidia.test.sh` | Teste do `nvidia.sh` carregado com `source` e os ganchos `NVSH_*` numa pasta temporária: mesclagem dos parâmetros do kernel, edição do GRUB e do Limine em `--dry-run`, a recusa do `--proprietary` no Arch, a mensagem de cancelamento, o shebang/bit de execução e a leitura de um `/boot` 700 (com `sudo` de mentira); não instala nada e não lê o `/boot` de verdade |
| `nvidia.sh` | Detecta a GPU NVIDIA e instala o driver (open ou legado 580xx; proprietário só fora do Arch), com modeset, initramfs e PRIME. É independente do `setup.sh` (veja "nvidia.sh") |
| `caelestia-setup.sh` | Instala o Caelestia (shell + Hyprland) com o instalador oficial e aplica a sua config, copiando `.config/caelestia/` (`hypr-vars.lua`, `hypr-user.lua` e `shell.json`; veja "Caelestia") |
| `mango-setup.sh` | Instala o MangoWC (compositor Wayland; pacote `mangowm`) no Arch (AUR), no Fedora (repositório Terra) e, no Gentoo, só lista os passos; instala as ferramentas que o config usa e aplica o `.config/mango/config.conf` (veja "MangoWC") |
| `oxwm-setup.sh` | Compila o OXWM (gerenciador de janelas X11) com o Zig 0.16.0 do tarball oficial e instala a configuração dele, migrada do Caelestia/Hyprland; lê o `.config/oxwm/config.lua` (veja "OXWM") |
| `.config/` | Configs no formato do `~/.config`: `kitty/` (terminal Kitty e temas claro/escuro, só distros de desktop), `oxwm/` (`config.lua` do OXWM), `caelestia/` (a sua config do Caelestia, usada pelo `caelestia-setup.sh`) e `mango/` (`config.conf` do MangoWC, usado pelo `mango-setup.sh`) |
| `Distro Normal/` | Dotfiles para distros Linux de desktop |
| `Distro Proot/` | Dotfiles para distros rodando em proot (proot-distro) |
| `Termux/` | Dotfiles do Termux e os scripts de backup e restauração (veja "Backup do Termux") |
| `Wallpapers/` | `Lua E Terra.jpg`, papel de parede 1920 x 1280. O `setup.sh` copia a pasta inteira (só imagens) para `Imagens/Wallpapers` ou `Pictures/Wallpapers` (veja "Wallpapers"); o `config.lua` do OXWM procura em `~/Pictures/Wallpapers/` e depois em `~/Imagens/Wallpapers/` |

Arquivos de cada pasta:

| Arquivo | Onde existe | O que é |
| ------- | ----------- | ------- |
| `.zshrc` | `Distro Normal/`, `Distro Proot/`, `Termux/` | Configuração do zsh: `fastfetch` ao abrir, oh-my-zsh (plugins `git`, `zsh-autosuggestions`, `fast-syntax-highlighting`, `zsh-history-substring-search`, `fzf`, `history`, `dirhistory`), `zoxide` no lugar do `cd`, `LANG=pt_BR.UTF-8` e `LC_MESSAGES=en_US.UTF-8`. Autosugestão aceita com Ctrl+Espaço ou Ctrl+F, e as setas ↑↓ buscam no histórico pelo trecho digitado. No proot, quando o root abre um shell, ele pergunta se quer atualizar o sistema e repassa a sessão para o `gustavo` |
| `config.fish` | `Distro Normal/` | Porte do `.zshrc` para o fish (veja "Shell: zsh, fish ou ambos"): `fastfetch` ao abrir, saudação do fish desligada, `LANG`/`LC_MESSAGES`, `EDITOR`/`VISUAL=micro`, `zoxide` no lugar do `cd`, autosugestão em cinza aceita com Ctrl+Espaço, `fzf` |
| `.p10k.zsh` | `Distro Normal/`, `Distro Proot/`, `Termux/` | Configuração do prompt powerlevel10k |
| `.p10k-ascii.zsh` | `Distro Normal/` | Versão só ASCII do prompt, usada quando `TERM=linux` (console sem fontes especiais) |
| `.zsh_history` | `Termux/` | Histórico de comandos do Termux guardado no repo. O `setup.sh` **não** o aplica (só copia `.zshrc` e `.p10k.zsh`) |
| `Backup_Termux.sh`, `Backup-Restore.sh` | `Termux/` | Backup e restauração do `home` e do `usr` do Termux, em bash; ligados ao menu (tela Backup). Veja "Backup do Termux" |
| `kitty.conf` | `.config/kitty/` | Fonte (MesloLGS NF), opacidade 0.85 e tamanho da janela do Kitty. É o único arquivo do Kitty que o `setup.sh` copia |
| `dark-theme.auto.conf`, `no-preference-theme.auto.conf` | `.config/kitty/` | Cores do Kitty para o tema escuro do sistema e para quando não há preferência. O Kitty (0.38 ou mais novo) carrega arquivos com esses nomes sozinho, mas o `setup.sh` **não** os copia: ponha em `~/.config/kitty/` à mão |

## Como usar

### Uso rápido

Em uma máquina nova, clone e rode o setup:

```
git clone https://github.com/V0LtagE1z/Minhas-Paradas.git
cd Minhas-Paradas
bash setup.sh
```

Ou, sem clonar nada, abra o menu e escolha o que rodar (ele baixa só o script do item escolhido):

```
curl -fsSL https://raw.githubusercontent.com/V0LtagE1z/Minhas-Paradas/main/menu.sh | bash
```

Para já escolher o shell, passe `--zsh`, `--fish` ou `--ambos` ao menu (veja "Menu"):

```
curl -fsSL https://raw.githubusercontent.com/V0LtagE1z/Minhas-Paradas/main/menu.sh | bash -s -- --fish
```

Já com o repo clonado, `bash menu.sh` abre o mesmo menu. Como rodar o `setup.sh` depende do ambiente:

| Ambiente | Como rodar | O que acontece |
| -------- | ---------- | -------------- |
| Distro de desktop | Como root (`su -`) ou como usuário com `sudo` | Cria o usuário `gustavo` e aplica todo o setup nele; o root também passa a usar zsh (veja abaixo) |
| Termux | Como usuário normal | Aplica o setup direto no seu usuário |
| Alpine / postmarketOS (`apk`) | `sh setup.sh`, como root ou com `doas`/`sudo` (o bash é instalado sozinho) | Igual às distros de desktop, com as diferenças da seção "Alpine e postmarketOS" |
| WSL | Como root ou com `sudo`, dentro da distro (o script detecta o ambiente) | Igual às distros de desktop, sem bootloader, temas, Kitty e fonte, e com login automático no `gustavo` (veja a seção do WSL) |
| Distro em proot (qualquer uma) | Como root (o script detecta o ambiente) | Cria o usuário `gustavo` com `sudo` (se o proot permitir; o script testa) e aplica o setup nele e no root (veja abaixo) |

### Opções adicionais

Só se precisar:

```
bash setup.sh --dry-run                # mostra o que seria feito, sem alterar nada
bash setup.sh --dotfiles               # só atualiza os dotfiles (veja "Só os dotfiles")
bash setup.sh --wallpapers             # só copia os wallpapers para Imagens/Pictures (veja "Wallpapers")
bash setup.sh --mirrors                # só ranqueia os mirrors de novo (veja "Ranquear os mirrors de novo")
bash setup.sh --clonar-repo            # pega os dotfiles clonando o repo em ~/Minhas-Paradas
bash setup.sh --help                   # lista todas as opções (veja "Opções e variáveis")
```

- **O `setup.sh` precisa estar salvo em arquivo.** Rodar o `setup.sh` por `curl ... | bash` não funciona nas distros, porque a segunda fase reexecuta o próprio arquivo. Quem roda sem clonar é o `menu.sh`: ele baixa o `setup.sh` para uma pasta temporária e chama-o de lá (veja "Rodar sem clonar").
- **Fixar uma versão** (um commit ou tag no lugar da `main`) no menu sem clone: veja "Rodar sem clonar".
- Os dotfiles não exigem clonar o repo: o `setup.sh` baixa só os arquivos de que precisa (veja "O que o script faz", etapa 6).

## Gerenciadores e ambientes

| Gerenciador | Distros | Observações |
| ----------- | ------- | ----------- |
| `pkg` | Termux | Sem usuário novo; root é recusado de propósito |
| `apt` | Debian, Ubuntu e derivadas | O `fastfetch` não existe no Debian 12 nem no Ubuntu 22.04. Sem ranking de mirrors (veja "Antes de tudo") |
| `dnf` | Fedora | Locales via `glibc-langpack-en` e `glibc-langpack-pt`. `max_parallel_downloads=10` no `dnf.conf` (veja "Antes de tudo") |
| `zypper` | openSUSE (Tumbleweed testado) | O `micro` se chama `micro-editor` lá (o script troca o nome). Os códigos de saída 102, 103 e 106 do `zypper` (reinício recomendado, repositório ignorado) contam como sucesso; o 104 (pacote não encontrado) é falha. Locales via `glibc-locale` |
| `pacman` | Arch, CachyOS, EndeavourOS e derivadas, Arch Linux ARM | `paru` instalado pelo script; mirrors, `pacman.conf` e repositórios do CachyOS (veja "O que o script faz") |
| `apk` | Alpine e postmarketOS (musl) | Veja "Alpine e postmarketOS (apk)" |
| `emerge` | Gentoo | O script **não instala pacotes**: imprime o comando `emerge -avn ...` com os atoms e aplica só a parte do usuário. Veja "Gentoo (emerge)" |

Os ambientes que mudam o comportamento do script são o Termux, o proot (qualquer distro), o WSL e a distro de desktop comum, descritos nas seções abaixo.

### Opções e variáveis

Opções de linha de comando (`bash setup.sh --help` lista todas):

| Opção | O que faz |
| ----- | --------- |
| `--dry-run`, `-n` | Mostra o que seria feito sem alterar nada |
| `--dotfiles` | Só aplica os dotfiles (`.zshrc`, `.p10k.zsh`, `kitty.conf`) no `HOME` de quem roda, com backup `.bak`; sem pacotes, sem usuário (veja "Só os dotfiles") |
| `--wallpapers` | Só copia a pasta `Wallpapers/` do repo para `Imagens/Wallpapers` ou `Pictures/Wallpapers` do `HOME` de quem roda; não sobrescreve (veja "Wallpapers") |
| `--clonar-repo` | Pega os dotfiles clonando o repo em `REPO_DIR`, em vez de baixar só os arquivos necessários |
| `--shell=zsh\|fish\|ambos` | Qual shell instalar (veja "Shell: zsh, fish ou ambos"); sem a opção o script pergunta no começo, e sem terminal fica o zsh |
| `--temas-minecraft` / `--sem-temas-minecraft` | Instala os temas Minecraft sem perguntar / não instala e não pergunta |
| `--reverter-temas` | Desfaz os temas Minecraft e sai |
| `--mirrors` | Só ranqueia os mirrors de novo (como `FORCE_MIRRORS=1`) e sai; é o que o `mirrors.sh` chama |
| `--cachyos-repo` / `--sem-cachyos-repo` | Força / desliga os repositórios do CachyOS |
| `--kernel-cachyos` / `--sem-kernel-cachyos` | Fedora: instala o kernel do CachyOS (COPR) sem perguntar / não instala e não pergunta |
| `--help`, `-h` | Mostra a ajuda |

Variáveis de ambiente (valor padrão em negrito, quando existe):

| Variável | Para que serve |
| -------- | -------------- |
| `NEW_USER` (**gustavo**) | Nome do usuário criado |
| `REPO_URL` | Repositório dos dotfiles (**`https://github.com/V0LtagE1z/Minhas-Paradas.git`**); os arquivos são baixados de `raw.githubusercontent.com` com base nele, então só vale para repositórios do GitHub (outro host cai no clone) |
| `DOTFILES_REF` (**main**) | Branch, tag ou commit de onde saem os dotfiles; o `menu.sh` repassa o `MENU_REF` |
| `DOTFILES_CLONE=1`, `REPO_DIR` | Clonam o repo em `REPO_DIR` (**`~/Minhas-Paradas`**) para pegar os dotfiles de lá (o mesmo que `--clonar-repo`) |
| `SETUP_SHELL` (**ask**) | `zsh`, `fish`, `ambos` ou `ask`, o mesmo que `--shell=` |
| `FISH_OMF_THEME` (**bobthefish**), `FISH_OMF_PLUGINS` (**nenhum**), `OMF_INSTALL_URL` | Oh My Fish: tema (`default` mantém o que vem com ele e não instala nada); plugins separados por espaço (`FISH_OMF_PLUGINS="fzf z"`); de onde sai o instalador oficial |
| `FORCE_PROOT=1`, `FORCE_ALARM_PROOT=1` | Forçam o modo proot (o segundo também marca Arch Linux ARM) |
| `FORCE_WSL=1` ou `0` | Força o modo WSL ou desliga a detecção dele |
| `WSL_SET_DEFAULT_USER` (**1**) | `0` não mexe no `/etc/wsl.conf` |
| `WSL_INSTALL_GUI=1` | No WSL, instala também Kitty e a fonte no Linux |
| `SKIP_LOCALES=1` | Não gera locales nem grava o locale do sistema |
| `SYS_LANG` (**pt_BR.UTF-8**), `SYS_LC_MESSAGES` (**en_US.UTF-8**) | Valores gravados no locale do sistema |
| `SKIP_MIRRORS=1`, `FORCE_MIRRORS=1` | Pula / refaz o ranking de mirrors (Arch, Arch Linux ARM, EndeavourOS, Artix, CachyOS e Manjaro); no Fedora, `SKIP_MIRRORS=1` também deixa o `dnf.conf` em paz |
| `SKIP_PACMAN_REPOS=1` | Não mexe em `core`, `extra` e `multilib` |
| `PACMAN_MIRRORLIST_INCLUDE` (**/etc/pacman.d/mirrorlist**) | `Include` usado nas seções do `pacman.conf` |
| `CACHYOS_REPO` (**auto**), `CACHYOS_REPO_URL`, `CACHYOS_SEM_SNAPSHOT=1` | Repositórios do CachyOS: `auto`, `1` ou `0`; o instalador; seguir sem snapshot |
| `CACHYOS_KERNEL` (**ask**), `CACHYOS_KERNEL_VARIANT` (**kernel-cachyos**) | Kernel do CachyOS no Fedora: `ask`, `1` ou `0`; a variante (`kernel-cachyos`, `-lto`, `-lts`, `-lts-lto`, `-rt` ou `-server`) |
| `MC_THEMES` (**ask**) | `1`, `0` ou `ask`, o mesmo que as opções dos temas |
| `SKIP_TERMUX_MIRROR=1`, `TERMUX_MIRROR_COUNT` (**3**) | Termux: não mexer no mirror (mantém o do `termux-change-repo`); quantos dos mirrors mais rápidos ficam no conjunto |
| `SKIP_TERMUX_UPGRADE=1`, `SKIP_TERMUX_REPOS=1` | Termux: não rodar o `pkg upgrade` completo (só atualiza o índice); não habilitar `x11-repo`, `root-repo` e `tur-repo` |
| `SKIP_TERMUX_PROOT=1`, `TERMUX_PROOT_IMAGE` (**archlinux:latest** em x86_64; vazio em aarch64), `TERMUX_PROOT_NAME` (**archlinuxarm** em aarch64, **archlinux** em x86_64) | Termux: não instalar o Arch no `proot-distro` (o pacote `proot-distro` continua sendo instalado); imagem OCI que o `proot-distro install` baixa; nome local do container (o de `proot-distro login`). Em aarch64, com `TERMUX_PROOT_IMAGE` vazio, o script baixa o **rootfs oficial do Arch Linux ARM** e só instala se a assinatura PGP conferir (veja "Termux"). Se você definir `TERMUX_PROOT_IMAGE`, ela ganha do rootfs do ALARM e **não passa pela verificação**. O Termux em x86_64 (ex.: emulador Android) usa a imagem oficial do Arch |
| `SKIP_APK_REPOS=1`, `FORCE_APK=1`, `FORCE_LIBC`, `FORCE_INIT` | Alpine: não habilitar o `community`; aceitar `apk` em Wolfi/Chimera; trocar a detecção de libc e de init |

Outras variáveis (`OS_RELEASE_FILE`, `PACMAN_CONF`, `ROOT_PREFIX`, `KERNEL_RELEASE`, `APK_REPOS_FILE`...) só servem para testar o script contra arquivos de exemplo.

## Gentoo (emerge)

No Gentoo o `setup.sh` **não roda o `emerge`**: USE flags, keywords e o `world` são decisão sua. Ele só:

1. Lista os pacotes que faltam como um comando pronto para colar, como root (`-a` pergunta antes de instalar, `-v` mostra versões e USE flags, `-n` = `--noreplace`: pula o que já está instalado em vez de recompilar). Com Kitty (distro de desktop, fora do WSL), a lista é:
   `emerge -avn app-shells/zsh dev-vcs/git net-misc/curl app-misc/fastfetch app-editors/micro app-shells/fzf app-shells/zoxide x11-terms/kitty media-libs/fontconfig`
2. Se `git` e `curl` já existem, aplica a parte do usuário no seu `HOME`: oh-my-zsh, powerlevel10k, plugins, os dotfiles de "Distro Normal" (com backup `.bak`), o `kitty.conf`, os wallpapers, o `EDITOR=micro` e as fontes MesloLGS NF. Se faltam, avisa e não aplica nada: instale os pacotes e rode de novo.

Não cria usuário, não gera locales, não mexe em sudo, GRUB, Plymouth nem mirrors; `--mirrors` e `--reverter-temas` são recusados. **Rode como usuário normal** (como root o script recusa). O shell não é trocado: no fim ele mostra `chsh -s $(command -v zsh)`.

`bash setup.sh --dry-run` mostra a lista e tudo o que seria aplicado; `bash setup.sh --dotfiles` aplica só os dotfiles. Um pacote novo em `PACKAGES` só entra na lista se tiver uma linha em `GENTOO_ATOM`, no começo do `setup.sh` (senão o script avisa). **Validação:** testado com `--dry-run`, com um `emerge` de mentira (`tests/gentoo.test.sh`) e **num Gentoo de verdade (OpenRC), como usuário normal**: reconheceu o `emerge`, imprimiu a lista, clonou oh-my-zsh, powerlevel10k e os plugins, copiou os dotfiles, o `kitty.conf` e os wallpapers, definiu o `EDITOR` e baixou as 4 fontes MesloLGS NF. O `emerge -avnp` com a lista resolveu os 9 atoms (16 pacotes no plano, 8 deles binários) e a segunda rodada do script não mudou nada. **Não testado:** a instalação de verdade (sem `-p`), o Gentoo com systemd (o caminho do Gentoo não olha o init, mas não foi rodado lá), o aviso de falta de `git`/`curl` e a recusa de root num Gentoo real (só no teste automático).

## Shell: zsh, fish ou ambos

```bash
bash setup.sh                    # pergunta no começo: 1) zsh  2) fish  3) ambos (sem terminal: zsh)
bash setup.sh --shell=fish       # só o fish
bash setup.sh --shell=ambos      # os dois
FISH_OMF_PLUGINS="fzf" FISH_OMF_THEME=agnoster bash setup.sh --shell=fish
```

| Escolha | Instala | Framework | Dotfiles do repo | Shell de login (usuário e root) |
| ------- | ------- | --------- | ---------------- | ------------------------------- |
| `zsh` (padrão) | `zsh` | oh-my-zsh, powerlevel10k e os 3 plugins de sempre | `.zshrc`, `.p10k.zsh`... | zsh |
| `fish` | `fish` (sem `zsh`) | Oh My Fish, com o tema `bobthefish` | nenhum (veja abaixo) | fish |
| `ambos` | `zsh` e `fish` | os dois | os do zsh | **zsh**: o fish fica instalado e você entra nele digitando `fish` (ou `chsh -s $(command -v fish)`) |

- **A pergunta vem logo no começo, antes de pedir o `sudo`** (a dos temas Minecraft vem depois), e a escolha é repassada para as fases seguintes por variável. Com `--dry-run` o script não pergunta e simula o zsh; use `--shell=fish` ou `--shell=ambos` para ver os outros planos.
- **Oh My Fish:** usa o instalador oficial (`bin/install` do [oh-my-fish](https://github.com/oh-my-fish/oh-my-fish)) com `--noninteractive`, que escreve só o `~/.config/fish/conf.d/omf.fish` e não mexe no seu `config.fish`. Se `~/.local/share/omf` já existe, o script pula a instalação (não roda `omf update`). O tema e os plugins entram por `omf install`, e o que já está no `~/.config/omf/bundle` é pulado, então rodar de novo não repete nada. Plugins do `FISH_OMF_PLUGINS` com nome fora de letras, números e `. _ / : -` são ignorados com aviso.
- **Sem plugins por padrão, de propósito.** O fish já traz autosugestão, realce de sintaxe e busca no histórico, que são o que `zsh-autosuggestions`, `fast-syntax-highlighting` e `zsh-history-substring-search` acrescentam ao zsh. O que você quiser a mais vai em `FISH_OMF_PLUGINS`.
- **Config do fish (distro normal):** o repo tem o `Distro Normal/config.fish`, um porte do `.zshrc`, que vai para `~/.config/fish/config.fish` **com backup `.bak` se o seu for diferente** (igual ao `.zshrc`: a segunda rodada não muda nada). Ele carrega depois do `conf.d/omf.fish` do Oh My Fish. O que tem: `LANG=pt_BR.UTF-8` e `LC_MESSAGES=en_US.UTF-8`; `EDITOR`/`VISUAL=micro` (se ainda não definidos); a saudação do fish desligada e o `fastfetch` ao abrir (só se estiver instalado); `zoxide init fish --cmd cd` (o `cd` vira o do zoxide); a sugestão em cinza (`666666`), aceita com **Ctrl+Espaço** (o Ctrl+F já aceita por padrão no fish); e `fzf --fish` (Ctrl+T, Ctrl+R, Alt+C; a partir do fzf 0.48, em versão mais antiga o bloco é ignorado). **Não portado**, porque o fish já faz ou não tem equivalente direto: o powerlevel10k (use `omf theme` ou `fish_config prompt`; o `bobthefish` usa a mesma fonte MesloLGS NF), os aliases do plugin `git` do oh-my-zsh (no fish use `abbr`) e o limite de 20 caracteres da autosugestão. Autosugestão, realce de sintaxe, busca no histórico com ↑/↓ e Alt+←/→ (histórico de pastas) já vêm no fish.
- **Config do fish (Termux e proot):** o `.zshrc` deles faz detecção de ambiente e oferece atualizar o sistema, e isso não foi portado (não dá para testar aqui). Nesses dois o script cria só o `~/.config/fish/conf.d/minhas-paradas.fish`, com `EDITOR`/`VISUAL=micro`, `zoxide` e `fzf`; esse arquivo nunca é sobrescrito, é seu depois de criado.
- **No proot, `fish` vira `ambos`** (com aviso): o `.zshrc` do root é quem repassa a sessão para o `gustavo` e oferece atualizar o sistema, e isso não tem equivalente no fish.
- **Termux e Gentoo** seguem a escolha: no Termux o `chsh` vai para o shell de login; no Gentoo a lista do `emerge` ganha `app-shells/fish` (e perde `app-shells/zsh` se for só fish).
- **`--dotfiles --shell=fish`** só aplica o `config.fish` (os dotfiles do zsh não se aplicam); com `--shell=ambos` aplica os dois. Sem `--shell`, `--dotfiles` continua sendo só do zsh.
- **No menu**, a escolha também sai por opção de linha de comando (`--zsh`, `--fish`, `--ambos`) e por uma opção **Shell** no submenu do Setup completo (veja "Menu").

## Usuário gustavo (distros de desktop)

Nas distros de desktop o script trabalha em duas fases:

1. **Como root:** instala os pacotes do sistema (incluindo `sudo`, se faltar) e cria o usuário:
   - nome `gustavo`, home `/home/gustavo`, shell zsh (registrado em `/etc/shells` se preciso);
   - o shell do **root** também é trocado para zsh (`usermod -s`);
   - grupos `wheel`, `audio` e `video` (o `wheel` é criado nas distros que não o têm, como o Debian);
   - sudo liberado por `/etc/sudoers.d/10-gustavo`, validado com `visudo` antes de instalar (a senha continua sendo exigida);
   - `passwd gustavo` para você escolher a senha. Se a senha já estiver definida, ela é mantida.
2. **Como `gustavo`:** o script reexecuta a si mesmo e faz o setup tradicional (paru, oh-my-zsh, powerlevel10k, plugins, dotfiles, Kitty, wallpapers, `EDITOR` e fontes), tudo dentro de `/home/gustavo`.

No Arch/CachyOS, o `gustavo` recebe sudo **sem senha apenas durante a instalação do `paru`** (o `makepkg` precisa disso). O arquivo temporário `/etc/sudoers.d/99-setup-tmp` é removido assim que a fase termina, mesmo se ela falhar.

Os dotfiles são aplicados só ao `gustavo`. O root passa a usar zsh, mas sem `~/.zshrc`, então o zsh costuma mostrar o assistente de configuração inicial no primeiro login dele.

Se o usuário já existir, o script só ajusta grupos e shell. Para usar outro nome: `NEW_USER=nome bash setup.sh`.

## Alpine e postmarketOS (apk)

`apk`, OpenRC e musl são três coisas independentes, e o script detecta cada uma em vez de tratar tudo como "modo Alpine":

| Eixo | Como detecta | Valores |
| ---- | ------------ | ------- |
| Gerenciador de pacotes | `apk` no `PATH` (depois de `apt-get`, `zypper`, `dnf` e `pacman`) | `apk` |
| Init | `/run/systemd/system`, `/run/openrc` ou `rc-service`, `dinitctl`; no proot é sempre "nenhum" | `systemd`, `openrc`, `dinit`, `none` |
| libc | `ldd --version` (musl imprime "musl libc"); sem `ldd`, o carregador `ld-musl-*` ou `ld-linux-*` | `musl`, `glibc` |

Com `apk` o script só segue com **musl e sem dinit**. Recusa o Wolfi (glibc, sem init, feito para container) e o Chimera (dinit, userland BSD sem GNU coreutils); `apk` com glibc ou com dinit também. `FORCE_APK=1` ignora a recusa, sem garantia de que funcione. Uma distro com `apk` que não seja Alpine nem postmarketOS passa, com aviso. O log mostra o resultado (`Sistema apk: init=openrc, libc=musl, distro=alpine`).

O que muda no Alpine, em relação às outras distros de desktop:

- **Sem bash.** O Alpine só traz o ash do busybox. O começo do `setup.sh` é POSIX puro: se o bash não existir, instala com `apk add bash` (como root, ou com `doas`/`sudo`) e se reexecuta, por isso rode com `sh setup.sh`. Com `--dry-run` e `--help` nada é instalado: o script só diz para instalar o bash.
- **`shadow` e `sudo`.** O busybox não tem `useradd`, `usermod` nem `groupadd`: o pacote `shadow` entra na lista de pacotes. O `sudo` não vem instalado e é instalado antes de configurar o `gustavo`. Se você rodar como usuário comum com `doas` e sem `sudo`, o `doas` reexecuta o script como root.
- **Repositório community.** `fastfetch`, `zoxide`, `micro`, `fzf` e `kitty` ficam no `community`. O script garante um `community` ativo em `/etc/apk/repositories`: descomenta o da **mesma release** do `main` ativo, ou acrescenta o irmão do `main`, e nunca descomenta o do `edge` (misturar `edge` com release estável quebra o sistema). A primeira cópia fica em `repositories.setup.bak`. `SKIP_APK_REPOS=1` pula a etapa.
- **Cache do apk.** Se não há diretório de cache (container, proot), os pacotes são instalados com `apk add --no-cache`; senão o script roda `apk update` antes.
- **Locale.** O musl não tem `locale-gen`, e o OpenRC não lê o `/etc/locale.conf` (isso é do systemd). O script instala o `musl-locales` (comando `locale` e traduções de mensagens) e grava `LANG=pt_BR.UTF-8` e `LC_MESSAGES=en_US.UTF-8` em `/etc/profile.d/10-setup-locale.sh`, que o login executa. Sem os arquivos de locale compilados, o musl trata `pt_BR.UTF-8` como `C.UTF-8`: UTF-8 funciona, só não há ordenação nem formatação por idioma. `SKIP_LOCALES=1` pula a etapa.
- **Temas Minecraft pulados.** O Alpine usa `mkinitfs`, sem os ganchos de `mkinitcpio`, `initramfs-tools` ou `dracut` que o tema do Plymouth usa; `--temas-minecraft` é ignorado com um aviso.
- **Não se aplicam:** mirrors do Arch, `pacman.conf`, repositórios do CachyOS, `paru` e snapshot (são do `pacman`).
- **Serviços.** O `setup.sh` não liga nem desliga serviços, então não há `rc-update`/`rc-service` para tratar.
- **Proot.** O `proot-distro` do Alpine cai no modo proot (sem init); o `.zshrc` do root já reconhecia o Alpine e atualiza o sistema com `apk update` e `apk upgrade`.
- **`nvidia.sh`.** O driver proprietário da NVIDIA é só glibc, então o `nvidia.sh` recusa o Alpine e o postmarketOS (saída 12); no musl só o nouveau funciona.

No `--dry-run`, com o `apk` instalado, o script roda `apk add --simulate` em cada pacote e avisa os que não resolvem no índice local. É só informativo: a simulação não habilita o community e talvez não rode sem root.

**Validação:** o suporte ao apk foi testado só com `--dry-run`, com um `apk` falso e com os applets do busybox no lugar dos GNU (Alpine com e sem cache do apk, postmarketOS, proot, `doas`, as recusas, o bootstrap do bash no ash e a edição do `repositories` em vários formatos). Não foi testado num Alpine ou postmarketOS de verdade; teste lá antes de confiar, principalmente `useradd` com o `shadow`, a senha do `gustavo` e o locale no login.

## Menu

```bash
bash menu.sh
```

O menu abre num **menu pai** com duas telas: **Instalação e configuração** (setup, dotfiles, mirrors, NVIDIA e a tela **Gerenciadores de janela**, com OXWM, Caelestia e MangoWC) e **Backup** (limpeza, backup e restauração de discos; veja "Backup de discos"). `Enter` entra numa tela, `q` volta ao menu pai e, no menu pai, sai. As duas telas dividem a caixa "Sistema" (mostrar todas, reiniciar, desligar, fechar o terminal, sair). O item **Backup** só existe onde a tela teria o que mostrar: distro de desktop e Termux (no WSL e no proot ele some, ou aparece em vermelho no "mostrar todas").

Um menu em tela cheia (TUI, em bash puro, sem instalar nada): caixas de bordas arredondadas, seleção destacada e confirmação antes do que altera o sistema. Cada item roda o script certo **como processo filho** e, quando ele termina (ou falha), mostra o código de saída e volta para a tela inicial. Como o `nmtui` e o `alsamixer`, o menu vive na **tela alternativa** do terminal: não pisca ao trocar de opção (cada quadro é desenhado por cima do anterior, sem limpar a tela) e, ao sair (`q`, "Sair do menu" ou Ctrl+C), o terminal volta exatamente como estava. O script escolhido roda na tela normal, então a saída dele fica no terminal e no scrollback; só o menu não deixa rastro. Para ver onde cada comando começa e termina, a saída vem entre um **título** (`━━ ▶ Setup completo ━━━━`, com o comando exato embaixo: `$ bash setup.sh --sem-encerrar`) e uma **linha de fim** com o resultado (`━━ ✔ setup.sh terminou (código 0) ━━━━`; `✖` se o código não for 0). Reiniciar e Desligar também mostram o título.

| Tecla | O que faz |
| ----- | --------- |
| `↑` `↓` (ou `k` `j`) | Move a seleção; dá a volta nas pontas |
| `Enter` | Executa o item selecionado (ou abre o submenu dele) |
| `a` | Liga/desliga "Mostrar todas as opções" |
| `q` | Volta um nível: do submenu para a tela, da tela para o menu pai; no menu pai, sai do menu |

Dentro de um submenu: `Enter` ou `←` `→` mudam o valor da opção selecionada, `r` roda com o que está marcado e `q` volta. O comando exato que vai rodar aparece numa caixa embaixo e muda a cada tecla. A primeira opção é sempre a simulação (`--dry-run`), desligada por padrão; se ela estiver ligada, o comando roda sem pedir "Tem certeza".

### Adicionar outro gerenciador de janela ao menu

A tela **Gerenciadores de janela** (`MENU_START=wm` abre direto nela) tem uma linha `item` por gerenciador no `build_menu` do `menu.sh` e uma função `sub_<nome>` com as opções dele. Para um novo (por exemplo `river`):

1. escreva o `river-setup.sh` (com `--dry-run`, `--sem-sistema`, no mesmo molde do `mango-setup.sh`) e a config em `.config/river/`;
2. no `menu.sh`: uma linha `item '((DESKTOP))' "não roda no Termux nem proot" "River: instalar + config" "...|..." "" "sub:river"` na tela `wm`, a função `sub_river` (copie a `sub_mango`) e, no `run_script`, a linha `river-setup.sh) deps+=(.config/river/config)` para a rota sem clone baixar o config junto;
3. no `tests/menu.test.sh`, o script de mentira na lista do começo e os casos da opção.

### Escolher o shell por opção (`--zsh`, `--fish`, `--ambos`)

```bash
bash menu.sh --fish                    # o que o menu rodar do setup.sh usa o fish
bash menu.sh --zsh --fish              # os dois (o mesmo que --ambos)
curl -fsSL https://raw.githubusercontent.com/V0LtagE1z/Minhas-Paradas/main/menu.sh | bash -s -- --ambos
bash menu.sh --help
```

| Opção | Efeito |
| ----- | ------ |
| `--zsh` | `--shell=zsh` no `setup.sh` |
| `--fish` | `--shell=fish` |
| `--ambos` (ou `--both`) | `--shell=ambos`; `--zsh --fish` juntos dão o mesmo |
| `--shell=zsh\|fish\|ambos` | O mesmo, numa opção só |
| `-h`, `--help` | Mostra o uso e sai (não precisa de terminal) |

- **Vale para o que o menu roda do `setup.sh`**: o Setup completo, o "Dotfiles: só aplicar" e o "Reverter temas Minecraft" (neste último o shell não tem efeito). Os outros scripts (mirrors, NVIDIA, OXWM, Caelestia, backups) não recebem nada.
- **O Setup completo ganha uma opção Shell** (a última do submenu): `perguntar` (o `setup.sh` pergunta no terminal; sem terminal, zsh), `zsh`, `fish` ou `ambos`. Com `--fish` etc. o primeiro valor vira `opção (fish)`, e escolher um valor ali vale mais que a opção de linha de comando. O comando mostrado embaixo já leva o `--shell=`.
- **Sem nenhuma opção o menu se comporta como antes.** Opção desconhecida encerra com erro (código 2) e mostra o uso.

Menu pai: **Instalação e configuração** abre a tela com os itens abaixo; **Backup** abre a tela da tabela seguinte.

Tela **Instalação e configuração**:

| Item | O que faz | Aparece quando |
| ---- | --------- | -------------- |
| Setup completo | Submenu do `setup.sh --sem-encerrar` (opções abaixo) | sempre |
| Dotfiles: só aplicar | `setup.sh --dotfiles` (veja "Só os dotfiles") | sempre |
| Ranquear os mirrors | `mirrors.sh` (no Arch e derivadas atualiza o sistema inteiro) | Arch e derivadas, Fedora de desktop, Termux |
| Reverter temas Minecraft | `setup.sh --reverter-temas` | desktop, fora do WSL e do Alpine |
| NVIDIA: detectar GPU | `nvidia.sh` (só leitura) | desktop, fora do WSL |
| NVIDIA: instalar driver | Submenu do `nvidia.sh install` | Arch, Debian/Ubuntu e Fedora de desktop, fora do WSL |
| OXWM: instalar configuração | Submenu do `oxwm-setup.sh` | desktop (não Termux nem proot) |
| Caelestia: instalar + atalhos | Submenu do `caelestia-setup.sh` (veja "Caelestia") | desktop (não Termux nem proot) |
| Mostrar todas as opções | Liga/desliga a lista completa (veja abaixo) | sempre |
| Reiniciar, Desligar | `reboot`, `poweroff` (com `sudo` ou `doas`) | fora do Termux e do proot |
| Fechar este terminal | Manda SIGHUP ao shell que chamou o menu. Se o menu foi chamado por `sudo`, não acha o shell com segurança e pede para você digitar `exit` | sempre |
| Sair do menu | Sai só do menu; o terminal continua aberto | sempre |

Tela **Backup** (o `backup-disco.sh`; veja "Backup de discos"):

| Item | O que faz | Aparece quando |
| ---- | --------- | -------------- |
| Limpar antes do backup | Submenu do `backup-disco.sh limpar`: cache de pacotes, journal, snapshots do snapper e `fstrim` (sempre por último) | desktop, fora do WSL |
| Fazer backup do disco | Submenu do `backup-disco.sh backup`: escolhe o disco e o destino por número, `ddrescue` e `zstd` | desktop, fora do WSL |
| Restaurar backup do disco | Submenu do `backup-disco.sh restaurar`: **sobrescreve** um disco inteiro | desktop, fora do WSL |
| Termux: fazer backup | Submenu do `Termux/Backup_Termux.sh`: `home` e `usr` em `~/storage/shared/Documents/termux_backup_<data>.tar.zst` (veja "Backup do Termux") | Termux (em vermelho, no "mostrar todas", nos outros) |
| Termux: restaurar backup | Submenu do `Termux/Backup-Restore.sh`: lista os backups da pasta, pergunta qual e **sobrescreve** `home` e `usr` | Termux (em vermelho, no "mostrar todas", nos outros) |

Opções dos submenus (cada uma vira um argumento ou uma variável de ambiente do script; só as que funcionam no seu sistema aparecem):

| Submenu | Opções |
| ------- | ------ |
| Setup | Simular (`--dry-run`); Mirrors (`SKIP_MIRRORS`); `core/extra/multilib` (`SKIP_PACMAN_REPOS`, só Arch de verdade); Repos do CachyOS (`--sem-cachyos-repo`, só Arch e EndeavourOS x86_64); Kernel do CachyOS (`--kernel-cachyos` / `--sem-kernel-cachyos`, só Fedora x86_64); Temas Minecraft (`--temas-minecraft` / `--sem-temas-minecraft`); Locales (`SKIP_LOCALES`); repositório `community` (`SKIP_APK_REPOS`, só Alpine); Kitty e fonte e usuário padrão (`WSL_INSTALL_GUI`, `WSL_SET_DEFAULT_USER`, só WSL); no Termux: mirrors, `pkg update + upgrade`, repositórios extras e o Arch no proot-distro (`SKIP_TERMUX_*`); Dotfiles (`--clonar-repo`) |
| NVIDIA | Simular; Driver (`--open`, e `--proprietary` fora do Arch); Módulo (`--dkms`); Bootloader (`--bootloader=`); PRIME (`--no-prime`); Snapshot (`--no-snapshot`); fora do Arch, `--allow-untested` |
| OXWM | Simular; `--startx`; gerenciador de login (`--dm=sddm` ou `--dm=lightdm`); `--sem-sistema` (nos sistemas sem instalação de pacotes ela já vem marcada) |
| Caelestia | Simular; instalar tudo ou só a config (`--so-atalhos`; fora do Arch só a config) |
| Limpar antes do backup | Simular; cache de pacotes (`--sem-cache`); journal (`--sem-journal`); snapshots (`--sem-snapshots`); `fstrim` (`--sem-fstrim`) |
| Fazer backup do disco | Simular; compressão: nível 19 (padrão), 12, 3 (`--nivel=`) ou sem compressão (`--sem-compressao`) |
| Restaurar backup do disco | Simular |
| Termux: fazer backup | Simular; compressão: nível 19 (padrão), 12 ou 3 (`--nivel=`) |
| Termux: restaurar backup | Simular |

- **Detecção do sistema.** O menu lê o `/etc/os-release` (`ID` e `ID_LIKE`), a arquitetura, o `PREFIX` do Termux, o kernel (WSL, proot) e o `/etc/arch-release`, os mesmos ganchos de teste do `setup.sh` (`OS_RELEASE_FILE`, `ARCH_RELEASE_FILE`, `UNAME_M`, `KERNEL_RELEASE`, `FORCE_PROOT`). Por exemplo, os repos do CachyOS só aparecem no Arch e no EndeavourOS x86_64; o CachyOS OS em si não conta, porque já traz os repositórios.
- **Mostrar todas as opções.** Por padrão o menu e os submenus só trazem o que funciona neste sistema. Com `a` (ou `Enter` no item "Mostrar todas as opções") o que ficou de fora aparece em **vermelho fraco** (`\e[38;5;131m`, legível em fundo claro e escuro); a descrição diz "Não funciona neste sistema" e o motivo. Esses itens e opções **não rodam**, não giram com `Enter` e não entram no comando. Sem cor (`NO_COLOR=1` ou `TERM=dumb`) eles ganham um `✗` no lugar do marcador. A seleção continua no mesmo item ao ligar e desligar.

- **"Tem certeza que deseja (ação)?"** Aparece um diálogo com os botões `Sim` e `Não`. O padrão é **Não**: `Enter` direto cancela. `←` `→` trocam o botão; `s` confirma; `n`, `q` e `Esc` cancelam. Simulações (`--dry-run` ligado no submenu) e a detecção da NVIDIA não perguntam. O `nvidia.sh install` pergunta de novo por conta própria.
- **Termux e proot: Reiniciar e Desligar não aparecem**, porque lá não há o que reiniciar. O menu detecta pelo `PREFIX` do Termux, pelo kernel com `proot` no nome ou por o processo estar sob ptrace (que é o proot; um `strace`/`gdb` também esconde os itens). `FORCE_PROOT=1` força o modo proot, e `FORCE_PROOT=0` desliga a detecção por ptrace (mesmos nomes do `setup.sh`).
- **WSL:** Reiniciar e Desligar aparecem, mas não fazem nada: mostram o comando certo, `wsl --shutdown`, para rodar no Windows (PowerShell ou CMD). Isso para todas as distros WSL; depois é só abrir a distro de novo.
- **Visual:** a caixa acompanha a largura real do terminal, até 72 colunas (sem impor 36 colunas mínimas), e fica **centrada**, na horizontal e na vertical. O texto quebra por palavras; palavras maiores que a linha também são divididas sem separar bytes de caracteres UTF-8. A altura é medida a partir do quadro já montado, então a centralização acompanha as quebras reais; se o terminal for mais baixo que o quadro, ele começa no topo. A posição é recalculada a cada tecla; se você redimensionar a janela, o menu se ajusta na próxima tecla, não na hora. `NO_COLOR=1` ou `TERM=dumb` desligam as cores e a tela alternativa (cada quadro sai embaixo do anterior). O menu assume terminal UTF-8 (bordas e `❯`); o console do Linux sem fonte unicode mostra as bordas quebradas. Num sistema sem locale UTF-8 (rootfs mínimo) ele usa `C.UTF-8` para contar caracteres corretamente.
- **O que o menu não cobre.** Os submenus trazem as opções que mudam o resultado e valem para o seu sistema; o resto das opções e variáveis do `setup.sh` (`--help`) continua só na linha de comando.
- **`--sem-encerrar`:** o `setup.sh` normalmente pergunta no fim "Deseja encerrar a sessão?" e fecha o shell que o chamou. Sob o menu esse shell seria o próprio menu, então o item de setup passa `--sem-encerrar` e a pergunta some; use "Fechar este terminal" quando quiser fechar o terminal.
- **Precisa do bash.** Sem ele (Alpine, por exemplo) o menu avisa e mostra o comando de instalação do gerenciador que achar (`apk add bash`, `apt-get install -y bash`...), para rodar como root; depois é só `bash menu.sh`. Com o bash instalado, `sh menu.sh` já reexecuta sozinho em bash.
- **Rode como usuário normal.** O `setup.sh`, o `oxwm-setup.sh` e o `caelestia-setup.sh` pedem `sudo` sozinhos; o `nvidia.sh` recusa root. A exceção é o **Backup no live boot** (SystemRescue): lá você já é root, e o `backup-disco.sh` aceita (e, como usuário normal, reexecuta com `sudo` ou `doas`).
- **Os discos não são escolhidos no menu.** Escolher o disco que será lido ou sobrescrito não cabe numa opção que gira de valor (o nome ficaria cortado em terminal estreito): o `backup-disco.sh` lista os discos com tamanho, **modelo e serial** e pergunta o número, na tela normal. O submenu só traz as opções do comando.
- **Testes:** `bash tests/menu.test.sh` (scripts de mentira, respostas por arquivo; preservação da última palavra em 36/40 colunas e quebra UTF-8), `bash tests/backup-disco.test.sh`, `bash tests/termux-backup.test.sh`, `bash tests/dotfiles.test.sh`, `bash tests/alarm-rootfs.test.sh`, `bash tests/caelestia.test.sh`, `bash tests/nvidia.test.sh`, `bash tests/gentoo.test.sh` e `bash tests/oxwm-zig.test.sh`.
- **CI:** GitHub Actions executa `bash -n`, todos os testes `tests/*.test.sh` e ShellCheck em PRs para `main`, pushes na `main` e tags `v*`; o Dependabot verifica semanalmente as GitHub Actions (`.github/workflows/ci.yml` e `.github/dependabot.yml`).

### Rodar sem clonar (`curl | bash`)

```bash
curl -fsSL https://raw.githubusercontent.com/V0LtagE1z/Minhas-Paradas/main/menu.sh | bash
```

Abre o mesmo menu numa máquina nova, sem `git clone` antes.

- **Como funciona.** Se não há um `setup.sh` ao lado do menu (é o caso do `curl | bash`, e também de um `menu.sh` baixado sozinho), ele **não baixa nada ao abrir**: quando você escolhe um item, baixa só o script dele de `raw.githubusercontent.com` (com `curl` ou, se não houver, `wget`; **sem `git` e sem `tar`**) para uma pasta temporária (`$TMPDIR`, ou `/tmp`) e **apaga a pasta ao sair**. O que o script usa ao lado vem junto: o `mirrors.sh` traz o `setup.sh`, o `oxwm-setup.sh` traz o `.config/oxwm/config.lua` e o `caelestia-setup.sh` traz os três arquivos de `.config/caelestia/`. Cada arquivo é baixado uma vez por sessão. Rodando de um clone, nada disso acontece.
- **Fixar a versão.** Por padrão baixa a `main`, ou seja, o que estiver lá na hora. Para fixar, use um commit (ou tag) **na URL e em `MENU_REF`**, os dois iguais, porque a URL traz o `menu.sh` e `MENU_REF` traz o resto (os scripts e, por `DOTFILES_REF`, os dotfiles):

  ```bash
  curl -fsSL https://raw.githubusercontent.com/V0LtagE1z/Minhas-Paradas/<commit>/menu.sh | MENU_REF=<commit> bash
  ```

  Não há checksum: a garantia é o HTTPS do GitHub, e só um commit completo é imutável (branch e tag podem mudar). Como cada arquivo é baixado na hora em que é usado, se a `main` mudar no meio da sessão scripts de commits diferentes se misturam; fixar um commit evita isso.
- **É `| bash`, não `| sh`.** Com `| sh` não dá para reexecutar o script em bash; o menu avisa e mostra o comando certo. Sem bash instalado (Alpine), ele mostra o comando para instalá-lo, como no uso normal.
- **Os scripts rodam com o terminal como stdin.** No `curl | bash` o stdin é o pipe, e o `setup.sh` e o `nvidia.sh` recusam rodar sem terminal; por isso o menu entrega o `/dev/tty` a cada script que ele chama.
- **O `setup.sh` não clona mais o repo.** Ele baixa só os dotfiles de que precisa, direto de `raw.githubusercontent.com` (veja "Só os dotfiles"), então **`~/Minhas-Paradas` não existe depois do setup**. Quem quer a pasta (para editar os dotfiles e dar commit, ou para rodar o `mirrors.sh` dela) usa `--clonar-repo`.
- **Precisa de um terminal** (`/dev/tty`); sem ele o menu recusa antes de baixar qualquer coisa.

## Só os dotfiles

```bash
bash setup.sh --dotfiles            # ou o item "Dotfiles: só aplicar" do menu
bash setup.sh --dotfiles --dry-run  # só mostra as URLs e o que faria
DOTFILES_REF=<commit> bash setup.sh --dotfiles
```

Baixa só os arquivos do seu ambiente (o mesmo conjunto da etapa 6 e 7 de "O que o script faz") e copia para o `HOME` de quem roda, com backup `.bak` do que for diferente (veja "Backups"). Não instala pacote, não cria usuário e não pede `sudo`.

- **Supõe o zsh, o oh-my-zsh e o powerlevel10k já instalados**; o `.zshrc` carrega os dois. Numa máquina nova, rode o setup completo. Com `--shell=fish` só aplica o `config.fish` (veja "Shell: zsh, fish ou ambos").
- **Rode como o usuário que vai usar os arquivos.** Como root o script recusa, exceto no proot (onde o root também recebe os dotfiles). `--dry-run` é aceito como root.
- **Um arquivo que falha ao baixar** (sem rede, ref inexistente) gera um aviso com a URL e aparece na lista de falhas no fim; o arquivo que já estava no `HOME` não é tocado.
- `--clonar-repo` clona o repo em `REPO_DIR` e copia de lá, em vez de baixar arquivo por arquivo.

## Wallpapers

```bash
bash setup.sh --wallpapers            # só copia os wallpapers
bash setup.sh --wallpapers --dry-run  # só mostra o destino
```

O setup completo (como `gustavo`) e `--wallpapers` copiam as imagens da pasta `Wallpapers/` do repo para `<Imagens|Pictures>/Wallpapers` do `HOME` de quem roda. Só em distros de desktop com interface gráfica; no WSL, no proot e no Termux não faz nada.

- **Qual pasta.** A que o `xdg-user-dir PICTURES` informa, se ela já foi configurada. Senão `~/Imagens` ou `~/Pictures`, a que existir. Se nenhuma existe, `Imagens` quando o idioma do sistema é português e `Pictures` nos demais casos. O idioma vem do `LANG` de `/etc/locale.conf`, `/etc/default/locale` ou `/etc/profile.d/10-setup-locale.sh` (o `locale.conf` é onde o próprio script grava `pt_BR`) e, sem nenhum deles, do `LANG` da sessão; o arquivo do sistema vence o `LANG` da sessão.
- **Só imagens** (`jpg`, `jpeg`, `png`, `webp`, `gif`, `bmp`, `avif`, `tif`, `tiff`, em maiúscula ou minúscula). Texto e subpastas da pasta `Wallpapers/` são ignorados.
- **Não sobrescreve.** Imagem com o mesmo nome que já está lá fica como está (diferente dos dotfiles, aqui não há backup `.bak`: o arquivo pode ser seu e grande).
- **Sem clonar:** o script lista a pasta pela API do GitHub (`api.github.com`) e baixa cada imagem de `raw.githubusercontent.com`. Sem token, a API limita a 60 consultas por hora por IP; se estourar, aparece um aviso, a falha entra na lista do fim e o resto do setup segue. Com `--clonar-repo`, lê a pasta do clone. `DOTFILES_REF` vale também aqui.
- **OXWM:** o autostart do `config.lua` procura `Lua E Terra.jpg` em `~/Pictures/Wallpapers/` e, se não achar, em `~/Imagens/Wallpapers/` (`Pictures` vence se as duas tiverem), então funciona nos dois idiomas. Sem a imagem em nenhuma das duas, o `feh` não roda e o fundo fica como está.

## Ranquear os mirrors de novo

O `setup.sh` já ranqueia os mirrors na primeira execução. Mirrors mudam (ficam lentos, saem do ar), então depois você pode refazer só essa etapa:

```bash
bash mirrors.sh            # numa cópia do repo; ou: bash setup.sh --mirrors
bash mirrors.sh --dry-run  # só mostra o que faria
```

Sem uma cópia do repo (o `setup.sh` não clona mais para `~/Minhas-Paradas`), use o item "Ranquear os mirrors" do menu por `curl ... | bash` (veja "Rodar sem clonar"), que baixa o `mirrors.sh` e o `setup.sh` na hora.

- **Pacman (Arch, Arch Linux ARM, EndeavourOS, Artix, CachyOS, Manjaro; desktop e proot):** roda o ranking de novo, faz backup da `mirrorlist` em `.bak` e termina com `pacman -Syyu`, ou seja, **atualiza o sistema inteiro**. Pede root sozinho (como o `setup.sh`). Dentro do proot, rode como root.
- **Termux:** mede os mirrors de novo e roda `pkg --check-mirror update`. Não faz `pkg upgrade`. Rode como usuário normal.
- **Outras distros (apt, dnf, zypper, apk):** não há ranking para elas; o script avisa e sai sem mexer em nada.
- `SKIP_MIRRORS=1` continua mandando; `TERMUX_MIRROR_COUNT` também. O `mirrors.sh` usa o `setup.sh` da mesma pasta (o menu remoto baixa os dois).

## Simulação (--dry-run)

`bash setup.sh --dry-run` (ou `-n`) mostra o que o script faria sem alterar nada, nem precisa de root. Linhas `[dry]` são comandos que seriam executados e linhas `[sim]` são mensagens simuladas. Leituras (checar se um grupo, usuário ou repositório já existe) são feitas de verdade, então a saída reflete o estado atual da máquina. Como nada é baixado na simulação, os dotfiles aparecem como "copiaria <URL>" em vez de comparados com os existentes.

## Distros em proot (proot-distro)

O script detecta sozinho quando está dentro de um proot, em qualquer distro com `apt`, `dnf`, `zypper`, `pacman` ou `apk` (Debian, Ubuntu, Fedora, openSUSE, Arch Linux ARM, Alpine e afins). Os critérios são:

1. O nome do kernel traz `proot`. O proot-distro devolve algo como `6.17.0-PRoot-Distro` em `uname -r`, o mesmo nome que aparece no `fastfetch`.
2. Só no Arch Linux ARM: `ID=archarm` em `/etc/os-release` (ou `/etc/arch-release` em CPU ARM) e processo rastreado por ptrace.

O Arch x86_64 instalado pelo Termux em x86_64 cai no critério 1 (nome do kernel); se não for detectado, use `FORCE_PROOT=1`.

Se a detecção falhar, force com `FORCE_PROOT=1 bash setup.sh`. Rode como root (o `proot-distro login <distro>` já entra como root). Nesse modo o script:

1. Se a distro usa `pacman` (Arch Linux ARM e afins): ajusta o `/etc/pacman.conf` (com backup em `pacman.conf.bak`), comentando `CheckSpace` e `DownloadUser` e ativando a opção de desligar o sandbox do pacman (`DisableSandbox` no pacman 7.0; `DisableSandboxFilesystem` e `DisableSandboxSyscalls` no 7.1+). Também liga `Color` e `ILoveCandy` e desliga `NoProgressBar` (veja "O que o script faz"). Inicializa o chaveiro (`archlinuxarm` no ALARM, `archlinux` nas demais), ranqueia os mirrors (ALARM, Arch e as derivadas tratadas; veja "Antes de tudo"), roda `pacman -Syu` uma vez (no ALARM o `-Syyu` do ranking já faz esse papel) e reaplica o ajuste, porque o pacman novo pode trazer outras opções.
2. Instala `zsh git curl fastfetch micro fzf zoxide` (sem `sudo`, já que está como root) e gera os locales `pt_BR.UTF-8` e `en_US.UTF-8`, usados pelo `.zshrc`, se a distro tiver `locale-gen`.
3. Cria o usuário `gustavo` (home `/home/gustavo`, shell zsh, grupos `wheel`, `audio` e `video`) e troca o shell do root para zsh. Você escolhe a senha com `passwd gustavo`; se ela já estiver definida, é mantida.
4. **Instala o `sudo`** (se faltar) e libera o `gustavo` por `/etc/sudoers.d/10-gustavo`, validado com `visudo`, como nas distros de desktop (a senha continua sendo exigida). **Isso só funciona se o proot honrar o setuid**, e em muitos proots isso não acontece (o `sudo` instala, mas falha com `effective uid is not 0`). Por isso, no fim da fase o script **testa** o `sudo` como o `gustavo` (`sudo -n true`) e avisa se ele não executa. Nesse caso, para comandos de root abra uma sessão como root (`proot-distro login <distro>`, sem `--user`). Só o setup do `gustavo` não usa `sudo`: ele continua rodando sem ele, como antes.
5. Aplica os dotfiles de `Distro Proot/` no root e, via `su -l gustavo`, no `gustavo` (oh-my-zsh, powerlevel10k, plugins, `EDITOR`).
6. **Não** instala `paru`, Kitty, `fontconfig` nem fontes. A fonte é a do próprio Termux.

Depois do setup, o `.zshrc` do root pergunta se você quer atualizar o sistema e passa a sessão para o `gustavo` com `su - gustavo`. Se a troca falhar, você continua no root.

Para escolher o gerenciador de pacotes dessa atualização, o `.zshrc` não depende só do `/etc/os-release` (algumas imagens, como o ALARM do proot-distro, não têm esse arquivo). Ele tenta, em ordem: `ID` e depois `ID_LIKE` de `/etc/os-release` e de `/usr/lib/os-release`; arquivos-marcadores como `/etc/arch-release` e `/etc/debian_version`; e, por último, o gerenciador que existir no `PATH` (`pacman`, `apt-get`, `dnf`, `zypper`, `apk`). No `--dry-run` em modo proot, o script informa qual gerenciador o `.zshrc` vai usar e por qual critério, ou avisa se ele não reconheceria a distro.

Antes disso o `.zshrc` decide se está no Termux de verdade ou numa distro em proot, porque as variáveis do Termux (`TERMUX_VERSION` e `PREFIX`) podem vazar para dentro do proot. Se ele confiasse só nelas, o root cairia no ramo do Termux (`pkg update`) e nunca atualizaria. A ordem é: sem variáveis do Termux, não é Termux; kernel com `proot` em `uname -r`, é distro; `uname -o` igual a `Android`, é Termux; arquivos de distro (`os-release`, `arch-release` etc.), é distro; senão, só é Termux se o `pkg` existir. O `--dry-run` em modo proot avisa (`[!!]`) se o `.zshrc` cairia no ramo do Termux por engano. Para ver as decisões do `.zshrc` ao vivo, abra um shell com `ZSHRC_DEBUG=1 zsh`.

O nome `gustavo` está fixo nesse `.zshrc` (no `su - gustavo`). Com `NEW_USER=outro` o usuário é criado, mas a troca automática não acontece até você ajustar essa linha.

No Termux, rodar como root continua bloqueado de propósito.

## Termux

No Termux o script segue esta ordem, sem criar usuário:

1. **Mirror mais rápido.** O `pkg` não escolhe o mais rápido: ele descarta os mirrors que não respondem e sorteia um entre os que sobraram, então você pode cair num mirror do outro lado do mundo. O script mede o tempo de resposta de cada mirror que vem com o Termux (`$PREFIX/etc/termux/mirrors`) **em paralelo** (no máximo ~5 s no total, mesmo com mirrors fora do ar; mirrors repetidos são descartados), copia os **3 mais rápidos** para `$PREFIX/etc/termux/mirrors-setup`, aponta `chosen_mirrors` para essa pasta (o mesmo mecanismo do `termux-change-repo`) e roda `pkg --check-mirror update`. Com 3 no conjunto, o `pkg` troca sozinho se um cair. Se nenhum responder, ou se a instalação não tiver a pasta `mirrors`, o mirror atual é mantido. **Isso acontece no Termux da Play Store** (build não oficial, com repositório `termux.net`): a etapa é pulada com um aviso e o resto roda normalmente. No Termux do F-Droid (1.118.3) a medição funcionou.
2. **`pkg update` + `pkg upgrade -y`.** Instalar pacotes novos em cima de um Termux desatualizado mistura bibliotecas de versões diferentes. O `upgrade` roda com `--force-confdef --force-confold` (o dpkg mantém os seus arquivos de configuração em vez de perguntar, inclusive o `sources.list` com o mirror escolhido). Se falhar, o script para e manda rodar `termux-change-repo` (mirror fora do ar) e repetir.
3. **Repositórios adicionais:** `x11-repo`, `root-repo` e `tur-repo`, seguidos de um novo `pkg update` para os pacotes deles aparecerem. Os já habilitados são pulados.
4. Os pacotes de sempre (`zsh git curl fastfetch micro fzf zoxide`).
5. **Pacotes extras do Termux:** `termux-services` e `proot-distro`. Depois de instalado o `termux-services`, feche e abra o Termux de novo para o runit subir; aí use `sv-enable <serviço>`.
6. **Arch Linux ARM (aarch64) ou Arch Linux (x86_64) no proot-distro.** Em **aarch64** o script baixa o **rootfs oficial** do Arch Linux ARM (`http://os.archlinuxarm.org/os/ArchLinuxARM-aarch64-latest.tar.gz`) e a assinatura (`.sig`) **por inteiro, para uma pasta temporária local**, e confere a assinatura PGP com a chave do *Arch Linux ARM Build System* (fingerprint `68B3537F39A313B3E574D06777193F152BDBE6A6`, a mesma da [página oficial](https://archlinuxarm.org/about/package-signing)), buscada num keyserver (`keyserver.ubuntu.com`, com `keys.openpgp.org` de reserva) para um chaveiro temporário (o seu `~/.gnupg` não é tocado). Só depois de a assinatura ser boa, da chave fixada, sem chave expirada ou revogada, o script roda `proot-distro install --name archlinuxarm <arquivo local>` e apaga o download. Se qualquer passo falhar (download, `.sig` ausente, keyserver fora do ar, assinatura que não confere), **nada é instalado**: o script avisa e lista a falha no resumo final. O `gnupg` é instalado pelo `pkg` se faltar. Em **x86_64** nada muda: o `proot-distro` instala a imagem oficial `archlinux:latest` como `archlinux`. Outras arquiteturas (ex.: armv7) são puladas com um aviso. Se o container já existe (aparece em `proot-distro list` ou há a pasta dele), pula. Para entrar: `proot-distro login archlinuxarm`; lá dentro, rode o mesmo `setup.sh` como root (modo proot, cria o usuário e aplica os dotfiles de `Distro Proot`). O script **não** roda esse segundo passo sozinho. **Planejado:** outras opções de distro no proot virão depois; por enquanto só o Arch Linux ARM e o Arch Linux.
7. O resto do setup (oh-my-zsh, powerlevel10k, plugins, dotfiles, fonte, `EDITOR`, shell padrão).

Observações:

- **`science-repo`, `game-repo` e `unstable-repo` não são habilitados** de propósito: segundo a wiki do `termux-packages` (página *Mirrors*), esses canais foram incorporados ao repositório principal e não precisam mais ser adicionados.
- **O `tur-repo` não é oficial.** O Termux User Repository é mantido por outra organização e o time do Termux não dá suporte aos pacotes dele. Para tirá-lo, edite o array `TERMUX_REPOS` no `setup.sh`.
- Para acrescentar outros repositórios ou pacotes, edite os arrays `TERMUX_REPOS` e `TERMUX_EXTRA_PACKAGES` no começo do `setup.sh`.
- **Prefira o Termux do F-Droid ou do GitHub, não o da Play Store.** A Play Store tem uma build não oficial (fork), com repositório próprio (`termux.net`) e sem a pasta de mirrors. Nos testes do autor ela também mostrou `gitstatus failed to initialize` no powerlevel10k, o que não ocorreu no F-Droid (causa não confirmada; relato do autor, não reproduzido aqui).
- **O mirror muda a velocidade, não a segurança:** os pacotes são assinados (`termux-keyring`) e o `apt` confere a assinatura. Também não é "mais confiável" que o mirror oficial: o ganho é ficar com os mais próximos de você.
- **A medição olha latência, não banda:** ela baixa só o arquivo `Release` (pequeno) de cada mirror. Num mirror com boa latência e banda ruim o ranking pode errar; nesse caso use `TERMUX_MIRROR_COUNT=1` ou escolha à mão com `termux-change-repo` e rode com `SKIP_TERMUX_MIRROR=1`. No único teste real (F-Droid) o ganho de velocidade não ficou comprovado: os 3 mirrors escolhidos diferiam em 19 ms de latência e o download ficou na mesma faixa do mirror sorteado antes. O ranking também ignora o peso dos mirrors, então o CDN oficial pode ficar de fora do conjunto.
- **O rootfs do Arch Linux ARM é o oficial, não mais o do danhunsaker.** A imagem de terceiros `danhunsaker/archlinuxarm` (que, pelo relato do autor, deixou de ter suporte a ARM; não verifiquei) foi removida do script. O tamanho do download é considerável (use Wi-Fi) e ele recomeça do zero a cada execução (sem cache nem retomada); o tarball e o container ocupam espaço ao mesmo tempo até o fim da instalação (o tarball é apagado em seguida). A confiança vem da assinatura PGP com o fingerprint fixado no script, não do `http` do servidor nem do keyserver. Um rootfs instalado por arquivo local não gera `manifest.json` no `proot-distro`: `proot-distro login` funciona, mas `reset` e `run` não. O `--name` e a instalação por arquivo exigem um `proot-distro` recente; se o `pkg` do seu Termux trouxer uma versão antiga, atualize o pacote antes. Testado pelo autor num Termux real (aarch64): funcionou. Se o `.sig` deixar de existir no servidor, o script se recusa a instalar (falha fechada).
- O `--dry-run` mostra todos esses comandos sem executar nada.

## WSL

O WSL (1 e 2) não é uma VM comum: o Windows inicia o kernel direto, sem bootloader nem tela de boot. O script o detecta sozinho e muda o que faz.

**Detecção.** Basta um destes sinais: kernel (`uname -r`) ou `/proc/version` com `microsoft` ou `wsl`; `systemd-detect-virt` devolvendo `wsl`; interop do WSL (`/proc/sys/fs/binfmt_misc/WSLInterop` ou `/run/WSL`); as variáveis `WSL_DISTRO_NAME` ou `WSL_INTEROP`. O script mostra no log qual sinal usou. Se a detecção errar, `FORCE_WSL=1` força o modo WSL e `FORCE_WSL=0` desliga a detecção.

**O que muda no WSL:**

- **Sem GRUB, Plymouth e initramfs.** Os temas Minecraft são pulados; `--temas-minecraft` é ignorado com um aviso. O `--reverter-temas` continua valendo, para limpar vestígios de execuções antigas.
- **Sem Kitty, fontconfig e fonte.** Veja o parágrafo "Kitty e fonte" abaixo.
- **Locales continuam sendo gerados** e o `LANG`/`LC_MESSAGES` do sistema gravados, como nas outras distros.
- **Login automático** no `gustavo` (abaixo). O `sudo` e o usuário funcionam como numa distro de desktop.

**Login automático no WSL:** depois de criar o usuário `gustavo`, o script define `[user] default=gustavo` no `/etc/wsl.conf` (troca só essa chave, preserva as outras seções e guarda a cópia original em `/etc/wsl.conf.setup.bak`), e o WSL passa a abrir direto como ele em vez de root. O WSL só lê o `wsl.conf` ao iniciar a distro, então a mudança vale depois de reiniciá-la pelo Windows, no PowerShell ou cmd: `wsl --terminate <nome-da-distro>` (nome em `wsl -l -v`) ou `wsl --shutdown`. Para entrar como root quando precisar: `wsl -u root`. `WSL_SET_DEFAULT_USER=0` não mexe no `wsl.conf`. Precisa de um WSL razoavelmente novo (`wsl --update`); em versões muito antigas o `[user] default` não é lido.

**Kitty e fonte no WSL:** o terminal do WSL é do Windows (Windows Terminal etc.) e a fonte também, então o script não instala `kitty`, `fontconfig` nem a MesloLGS NF dentro da distro. No fim ele avisa para instalar a MesloLGS NF no Windows (os 4 `.ttf` de [powerlevel10k-media](https://github.com/romkatv/powerlevel10k-media)) e escolhê-la no Windows Terminal; sem isso o prompt do p10k mostra glifos quebrados. `WSL_INSTALL_GUI=1` instala tudo isso no Linux mesmo assim (útil para apps gráficos pelo WSLg).

## O que o script faz

Nas distros de desktop, as etapas 1 a 3 rodam como root; depois o script cria o usuário `gustavo` (seção acima) e as etapas 4 a 10 rodam como ele. A etapa 11 (temas Minecraft) e a pergunta final da etapa 12 voltam a rodar como root. No Termux tudo roda direto, sem criar usuário. No proot o fluxo é o da seção anterior (as etapas abaixo se aplicam, menos `paru`, Kitty e fontes).

**Antes de tudo: mirrors.** Cada distro usa a ferramenta que serve a ela. Nas que usam `pacman`, depois do ranking o script roda `pacman -Syyu`. É `-Syyu` e não só `-Syy`: atualizar o banco sem atualizar os pacotes é update parcial e quebra o sistema. `SKIP_MIRRORS=1` pula a etapa; `FORCE_MIRRORS=1` ranqueia de novo mesmo se a lista já foi gerada pelo `rate-mirrors`.

| Distro | Ferramenta | Arquivos |
| ------ | ---------- | -------- |
| Arch (`ID=arch`) | `rate-mirrors arch --max-delay=21600`, só `https` | `/etc/pacman.d/mirrorlist` |
| Arch Linux ARM (desktop ou proot) | `rate-mirrors archarm` (binário da release, abaixo) | `/etc/pacman.d/mirrorlist` |
| EndeavourOS | `rate-mirrors arch`: a `mirrorlist` dele é a do Arch | `/etc/pacman.d/mirrorlist`; a `endeavouros-mirrorlist` é do `eos-rankmirrors` e o script não mexe nela |
| Artix | `rate-mirrors artix --max-delay=21600`, só `https` | `/etc/pacman.d/mirrorlist`; a `mirrorlist-arch` não é tocada |
| CachyOS | `cachyos-rate-mirrors` (o mesmo do "Rank mirrors" do CachyOS Hello; é um wrapper do `rate-mirrors` e não aceita opções) | `/etc/pacman.d/mirrorlist` e `/etc/pacman.d/cachyos-mirrorlist`; guarda `*.bak` das duas |
| Manjaro | `pacman-mirrors --fasttrack 5` (ferramenta oficial; o `rate-mirrors` também tem subcomando `manjaro`, mas o script usa a do sistema) | `/etc/pacman.d/mirrorlist` |
| Fedora | sem ranking; liga `max_parallel_downloads=10` no `/etc/dnf/dnf.conf` (o padrão do dnf são 3). Mantém o valor se você já definiu um | `/etc/dnf/dnf.conf` |
| Debian, Ubuntu e derivadas | nada | — |
| Garuda e outras derivadas | nada: repositórios próprios, a lista do Arch não serve | — |

- **Debian e Ubuntu ficaram sem ranking de propósito.** O `rate-mirrors` não lista esses subcomandos, e o `apt` não tem o que reordenar sem fixar um mirror no `sources.list`. Fixar um mirror "mais rápido" medido uma vez é frágil (ele pode sair do ar ou ficar lento depois, e o `apt` não escolhe outro sozinho). Se você quiser mesmo assim, o caminho é `netselect-apt` (Debian) à mão, fora deste script.
- **Fedora sem `fastestmirror`.** O dnf já escolhe os mirrors por metalink, e o `fastestmirror=True` fez o dnf5 5.2.14 falhar com crash no download (bugzilla 2381859, corrigido no 5.2.15). Por isso o ajuste é só o paralelismo.
- **Manjaro:** o Pamac pode instalar um timer que reescreve a mirrorlist toda semana, desfazendo o ranking. O script não mexe nesse timer.
- **O ranking do CachyOS roda de novo a cada execução** se a `cachyos-mirrorlist` não trouxer o cabeçalho `# ARGS: ...rate-mirrors` (não conferi se o wrapper o grava). É só mais lento, não quebra nada.
- **Arch (x86_64):** o `rate-mirrors` vem do repositório oficial `extra`, e o ranking usa o subcomando `arch` com `--protocol https`. No EndeavourOS o pacote vem do `extra` do Arch, que ele também usa. No Artix não sei se o pacote existe nos repositórios dele (não conferi): se o `pacman -S` falhar, o script cai no binário da release (abaixo).
- **Arch Linux ARM (aarch64):** o pacote não existe no ARM, então o script baixa o binário estático da release `v0.34.1` do [rate-mirrors](https://github.com/westandskif/rate-mirrors/releases) (`aarch64-unknown-linux-musl`), **confere o sha256 fixado no script** e o executa de uma pasta temporária (nada é instalado no sistema). O ranking usa o subcomando `archarm` **sem** `--protocol https`, porque a lista oficial do ARM é toda `http` (os pacotes continuam assinados). No proot a etapa roda logo depois do chaveiro e **antes** do `pacman -Syu`, que vira o `-Syyu` dela (sem baixar tudo duas vezes). Em CPU que não seja aarch64 nem x86_64 (ex.: armv7), o script avisa e mantém os mirrors atuais. Se o download, o sha256 ou o ranking falharem, ele avisa e segue com a mirrorlist atual.

**pacman.conf, em qualquer Arch ou derivada x86_64 de desktop:** garante que `[core]`, `[extra]` e `[multilib]` estejam ativos, cada um com `Include = /etc/pacman.d/mirrorlist`. Cobre os três casos: seção comentada (`#[multilib]`), seção ativa sem `Include` e seção ausente. Seções que já têm `Include` ou `Server` não são tocadas, então rodar de novo não muda nada. O primeiro backup fica em `/etc/pacman.conf.setup.bak`; se algo mudou, o script roda `pacman -Syu` (nunca `-Sy` sozinho). Não mexe no Artix (repositórios próprios) nem em aarch64 (sem multilib). Se o arquivo de mirrors (`/etc/pacman.d/mirrorlist`, ajustável em `PACMAN_MIRRORLIST_INCLUDE`) não existir, o script não grava nada, porque um `Include` para um arquivo inexistente quebra o pacman. `SKIP_PACMAN_REPOS=1` pula a etapa; `--dry-run` mostra o diff.

**pacman.conf, cores e barra de progresso (Arch e derivadas de desktop, e proot com pacman):** liga `Color` e `ILoveCandy` (a barra de progresso em estilo Pac-Man) e desliga `NoProgressBar`, porque algumas distros vêm com eles ao contrário. Se a diretiva existe comentada (`#Color`), o script só descomenta; se não existe (é o caso do `ILoveCandy` na maioria das distros), insere em `[options]`; se `NoProgressBar` estiver ativo, comenta. Não depende do `SKIP_PACMAN_REPOS`, vale também no Artix e no aarch64, e rodar de novo não muda nada. Se ainda não houver backup, o script guarda o original em `/etc/pacman.conf.setup.bak` (no proot o `pacman.conf.bak` do ajuste do sandbox já cumpre esse papel). A mudança vale a partir do próximo `pacman` que você rodar. `--dry-run` mostra o que seria feito.

**Repositórios do CachyOS (Arch e EndeavourOS x86_64):** baixa `https://mirror.cachyos.org/cachyos-repo.tar.xz`, extrai e roda o `cachyos-repo.sh` oficial ([CachyOS/linux-cachyos](https://github.com/CachyOS/linux-cachyos)), que detecta o nível da CPU (x86-64-v3/v4/znver4) e ajusta o `pacman.conf` sozinho, e depois roda `pacman -Syu`. **Antes de rodar o instalador, tira um snapshot do snapper** (config `root`), porque o `cachyos-repo.sh` troca o `pacman` pelo fork do CachyOS e o `-Syu` seguinte pode trocar boa parte do sistema por builds otimizadas. Sem snapper, sem a config `root` (raiz em ext4, por exemplo) ou se o snapshot falhar, o script pergunta se você quer continuar sem ele (padrão: não; sem terminal a etapa é pulada). `CACHYOS_SEM_SNAPSHOT=1` continua sem perguntar. O snapshot cobre só a raiz: um `/boot` em partição separada (ESP) fica de fora. O instalador pode fazer perguntas, que aparecem no seu terminal. Pula se já for CachyOS ou se os repositórios já estiverem configurados. Em outras derivadas (Manjaro, Garuda etc.) fica desligado; `--cachyos-repo` (ou `CACHYOS_REPO=1`) força, `--sem-cachyos-repo` (ou `CACHYOS_REPO=0`) desliga.

**Kernel do CachyOS (só Fedora x86_64 de desktop, depois de tudo e antes dos temas Minecraft):** pergunta se você quer o kernel do CachyOS (padrão: não; sem terminal a etapa é pulada). Se aceitar (ou com `--kernel-cachyos`), habilita o COPR `bieszczaders/kernel-cachyos` (ou `bieszczaders/kernel-cachyos-lto` nas variantes `-lto`) e instala `kernel-cachyos` e `kernel-cachyos-devel-matched`, a receita do [CachyOS/copr-linux-cachyos](https://github.com/CachyOS/copr-linux-cachyos). O kernel novo entra ao lado do kernel do Fedora, que continua no menu do GRUB. O script confere antes: CPU com x86-64-v3 (v2 nas variantes `-lts`, `-lts-lto` e `-server`), nada de Silverblue/Kinoite (rpm-ostree) e Secure Boot desligado (com ele ligado o kernel só inicia se a chave estiver no MOK; `--kernel-cachyos` ignora o aviso). Com SELinux ligado roda `setsebool -P domain_kernel_load_modules on`. **NVIDIA:** o COPR não oferece mais módulos pré-compilados; use RPM Fusion (`akmod-nvidia`) ou Negativo17 e confira com `modinfo nvidia` no kernel novo. Não tira snapshot: um kernel a mais não precisa dele, e o antigo segue no menu. Reinicie e confira com `uname -r`.

1. Detecta o gerenciador de pacotes: `pkg` (Termux), `apt`, `zypper`, `dnf`, `pacman`, `apk` (Alpine e postmarketOS; veja a seção própria) ou `emerge` (Gentoo, que só lista os pacotes; veja a seção própria).
2. Pergunta (ou lê de `--shell`) qual shell instalar e instala `git curl fastfetch micro fzf zoxide` mais `zsh`, `fish` ou os dois (veja "Shell: zsh, fish ou ambos"; sem `--shell` e sem terminal, `zsh`). Um pacote indisponível não interrompe o script, só aparece na lista de falhas no final.
3. **Só em distros** (no WSL, sem `kitty` e `fontconfig`; veja a seção do WSL):
   - Instala `kitty` e `fontconfig`.
   - Gera os locales `pt_BR.UTF-8` e `en_US.UTF-8` do sistema e grava `LANG=pt_BR.UTF-8` e `LC_MESSAGES=en_US.UTF-8` em `/etc/locale.conf`. Arch e Debian/Ubuntu usam o `/etc/locale.gen` com `locale-gen` (Debian/Ubuntu instalam antes o pacote `locales`); Fedora instala `glibc-langpack-en` e `glibc-langpack-pt`; openSUSE instala `glibc-locale`; Alpine/postmarketOS (musl) instala `musl-locales` e grava em `/etc/profile.d/10-setup-locale.sh` (veja a seção do Alpine). No Debian/Ubuntu o `/etc/default/locale` também recebe as duas chaves (é o que o login lê). Só `LANG` e `LC_MESSAGES` são tocados: as outras linhas do arquivo ficam, e a cópia original vai para `<arquivo>.setup.bak`. `SKIP_LOCALES=1` pula a etapa; `SYS_LANG` e `SYS_LC_MESSAGES` trocam os valores.
4. No Arch/CachyOS, instala o `paru` (pelo repositório ou compilando o `paru` do AUR). O `paru-bin` não é usado: ele é pré-compilado e quebra (`libalpm.so.15: cannot open shared object file`) quando o pacman sobe de versão. Se já houver um `paru` que não executa, o script remove o `paru-bin` e recompila.
5. Se o zsh foi escolhido, clona o oh-my-zsh, o powerlevel10k (em `~/powerlevel10k`) e os plugins `zsh-autosuggestions`, `fast-syntax-highlighting` e `zsh-history-substring-search`. Se o fish foi escolhido, instala o Oh My Fish (instalador oficial), o tema `bobthefish` e os plugins de `FISH_OMF_PLUGINS`.
6. Baixa os dotfiles do repo, **só os arquivos necessários** (um `curl` por arquivo, de `raw.githubusercontent.com`; sem `curl`/`wget`, ou com `--clonar-repo`, clona o repo em `~/Minhas-Paradas`), e copia para o `$HOME`, cada ambiente da sua pasta:
   - Termux: `Termux/.zshrc` e `Termux/.p10k.zsh`.
   - Proot: `Distro Proot/.zshrc` e `.p10k.zsh`.
   - Distros de desktop: `Distro Normal/.zshrc`, `.p10k.zsh` e `.p10k-ascii.zsh`.
   - Com o fish escolhido: `Distro Normal/config.fish` para `~/.config/fish/config.fish` (com backup `.bak`); no Termux e no proot, em vez disso, o `conf.d/minhas-paradas.fish` (veja "Shell: zsh, fish ou ambos").
7. **Só em distros:** baixa e copia `.config/kitty/kitty.conf` para `~/.config/kitty/kitty.conf` e copia os wallpapers (seção "Wallpapers").
8. Define `EDITOR` e `VISUAL` como `micro` em `~/.zshenv`, se ainda não estiverem definidos (só com o zsh; no fish isso vai no `config.fish` da etapa 6).
9. Troca o shell padrão para o zsh (ou para o fish, se só ele foi escolhido). Nas distros de desktop e no proot isso já foi feito com `usermod -s` para o `gustavo` e para o root.
10. Instala a fonte MesloLGS NF:
    - Termux: baixa só a Regular, como `~/.termux/font.ttf`.
    - Distros: baixa Regular, Bold, Italic e Bold Italic (do repo `romkatv/powerlevel10k-media`) para `~/.local/share/fonts/MesloLGS-NF` e atualiza o cache com `fc-cache`.
11. **Só em distros, opcional:** instala os temas Minecraft (veja a seção abaixo). É a última etapa do setup.
12. **No fim, em qualquer ambiente:** pergunta `Deseja encerrar a sessão?`. Se você responder que sim, o script fecha o shell que o chamou (um `exit` dentro do script só encerraria o próprio script, então ele manda `SIGHUP` para o shell interativo que está acima, pulando `sudo`/`su`). Se responder que não, ou se não houver terminal para perguntar, mostra o aviso final de sempre (`Pronto. Entre como gustavo...`). Em `--dry-run` ele só informa que perguntaria.

## Temas Minecraft (GRUB + Plymouth)

Só em distros de desktop com bootloader: fora do WSL (veja a seção do WSL) e fora do Alpine/postmarketOS (veja a seção do apk, onde o `--temas-minecraft` é ignorado).

O script pergunta no começo se você quer instalar; `--temas-minecraft` (ou `MC_THEMES=1`) aceita sem perguntar e `--sem-temas-minecraft` (ou `MC_THEMES=0`) pula. Sem terminal para perguntar, o padrão é não instalar.

- **GRUB:** [minegrub-world-sel-theme](https://github.com/Lxtharia/minegrub-world-sel-theme). Copia o tema para `/boot/grub/themes` (`/boot/grub2/themes` no Fedora), define `GRUB_THEME`, `GRUB_TERMINAL_OUTPUT=gfxterm` e `GRUB_TIMEOUT_STYLE=menu` em `/etc/default/grub`, aplica os patches de ícone da entrada UEFI e do submenu "Advanced options" e roda o `grub-mkconfig`. Só funciona se o bootloader for o GRUB; em Limine ou systemd-boot essa parte é pulada com um aviso.
- **Plymouth:** [minecraft-plymouth-theme](https://github.com/nikp123/minecraft-plymouth-theme). Instala `plymouth` e o ImageMagick (no Fedora também `plymouth-plugin-script`), roda o `install.sh` do tema, adiciona o hook `plymouth` ao `HOOKS` do `/etc/mkinitcpio.conf` (Arch), acrescenta `quiet splash` ao `GRUB_CMDLINE_LINUX_DEFAULT` (no Fedora o `rhgb quiet` padrão já basta) e define o tema `mc` regenerando o initramfs (`mkinitcpio -P` no Arch; `plymouth-set-default-theme -R mc` no Debian, Ubuntu e Fedora). Em outros bootloaders, o script avisa para você acrescentar `quiet splash` à linha de comando do kernel por conta própria.
- Antes de mexer em qualquer coisa, tira um snapshot do snapper (config `root`), se existir.
- Cada arquivo alterado ganha uma cópia da versão original ao lado, como `<arquivo>.mc.bak`, criada só na primeira vez. Os `.mc.bak` ficam sem permissão de execução: o `grub-mkconfig` executa tudo que for executável em `/etc/grub.d`, e um backup executável duplicaria as entradas do menu. (Versões antigas do script deixavam esses backups executáveis; rodar o script de novo com `--temas-minecraft` corrige e regenera o `grub.cfg`.)
- Atualizações do pacote do GRUB podem sobrescrever os patches de ícone em `/etc/grub.d`; rode o script de novo para reaplicá-los.

### Reverter: `bash setup.sh --reverter-temas`

Desfaz tudo e sai (não executa mais nada do setup). Mostra o que vai fazer, pergunta antes (padrão: não) e tira um snapshot do snapper, se existir. Suporta `--dry-run`.

- `/etc/default/grub` volta para a cópia `.mc.bak`. **Edições que você fez nele depois de instalar os temas se perdem**; refaça-as depois.
- `30_uefi-firmware`, `10_linux` e `mkinitcpio.conf` não voltam para a cópia velha: o script remove só o trecho que ele mesmo acrescentou (`--class uefi`, `--class submenu`, hook `plymouth`). Assim uma atualização do pacote que veio depois não é desfeita.
- Apaga o tema do GRUB e os arquivos do tema do Plymouth (tema `mc`, fonte Minecraft, configs do dracut/mkinitcpio e o hook do initramfs-tools), reseta o tema padrão do Plymouth, regenera o initramfs (`mkinitcpio -P`, `update-initramfs -u -k all` ou `dracut -f --regenerate-all`) e o `grub.cfg`.
- Os pacotes `plymouth` e `imagemagick` continuam instalados.
- Sem vestígios dos temas, não faz nada. Sem terminal para perguntar, não altera nada.

## Backups

Se já existir um dos arquivos de configuração e ele for diferente do repo, o original é guardado ao lado dele como `.bak` (por exemplo `~/.zshrc.bak`). Se o `.bak` já existir, o script usa `.bak.1`, `.bak.2` e assim por diante, sem sobrescrever backups antigos. Isso vale também para o `kitty.conf`.

O script pode ser executado várias vezes: repositórios já clonados (oh-my-zsh, powerlevel10k, plugins) só são atualizados, arquivos idênticos ao repo não são copiados de novo e fontes já instaladas são ignoradas.

Como o repo é a fonte da verdade, alterações feitas direto no `~/.zshrc` ou no `kitty.conf` são sobrescritas na próxima execução (com backup). Edite os arquivos aqui.

## nvidia.sh

Script à parte do `setup.sh` (use um sem o outro, se quiser) para o driver NVIDIA em notebook ou desktop. Tem duas etapas:

```
./nvidia.sh                     # etapa 1: relatório de detecção, somente leitura
./nvidia.sh --env               # imprime NV_CHAVE=valor (eval "$(./nvidia.sh --env)")
./nvidia.sh install --dry-run   # etapa 2: mostra o plano e os comandos, sem alterar nada
./nvidia.sh install             # instala (mostra o plano e pede confirmação)
```

`source ./nvidia.sh` só carrega as funções (depois, `nv_detect_all`). Não rode o `install` como root (o `--dry-run` pode): o `makepkg` e o `paru` recusam root e o script chama `sudo` quando precisa.

**Etapa 1, detecção.** Lê o ambiente (recusa Termux, proot, container, WSL e sistema imutável), a distro (Arch, Debian, Ubuntu e Fedora, mais derivadas pelo `ID_LIKE`), as GPUs (híbrida, BusID, arquitetura estimada pela faixa do Device ID e se o módulo open serve), o estado do driver, o bootloader, o gerador de initramfs, o Secure Boot (só avisa), os headers do kernel e os repositórios.

**Etapa 2, instalação.** Escolhe o driver pela arquitetura da GPU:

| GPU | Driver |
| --- | ------ |
| Turing, Ampere, Ada, Hopper | Módulos **open** (padrão recomendado pela NVIDIA); `--proprietary` troca, mas só em Fedora, Ubuntu e Debian: no Arch o driver 590 trocou `nvidia` e `nvidia-dkms` por `nvidia-open` e `nvidia-open-dkms`, e o script recusa (saída 14) antes de mexer no sistema |
| Blackwell | Só **open** |
| Maxwell, Pascal, Volta | Ramo legado **580xx** (proprietário, DKMS pelo AUR); o ramo atual não as suporta |
| Kepler ou mais antiga, ou Device ID desconhecido | Não escolhe sozinho (saída 14): confirme a arquitetura e use `--open` ou `--proprietary` |

Passos, nesta ordem: credenciais (`sudo -v`), snapshot antes, pacotes, parâmetros do kernel, initramfs, PRIME e snapshot depois.

**`/boot` com modo 700.** O `archinstall` monta a ESP com `dmask=0077`, e um usuário comum não consegue nem olhar dentro do `/boot` (`stat -c %a /boot` mostra `700`). Sem root, a detecção do bootloader não enxergaria o `grub.cfg` nem o `limine.conf`. Nesse caso o `install` pede a senha do `sudo` logo no início, **também no `--dry-run`** (senão o plano sairia errado), e lê e edita esses arquivos com `sudo`. Se o sudo não funcionar, ele para (saída 13) em vez de seguir às cegas. O relatório da etapa 1 nunca pergunta senha: só avisa que a detecção pode estar incompleta e sugere rodar `sudo -v` antes. Com o `/boot` em 755 nada muda.

- **Pacotes (Arch):** roda `pacman -Syu` completo (o Arch não suporta upgrade parcial), confere os nomes com `pacman -Si` e instala `nvidia-open` mais `nvidia-utils` e `nvidia-settings`. Usa DKMS (`nvidia-open-dkms`, com os headers) se o kernel não for o `linux`, com `--dkms` ou no ramo legado. Instala `lib32-nvidia-utils` se o `[multilib]` estiver ativo (senão avisa: Steam e Wine ficam sem as libs de 32 bits). O ramo legado vem do AUR pelo `paru`; se ele não existir, o script o compila da fonte.
- **Pacotes (Fedora, Ubuntu, Debian):** RPM Fusion e akmod no Fedora, `apt` no Debian e Ubuntu. Só em `--dry-run`: a execução real exige `--allow-untested`.
- **Parâmetros do kernel:** `nvidia-drm.modeset=1` e `nvidia-drm.fbdev=1`, pelo bootloader detectado (GRUB, com `grubby` no Fedora; ou Limine). Sem bootloader suportado, grava em `/etc/modprobe.d`. Com mais de um bootloader, para (saída 14) e pede `--bootloader=grub|limine|none`.
- **Initramfs:** `mkinitcpio -P`, `dracut --force --regenerate-all` ou `update-initramfs -u -k all`, conforme o sistema.
- **Snapshot:** par pre/post do snapper (config `root`). Sem snapper, pede confirmação; `--no-snapshot` desliga. Se o `snap-pac` estiver instalado, o script avisa que o pacman já tira snapshots.
- **PRIME (notebook híbrido, Wayland):** render offload. No Arch instala o `nvidia-prime` e use `prime-run <programa>` (na Steam: `prime-run %command%`). Fora do Arch, mostra as variáveis manuais. `--no-prime` desliga.
- Cada arquivo editado ganha um backup `*.nvsh-bak-*` ao lado, e o script pode rodar de novo. Se um passo falhar, nada é desfeito sozinho: ele diz onde estão o snapshot e os backups.

Opções do `install`:

| Opção | O que faz |
| ----- | --------- |
| `-n`, `--dry-run` | Mostra o plano e os comandos, sem alterar nada |
| `--open`, `--proprietary` | Força o tipo de módulo (o legado 580xx não tem versão open). No Arch o `--proprietary` é recusado (saída 14) |
| `--dkms` | Usa pacotes DKMS mesmo no kernel `linux` (Arch) |
| `--bootloader=X` | `auto` (padrão), `grub`, `limine` ou `none` |
| `--no-prime`, `--no-snapshot` | Não configura PRIME / não tira snapshot |
| `--reconfigure` | Só kernel/modeset, initramfs e PRIME (pula os pacotes) |
| `--ignore-managed` | Ignora a recusa em distros que gerenciam o driver sozinhas |
| `--allow-untested` | Permite execução real em Fedora, Ubuntu e Debian |
| `-y`, `--yes` | Responde "sim" às perguntas do script (`pacman` e `paru` continuam perguntando) |

Códigos de saída: `0` ok, `2` uso incorreto, `10` sem GPU NVIDIA, `11` ambiente sem suporte, `12` distro não suportada (inclui Alpine e postmarketOS: o driver proprietário é só glibc, e no musl só o nouveau funciona), `13` recusado por política, `14` não consigo decidir com segurança, `15` um passo falhou, `16` cancelado.

Recusa por política (`13`): rodar o `install` real como root; distro que gerencia o driver sozinha (`chwd`, `mhwd`, `nvidia-inst`...), porque a ferramenta nativa conhece melhor os pacotes e o kernel; Fedora, Ubuntu e Debian sem `--allow-untested`.

Fora do escopo por enquanto: sessão X11 (PRIME sync e `xorg.conf` estão nos planos), Secure Boot (o script só avisa que o módulo precisa ser assinado) e o driver instalado pelo `.run` da NVIDIA (ele pede para você removê-lo antes). Se a GPU dedicada estiver desligada pela BIOS (modo "integrated only" de alguns notebooks), ela some do barramento PCI e nenhum script a detecta.

## OXWM

`oxwm-setup.sh` instala o OXWM, um gerenciador de janelas X11, **compilado da fonte**, e a sua configuração, com os atalhos migrados do Caelestia (Hyprland). Funciona em Arch, Debian/Ubuntu, Fedora, openSUSE e Alpine (e derivadas); não usa mais o AUR (`oxwm-git`, `paru`, `yay`). O OXWM ainda não compila com o Zig 0.17.x, então o script instala o **Zig 0.16.0** do tarball oficial. O `.config/oxwm/config.lua` tem que estar **ao lado** do script (como no repo).

```
bash oxwm-setup.sh [--startx] [--dm=sddm|lightdm] [--sem-sistema]
```

Sem opções, o script pergunta como iniciar o OXWM: `startx`, SDDM, LightDM ou nenhum (dá para combinar `startx` com um gerenciador de login; só um gerenciador vale).

| Opção | O que faz |
| ----- | --------- |
| `--startx` | Cria `~/.xinitrc` para iniciar com `startx` (o antigo vira `.xinitrc.bak-<data>`) |
| `--dm=sddm`, `--dm=lightdm` | Instala e habilita o gerenciador de login. Vale a partir do próximo boot (não derruba a sessão aberta) e o script mostra como voltar ao anterior |
| `--sem-sistema` | Só copia os arquivos do usuário: sem pacotes, sem `/etc` e sem gerenciador de login |

O que faz (sem `--sem-sistema`), depois de pedir confirmação:

- Instala os pacotes que faltam (Xorg, `rofi`, `dunst`, `i3lock`, `maim`, `ffmpeg`, `kitty`, `micro`, `thunar`, `btop`, `playerctl`, `brightnessctl`, `ttf-jetbrains-mono-nerd` e outros); os que não existirem são listados, sem travar. No Arch usa o `pacman` (não precisa mais de `paru` nem `yay`).
- **Zig 0.16.0:** baixa `zig-<arq>-linux-0.16.0.tar.xz` de `ziglang.org`, confere o SHA-256 (fixo no script, do `index.json` oficial; aborta se não bater), extrai em `/usr/local/lib/zig-0.16.0` e cria o link `/usr/local/bin/zig`. Só `x86_64` e `aarch64`. Se o Zig 0.16.0 já estiver nesse caminho, não baixa de novo. O zig dos repositórios da distro (por exemplo o 0.17.x) não é instalado nem usado: o build chama `/usr/local/bin/zig` pelo caminho completo.
- **OXWM:** instala as dependências de compilação (`git`, `curl`, `tar`, `xz`, `pkg-config` e os pacotes de desenvolvimento do X11, Xft, FreeType, Fontconfig e Xinerama), baixa do `tonybanters/oxwm` o **commit fixado** no script (`OXWM_COMMIT`, hoje `301f68a`, OXWM 0.13.0), compila com `zig build -Doptimize=ReleaseSmall` num prefixo temporário e copia o resultado para `/usr/local`. **Aviso de atualização:** antes de instalar qualquer coisa (e antes do "Continuar?"), o script consulta o HEAD do OXWM no GitHub (`git ls-remote`, só leitura); se houver commits depois do fixado, mostra os dois hashes e o link de comparação e segue com o fixado (você responde `N` para parar). Novidades do OXWM não entram sozinhas: para usar uma, troque `OXWM_COMMIT` no começo do `oxwm-setup.sh` depois de conferir que ela compila com o Zig 0.16.0. Sem `git` ou sem rede, a checagem só avisa que foi pulada. Se você já tem o `oxwm-git` do AUR instalado, o de `/usr/local/bin` passa na frente no `PATH`; remova o do AUR (`sudo pacman -R oxwm-git`) para não ficar com dois.
- Cria `/etc/X11/xorg.conf.d/40-flat-accel.conf` (mouse sem aceleração).
- Cria `/usr/share/xsessions/oxwm.desktop` se o build do OXWM não o instalou (só com `--dm`).

Sempre, também com `--sem-sistema`: copia o `config.lua` para `~/.config/oxwm/` (o antigo vira `config.lua.bak-<data>`) e cria os scripts `screenshot.sh` (tela cheia ou região, copia para a área de transferência), `record.sh` (grava a tela, com ou sem som do sistema; rode de novo para parar) e `powermenu.sh` (menu de energia no `rofi`) em `~/.config/oxwm/scripts/`. A sessão do Hyprland continua intacta.

O `config.lua` usa Super como tecla principal, tags 1 a 8 normais e 9 a 12 "especiais" (`mus`, `com`, `todo`, `sys`: música, comunicação, tarefas e monitor do sistema). Como o OXWM não tem scratchpad, os especiais são tags comuns alternadas por atalho (Super+M, D, R e Ctrl+Shift+Esc). Super+C abre o app do Claude (`claude-desktop`), Super+Shift+R recarrega a configuração, e o wallpaper (`feh`) é o `Lua E Terra.jpg`, procurado em `~/Pictures/Wallpapers/` e depois em `~/Imagens/Wallpapers/` (o `setup.sh` copia para lá; veja "Wallpapers"). Para outra imagem, ajuste a variável `wallpaper` (caminho relativo a essas pastas).

## Caelestia

`caelestia-setup.sh` instala o [Caelestia](https://github.com/caelestia-dots/caelestia) (shell + Hyprland) e aplica a sua config. Só para Arch e derivadas: precisa de `paru` ou `yay` (o `caelestia-cli` vem do AUR; o "Setup completo" do menu instala o `paru`). Os arquivos de `.config/caelestia/` têm que estar **ao lado** do script (como no repo).

```
bash caelestia-setup.sh [--so-atalhos] [--dry-run]
```

| Opção | O que faz |
| ----- | --------- |
| `--so-atalhos` | Não instala nada: só copia `hypr-vars.lua`, `hypr-user.lua` e `shell.json` para `~/.config/caelestia/`. Serve para reaplicar depois de editar, ou numa máquina que já tem o Caelestia |
| `--dry-run`, `-n` | Mostra o que seria feito (linhas `[dry]`) sem alterar nada |

O que faz, nesta ordem:

1. Instala o `caelestia-cli` com `paru` ou `yay`, se o comando `caelestia` ainda não existe.
2. Roda `caelestia install`, o instalador oficial. Ele é **interativo** (pergunta, por exemplo, se quer fazer backup da config e quais componentes instalar) e é ele quem instala o shell e coloca a config do Hyprland em `~/.config/hypr`. **Por isso o repo não carrega essa pasta**: o próprio Caelestia manda não editar o `~/.config/hypr` (dá conflito nas atualizações), e só os seus overrides entram em `.config/caelestia/`.
3. Copia `hypr-vars.lua`, `hypr-user.lua` e `shell.json` de `.config/caelestia/` para `~/.config/caelestia/`, **depois** do instalador. Um arquivo que já existe e difere do repo vira `<nome>.bak-<data>_<hora>`; um igual fica como está.
4. Baixa o logo `CachyOS.svg`, que o `shell.json` usa, para `~/Pictures/CachyOS.svg` (do [thesvg](https://github.com/glincker/thesvg), pelo jsDelivr), se o arquivo ainda não existe. Se o download falha, só avisa: o shell funciona sem o logo.

O Caelestia lê esses arquivos por cima da config dele: o `hypr-vars.lua` devolve uma tabela que é mesclada sobre o `variables.lua` padrão (só entra o que difere), o `hypr-user.lua` é carregado por último e o `shell.json` configura o shell. O que está nos seus:

| Arquivo | O que muda em relação ao padrão do Caelestia |
| ------- | -------------------------------------------- |
| `hypr-vars.lua` | Terminal em Super+Enter (o padrão é Super+T; o terminal continua o padrão do Caelestia, `foot`); navegador `zen-browser` com `flock`, para não abrir duas janelas; o editor (o padrão do Caelestia, `codium`) sai do Super+C e vai para o Super+I (`kbEditor`) |
| `hypr-user.lua` | Mouse sem aceleração (`flat`), teclado `br`, o monitor `eDP-1` fixo em 1920x1080@60, posição 0x0, escala 1, e o atalho Super+C, que abre o Claude Desktop (`claude-desktop`; no padrão do Caelestia o Super+C abre o editor, que o `hypr-vars.lua` moveu para o Super+I) |
| `shell.json` | Transparência ligada e o logo `/home/gustavo/Pictures/CachyOS.svg` |

- **Dependem da sua máquina:** o monitor `eDP-1` (a tela interna do notebook; numa máquina sem esse nome a regra não faz efeito) e o caminho do logo: o `shell.json` fixa `/home/gustavo/Pictures/CachyOS.svg`, então o logo só aparece no usuário `gustavo` (o script baixa o SVG para o `~/Pictures` de quem o roda).
- **O script não instala** o `zen-browser`: o `caelestia install` pergunta pelo componente `zen`; confira que o navegador está instalado, senão o Super+W não abre nada. O mesmo vale para o `claude-desktop` do Super+C e para o `codium` do Super+I: o script não instala nenhum dos dois, e sem o comando no `PATH` o atalho não faz nada.
- **Vale a partir da próxima sessão do Hyprland:** saia e entre de novo.
- **Para mudar algo**, edite o arquivo em `.config/caelestia/` do repo e rode `bash caelestia-setup.sh --so-atalhos`. Os nomes das chaves do `hypr-vars.lua` são os do `variables.lua` do Caelestia: uma chave errada é ignorada em silêncio, e o teste **não** confere isso.
- **Testes:** `bash tests/caelestia.test.sh`.

## MangoWC

`mango-setup.sh` instala o [MangoWC](https://github.com/mangowm/mango) (compositor Wayland; o pacote se chama `mangowm`) e as ferramentas que o seu `.config/mango/config.conf` chama, e aplica o config em `~/.config/mango/config.conf`. Fica no menu em **Instalação e configuração → Gerenciadores de janela → MangoWC**, junto do OXWM e do Caelestia.

```
bash mango-setup.sh [--sem-sistema] [--dry-run]
```

| Opção | O que faz |
| ----- | --------- |
| `--sem-sistema` | Só copia o `config.conf`: sem pacotes e sem repositórios. É o único modo em distros sem pacote do MangoWC |
| `--dry-run`, `-n` | Mostra o que seria feito (linhas `[dry]`) sem alterar nada |

| Distro | O que o script faz |
| ------ | ------------------ |
| Arch e derivadas | `pacman -S --needed` nas ferramentas do config e `paru` ou `yay` para o `mangowm-git` (AUR). Sem nenhum dos dois, para com erro antes de instalar qualquer coisa |
| Fedora (e derivadas) | Habilita o repositório [Terra](https://terra.fyralabs.com) se o `terra-release` ainda não existe (com o `--nogpgcheck` da documentação do Terra, só nessa instalação) e instala o `mangowm` e as ferramentas. A documentação do MangoWC só cita o Fedora; em derivadas o passo do Terra pode falhar |
| Gentoo | **Não roda o `emerge`**: lista os passos (GURU, `package.accept_keywords` para `gui-libs/scenefx` e `gui-wm/mangowm`, `emerge gui-wm/mangowm`) e as ferramentas; só aplica o config |
| Outras (Debian/Ubuntu, openSUSE, Alpine...) | Recusa, a não ser com `--sem-sistema`: compilar exige `wlroots` 0.19 e `scenefx` 0.4 compilados à mão |

Depois do "Continuar?" o script instala o que a distro tem, lista o que não achou (`wlogout`, por exemplo, em algumas) e copia o config; o `config.conf` que já existe e difere vira `config.conf.bak-<data>_<hora>`, e um igual fica como está. Se o `Tom Clancy.jpg` (o wallpaper do autostart) não estiver em `Pictures/Wallpapers` ou `Imagens/Wallpapers`, avisa; `bash setup.sh --wallpapers` copia.

**Dependências do `config.conf`** (nomes do Arch; é o que o `mango-setup.sh` instala):

| Para | Pacotes |
| ---- | ------- |
| Aplicativos (Super+Enter, W, E, Ctrl+Alt+V) | `kitty`, `firefox`, `thunar`, `pwvucontrol` |
| Launcher, emoji e clipboard (Super+Space, Super+., Super+V) | `rofi` (com suporte a Wayland: a partir da 2.0, ou `rofi-wayland` em distros com rofi antigo), `rofi-emoji`, `cliphist`, `wl-clipboard` |
| Wallpaper (autostart) | `swaybg` |
| Captura, cor e gravação | `grim`, `slurp`, `flameshot`, `hyprpicker`, `wf-recorder` |
| Mídia, volume e brilho | `playerctl`, `wireplumber` (o `wpctl`), `brightnessctl` |
| Sessão (Super+L, Ctrl+Alt+Del) | `swaylock`, `wlogout`, e `systemctl` (systemd) para o Super+Shift+L |

**O script não instala** o `vscodium` (Super+I) nem o `claude-desktop` (Super+C): não estão nos repositórios oficiais. Sem eles, esses dois atalhos não abrem nada.

**Pendências do `config.conf` que o script não corrige** (é o seu arquivo): (1) nada roda `wl-paste --watch cliphist store`, então o histórico do Super+V fica vazio; uma linha `exec_once=sh -c 'wl-paste --watch cliphist store'` resolve; (2) o `flameshot` no Wayland costuma precisar de um portal (`xdg-desktop-portal-wlr`) e não há nenhum no autostart; (3) o `monitor_rule` fixa `DP-1` em 1920x1080@75: numa tela com outro nome (a interna de notebook, `eDP-1`, ou `Virtual-1` numa VM) a regra não faz efeito; (4) o comentário do cabeçalho manda validar com `mango -c ... -p`, mas essa flag não consta na documentação que conferi: confirme com `mango -h` antes.

- **Testes:** `bash tests/mango.test.sh`. O `mango-setup.sh` **nunca rodou num sistema com o MangoWC de verdade**: os nomes dos pacotes e o repositório Terra vêm da documentação do projeto, não de uma instalação.
- **Em VM**, o MangoWC (wlroots 0.19 com scenefx) precisa de aceleração gráfica 3D no convidado (virtio-gpu com virgl no QEMU/virt-manager, ou 3D ligado no VMware); sem ela pode nem iniciar. Não testei isso.

## Backup de discos

`backup-disco.sh` faz o backup bit a bit de um **disco inteiro** (tabela de partições, bootloader e dados) para um arquivo `.img.zst` e o restaura depois. É o passo a passo do guia "GUIA BACKUP E RESTAURAÇÃO SSD" (SystemRescue, `ddrescue` e `zstd`) em forma de script interativo. Pelo menu: **Backup**, no menu pai. Direto: `bash backup-disco.sh limpar|backup|restaurar [opções]`.

| Comando | Onde rodar | O que faz |
| ------- | ---------- | --------- |
| `limpar` | No sistema normal, **antes** do backup | 1. cache de pacotes (`paccache -rk1` e `-ruk0` no Arch, `eclean-dist -d` no Gentoo, `apt clean` + `autoremove` no Debian/Ubuntu, `dnf clean all` + `autoremove` no Fedora); 2. `journalctl --vacuum-size=200M`; 3. snapshots do snapper (btrfs): lista, você digita os números a apagar e ele espera a remoção com `btrfs subvolume sync /`; 4. `fstrim -av`, **sempre por último** |
| `backup` | No live boot (SystemRescue, boot com `copytoram`) | Escolhe o disco de origem e a partição de destino, monta o destino em `/mnt/destino`, roda `ddrescue` para `<nome>.img` com o `<nome>.log`, confere o log, comprime com `zstd -T0 -19 --rm`, testa com `zstd -t`, faz `sync` e `umount` |
| `restaurar` | No live boot | Escolhe a partição onde está o backup, o arquivo (`.img.zst` ou `.img`) e o disco a sobrescrever; só grava depois de você **digitar o caminho do disco**. Usa `zstd -d <arquivo> -c \| dd of=<disco> bs=4M status=progress conv=fsync` |

Opções: `--dry-run` (mostra, com `[sim]`, só os comandos que mudam algo; os discos ainda são listados), no `limpar` `--sem-cache`, `--sem-journal`, `--sem-snapshots` e `--sem-fstrim`, no `backup` `--nivel=N` (1 a 19; padrão 19, 12 se o PC for fraco) e `--sem-compressao` (deixa o `.img`). Variáveis: `BACKUP_DIR_NAME` (pasta dentro do destino; padrão `BACKUP DISCOS RÍGIDOS`, a do guia) e `BACKUP_MNT` (onde monta; padrão `/mnt/destino`); as duas continuam valendo quando o script se reabre com `sudo`/`doas`.

Travas de segurança (o script recusa em vez de perguntar):

- **O disco de origem do backup e o disco a sobrescrever não podem ter nada montado nem swap em uso** (confere cada partição e volume dentro dele com `findmnt` e `swapon`; qualquer dúvida conta como "em uso"). Por isso o backup só roda no live boot: no sistema rodando a raiz está montada. Se o `lsblk` falhar, também recusa.
- O destino do backup nunca é uma partição do próprio disco de origem, e **FAT32 é recusado** (não guarda arquivo de mais de 4 GiB). exFAT, NTFS e ext4 servem.
- Espaço livre: recusa se o destino não comporta o `.img` (descontando o que já existe numa retomada) e avisa quando não sobra espaço para o `.zst` coexistir com ele.
- O nome padrão do backup leva a data (`backup_ssd_AAAAMMDD`), para o de hoje não esbarrar no de ontem; se for retomar um backup, digite o mesmo nome (a mensagem de erro diz qual). Nome do backup só com letras, números, `.`, `_` e `-`. Já existindo o `.img.zst` sem o `.img` (backup anterior já comprimido), ele recusa. Já existindo o `.img` ou o `.log`: se o `.log` não termina com `# Finished`, pergunta se retoma de onde parou (o `ddrescue` continua sozinho; com um `.zst` no caminho, recusa antes, porque o `zstd` falharia no fim); se o `.log` é de um backup **acabado e limpo** (só blocos `+`), **oferece só comprimir** o `.img` que já existe, sem ler o disco de novo (útil quando a compressão foi interrompida; um `.zst` parcial que tenha sobrado é apagado, porque o `.img` completo é a fonte; o disco de origem ainda é perguntado, mas não é lido, e o script avisa no fim); em qualquer outro caso (log com setores ruins, `--sem-compressao`) recusa, porque o `ddrescue` reaproveitaria o log e não copiaria nada (é o aviso do guia sobre renomear o log antigo).
- Depois do `ddrescue`, o log precisa ter **um único bloco `+`**: com qualquer setor ruim ele para antes de comprimir e mantém o `.img`. O `--rm` do `zstd` só apaga o `.img` depois de gravar o `.zst`.
- Na restauração: recusa disco menor que a imagem (o tamanho vem de `zstd -lv`; se o `zstd` não informar, só avisa) e mostra modelo e serial antes de pedir o caminho do disco.
- Ids do snapper só entram como números ou intervalos (`12`, `116-138`); o `0` (sistema atual) e qualquer outra coisa são recusados. O `limpar` não usa `btrfs subvolume delete` direto, para não desincronizar o snapper (como avisa o guia).

Desvios do guia, de propósito:

- O ponto de montagem é sempre `/mnt/destino` (o guia mistura `/mnt/` e `/mnt/destino`).
- A restauração de um `.img` sem compressão usa `dd`, não `ddrescue`: pelo que se sabe, o `ddrescue` só grava num disco com `-f`, que o guia não traz (o `dd` é o que o guia já usa na restauração comprimida).
- Não automatiza: gravar a pendrive do SystemRescue (parte 2 do guia, uma vez só), o `paru -Sc` do AUR (roda como usuário), o `btrfs balance` e a remoção de órfãos do pacman (opcionais no guia). Também não faz o boot no SystemRescue: rode o menu de lá (`curl -fsSL https://raw.githubusercontent.com/V0LtagE1z/Minhas-Paradas/main/menu.sh \| bash`, precisa de rede).
- A lista de destinos mostra só **partições** com sistema de arquivos (não discos formatados sem tabela de partições, LVM nem LUKS).

O backup do Termux (`Termux/Backup_Termux.sh` e `Backup-Restore.sh`) entra pela mesma tela Backup, só no Termux (veja "Backup do Termux").

## Backup do Termux

Dois scripts em `Termux/`, em **bash** (o `run_script` do menu usa bash, e um Termux recém-instalado ainda não tem zsh), ligados à tela **Backup** do menu (só no Termux; veja "Menu"). Também rodam direto: `bash Termux/Backup_Termux.sh` e `bash Termux/Backup-Restore.sh`. Precisam do `zstd` (se faltar, o script roda `pkg install -y zstd`) e do acesso ao armazenamento do celular (`termux-setup-storage`). O `pv` é opcional: sem ele só some a barra de progresso.

- **`Backup_Termux.sh [--dry-run] [--nivel=N]`** faz o backup de `home` e `usr` com `tar` e `zstd` (padrão `-19`; `--nivel=12` poupa um celular fraco) em `~/storage/shared/Documents/termux_backup_<data>_<hora>.tar.zst`. Fica de fora o atalho `home/storage`, o **conteúdo** de `home/.cache` e os `.deb` baixados do apt (`usr/var/cache/apt/archives/*.deb`); as pastas continuam. O arquivo nasce como `.partial` e só ganha o nome final depois de passar no `zstd -t`, então uma falha nunca deixa um backup de aparência válida. Sem o armazenamento do celular ele recusa (e não cria nada), em vez de gravar o backup dentro do próprio Termux. O primeiro membro do `tar` é um `termux-backup.info` com a arquitetura (`uname -m`).
- **`Backup-Restore.sh [--dry-run] [arquivo.tar.zst]`** restaura em cima de `home` e `usr`. Sem argumento lista os `termux_backup_*.tar.zst` de `Documents` (o mais novo primeiro; Enter escolhe o primeiro) e pergunta qual. Antes de tocar em qualquer coisa ele **confere o arquivo inteiro** (`zstd -t`) e **recusa se a arquitetura do backup for diferente da deste Termux** (um `usr` de outra arquitetura deixaria o Termux sem um binário que rode). Pede confirmação (`s`; Enter ou qualquer outra coisa cancela), extrai e só diz "concluída" se o `tar` terminou sem erro. Backups do script antigo (sem o `termux-backup.info`) restauram, com um aviso de que a arquitetura não pôde ser conferida. `--dry-run` faz as conferências e mostra o comando, sem extrair. Depois de restaurar, feche o Termux à força e abra de novo.
- Variáveis (para teste ou outra pasta): `BACKUP_DIR` (pasta dos backups), `TERMUX_FILES` e `UNAME_M`.

## Versões e tags

O projeto segue o [Versionamento Semântico](https://semver.org/lang/pt-BR/) e o `CHANGELOG.md` tem uma seção por versão (`## [0.19.1] - 2026-11-30`). Abaixo de 1.0.0, novidade ou mudança de comportamento sobe o MINOR e só correção sobe o PATCH. A data é a do merge na `main`.

Cada PR traz a sua própria seção, com a linha `` Branch `x`, PR #N. `` logo abaixo do título (o número só se sabe depois de abrir a PR, então entra num segundo commit). É essa linha que o `criar-tags.sh` lê. Para lançar:

1. Mescle a PR com **Create a merge commit** (o script procura o commit `Merge pull request #N from ...`).
2. `git checkout main && git pull`
3. `bash criar-tags.sh`. Ele cria a tag anotada `vX.Y.Z` de cada versão que ainda não tem, no commit de merge do PR (ou no `` commit `hash` `` citado, se estiver na `main`), e pula as que já existem. `--dry-run` só mostra o que faria; `--enviar` também roda `git push origin --tags`, o que exige login no GitHub (token ou `gh auth login`).

A `0.1.0` não tem tag: é só o ponto de partida do changelog, sem PR nem commit. O script precisa de um clone completo (recusa clone raso) e da branch `main` local.

## Limitações

- O `criar-tags.sh` só reconhece PR mesclado como merge commit (squash e rebase mudam o título do commit e ele não os acha), e o `--enviar` só foi testado contra um remoto local, não contra o GitHub.
- O `emerge` (Gentoo) ainda não é suportado.
- O `nvidia.sh` foi testado só com cenários simulados, sem hardware NVIDIA no desenvolvimento; só o Arch tem execução real prevista (Fedora, Ubuntu e Debian ficam em `--dry-run`). Rode `./nvidia.sh install --dry-run` e leia o plano antes de instalar.
- O `oxwm-setup.sh` é para X11, compila um commit fixo do OXWM com o Zig 0.16.0 fixo (as atualizações do OXWM só entram quando você troca `OXWM_COMMIT`; se um commit novo exigir outro Zig, o build falha e o script para), e o `config.lua` espera o wallpaper e o `claude-desktop` do seu usuário. Nunca rodou de verdade aqui: o download do Zig e a compilação do OXWM não foram testados (veja o CHANGELOG).
- O `mango-setup.sh` nunca rodou com o MangoWC de verdade (nomes de pacote e repositório Terra vêm da documentação do projeto); o Gentoo só recebe a lista de passos. Veja "MangoWC" para as pendências do `config.conf`.
- O `caelestia-setup.sh` nunca rodou de verdade, e a URL do logo (jsDelivr) nem chegou a ser aberta no desenvolvimento (se o download falhar, o script só avisa) (sem Arch, `paru` nem Hyprland no desenvolvimento): foi testado com `pacman`, `paru` e `caelestia` de mentira, e os dois `.lua` só foram carregados contra uma API `hl` de mentira (o `shell.json` só teve o JSON validado). O `caelestia install` não tem opção documentada para rodar sem perguntas, então o script o deixa interativo. Só Arch e derivadas (fora delas, instale o Caelestia à mão e use `--so-atalhos`).
- O `backup-disco.sh` foi testado só com `lsblk`, `findmnt`, `ddrescue`, `zstd`, `dd` e `snapper` de mentira (e o `lsblk` e o `findmnt` reais num sistema sem partições, só para conferir a leitura da saída). O `ddrescue`, o `zstd`, o `dd` e o `snapper` de verdade nunca rodaram com ele, nem com um disco real. O guia diz que o `fstrim` zera os blocos livres: isso depende do SSD (nem todo disco devolve zeros para blocos descartados), então o tamanho do backup comprimido não é garantido. Faça primeiro com `--dry-run` e, se der, com um disco pequeno ou uma pendrive.
- O backup do Termux (`Backup_Termux.sh` e `Backup-Restore.sh`) foi testado com `tar`, `zstd` e `pv` de verdade, mas numa árvore de Termux de mentira num Linux comum; **nunca rodou num Termux real** (aparelho, `termux-setup-storage`, `pkg install zstd`, o `usr` de verdade). Faça um backup e um `Backup-Restore.sh --dry-run` antes de confiar nele. O restore **não apaga** o que foi instalado depois do backup (os arquivos novos continuam lá, e o banco do `dpkg` volta ao de antes) e não guarda o estado atual: se a extração falhar no meio, o Termux fica misturado. Ele também leva junto o Arch do `proot-distro` (que mora dentro de `usr`), o que pode pesar vários GB.
- Os dotfiles são baixados de `raw.githubusercontent.com` sem checksum, e da `main` por padrão (`DOTFILES_REF` fixa um commit). Sem rede para o GitHub o setup não aplica os dotfiles; só o aviso aparece.
- O `setup.sh` não copia o `Termux/.zsh_history` nem os temas `*.auto.conf` do Kitty; só `.zshrc`, `.p10k.zsh` e o `kitty.conf`.
- O suporte ao fish (`--shell=fish` ou `ambos`) foi escrito e testado em `--dry-run` e, de verdade, só a fase do usuário num Ubuntu com o fish 3.7 (Oh My Fish, tema `bobthefish`, plugin `z`, segunda rodada sem repetir nada, o fish abrindo sem erro e com `EDITOR=micro`). Não foram testados: o `useradd`/`usermod` com o fish como shell de login numa distro de verdade, o Termux e o Gentoo com fish, o `fzf --fish`, o `zoxide init fish` e o `fastfetch` do `config.fish` (não estavam instalados nesse teste; os blocos são protegidos por `type -q`), o ramo do fish 4 (`bind ctrl-space`; só o do fish 3.x foi exercitado) e o `config.fish` fora da distro normal. O `config.fish` é um porte só do essencial do `.zshrc` da Distro Normal (sem p10k, sem os aliases do plugin `git`); o do Termux e o do proot não foram portados. O Oh My Fish usa a versão estável mais recente (canal `stable`) e não é atualizado pelo script.
- O suporte ao `apk` não foi testado num Alpine ou postmarketOS de verdade (veja "Validação" na seção do Alpine). Wolfi e Chimera são recusados de propósito.
- Os temas Minecraft e o `--reverter-temas` foram validados com `--dry-run` e com testes em arquivos de exemplo (instalar, reverter e comparar com os originais: `/etc/default/grub`, `mkinitcpio.conf` e `/etc/grub.d`), mas não num boot de verdade. Teste primeiro no Arch com GRUB; Fedora, Debian e Ubuntu só foram escritos a partir da documentação dos dois temas.
- Encerrar a sessão fecha o shell (ou o terminal) que chamou o script; não faz logout da sessão gráfica.
- O modo proot foi escrito para qualquer distro com `apt`, `dnf`, `zypper`, `pacman` ou `apk`, mas só foi validado com `--dry-run`. Teste de verdade em cada distro antes de confiar (o `su -l gustavo` e o `useradd` dependem de como o proot emula usuários).
- Nas distros de desktop o setup é sempre aplicado ao usuário `gustavo`, e não ao usuário que rodou o script. Para rodar de novo depois, basta executar o script outra vez (por root ou por qualquer usuário com `sudo`, inclusive o próprio `gustavo`). No proot, rode de novo como root.
- Termux não cria usuário.
- O sudo do `gustavo` exige senha. A exceção é a instalação do `paru` no Arch/CachyOS, descrita acima. No proot o `gustavo` recebe o mesmo sudoers, mas o `sudo` só executa se o proot honrar o setuid (o script testa e avisa).
- No proot, a detecção por ptrace só vale para o Arch Linux ARM; nas outras distros ela depende do nome do kernel trazer `proot` (ou de `FORCE_PROOT=1`).
- O `.zshrc` do proot tem `gustavo` fixo no `su - gustavo`; veja a seção do proot.
- O `fastfetch` não existe nos repositórios do Debian 12 e do Ubuntu 22.04. Nessas versões ele aparece como falha e o `fastfetch` na primeira linha do `.zshrc` mostra "command not found" a cada terminal novo.
- O Kitty e as fontes só são instalados em distros. No Termux a fonte é trocada pelo `termux-reload-settings`, sem `fc-cache`.
- Em terminais que não sejam o Kitty, você precisa selecionar **MesloLGS NF** nas preferências do terminal. O `kitty.conf` já aponta para ela.
- O `.zshrc` define `LANG=pt_BR.UTF-8` e `LC_MESSAGES=en_US.UTF-8`. Em instalações mínimas sem esses locales gerados, alguns programas mostram avisos.

## Licença

Apache License 2.0. Veja o arquivo `LICENSE`.
