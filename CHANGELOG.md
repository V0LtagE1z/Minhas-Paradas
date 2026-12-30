# Changelog

Mudanças notáveis do `setup.sh` e do repositório. Formato inspirado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/); as versões seguem o [Versionamento Semântico](https://semver.org/lang/pt-BR/). Abaixo de 1.0.0 vale o item 4 do SemVer: novidades e mudanças de comportamento sobem o MINOR (`0.Y.0`) e só correções sobem o PATCH (`0.Y.Z`); a 1.0.0 fica para quando as opções, as variáveis de ambiente e o menu forem declarados estáveis. A data de cada versão é a do merge na `main`.

## [0.25.0] - 2026-12-30

Branch `ci/forgejo-actions`.

### Adicionado

- **CI com Forgejo Actions.** Workflow próprio em `.forgejo/workflows/ci.yml`, com execução no runner do homelab, mantendo o workflow do GitHub independente.
- **Executor compartilhado de CI.** `scripts/ci/run-tests.sh` centraliza a verificação de sintaxe Bash, execução de `tests/*.test.sh` e ShellCheck. Cada plataforma mantém seu próprio ambiente e configuração de Actions.

## [0.24.0] - 2026-12-26

Branch `ci/github-actions`, PR #46.

### Adicionado

- **CI com GitHub Actions e Dependabot.** O workflow valida a sintaxe Bash, executa toda a suíte `tests/*.test.sh` e roda ShellCheck; o Dependabot verifica semanalmente as GitHub Actions.

### Corrigido

- **Quebra de texto do `menu.sh`.** A quebra agora é feita pelo Bash no locale UTF-8, preserva palavras longas e não divide caracteres multibyte; a caixa usa a largura real do terminal (até 72 colunas).
- **Centralização do menu.** A altura é contada a partir do quadro efetivamente montado, em vez de fórmulas separadas para menu, confirmação e submenu.
- **Testes do menu.** Em 36 e 40 colunas, verificam a presença da última palavra de uma descrição longa; também conferem caracteres UTF-8 e a largura da caixa em terminal estreito.

## [0.23.0] - 2026-12-11

Branch `mangowc-menu-wm`, PR #43.

### Adicionado

- **`mango-setup.sh`: instala o MangoWC e aplica o `.config/mango/config.conf`.** Arch e derivadas: `pacman -S --needed` nas ferramentas que o config chama e `paru` ou `yay` para o `mangowm-git` (AUR; sem helper, para antes de instalar qualquer coisa). Fedora: habilita o repositório Terra (se o `terra-release` não existe) e instala o `mangowm`. Gentoo: **não roda o `emerge`**; lista os passos (GURU, `package.accept_keywords`, `gui-wm/mangowm`). Outras distros: recusa, a não ser com `--sem-sistema` (só o config). `--dry-run`, pedido de confirmação, backup do config que já existe e difere (`config.conf.bak-<data>_<hora>`) e aviso se o wallpaper `Tom Clancy.jpg` do autostart não estiver em `Pictures/Wallpapers` ou `Imagens/Wallpapers`. Os pacotes que a distro não tem são listados, sem travar.
- **Tela "Gerenciadores de janela" no menu** (Instalação e configuração → Gerenciadores de janela): OXWM, Caelestia e MangoWC num lugar só. Um gerenciador novo é uma linha `item` na tela `wm`, uma função `sub_<nome>` e a linha de dependências no `run_script` (README, "Adicionar outro gerenciador de janela ao menu"). `MENU_START=wm` abre direto nela (só para teste). O submenu do MangoWC tem a simulação e "instalar tudo | só config" (nas distros sem pacote, `--sem-sistema` já vem fixo).
- **`menu.sh` reconhece o Gentoo** como família (`FAM=gentoo`), para o submenu do MangoWC oferecer a lista de passos lá.
- **`tests/mango.test.sh`:** `pacman`, `paru`, `dnf`, `rpm` e `sudo` de mentira num `HOME` temporário: Arch e derivada (ordem pacman → paru, o que o pacman não tem só é listado), Fedora com e sem o Terra, Gentoo sem chamar o `emerge`, distro sem pacote, `--sem-sistema`, `--dry-run`, resposta "n", sem helper do AUR, mango já instalado, backup do config, aviso do wallpaper. Conferido quebrando o script de propósito (nome do pacote e `emerge` no Gentoo): o teste falha.
- **`tests/menu.test.sh`:** casos da tela nova (o `q` volta uma tela por vez e ao item certo), do submenu do MangoWC em cada família, da rota sem clone (baixa só o `mango-setup.sh` e o `config.conf`), da tela em terminal estreito, e a verificação de que Termux e proot não mostram a tela.

### Alterado

- **O OXWM e o Caelestia saíram da lista da Instalação** e passaram para a tela nova: o item "Gerenciadores de janela" ocupa a posição do OXWM, e "Mostrar todas as opções", "Reiniciar", "Desligar", "Fechar este terminal" e "Sair do menu" sobem uma posição (as sequências de teclas do `tests/menu.test.sh` foram ajustadas).
- **`q` volta ao lugar de onde se entrou** com uma pilha de telas (antes só havia um nível: Instalação e Backup voltavam ao pai).
- README: seção "MangoWC" (opções, o que cada distro faz, tabela de dependências do `config.conf`, pendências), "Adicionar outro gerenciador de janela ao menu", linhas do `mango-setup.sh`, do `tests/mango.test.sh` e da pasta `.config/mango/` nas tabelas, e a limitação.

### Testado e não testado

- **Testado:** `bash -n` em `menu.sh` e `mango-setup.sh`; `tests/mango.test.sh` (passa, e falha quando o script é quebrado de propósito); `tests/menu.test.sh` com as mesmas duas causas de falha que a `main` já tinha (abaixo).
- **Não testado:** o `mango-setup.sh` com o MangoWC de verdade. Os nomes (`mangowm-git`, `mangowm`, `gui-wm/mangowm`) e o repositório Terra vêm da documentação do projeto, que não consegui abrir por inteiro (a página do AUR e o Arch Wiki bloquearam a leitura). Nada foi instalado numa VM; **este é o teste que falta antes do PR**.

### Já falhava na `main` (não alterado aqui)

- **`tests/menu.test.sh`:** 22 falhas de "…" em terminal de 40 colunas, todas da mesma linha: o motivo "Nem no WSL, Termux, proot-distro, Alpine" do item "Reverter temas Minecraft" tem 40 caracteres e a caixa só comporta 34. Encurtar o texto resolve. Com o item "Gerenciadores de janela" ocupando uma posição a menos, uma sequência do teste no WSL passou a cair no "Mostrar todas" e a pegar essa mesma linha (uma falha a mais, mesma causa). Mais uma: um caso espera "Não funciona neste sistema" e o menu escreve "nesse sistema".
- **`config.conf` do MangoWC** (README, "MangoWC"): o histórico do Super+V fica vazio (nada roda `wl-paste --watch cliphist store`), não há portal para o `flameshot`, o `monitor_rule` é do `DP-1`, e a flag `-p` do cabeçalho não consta na documentação.

## [0.22.0] - 2026-12-08

Branch `shell-zsh-fish-escolha`, PR #42.

### Adicionado

- **`setup.sh` deixa escolher o shell: zsh, fish ou ambos** (`--shell=zsh|fish|ambos`, variável `SETUP_SHELL`). Sem a opção, o script pergunta logo no começo, antes de pedir o `sudo` (`1) zsh  2) fish  3) ambos`); sem terminal, no `--dry-run` e nos modos que não instalam shell (`--dotfiles`, `--wallpapers`, `--mirrors`, `--reverter-temas`) a resposta é zsh, ou seja, **quem não usa a opção continua com o comportamento de sempre**. A escolha é repassada por variável às fases seguintes (reexecução como root, fase do usuário, proot).
- **Oh My Fish.** Com fish ou ambos, o script instala o `fish`, roda o instalador oficial do Oh My Fish com `--noninteractive` (ele só escreve `~/.config/fish/conf.d/omf.fish`; o `config.fish` não é tocado), instala o tema `bobthefish` e ativa-o (`FISH_OMF_THEME`; `default` mantém o do OMF) e os plugins de `FISH_OMF_PLUGINS` (separados por espaço; padrão: nenhum). O que já está no `~/.config/omf/bundle` é pulado, e com o OMF já instalado o script não o reinstala nem roda `omf update`. Nomes de plugin fora de letras, números e `. _ / : -` são ignorados com aviso.
- **`Distro Normal/config.fish`: porte do essencial do `.zshrc` para o fish**, aplicado em `~/.config/fish/config.fish` com backup `.bak` se o seu for diferente (mesma regra do `.zshrc`; segunda rodada não muda nada). Tem `LANG=pt_BR.UTF-8` e `LC_MESSAGES=en_US.UTF-8`, `EDITOR`/`VISUAL=micro`, saudação do fish desligada, `fastfetch` ao abrir, `zoxide init fish --cmd cd`, sugestão em cinza aceita com Ctrl+Espaço e `fzf --fish` (só com o fzf 0.48 ou mais novo); tudo que depende de programa é protegido por `type -q` e o que é de terminal fica em `status is-interactive`. **Não portado:** powerlevel10k (no fish: `omf theme`), aliases do plugin `git` do oh-my-zsh e o limite de 20 caracteres da autosugestão; o que o fish já faz sozinho (sugestão, realce, busca no histórico, Alt+←/→) não precisou de código.
- **Termux e proot** não têm `config.fish` no repo (o `.zshrc` deles faz detecção de ambiente e oferece atualizar o sistema, o que não foi portado): lá o script cria só o `~/.config/fish/conf.d/minhas-paradas.fish` (`EDITOR`/`VISUAL=micro`, `zoxide` e `fzf`), que nunca é sobrescrito.
- **`menu.sh`: escolha do shell por opção.** `--zsh`, `--fish`, `--ambos` (e `--both`, `--shell=zsh|fish|ambos`; `--zsh --fish` juntos = ambos; `-h`/`--help`; opção desconhecida sai com código 2). O `run_script` acrescenta `--shell=<escolha>` a toda chamada do `setup.sh` (Setup completo, "Dotfiles: só aplicar", "Reverter temas Minecraft"), menos quando o submenu já pôs o seu; os outros scripts não recebem nada. Também funciona por `curl ... | bash -s -- --fish`. O submenu do Setup completo ganhou a opção **Shell** (a última: `perguntar|zsh|fish|ambos`; com a opção de linha de comando o primeiro valor vira `opção (fish)`). Sem nenhuma opção o menu se comporta como antes.
- **`tests/shells.test.sh`:** `apt-get` e `emerge` de mentira, tudo em `--dry-run` (só zsh, só fish, ambos, tema e plugins por variável, valor inválido, o proot e a lista de atoms do Gentoo), mais uma execução real e offline de `--dotfiles --shell=fish` (um repo git local faz o papel do GitHub) que confere a aplicação do `config.fish`, o `.bak` do arquivo antigo, que a segunda rodada não faz outro backup e que o fish abre com o arquivo (`fish -n` e `fish -ic` conferindo saudação vazia, `EDITOR` e `LC_MESSAGES`). Conferido por mutação: quatro defeitos inseridos de propósito (zsh sempre na lista de pacotes, shell de login sempre zsh, sem a promoção do proot e sobrescrever o arquivo do fish) derrubam o teste, e tirar a chamada que aplica o `config.fish` derruba oito verificações; o `--dry-run` sozinho não enxerga o último.
- **`tests/menu.test.sh`:** casos novos para as opções (cada forma, `--zsh --fish` nas duas ordens, `--help`, opção inválida com código 2, o `--shell=` no Dotfiles e no Reverter temas e **não** no mirrors, a opção Shell do submenu com e sem opção de linha de comando, girar os valores e não duplicar o `--shell=`). Mutação: tirar o repasse no `run_script` derruba 9 verificações e fazer o `--ambos` marcar só o zsh derruba 3.

### Alterado

- **Shell de login.** `create_user`, `set_root_shell` e `set_default_shell` (Termux, Gentoo) usam o zsh se ele estiver entre os escolhidos e o fish só quando é o único. Com `ambos` o zsh continua sendo o shell de login e o fish fica à parte (`fish`, ou `chsh -s $(command -v fish)`). O helper `zsh_shell_path` virou `shell_path <nome>` (o antigo nome continua existindo).
- **Lista de pacotes.** O `zsh` sai de `PACKAGES` se for só fish, e o `fish` entra se for fish ou ambos (`shell_packages`, usado pelo `install_packages` e pela lista do Gentoo; `GENTOO_ATOM` ganhou `app-shells/fish`). Só fish: não clona oh-my-zsh nem powerlevel10k, não copia `.zshrc`/`.p10k.zsh`, não grava o `~/.zshenv` e não mostra o aviso do `p10k configure`. As mensagens finais do Termux e do Gentoo citam o shell de login.
- **Proot: `fish` vira `ambos`, com aviso.** O `.zshrc` do root é quem repassa a sessão para o `gustavo` e oferece atualizar o sistema; sem o zsh o root ficaria sem isso.
- `--dotfiles --shell=fish` só aplica o `config.fish`; com `ambos` aplica os dois; sem `--shell` o `--dotfiles` segue só do zsh. O item do menu "Dotfiles: só aplicar" cita o `config.fish` na descrição.
- README: seção "Shell: zsh, fish ou ambos", subseção "Escolher o shell por opção" no Menu, o `config.fish` na tabela de dotfiles, a opção e as variáveis nas tabelas, as etapas 2, 5, 6, 8 e 9 de "O que o script faz", as linhas dos testes e as limitações.

### Testado e não testado

- **Testado:** `bash -n`; `tests/shells.test.sh`; `--dry-run` com `--shell=zsh`, `fish` e `ambos` num Ubuntu (a lista de pacotes, o `useradd`, o shell do root, os clones e as chamadas do `omf` de cada caso); e **de verdade, a fase do usuário** (`--user-phase`, como `nobody`, num `HOME` temporário, com o fish 3.7 do Ubuntu): o instalador oficial rodou, o `bobthefish` foi instalado e ficou como tema (`~/.config/omf/theme`), o fish abriu sem erro com `EDITOR=micro` e `omf version` respondendo, a segunda rodada pulou o Oh My Fish e o tema (`já instalado`) e manteve o `conf.d` (isso foi antes do `config.fish`: hoje, na distro normal, o arquivo aplicado é o `config.fish`; o caminho novo está no `tests/shells.test.sh`), e um plugin (`z`) foi instalado por `FISH_OMF_PLUGINS`, com o nome inválido `../x;y` recusado. **O `config.fish`, de verdade no fish 3.7:** `fish -n` sem erro; `fish -ic` com saudação vazia, `EDITOR=micro`, `LANG` e `LC_MESSAGES` certos; e **a tecla Ctrl+Espaço num pty**: com uma sugestão do histórico na linha, ela a aceita e o comando roda completo (sem a tecla roda só o que foi digitado). A primeira sintaxe que escrevi (`bind \c@`) deu erro de sintaxe no fish 3.7 e foi trocada por `bind -k nul` (fish 3) / `bind ctrl-space` (fish 4). **O menu:** `--help`, opção inválida (código 2), `curl | bash -s -- --help`, `sh menu.sh --help`, e ponta a ponta o `menu.sh --fish` chamando o `setup.sh` de verdade em `--dry-run` (`bash setup.sh --sem-encerrar --dry-run --shell=fish` → Oh My Fish e `Distro%20Normal/config.fish`). Os outros testes do repo seguem como estavam: `caelestia.test.sh` e `menu.test.sh` falham neste ambiente (`rm: command not found` no `PATH` do teste e a largura do terminal), **com o mesmo número de falhas no código original**, então não vêm desta mudança.
- **Testado por você (8/dez/2026), numa máquina real:** instalou todas as opções de shell (zsh, fish e ambos) e deu tudo certo; a distro e os detalhes não foram informados. **Não testado** (fora o que você cobriu acima, que não detalhou): `useradd`/`usermod` com o fish como shell de login numa distro de verdade (só `--dry-run`); o Termux e o Gentoo com fish (só a lista de atoms e as mensagens, em `--dry-run`); `fzf --fish`, `zoxide init fish --cmd cd` e o `fastfetch` do `config.fish` (nenhum dos três estava instalado no ambiente de teste; os blocos são protegidos por `type -q`); o ramo do fish 4 do atalho (`bind ctrl-space`; só o do fish 3.x foi exercitado); o prompt interativo de escolha do `setup.sh` (precisa de `/dev/tty`); e o menu numa TUI real com as opções (só com as teclas de um arquivo e a saída sem cor). O `menu.test.sh` falha neste ambiente com as mesmas 23 verificações do código original (verificado antes e depois da mudança, linha por linha); nenhuma falha nova.

## [0.21.1] - 2026-12-05

Branch `gentoo-emerge-avn`, PR #41.

### Alterado

- **Gentoo: o comando impresso agora é `emerge -avn <atoms>`** (era `emerge --ask --noreplace <atoms>`): as mesmas opções em forma curta (`-a` pergunta antes, `-n` = `--noreplace`, pula o que já está instalado) mais o `-v`, que mostra versões e USE flags antes de você confirmar. Só muda o texto impresso: o script continua sem rodar o `emerge`.
- README: o comando e uma frase explicando `-a`, `-v` e `-n`; `tests/gentoo.test.sh` confere a nova linha.

### Testado e não testado

- **Testado:** `bash -n`; `tests/gentoo.test.sh`, e voltar a opção antiga no script derruba o teste. **Num Gentoo de verdade:** o menu remoto (`curl .../menu.sh | MENU_REF=gentoo-emerge-avn bash`, sem `sudo`) imprimiu `emerge -avn <atoms>`; a segunda rodada não mudou nada (dotfiles iguais, wallpaper mantido, fonte reconhecida pelo fontconfig, sem o falso aviso do `fc-list`); e `emerge -avnp` com a lista resolveu os 9 atoms sem erro: 16 pacotes no plano (11 novos, 5 reinstalações de bibliotecas X que não estão na lista, 8 binários).
- **Não testado:** a instalação de verdade (sem `-p`), o Gentoo com systemd (o código não olha o init), o aviso de falta de `git`/`curl` e a recusa de root num Gentoo real.
- **Aviso fora do escopo, visto nesse teste:** o `emerge` imprimiu `setlocale: unsupported locale setting`. Os dotfiles definem `LANG=pt_BR.UTF-8` e `LC_MESSAGES=en_US.UTF-8`, e no Gentoo o script não gera locales de propósito; gere-os à mão em `/etc/locale.gen` com `locale-gen`.

## [0.21.0] - 2026-12-05

Branch `gentoo-lista-pacotes`, PR #40.

### Adicionado

- **`setup.sh` reconhece o Gentoo (`emerge`) e lista os pacotes em vez de recusar.** Antes o `detect_pm` morria com "Gerenciador de pacotes não suportado" e nem o `--dotfiles` chegava a rodar. Agora, com `emerge` no `PATH` (e nenhum dos outros gerenciadores), o script imprime `emerge --ask --noreplace <atoms>` com os atoms da lista (`PACKAGES` e, em desktop fora do WSL, `DESKTOP_PACKAGES`; o mapa nome para atom é o `GENTOO_ATOM` no começo do script) e, se `git` e `curl` existem, aplica a parte do usuário (`run_user_steps`: oh-my-zsh, powerlevel10k, plugins, dotfiles, kitty.conf, wallpapers, `EDITOR`, fontes). Sem `git`/`curl` avisa e não aplica nada. Não instala pacotes, não cria usuário, não gera locales, não mexe em sudo, bootloader nem mirrors; recusa rodar como root e recusa `--mirrors` e `--reverter-temas`. O `--dotfiles` passa a funcionar no Gentoo.
- **`tests/gentoo.test.sh`:** `emerge` de mentira e `PATH` sem os outros gerenciadores, `git` e `curl`. Cobre a detecção e a lista de atoms no `--dry-run`, o aviso com o HOME intacto quando falta `git`/`curl` (como `nobody`, via `setpriv`, se o teste roda como root), a recusa como root, a recusa de `--mirrors` e `--reverter-temas` e a mensagem antiga sem `emerge`. Conferido por mutação: três defeitos inseridos de propósito (sem a checagem de `git`/`curl`, um atom errado e sem a recusa de root) derrubam o teste.

### Corrigido

- **Falso aviso "MesloLGS NF não apareceu no fc-list" (todas as distros de desktop).** O `setup.sh` roda com `set -o pipefail`, e `fc-list | grep -qi ...` devolvia 141 (SIGPIPE): o `grep -q` sai no primeiro match, o `fc-list` ainda tinha linhas a escrever e o `if` tratava a fonte, já instalada e reconhecida, como ausente. Visto num Gentoo de verdade (`fc-match` achava a fonte e o `50-user.conf` estava habilitado). Agora o `grep` não usa `-q` e consome a saída inteira. Os outros `| grep -q` do script leem saídas curtas (`proot-distro list`, `snapper list-configs`) e ficaram como estão. Sem teste automático para isso: o ponto depende do `fc-list` real e do tamanho da lista de fontes do sistema.

### Alterado

- README: linha do `emerge` na tabela de gerenciadores (a frase "o `emerge` não é suportado" saiu), seção "Gentoo (emerge)", linha do teste, comando de testes e passo 1 de "O que o script faz".

### Testado e não testado

- **Testado:** `bash -n`; `tests/gentoo.test.sh`; `--dry-run` com um `emerge` de mentira; e **num Gentoo de verdade (OpenRC), rodando o `setup.sh` como usuário normal**: reconheceu o `emerge`, imprimiu a lista de atoms, clonou oh-my-zsh, powerlevel10k e os três plugins, copiou `.zshrc`, `.p10k.zsh`, `.p10k-ascii.zsh` e `kitty.conf`, copiou o wallpaper para `Imagens/Wallpapers`, definiu `EDITOR`/`VISUAL=micro` e baixou as 4 fontes MesloLGS NF (`fc-match` e `eselect fontconfig` confirmaram a fonte). Esse teste achou o falso aviso do `fc-list` descrito em "Corrigido".
- **Não testado:** o `emerge` de verdade com a lista: os atoms (`app-shells/zsh`, `dev-vcs/git`, `net-misc/curl`, `app-misc/fastfetch`, `app-editors/micro`, `app-shells/fzf`, `app-shells/zoxide`, `x11-terms/kitty`, `media-libs/fontconfig`) foram escritos de memória: rode `emerge -pv` na lista. O script não confere se o atom existe na sua árvore nem se já está instalado (`--noreplace` cuida do segundo). Também não foram rodados num Gentoo real: o caminho com systemd (o código não olha o init), o aviso de falta de `git`/`curl`, a recusa de root e a correção do `fc-list` (testada só em laboratório: `pipefail` com `grep -q` devolve 141, sem o `-q` acha).

## [0.20.0] - 2026-11-30

Branch `criar-tags`, PR #39.

### Adicionado

- **`criar-tags.sh`: cria as tags git `vX.Y.Z` que faltam, lendo o `CHANGELOG.md`.** Para cada `## [X.Y.Z]`, pega o `PR #N` (ou o `` commit `hash` ``) da primeira linha abaixo do título e cria a tag anotada no commit de merge desse PR na `main` (ou no commit citado, desde que esteja na `main`). Pula as tags que já existem (rodar de novo não muda nada), ignora versão sem PR nem commit (a `0.1.0`) e avisa, saindo com 1, se o PR ainda não foi mesclado. `--dry-run` mostra o que faria; `--enviar` roda `git push origin --tags` no fim. Recusa clone raso e opção desconhecida. A convenção que ele exige: cada PR traz a sua seção de versão, com a linha ``Branch `x`, PR #N.`` logo abaixo do título.
- **`tests/criar-tags.test.sh`:** repo git temporário com merges falsos e um CHANGELOG de mentira. Cobre a tag certa de cada versão (o PR #5 não cai no #50), o commit citado, um commit fora da `main`, a versão sem PR, o PR ainda não mesclado, `--dry-run`, a segunda execução, a tag anotada, `--enviar` para um remoto local, o clone raso e a opção inválida. Conferido por mutação: seis defeitos inseridos de propósito (busca sem `from`, sem checar a `main`, sem checar clone raso, tag leve, saída sempre 0 e `--enviar` que não envia) derrubam o teste.

### Alterado

- README: linhas do `criar-tags.sh` e do teste na tabela de arquivos, seção "Versões e tags" e uma limitação.

### Testado e não testado

- **Testado:** `bash -n`; `tests/criar-tags.test.sh`; e o script no repo de verdade: apaguei as 23 tags locais (`v0.2.0` a `v0.19.1`) e ele as recriou, com os hashes iguais, um a um, aos da lista que eu já tinha conferido pelo assunto de cada merge; a segunda execução não mudou nada.
- **Não testado:** o `--enviar` contra o GitHub de verdade (o proxy do ambiente de desenvolvimento nega o push de tags, 403; só foi testado com um remoto local), PR mesclado por squash ou rebase (não é reconhecido) e o login no GitHub.

## [0.19.1] - 2026-11-30

Branch `changelog-semver`, PR #38. Só documentação, por isso PATCH.

### Alterado

- **`CHANGELOG.md` numera as entradas por versão (SemVer) em vez de por data.** Cada seção que era "Não lançado (branch X)" ou "Antes (branch X)" virou uma versão `0.Y.Z`, na ordem em que entrou na `main`: PRs #9 a #36 e o commit `f18c2bb` (`dotfiles-sem-clone`, que entrou direto). A `0.1.0` é só o ponto de partida (o que já existia antes do changelog, sem detalhes). A data do título é a do merge na `main`, que pode diferir da que estava escrita na seção (a `menu-cli`, por exemplo, estava como 2026-11-05 e entrou em 2026-11-06). Os subtítulos `####` viraram `###`, o `### AAAA-MM-DD` de cada seção saiu e as seções passaram a ficar em ordem decrescente de versão (a `nvidia-correcoes` e a `pacman-color-progress` estavam trocadas). O texto das entradas ficou intacto, exceto seis referências cruzadas que diziam "branch", "seção acima", "veja acima", "logo abaixo", "ainda não mesclada" ou citavam só a data, e agora apontam para a versão.
- **Tags e limites:** a convenção é uma tag git `vX.Y.Z` no commit de merge de cada versão (a `v0.10.0` no commit direto `f18c2bb`); a `v0.19.1` só pode ser criada depois do merge da PR #38, no commit de merge dela. Nada no `setup.sh` nem no `menu.sh` lê os números. A escolha entre MINOR e PATCH foi minha, pelo conteúdo de cada seção (só correções = PATCH: `0.6.1`, `0.10.1`, `0.11.1` e `0.13.1`).

## [0.19.0] - 2026-11-30

Branch `oxwm-zig-tarball`, PR #36.

### Alterado

- **`oxwm-setup.sh`: o OXWM sai sempre da fonte, com o Zig 0.16.0 do tarball oficial; a instalação pelo AUR (`oxwm-git`) foi removida.** O OXWM ainda não suporta o Zig 0.17.1 (só o 0.16.0). Em todas as distros (Arch, Debian/Ubuntu, Fedora, openSUSE e Alpine, inclusive o Arch, que antes usava o AUR) o script agora: instala as dependências de compilação; baixa `zig-<arq>-linux-0.16.0.tar.xz` de `ziglang.org`, confere o SHA-256 (fixo no script: `70e49664...` para x86_64 e `ea4b09bf...` para aarch64, do `index.json` oficial) e aborta se não bater; instala em `/usr/local/lib/zig-0.16.0` com o link `/usr/local/bin/zig`; baixa o OXWM **no commit fixado** (`OXWM_COMMIT`, `301f68a`, OXWM 0.13.0, que declara `minimum_zig_version = "0.16.0"`; `git init` + `git fetch --depth 1 <hash>` + `checkout`, em vez de clonar o HEAD), compila com `zig build -Doptimize=ReleaseSmall` num prefixo temporário e copia para `/usr/local`; só então instala os dotfiles e as opções (startx, gerenciador de login), como antes. O build chama `/usr/local/bin/zig` pelo caminho completo, então um zig de outra versão no `PATH` (o 0.17.x dos repos) não atrapalha. Se o Zig 0.16.0 já estiver instalado, não baixa de novo.
- **`pacman` no lugar de `paru`/`yay` no Arch:** sem o AUR o script não precisa mais de helper; os pacotes da lista (rofi, clipmenu, xcolor, pwvucontrol etc.) são lidos como dos repositórios oficiais. Um que só exista no AUR agora aparece em "Pacotes não encontrados" em vez de ser instalado.
- **Sem o zig dos repositórios da distro** (antes entrava na lista de pacotes fora do Arch).
- Dependências novas de compilação: `curl`, `tar` e `xz` (para o tarball), além das que já existiam; no Arch: `git curl tar xz pkgconf libx11 libxft freetype2 fontconfig libxinerama`.
- O instalador aceita `OS_RELEASE_FILE`, `UNAME_M` (os mesmos nomes do `setup.sh`) e `OXWM_PREFIX` (padrão `/usr/local`); os três existem para o teste.
- README: seção "OXWM", limitações e tabela de testes.

### Adicionado

- **`oxwm-setup.sh`: aviso de atualização do OXWM antes de instalar qualquer coisa.** Como o commit é fixo, novidades do OXWM não entram sozinhas. Antes do plano e do "Continuar?", o script consulta o HEAD do OXWM com `git ls-remote` (só leitura, 20 s no máximo); se for diferente do fixado, mostra os dois hashes e o link de comparação do GitHub e continua com o fixado (responda `N` para parar). Sem `git` ou sem rede, só avisa que não checou. Para atualizar, troque `OXWM_COMMIT`.
- **`tests/oxwm-zig.test.sh`:** `--dry-run` nas cinco famílias (URL, SHA-256, ordem dos passos, nada de `oxwm-git`/`paru`/`yay`, zig não entra na lista de pacotes), `aarch64` e uma arquitetura sem tarball (sai com 1); e uma execução de verdade com `curl`, `sudo`, `git` e `pacman` de mentira numa pasta temporária (instala o zig, compila com o caminho completo mesmo com um zig 0.17.1 de mentira no `PATH`, copia o `oxwm` e o `config.lua`, não baixa de novo, aborta e apaga a pasta temporária com SHA-256 errado). Cobre também o commit fixado (`fetch` do hash, não `clone` do HEAD), o aviso (com atualização, sem atualização e com a consulta falhando) e que o aviso sai antes de qualquer instalação. Sete mutantes (build com o zig do `PATH`, sem conferir o SHA, `oxwm-git` de volta, sem o aviso, aviso depois do plano, aviso que nunca sai, HEAD no lugar do commit fixado) derrubam o teste.
- **Testado:** `bash -n`; `tests/oxwm-zig.test.sh`; `tests/dotfiles.test.sh`. **Não testado:** o download real do tarball (o `ziglang.org` não responde daqui, 403 do proxy), o SHA-256 do `aarch64` (lido do `index.json` por uma ferramenta de leitura de páginas, sem baixar o arquivo; o do x86_64 bate com o que você mandou), a extração do tarball real (a estrutura `zig-<arq>-linux-0.16.0/` vem do nome da URL), a compilação do OXWM de verdade com o Zig 0.16.0 (só li o `build.zig.zon` do commit fixado: `minimum_zig_version = "0.16.0"`; isso não prova que compila), o ramo "sem git" do aviso (só o `ls-remote` real, que respondeu o mesmo hash do fixado), Arch, Debian, Fedora, openSUSE e Alpine reais. `shellcheck` não está instalado aqui, e `tests/menu.test.sh` já falhava 23 verificações na `main` neste ambiente (as mesmas com e sem esta branch).

## [0.18.0] - 2026-11-30

Branch `termux-backup-menu`, PR #35.

Empilhada sobre a 0.17.0 (`menu-backup-discos`, PR #34): ela traz o menu pai Instalação | Backup em que esta versão se apoia.

### Adicionado

- **`menu.sh`: o backup do Termux roda pelo menu.** A tela Backup, no Termux, ganhou _Termux: fazer backup_ e _Termux: restaurar backup_ no lugar do item "em breve". Cada um abre um submenu como os demais (simular; no backup, também o nível do `zstd`: 19, 12 ou 3), pede "Tem certeza" (menos em `--dry-run`) e roda o script como filho, com o terminal como stdin. Na rota sem clone (`curl | bash`) baixa só o script escolhido, de `Termux/`. Fora do Termux os itens só aparecem em vermelho no "mostrar todas".
- **`Backup_Termux.sh`: `--dry-run` e `--nivel=N`.** `--dry-run` mostra o destino, o tamanho a ler e o comando, sem gravar nada.
- **`Backup_Termux.sh`: `termux-backup.info` como primeiro membro do `tar`**, com a arquitetura (`uname -m`) e a data. É o que permite ao restore recusar um backup de outra arquitetura.
- **`Backup-Restore.sh`: lista os backups e pergunta qual restaurar** (o mais novo primeiro; Enter escolhe o primeiro), e `--dry-run` (confere o arquivo e a arquitetura e mostra o comando, sem extrair).
- **`tests/termux-backup.test.sh`:** `tar`, `zstd` e `pv` de verdade numa árvore de Termux de mentira (`TERMUX_FILES`) num diretório temporário. Cobre o que entra e o que fica de fora, o nome do arquivo, o `.partial`, a falta do armazenamento do celular, a falha do `zstd`, o `tar` com código 1 e com código 2, o `zstd` que gera lixo e sai com 0, o Ctrl+C no meio, a falta do `pv`, a escolha do backup (Enter, número, número inválido, `n`, fim da entrada), o `.partial` fora da lista, a arquitetura diferente, o arquivo truncado e o que não é zstd, o backup do script antigo, a extração que falha e o `--dry-run`. Conferido por mutação: desligar cada uma das 16 travas (arquitetura, `zstd -t` do restore e do backup, ordem, código do `tar` e da extração, `.partial`, confirmação, `--dry-run`, armazenamento, exclusão de cache, `termux-backup.info`, trap) faz o teste falhar.
- **`tests/menu.test.sh`:** casos dos dois itens novos (cada opção vira o argumento certo, "Tem certeza", `n` cancela, do menu pai até o script, fora do Termux some e em "mostrar todas" fica vermelho), do Termux em 40 colunas (nada cortado) e da rota sem clone (baixa só `Termux/Backup_Termux.sh` ou `Termux/Backup-Restore.sh`, do ref certo).

### Alterado

- **`Backup_Termux.sh` e `Backup-Restore.sh` reescritos em bash** (eram zsh). O `run_script` do menu usa bash, e um Termux recém-instalado, que é onde se restaura, ainda não tem zsh. Nomes, local (`Termux/`) e nome do arquivo gerado (`termux_backup_<data>_<hora>.tar.zst`) continuam iguais. Mensagens no padrão `[ok]`, `[..]`, `[!!]`, `[erro]` dos outros scripts.
- **`Backup_Termux.sh`: o `pv` virou opcional** (sem ele roda sem a barra) e o `zstd`, se faltar, é instalado com `pkg install -y zstd`.
- README: seção "Backup do Termux" reescrita, as duas linhas do menu, a tabela de opções dos submenus, a tabela de arquivos e de testes, e as limitações.

### Corrigido

- **`Backup-Restore.sh` sem argumento nunca achava o backup:** procurava `Termux-Backup.tar.zst` enquanto o `Backup_Termux.sh` grava `termux_backup_<data>_<hora>.tar.zst`. Confirmado rodando o script antigo com um backup na pasta ("Nenhum Backup Encontrado"). Agora lista os `termux_backup_*.tar.zst`.
- **`Backup_Termux.sh` apagava arquivos de pacotes:** o `--exclude="*/cache/*"` valia para qualquer pasta chamada `cache`, inclusive em `usr`. Num teste, `usr/lib/node_modules/npm/node_modules/make-fetch-happen/lib/cache/entry.js` ficou de fora e só a pasta vazia entrou. Agora só sai o conteúdo de `home/.cache` e os `.deb` do apt.
- **`Backup_Termux.sh` deixava um backup vazio de aparência válida:** sem o `pv` (que o `setup.sh` não instala), o `tar | pv | zstd` falhava, mas o `zstd` ainda fechava um frame vazio em `termux_backup_<data>.tar.zst`, que passa no `zstd -t` e seria o "mais novo" do restore. Confirmado: arquivo de 13 bytes. Agora o arquivo nasce como `.partial`, o código de cada etapa do pipeline é conferido, o `zstd -t` roda antes do nome final e o Ctrl+C apaga o `.partial`.
- **`Backup_Termux.sh` sem `termux-setup-storage` gravava dentro do próprio Termux:** o `mkdir -p` criava `~/storage/shared/Documents` no home do Termux, onde o backup se perde junto com os dados do app. Confirmado. Agora recusa e manda rodar `termux-setup-storage`.
- **`Backup-Restore.sh` podia deixar o Termux sem binários:** não conferia o arquivo nem a arquitetura antes de extrair em cima do `usr`. Agora roda `zstd -t` no arquivo inteiro e recusa um backup de outra arquitetura (`aarch64` num Termux `x86_64`, como o emulador que o autor usa nos testes).

### Não mexi (já falhava antes)

- **`tests/menu.test.sh` falha em 23 asserções na `main` e na `menu-backup-discos`**, as mesmas antes e depois desta branch: 22 vezes "não devia ter …" em 40 colunas (os motivos em vermelho do "mostrar todas", como "Nem no WSL, Termux, proot-distro, Alpine", têm 35 a 40 caracteres e a caixa só comporta 34) e 1 vez o texto "Não funciona neste sistema" (o menu diz "nesse"). Esta branch não acrescenta nenhuma.

### Não testado

- **O backup do Termux nunca rodou num Termux real** (aparelho, `termux-setup-storage`, `pkg install zstd`, o `usr` de verdade, o `~/storage/shared/Documents` de verdade). Os testes usam `tar`, `zstd` e `pv` de verdade, mas numa árvore de mentira num Linux comum (como root, sem as permissões e o SELinux do Android).
- Que `usr/var/cache/apt/archives/*.deb` é o caminho dos `.deb` do apt no Termux, e que o `apt` não precisa da pasta `archives/partial` quando ela chega vazia: vêm da memória do autor do código, não de um teste.
- O restore sobre um Termux aberto e em uso (o `tar` substitui binários que estão rodando; o teste só restaura arquivos de mentira) e a restauração de um `usr` com o Arch do `proot-distro` (vários GB).

## [0.17.0] - 2026-11-30

Branch `menu-backup-discos`, PR #34.

### Adicionado

- **`backup-disco.sh`: backup bit a bit de um disco inteiro e restauração**, o passo a passo do "GUIA BACKUP E RESTAURAÇÃO SSD" (SystemRescue, `ddrescue`, `zstd`) em forma de script interativo, com três comandos: `limpar` (no sistema normal: cache de pacotes de Arch, Gentoo, Debian/Ubuntu e Fedora; `journalctl --vacuum-size=200M`; snapshots do snapper com `btrfs subvolume sync /`; `fstrim -av` sempre por último), `backup` (no live boot: `ddrescue` para `.img` + `.log`, confere o log, `zstd -T0 -19 --rm`, `zstd -t`, `sync`, `umount`) e `restaurar` (`zstd -d | dd`, só depois de digitar o caminho do disco). Os discos e partições são escolhidos por número, com tamanho, **modelo e serial**. Opções: `--dry-run`, `--sem-cache`, `--sem-journal`, `--sem-snapshots`, `--sem-fstrim`, `--nivel=N`, `--sem-compressao`; variáveis `BACKUP_DIR_NAME` e `BACKUP_MNT`.
- **Travas do `backup-disco.sh`:** recusa disco com partição montada ou swap em uso (origem do backup e disco a sobrescrever; qualquer dúvida, inclusive um `lsblk` que falha, conta como "em uso"), destino na mesma unidade da origem, FAT32 (arquivo de mais de 4 GiB), falta de espaço, nome de backup inválido, `.zst` já existente sem o `.img`, `.log` de um backup acabado com setores ruins (o `ddrescue` o reaproveitaria e não copiaria nada), disco de destino menor que a imagem, ids do snapper que não sejam números ou intervalos, e backup com setores ruins (para antes de comprimir e mantém o `.img`).
- **`backup-disco.sh backup`: "só comprimir" um backup bruto completo.** Com o `.img` e o `.log` acabado e limpo (só blocos `+`) e a compressão interrompida (queda de luz no `zstd -19`, por exemplo), o script oferece comprimir o `.img` que já existe, sem ler o disco de novo, em vez de obrigar a refazer o `ddrescue` inteiro. Um `.zst` parcial que tenha sobrado é apagado (o `.img` completo é a fonte; o `zstd` não sobrescreve sozinho). O disco de origem ainda é perguntado, mas não é lido, e o aviso no fim diz isso. Com setores ruins no log, com `--sem-compressao` ou com um `.zst` no caminho de uma retomada, continua recusando.
- **`menu.sh`: menu pai com duas telas, Instalação e configuração (o menu de antes, sem mudança) e Backup.** `Enter` entra, `q` volta ao menu pai (no menu pai, sai) e a seleção volta ao item de onde se entrou. A tela Backup tem _Limpar antes do backup_, _Fazer backup do disco_ e _Restaurar backup do disco_, cada um com um submenu de opções (simular, cache, journal, snapshots, fstrim, nível do `zstd`) como os demais. A caixa "Sistema" (mostrar todas, reiniciar, desligar, fechar, sair) vale nas duas telas. O item Backup do menu pai só existe onde a tela tem o que mostrar (desktop e Termux; no WSL e no proot some, ou aparece em vermelho no "mostrar todas").
- **`menu.sh`: espaço reservado para o backup do Termux.** No Termux a tela Backup traz _Termux: backup e restauração_, que ainda **não liga** o `Termux/Backup_Termux.sh` (nem o `Backup-Restore.sh`, escritos em zsh; o `run_script` só usa bash): o `Enter` mostra como rodá-los hoje. Fora do Termux o item só aparece em vermelho no "mostrar todas". Ligar de verdade ficou para a 0.18.0 (`termux-backup-menu`).
- **`tests/backup-disco.test.sh`:** `lsblk`, `findmnt`, `swapon`, `ddrescue`, `zstd`, `dd`, `snapper` e afins de mentira que registram as chamadas. Cobre a ordem do guia, cada trava acima, a retomada de um backup interrompido, a restauração (`.img.zst` e `.img`), a limpeza (inclusive a injeção em ids do snapper e o `fstrim` como última chamada), o `--dry-run` sem efeito e a reexecução com `sudo` levando as mesmas opções. O `umount` do destino é conferido também quando o `ddrescue` falha ou deixa setores ruins; cada receita de cache (`paccache`, `pacman` sem `paccache`, `eclean-dist`, `apt-get`, `dnf`, nenhuma) roda com um `PATH` enxuto; o `zstd` de mentira recusa sobrescrever, como o de verdade. Foi conferido por mutação: desligar cada trava (origem montada, swap, caminho digitado, log do `ddrescue`, FAT32, tamanho do destino, espaço livre, ids do snapper, log acabado, ordem do `fstrim`, `--dry-run`) faz o teste falhar. O `lsblk` de mentira recusa `-r` com `-P`, como o de verdade.
- **`tests/menu.test.sh`:** casos do menu pai, da navegação (`q` volta, a seleção volta ao item), da tela Backup (cada opção vira o argumento certo, "Tem certeza" antes de rodar, sem confirmação no `--dry-run`), dos sistemas sem disco (Termux, proot, WSL), do item do Termux, de 40 colunas (nada cortado nas telas e nos submenus novos) e da rota sem clone (o Backup baixa só o `backup-disco.sh`; navegar não baixa nada). `MENU_START` (`install` ou `backup`) abre direto numa tela: existe só para o teste, como `MENU_DIR`; os testes antigos rodam com `MENU_START=install`.

### Alterado

- README: seção "Backup de discos", o menu pai e a tela Backup em "Menu", as duas linhas novas da tabela de arquivos e uma limitação.

### Corrigido

- Só no que esta branch adiciona: rodar o `backup-disco.sh` contra o `lsblk` real (num sistema sem partições) mostrou que `lsblk -r` junto com `-P` é recusado (`mutually exclusive arguments`), coisa que o `lsblk` de mentira aceitava; a listagem de partições passou a usar só `-P`, e o `zram0` (0 byte) deixou de aparecer como disco. O teste agora rejeita essa combinação.

- `backup-disco.sh`: escolher "09" numa lista dava erro do bash (`09` lido como octal); agora é lido como decimal e só aceita até 4 dígitos.
- `backup-disco.sh`: ao se reabrir com `sudo`/`doas`, o script perdia `BACKUP_MNT` e `BACKUP_DIR_NAME` (o `sudo` limpa o ambiente) e usava os padrões; agora as duas seguem junto.
- `backup-disco.sh`: o nome padrão do backup passa a ser `backup_ssd_AAAAMMDD` (era `backup_ssd`, que esbarrava no backup anterior); se o `ddrescue` falhar, a mensagem diz o nome a digitar para retomar.
- `menu.sh`: linha do cabeçalho com mais de 120 colunas, quebrada em três.

### Planejado

- ~~Ligar o backup do Termux ao menu~~ (feito na 0.18.0, `termux-backup-menu`).
- Aceitar LVM, LUKS e disco formatado sem tabela de partições como destino do backup.

### Não testado

- **O `backup-disco.sh` nunca rodou com `ddrescue`, `zstd`, `dd` ou `snapper` de verdade, nem com um disco de verdade.** Os testes usam comandos de mentira; o `lsblk`, o `findmnt` e o `swapon` reais só foram exercitados num sistema onde todo disco é um volume inteiro sem partições (então a listagem real de partições, a montagem e a gravação não foram vistas). O formato de `zstd -lv` (a linha `Decompressed Size`) e o fato de o `ddrescue` exigir `-f` para gravar num disco vêm da memória do autor do código, não de um teste. Falta rodar `bash backup-disco.sh backup --dry-run` e um backup num disco pequeno de teste, no SystemRescue de verdade.
- A rota `curl | bash` no SystemRescue (precisa de rede e de `curl` ou `wget` no live boot) e as cores da tela nova num terminal de verdade (só a saída sem cor e o Ctrl+C num pty foram vistos).
- `tests/menu.test.sh` já falhava na `main` limpa neste ambiente de verificação, com **23 falhas**: 22 de "texto cortado (…)" nos motivos longos do "mostrar todas" em 40 colunas (como _Nem no WSL, Termux, proot-distro,…_) e 1 de texto (o teste procura _Não funciona neste sistema_ e o menu diz _nesse_). A lista de falhas com esta branch é **idêntica** (conferida linha a linha); nenhuma falha é dos textos novos. Não foram corrigidas aqui por não terem relação com o pedido.

## [0.16.0] - 2026-11-22

Branch `termux-alarm-rootfs-oficial`, PR #31.

### Alterado

- **`setup.sh` (Termux, aarch64): Arch Linux ARM pelo rootfs oficial, baixado localmente e com assinatura verificada.** Antes o `proot-distro` instalava a imagem de terceiros `danhunsaker/archlinuxarm:latest`, que (pelo relato do autor) deixou de ter suporte a ARM. Agora `fetch_alarm_rootfs` baixa `ArchLinuxARM-aarch64-latest.tar.gz` e o `.sig` de `os.archlinuxarm.org` para uma pasta temporária e `verify_alarm_rootfs` confere a assinatura PGP num chaveiro temporário (o `~/.gnupg` não é tocado). Só então roda `proot-distro install --name archlinuxarm <arquivo local>` e apaga o download.
- **A verificação falha fechada.** A única âncora de confiança é o fingerprint `68B3537F39A313B3E574D06777193F152BDBE6A6` (_Arch Linux ARM Build System_, conforme `archlinuxarm.org/about/package-signing`); a chave vem de um keyserver (`keyserver.ubuntu.com`, com `keys.openpgp.org` de reserva) e só vale se for exatamente essa. A assinatura precisa ser `GOODSIG`, sem `BADSIG`/`ERRSIG`/`EXPSIG`/`EXPKEYSIG`/`REVKEYSIG`, e um `VALIDSIG` com esse fingerprint. Download que falha, `.sig` ausente, keyserver fora do ar ou assinatura que não confere: nada é instalado, o script avisa, apaga o download e registra a falha no resumo final.
- O `gnupg` é instalado com `pkg install gnupg` se o `gpg` não existir (só no caminho do ALARM).
- **x86_64 não mudou:** o `proot-distro` continua instalando a imagem oficial `archlinux:latest` como `archlinux`. Outras arquiteturas (ex.: armv7) agora são puladas com um aviso claro, em vez de tentar a imagem de ARM e falhar.
- "Já instalado" agora também reconhece a pasta do container (`$PREFIX/var/lib/proot-distro/containers/<nome>`), porque um rootfs instalado por arquivo local pode não aparecer em `proot-distro list` com o mesmo formato.
- `TERMUX_PROOT_IMAGE` passa a ser vazio em aarch64 (o padrão de x86_64 continua `archlinux:latest`). Se você a definir, ela ganha do rootfs do ALARM e **não passa pela verificação de assinatura**.

### Removido

- **A instalação via `danhunsaker/archlinuxarm`** (valor padrão, comentários, `--help` e README). Só restam menções históricas neste changelog.

### Adicionado

- **`tests/alarm-rootfs.test.sh`:** roda as funções do `setup.sh` com um GnuPG de verdade e chaves de teste (keyserver, `curl` e `proot-distro` de mentira). Cobre: assinatura boa (instala o arquivo local e apaga o download), arquivo adulterado, assinatura de outra chave, keyserver que entrega a chave errada, chave expirada, `.sig` ausente, keyserver fora do ar, container já instalado, x86_64, `TERMUX_PROOT_IMAGE` próprio, armv7l, `SKIP_TERMUX_PROOT=1`, `--dry-run` e `proot-distro install` falhando. Também foi conferido por mutação que o teste falha se a verificação for desligada.

### Planejado

- **Outras opções de distro no proot virão depois**, escolhidas pelo autor. Por enquanto só o Arch Linux ARM (aarch64) e o Arch Linux (x86_64).

### Testado

- **No Termux real, pelo autor (22/nov/2026):** a instalação do Arch Linux ARM pelo rootfs oficial funcionou perfeitamente (baixou, conferiu a assinatura e instalou). Isso também confirma que o `.sig` do `ArchLinuxARM-aarch64-latest.tar.gz` existe no servidor e que o `proot-distro install <arquivo local>` extrai o rootfs. O autor não detalhou aparelho nem versão do Termux.

### Não testado

- Os testes automáticos usam um `curl` e um `proot-distro` de mentira; o download e a assinatura reais só foram exercitados no teste do autor acima. Um tarball local não gera `manifest.json` no `proot-distro`: `reset` e `run` não funcionam (`proot-distro login` funciona). x86_64 e a falha de keyserver/`.sig` não foram repetidos num Termux real.
- Os testes `tests/menu.test.sh` e `tests/caelestia.test.sh` já falhavam na `main` limpa neste ambiente de verificação (confirmado rodando-os na `main`); não têm relação com esta mudança.

## [0.15.0] - 2026-11-16

Branch `menu-submenus`, PR #29.

### Adicionado

- **`menu.sh`: submenus de opções.** "Setup completo", "NVIDIA: instalar driver", "OXWM" e "Caelestia" abrem um submenu onde cada opção vira um argumento ou uma variável de ambiente do script (simular, repos do CachyOS, kernel do CachyOS, temas, locales, driver, DKMS, bootloader, PRIME, snapshot, startx, gerenciador de login...). `Enter` ou `←` `→` mudam o valor, `r` roda, `q` volta, e o comando exato aparece numa caixa que muda a cada tecla. Os itens "simular" separados (setup e NVIDIA) viraram a primeira opção do submenu.
- **`menu.sh`: detecta o sistema e só oferece o que funciona nele.** Família (Arch, Debian, Fedora, SUSE, Alpine, Void), arquitetura, Termux, proot e WSL, com os mesmos ganchos de teste do `setup.sh`. Os repos do CachyOS, por exemplo, só aparecem no Arch e no EndeavourOS x86_64.
- **`menu.sh`: "Mostrar todas as opções" (tecla `a`).** Mostra também o que não funciona neste sistema, em vermelho fraco (ou com `✗` sem cor), com o motivo na descrição; esses itens não rodam nem entram no comando.
- **`tests/menu.test.sh`** reescrito: sistemas falsos (Arch, EndeavourOS, CachyOS, Ubuntu, Fedora, Alpine, SUSE, Void), conferência da largura das caixas, terminal de 40 colunas sem texto cortado em todos os sistemas (com e sem o mostrar-tudo) e os casos do mostrar-tudo (indisponível não roda, não gira, não entra no comando, cor e `✗`).

### Corrigido

- **`setup.sh`: `SKIP_LOCALES`, `WSL_INSTALL_GUI` e `WSL_SET_DEFAULT_USER` sobrevivem à segunda fase.** O reexec via `sudo` e a fase do usuário não repassavam essas variáveis, então marcá-las (no menu ou na linha de comando) não surtia efeito.

### Alterado

- README: seção "Menu" (teclas, itens, submenus, detecção, mostrar-tudo) e a tabela de arquivos.

### Não testado

- Nada numa máquina real: só scripts de mentira, os `--dry-run` e os sistemas falsos dos testes. As cores e a tela alternativa só foram conferidas pela saída (sem terminal de verdade); falta abrir `bash menu.sh` num terminal seu e olhar o vermelho fraco em fundo claro e escuro.

## [0.14.0] - 2026-11-13

Branch `pacman-color-progress`, PR #28.

### Adicionado

- **`setup.sh`: `Color` e barra de progresso ligados no `pacman.conf`.** Em Arch e derivadas (desktop) e no proot com `pacman`, o script agora liga `Color` e `ILoveCandy` (a barra de progresso em estilo Pac-Man) e desliga `NoProgressBar`, porque algumas distros vêm com eles desligados. Se a diretiva já existe comentada, só descomenta (`#Color` vira `Color`); se não existe, insere em `[options]` (é o caso do `ILoveCandy` na maioria das distros); `NoProgressBar` ativo é comentado. Rodar de novo não muda nada. Função nova `enable_pacman_visuals`, chamada em `system_phase` (logo depois de `enable_pacman_repos`) e em `prepare_proot_pacman`. Se ainda não houver backup, guarda o original em `pacman.conf.setup.bak` (no proot já existe o `pacman.conf.bak`).

### Corrigido

- **`conf_enable` e `conf_disable` agora usam `$SUDO`.** Só eram chamados no proot, onde o script já é root; como a função nova roda também no desktop (usuário normal com `sudo`), o `sed -i` no `/etc/pacman.conf` precisava dele. No proot `$SUDO` é vazio e nada muda.

### Não testado

- Nada num Arch, CachyOS ou ALARM reais. Testei a função com `pacman.conf` de exemplo num diretório temporário (tudo comentado, sem as diretivas, `NoProgressBar` ativo, já certo, com espaços; todos idempotentes) e conferi que o `setup.sh --dry-run` ainda roda até o fim num sistema `apt`, onde a etapa não faz nada. Não confirmei no seu Arch se o `ILoveCandy` aparece depois do `pacman -Syu`. O `nvidia.sh` e a branch `nvidia-correcoes` já estão na `main` (PR #27) e não foram tocados por esta mudança.

## [0.13.1] - 2026-11-13

Branch `nvidia-correcoes`, PR #27.

### Corrigido

- **`nvidia.sh`: o shebang agora é a linha 1.** O arquivo começava com um comentário (o link do guia do korvahannu) e o `#!/usr/bin/env bash` estava na linha 3; o kernel só lê o shebang na primeira linha, então ele era ignorado. Executar o arquivo direto, sem passar por um shell, dava `Exec format error`, e `dash nvidia.sh` dava erro de sintaxe; só o bash escondia o problema, porque executa o arquivo mesmo assim. O link virou o comentário `Referência:` do cabeçalho.
- **`nvidia.sh` agora é executável (modo 755 no git).** Estava 644, então o `./nvidia.sh` que o README manda usar dava "Permissão negada" depois de clonar. O menu não era afetado: ele roda `bash nvidia.sh`.
- **`nvidia.sh`: `--proprietary` no Arch é recusado no plano (saída 14).** No driver 590 o Arch trocou `nvidia` e `nvidia-dkms` (e o `nvidia-lts`) por `nvidia-open` e `nvidia-open-dkms` (e a versão LTS) ([aviso do Arch](https://archlinux.org/news/nvidia-590-driver-drops-pascal-support-main-packages-switch-to-open-kernel-modules/)), então o plano pedia pacotes que não existem mais. A conferência com `pacman -Si` pegaria o erro, mas só depois do `pacman -Syu` completo (o sistema era atualizado e o script abortava). Agora ele para antes de qualquer comando e explica; o ramo `proprietary` do `arch_plan` foi apagado. Maxwell, Pascal e Volta não mudam: seguem no legado 580xx, que é proprietário. Fora do Arch o `--proprietary` continua como estava.
- **`nvidia.sh`: dizer "não" a uma pergunta não aparece mais como falha.** Se você recusasse a edição do GRUB ou do Limine (saída 16), o script imprimia "um passo falhou". Agora o `inst_fail` recebe o código: com 16 diz que foi cancelado por você e que o que já foi aplicado continua; com os outros códigos a mensagem de falha é a mesma de antes.

- **`nvidia.sh`: funciona com o `/boot` em modo 700.** O `archinstall` monta a ESP com `dmask=0077`, então um usuário comum não consegue nem testar a existência de arquivos dentro do `/boot` (confirmado na sua máquina: `stat -c %a /boot` deu `700`). A detecção rodava sem root e o bootloader simplesmente sumia (ou o Limine dava "não achei o arquivo de configuração"); pior, o `_install_file` tratava o `grub.cfg`/`limine.conf` "inexistente" como arquivo novo e o sobrescreveria **sem backup**. Agora: (1) o `install` pede o `sudo -v` antes de detectar quando o `/boot` ou o `/efi` não é legível, inclusive no `--dry-run`, e sai com 13 se o sudo não funcionar; (2) a detecção (`_bany`) e a leitura do `limine.conf`, o `cmp`, o `diff` e o `stat` passam por `sudo` só nesse caso; (3) a etapa 1 usa `sudo -n` (nunca pergunta senha) e, se não puder ver, avisa no relatório que a detecção pode estar incompleta; (4) o `_install_file` é fail-closed: se não dá para saber se o destino existe, sai com 15 sem escrever. Com o `/boot` em 755 nada muda e nenhum `sudo` extra roda.
- **`nvidia.sh`: o clone do `paru` usa `mktemp -d`.** A pasta era `/tmp/nvsh-paru.<pid>`, previsível: outro usuário da máquina podia criá-la antes e o `makepkg` rodaria dentro de uma pasta que não é sua. Agora é `mktemp -d` (0700, nome aleatório, criada só depois de instalar `base-devel` e `git`), apagada no fim e também se o clone ou o `makepkg` falharem. No `--dry-run` nada é criado; o plano mostra `nvsh-paru.XXXXXX`.
- **`nvidia.sh`: o `linux-firmware-nvidia` não conta mais como driver instalado (Arch).** O padrão `linux.*-nvidia.*`, feito para kernels como `linux-cachyos-nvidia-open`, também casava com o pacote de firmware. Na sua máquina (sem nenhum driver, só `linux-firmware-nvidia`) isso virava "Driver instalado, mas o módulo NÃO está carregado" e, em cadeia, "Headers do kernel ausentes: DKMS não consegue compilar", dois avisos falsos no relatório e no plano do `install`. Achado pelo seu `--dry-run` e confirmado com o `pacman -Qs nvidia`. Só o relatório e os avisos eram afetados; o plano em si estava certo.

### Adicionado

- **`tests/nvidia.test.sh`.** Carrega o `nvidia.sh` com `source` e usa os ganchos `NVSH_*` numa pasta temporária (nada é instalado, e o `/boot` não é lido): a mesclagem dos parâmetros do kernel (tira `nvidia_drm.modeset=0`, aceita `_` no lugar de `-`, mantém o resto), a edição do GRUB em `--dry-run` (aspas duplas com comentário, aspas simples, linha ausente, parâmetros já presentes, arquivo intocado), a reescrita do Limine (sintaxe nova `cmdline:` e antiga `CMDLINE=`), o plano do Arch (`--open` e o automático planejam `nvidia-open`; `--proprietary` sai com 14, de ponta a ponta sem chegar ao `pacman -Syu`; Pascal com `--proprietary` cai no legado 580xx), as mensagens do `inst_fail`, o shebang e o bit de execução, e o `/boot` 700 (com `_boot_hidden`, `_any` e `sudo` de mentira: `_bany` com arquivo, glob e ausente; sudo falhando marca a detecção como cega; boot visível não chama sudo; `_install_file` não escreve sem saber se o destino existe; `bl_limine` em `--dry-run` acha o config e mostra o diff). Contra o `nvidia.sh` anterior, falha exatamente nesses pontos.

### Alterado

- README: tabela de arquivos (`tests/nvidia.test.sh` e a descrição do `nvidia.sh`), tabela de drivers e de opções do `nvidia.sh` (o `--proprietary` não vale no Arch), pacotes do Arch (só `nvidia-open` e `nvidia-open-dkms`) e a lista de testes.

### Não testado

- Nada numa máquina real: só `--dry-run`, arquivos de mentira e o `pacman` ausente. Não confirmei com um `pacman -Si nvidia` real que o nome saiu do repositório (vale o aviso do Arch). O `/boot` 700 só foi exercitado com `sudo` de mentira (o ambiente de desenvolvimento roda como root e não simula acesso negado; só conferi à parte que, para um usuário sem privilégio, o `-e` dentro de um diretório 700 de root falha e o teste de "escondido" dispara): o `sudo` de verdade, com a senha, ainda precisa de um teste na sua máquina (`./nvidia.sh install --dry-run`).

## [0.13.0] - 2026-11-09

Branch `menu-tela-alternativa-claude-atalho`, PR #26.

### Corrigido

- **`menu.sh`: o menu não pisca mais e não deixa vestígios no terminal.** Antes cada tecla limpava a tela inteira (`ESC[2J`) e desenhava tudo de novo, o que piscava, e o último quadro ficava no terminal ao sair. Agora o menu usa a **tela alternativa** do terminal (`ESC[?1049h`/`l`), a mesma do `nmtui` e do `alsamixer`: ao sair, com `q`, em "Sair do menu" ou com Ctrl+C, o terminal volta exatamente como estava. Cada quadro é montado inteiro e desenhado de uma vez por cima do anterior (cursor no canto, "apagar até o fim da linha" em cada linha e "apagar o resto" no fim), sem limpar a tela. O cursor fica escondido o tempo todo e volta ao sair. O diálogo "Tem certeza" usa o mesmo desenho.
- **Os scripts rodam na tela normal.** Ao escolher um item o menu sai da tela alternativa, roda o script e, depois do "Enter para voltar ao menu...", entra de novo. Assim a saída do `setup.sh`, do `nvidia.sh` etc. fica no terminal e no scrollback (não some com o menu), e só o menu em si não deixa rastro. `TERM=dumb` e `NO_COLOR` continuam sem nenhum código de terminal (cada quadro sai embaixo do anterior).
- **Título e linha de fim em volta de cada comando.** Como a saída dos scripts fica na tela normal, ela se misturava com o resto do terminal e não dava para ver onde um comando começava. Agora o menu imprime um título (`━━ ▶ <item> ━━━━`, na largura do menu, até 72 colunas) e, embaixo, o comando exato (`$ bash setup.sh --dry-run --sem-encerrar`); no fim, uma linha `━━ ✔ <script> terminou (código 0) ━━━━` (`✖` se o código não for 0), no lugar do antigo `[menu] <script> terminou (código N).`. Reiniciar, Desligar e o aviso de "Fechar este terminal" também mostram o título; "Sair do menu" não deixa nada. O tamanho do terminal, que só o `layout` lia, virou a função `size`, usada também pelo título.

### Adicionado

- **Super+C abre o Claude Desktop e o Super+I abre o editor (codium).** No padrão do Caelestia o Super+C é do editor (`kbEditor = "SUPER + C"`, `editor = "codium"`, conferido no `variables.lua` e no `hyprctl binds` da sua máquina). Então são duas mudanças juntas: `.config/caelestia/hypr-vars.lua` ganha `kbEditor = "SUPER + I"` (o codium muda de tecla; nenhum atalho padrão usa Super+I) e `.config/caelestia/hypr-user.lua` ganha `hl.bind("SUPER + C", hl.dsp.exec_cmd("claude-desktop"))`. Só a bind sem mover o `kbEditor` deixaria duas binds no Super+C. Reaplique com `bash caelestia-setup.sh --so-atalhos` e entre de novo no Hyprland. Uma versão anterior desta branch tinha o `claude-desktop` no Super+I; foi trocada a seu pedido.
- **Testes.** `tests/menu.test.sh`: com `TERM=xterm`, o menu entra e sai da tela alternativa uma vez só, nunca emite `ESC[2J`, apaga só até o fim de cada linha, roda o script fora da tela alternativa e, num pty de verdade (Python), sai dela com Ctrl+C. Também confere a ordem título, comando, saída e linha de fim (✖ para o `setup.sh` de mentira, que sai com 3; ✔ para o `nvidia.sh`), o título de Reiniciar e que "Sair do menu" não imprime título. `tests/caelestia.test.sh`: confere o `kbEditor` do `hypr-vars.lua` e, contra a API `hl` de mentira, que o Super+C abre o `claude-desktop` e que o `hypr-user.lua` não faz bind no Super+I. Os testes novos falham no `menu.sh` e no `hypr-user.lua` antigos.

### Não testado

- Nada no Hyprland real nem com o `claude-desktop` instalado. Não confirmei que a bind do `hypr-user.lua` convive com a do Caelestia no Super+C só por mover o `kbEditor`: confira com `hyprctl binds` (deve haver uma entrada `C` com Super e nenhuma duplicada) e `hyprctl configerrors`. Os terminais que você usa (Kitty, Alacritty, Termux) não foram abertos: o teste confere os códigos emitidos, não o que cada terminal desenha. Redimensionar a janela continua só tendo efeito na próxima tecla (como antes).

## [0.12.0] - 2026-11-07

Branch `caelestia-setup`, PR #25.

### Adicionado

- **`caelestia-setup.sh`: instala o Caelestia e aplica os seus atalhos.** Só Arch e derivadas. Instala o `caelestia-cli` (AUR, com `paru` ou `yay`) se o comando `caelestia` não existe, roda o instalador oficial `caelestia install` (interativo) e depois copia `.config/caelestia/hypr-vars.lua` e `hypr-user.lua` para `~/.config/caelestia/`. Arquivo existente que difere vira `<nome>.bak-<data>_<hora>`; igual, fica como está. Opções: `--so-atalhos` (só copia os dois arquivos, sem instalar nada) e `--dry-run`/`-n`. Confere os dois `.lua` antes de instalar qualquer coisa.
- **A sua config, em `.config/caelestia/`** (os arquivos reais que você commitou na `main`: `hypr-vars.lua`, `hypr-user.lua` e `shell.json`; o script copia os três). `hypr-vars.lua`: `kbTerminal = "SUPER + RETURN"` e o navegador `flock -n /tmp/zen.lock zen-browser || true`. `hypr-user.lua`: mouse `flat`, teclado `br` e o monitor `eDP-1` em 1920x1080@60. `shell.json`: transparência ligada e o logo `/home/gustavo/Pictures/CachyOS.svg`. Uma primeira versão minha desses arquivos (kitty, editor em Super+Alt+C, Claude em Super+C) era reconstruída de memória e foi descartada; vale a sua. O arquivo vazio `.config/caelestia/w`, que veio da `main`, não é copiado.
- **`caelestia-setup.sh` baixa o logo do shell.** O `shell.json` usa `/home/gustavo/Pictures/CachyOS.svg`, que não estava no repo: o script baixa o SVG (`https://cdn.jsdelivr.net/gh/glincker/thesvg@main/public/icons/cachyos/default.svg`, com `curl` ou `wget`) para `~/Pictures/CachyOS.svg` se ainda não existe. Falhar só avisa. Limites (marcados no script com `shortcut:`): a URL usa `@main`, que muda, e o `shell.json` fixa `/home/gustavo`, então o logo só aparece no usuário `gustavo`.
- **`menu.sh`: item "Caelestia: instalar + atalhos"** (com "Tem certeza"). Na rota sem clone (`curl | bash`) baixa o script e os três arquivos de `.config/caelestia/`; nada além disso.
- **`tests/caelestia.test.sh`.** `pacman`, `paru` e `caelestia` de mentira num `HOME` temporário: ordem das chamadas (paru, install, atalhos), backup do arquivo que o instalador deixa, `--so-atalhos`, caelestia já instalado, sem helper, sem pacman, arquivo faltando, opção desconhecida, `--dry-run` e o logo (baixado uma vez só, sem criar nada no `--dry-run`, e com o download falho só avisa e apaga o arquivo parcial). Valida o `shell.json` como JSON e, com o `lupa`, carrega os dois `.lua` contra uma API `hl` de mentira e confere os valores. Não confere os nomes das chaves do `hypr-vars.lua` (uma chave errada o Caelestia ignora em silêncio): isso era feito contra o `variables.lua` da `.config/hypr/`, que foi apagada.

### Alterado

- `tests/menu.test.sh`: o item novo desloca Reiniciar e Desligar (índices 10 e 11), a margem de cima do menu centrado (8 linhas em 100x40) e ganha dois testes (item local e rota remota com os três arquivos).
- README: seção "Caelestia", tabela de arquivos, tabela do menu, rota sem clone, testes e limitações; sem a `.config/hypr/`, que você apagou.

### Removido

- `.config/hypr/` (18 arquivos, apagados por você): o `caelestia install` já coloca essa config e ela não tinha nenhum dos seus atalhos.

### Testado e não testado

- **Testado:** `bash -n` e `shellcheck` (sem avisos) nos arquivos novos e no `menu.sh`; `tests/caelestia.test.sh`, `tests/menu.test.sh` e `tests/dotfiles.test.sh`. Os testes novos foram validados com mutantes (um defeito inserido de propósito em cada comportamento faz o teste falhar: backup, ordem, checagem do pacman, `caelestia` já instalado, chave com nome errado, JSON quebrado, monitor, dependências do menu remoto, item do menu, logo baixado de novo e arquivo parcial do logo).
- **Não testado:** nada num Arch de verdade, com `paru`, com o `caelestia install` real nem com o Hyprland carregando os dois `.lua` (a API `hl` do teste é de mentira). O `kb_variant = ",abnt2"` do seu `hypr-user.lua` tem uma vírgula na frente; não mexi (o `br` puro já é ABNT2, então deve dar no mesmo). A URL do logo (jsDelivr) não foi aberta: o ambiente de desenvolvimento a bloqueia; se o download falhar, o script só avisa. O `caelestia install` não tem opção documentada para rodar sem perguntas, então fica interativo.
- **Não mexi:** nos seus arquivos de `.config/caelestia/`.

## [0.11.1] - 2026-11-07

Branch `oxwm-wallpaper-imagens`, PR #23.

### Corrigido

- **OXWM acha o wallpaper em `Imagens` também.** O `config.lua` fixava `/home/gustavo/Pictures/Wallpapers/Luna E Terra.jpg`; como o `setup.sh` agora copia para `Imagens/Wallpapers` em sistema em português, o `feh` falhava e o fundo ficava vazio. O autostart agora procura em `$HOME/Pictures/Wallpapers` e depois em `$HOME/Imagens/Wallpapers` (`Pictures` vence se as duas tiverem), e usa o `$HOME` de quem está logado em vez de `/home/gustavo` fixo. A variável `wallpaper` virou o caminho relativo `Wallpapers/Luna E Terra.jpg`. Sem a imagem em nenhuma das pastas, o `feh` não roda.
- README: a seção do OXWM citava `Luna E Terra.png`, mas o arquivo do repo é `.jpg`.
- **Testado:** a string do autostart, avaliada em Lua (`lupa`) a partir do próprio `config.lua` e executada com `sh -c` e um `feh` de mentira: só `Pictures`, só `Imagens`, as duas (`Pictures` vence) e nenhuma (não chama o `feh`), todas com o espaço no nome. **Não testado:** o OXWM de verdade carregando o `config.lua` e rodando o autostart (não há OXWM nem X11 aqui), e se o OXWM executa a string por `sh -c` do mesmo jeito que o comando anterior (usei o mesmo formato `sh -c`).

## [0.11.0] - 2026-11-07

Branch `menu-centralizado-wallpapers`, PR #24.

### Alterado

- **`menu.sh`: a caixa do menu fica centrada no terminal.** Antes ficava colada na esquerda. Agora a margem esquerda é `(colunas - largura) / 2` e a de cima é `(linhas - altura) / 2`, para o menu e para a tela "Tem certeza"; a linha de teclas acompanha a caixa. A largura continua de 36 a 72 colunas. Terminal mais baixo que o menu começa no topo; sem tty (teste) usa `COLUMNS`/`LINES`. A posição é recalculada a cada tela desenhada (a cada tecla); o menu não trata o redimensionamento da janela na hora.

### Adicionado

- **`setup.sh` copia os wallpapers.** No setup completo (como `gustavo`) e em `--wallpapers` (novo, só isso), copia as imagens da pasta `Wallpapers/` do repo para `<Imagens|Pictures>/Wallpapers` do `HOME`. A pasta vem do `xdg-user-dir PICTURES` se estiver configurada; senão `Imagens` ou `Pictures`, a que existir; senão `Imagens` em sistema em português e `Pictures` nos outros. Só imagens (`jpg`, `jpeg`, `png`, `webp`, `gif`, `bmp`, `avif`, `tif`, `tiff`); não sobrescreve arquivo existente; só em distros de desktop com interface gráfica (no WSL, proot e Termux não faz nada). Sem clonar, lista a pasta pela API do GitHub (60 consultas por hora por IP, sem token) e baixa cada imagem do `raw`; falha vira aviso e entra na lista do fim. `--dry-run` mostra o destino sem baixar. `--dotfiles` sozinho não copia wallpapers.

### Testado e não testado

- **Testado:** `bash -n` em `menu.sh`, `setup.sh` e nos testes; `tests/menu.test.sh` (caixa centrada em 100x40, sem margem em 30x10) e um render real num pty de 100x30 (14 colunas de margem, 4 linhas em cima); `tests/dotfiles.test.sh` (pasta Imagens/Pictures por `LANG`, por `locale.conf`, por pasta existente e por XDG; filtro de extensão, também em maiúscula; não sobrescreve; API fora do ar; `DOTFILES_REF`; `--dry-run`; proot; e o ramo com repo clonado, usando um repo git local). Os testes novos foram validados com mutantes (um defeito inserido de propósito em cada comportamento faz o teste falhar). O teste do clone pegou um bug meu: imagem com extensão maiúscula (`.PNG`) era ignorada.
- **`shellcheck` 0.11:** sem aviso de tipo novo nos arquivos alterados. O `setup.sh` passou de 49 para 57 ocorrências do SC2031 (nota que ele já tinha) e o teste ganhou uma nota SC2012 sobre um `ls`.
- **Testado com rede real:** `setup.sh --wallpapers` como usuário comum, contra a API e o `raw` do GitHub (ref `main`): baixou `Luna E Terra.jpg` (140145 bytes, mesmo hash do git da imagem do repo) em `Pictures/Wallpapers`, e a segunda execução manteve o arquivo.
- **Não testado:** o `xdg-user-dir` de verdade (o teste usa um de mentira), o idioma pt_BR de verdade (só por arquivos e `LANG` simulados) e nenhum ambiente real (Termux, proot, Alpine, WSL, distros de desktop).
- **Não mexi (nesta branch):** o `config.lua` do OXWM continuava fixo em `Pictures`; resolvido na 0.11.1 (`oxwm-wallpaper-imagens`).

## [0.10.1] - 2026-11-07

Branch `caminhos-reorganizados`, PR #21.

### Corrigido

- **Scripts acompanham a nova organização de pastas do repo.** O `Kitty/kitty.conf` passou para `.config/kitty/kitty.conf` e o `config.lua` do OXWM para `.config/oxwm/config.lua`. `setup.sh` (`DIR_KITTY`, usado por `--dotfiles` e pelo setup completo) agora baixa o `kitty.conf` do caminho novo; `oxwm-setup.sh` lê a config de `.config/oxwm/` ao lado do script (a mensagem de erro mostra o caminho esperado); `menu.sh` baixa `.config/oxwm/config.lua` na rota sem clone, criando a subpasta na pasta temporária.
- Comentários de `Termux/Backup_Termux.sh` e `Termux/Backup-Restore.sh` com os nomes atuais dos arquivos.
- Testes ajustados: `tests/dotfiles.test.sh` espera a URL `.config/kitty/kitty.conf`; `tests/menu.test.sh` confere que o OXWM baixa `.config/oxwm/config.lua`.
- **Testado:** `bash -n` em todos os `.sh`; `tests/menu.test.sh` e `tests/dotfiles.test.sh`; `oxwm-setup.sh --sem-sistema --dry-run` (acha a config; sem a pasta, para com erro claro); `setup.sh --dotfiles --dry-run` (URL nova do Kitty). **Não testado:** `shellcheck` (não instalado aqui), o download real do `kitty.conf` e do `config.lua` da `main` depois do push, Termux, proot, Alpine e WSL reais.
- **Não mexi:** `Backup-Restore.sh` ainda procura `Termux-Backup.tar.zst` por padrão, nome diferente do que o `Backup_Termux.sh` gera (já documentado no README).

## [0.10.0] - 2026-11-06

Branch `dotfiles-sem-clone`, commit `f18c2bb` na `main`.

### Alterado

- **`menu.sh` sem clone baixa só o que você escolhe, e só na hora.** Antes baixava o tarball do repo inteiro (~280 KB compactado: README, imagem, dotfiles de todos os ambientes, scripts que você nem ia usar) ao abrir. Agora **não baixa nada ao abrir**; ao escolher um item, baixa só o script dele de `raw.githubusercontent.com` para a pasta temporária (que some ao sair). O que o script usa ao lado vem junto: `mirrors.sh` traz o `setup.sh`, `oxwm-setup.sh` traz o `config.lua`. Cada arquivo é baixado uma vez por sessão. Não precisa mais de `tar`, só de `curl` ou `wget`. Download que falha: mensagem de erro e o menu continua (antes o menu saía com código 1 ao abrir); sem `curl` nem `wget`: erro antes de abrir.
- **`setup.sh` não clona mais o repo inteiro para pegar os dotfiles.** `deploy_dotfiles` e `deploy_kitty` baixam só os arquivos do ambiente (`Distro Normal/`: `.zshrc`, `.p10k.zsh`, `.p10k-ascii.zsh`; `Distro Proot/` e `Termux/`: `.zshrc`, `.p10k.zsh`; mais `Kitty/kitty.conf` em desktop) de `raw.githubusercontent.com`, com a URL derivada do `REPO_URL`. O backup `.bak`/`.bak.N` e a comparação com o arquivo existente continuam iguais. Cai no clone (como antes) com `--clonar-repo`/`DOTFILES_CLONE=1`, com `REPO_URL` fora do GitHub, ou se não houver `curl` nem `wget`.
- **`DOTFILES_REF`** (padrão `main`) escolhe a branch, tag ou commit dos dotfiles. O `menu.sh` o define igual ao `MENU_REF`, então scripts e dotfiles saem do mesmo ref. Passa pelo `sudo`/`su` junto com o `REPO_URL` (as três reexecuções do `setup.sh`).
- Em `--dry-run` nada é baixado: os dotfiles aparecem como `copiaria <URL> -> <destino>`.

### Adicionado

- **`setup.sh --dotfiles`** (e o item **"Dotfiles: só aplicar"** do menu, com "Tem certeza"): só aplica os dotfiles e o `kitty.conf` no `HOME` de quem roda, sem pacotes, usuário nem `sudo`. Recusa root fora do proot (em `--dry-run` aceita). Um arquivo que falha ao baixar gera aviso com a URL e entra na lista de falhas; o arquivo que já estava no `HOME` não é tocado.
- **`--clonar-repo`** (`DOTFILES_CLONE=1`): o comportamento antigo, para quem quer a pasta `~/Minhas-Paradas` (editar os dotfiles e dar commit, rodar o `mirrors.sh` dela).
- `tests/dotfiles.test.sh`: `curl` de mentira que serve os arquivos da pasta do repo; confere as URLs (com `%20`), que só os arquivos do ambiente são baixados, backup `.bak` e `.bak.1`, `DOTFILES_REF`, download que falha, simulação sem escrita, recusa de root e queda no clone.
- `tests/menu.test.sh`: a rota remota agora confere que nada é baixado ao abrir, que só o script escolhido (e suas dependências) é baixado, uma vez só, com o ref certo, que `DOTFILES_REF` chega ao script, que o download que falha não derruba o menu e o erro sem `curl`/`wget`. Os índices dos itens mudaram (o item novo é o terceiro).
- `README.md`: seção "Só os dotfiles", opções e variáveis novas, menu, "Rodar sem clonar", mirrors, simulação e limitações.
- `README.md`, "Como usar": agora começa por um "Uso rápido" (`git clone` + `bash setup.sh`, e o `curl ... | bash` do menu) e deixa as opções extras (`--dry-run`, `--dotfiles`, `--mirrors`, `--clonar-repo`) numa subseção "Opções adicionais" logo abaixo.

### Decisões e limites

- **Mudança de comportamento: `~/Minhas-Paradas` deixa de existir depois do setup.** O `mirrors.sh` ali dentro, que o README mandava rodar, some junto; sem a pasta, use o item "Ranquear os mirrors" do menu (baixa o `mirrors.sh` e o `setup.sh`) ou `--clonar-repo`.
- **A economia é pequena em bytes e maior em disco e requisições inúteis.** Medido neste repo: tarball inteiro 283 KB compactado; todos os scripts juntos 70 KB. O que muda de verdade: não baixar README (60 KB), a imagem (140 KB), os dotfiles dos outros ambientes e os scripts não usados, e não deixar um clone de ~1 MB no disco. Em troca, há uma requisição por arquivo em vez de uma só (com `--retry 3` e timeout de 20 s cada).
- **Sem checksum, e cada arquivo vem na hora em que é usado.** Se a `main` mudar no meio de uma sessão, scripts de commits diferentes se misturam. Fixar um commit em `MENU_REF`/`DOTFILES_REF` evita; o tarball antigo tinha o mesmo problema só entre a URL do `menu.sh` e o `MENU_REF`.
- **`--dotfiles` supõe zsh, oh-my-zsh e powerlevel10k já instalados** (o `.zshrc` carrega os dois): é para atualizar os arquivos, não para montar uma máquina nova.
- **O que o `setup.sh` copia continua o mesmo:** os `*.auto.conf` do Kitty e o `Termux/.zsh_history` seguem de fora, como antes.
- **Testado:** `bash -n`; `tests/menu.test.sh` e `tests/dotfiles.test.sh`; sete mutantes (sem `%20`, ref fixo, sem backup, sem a dependência do `mirrors.sh`, sem a do OXWM, sem `DOTFILES_REF` no menu, baixar tudo) e todos derrubam os testes; `setup.sh --dry-run` completo em desktop e em proot simulados; `shellcheck` sem avisos novos; download real de `Distro Proot/.zshrc` e `.p10k.zsh` de `raw.githubusercontent.com` (`main`) num `HOME` temporário, idênticos aos do repo; menu pelo pipe, com o `curl` de verdade, baixando só o `setup.sh` da `main` e apagando a pasta temporária. **Não testado:** Termux, proot real, Alpine, WSL e uma distro de desktop de verdade (o `--dotfiles` real como usuário normal foi simulado só com `--dry-run`); a queda no clone por falta de `curl`/`wget` só em simulação; o ref `DOTFILES_REF` com o menu real apontando para esta branch (só depois do push).

## [0.9.0] - 2026-11-06

Branch `menu-remoto`, PR #16.

### Adicionado

- **`menu.sh` roda sem `git clone`** (`curl -fsSL https://raw.githubusercontent.com/V0LtagE1z/Minhas-Paradas/main/menu.sh | bash`). Sem um `setup.sh` ao lado do menu (`curl | bash`, ou um `menu.sh` baixado sozinho), ele baixa o tarball do repo de `codeload.github.com` com `curl` (ou `wget`) e `tar`, numa pasta temporária (`$TMPDIR`, ou `/tmp`; o Termux não tem `/tmp`), usa os scripts de lá e apaga a pasta ao sair (também se o download falhar). `MENU_REF` escolhe tag, branch ou commit (padrão `main`). Rodando de um clone, nada muda.
- **Os scripts chamados pelo menu recebem o terminal como stdin** (`bash script <&3`). Sem isso o `curl | bash` não funcionava: o `setup.sh` (`[[ ! -t 0 ]]`) e o `nvidia.sh` recusam rodar sem terminal, e o stdin do menu é o pipe.
- **`curl | sh`** (sem bash, ou o binário do shell como `$0`): em vez de tentar `exec bash <o binário do sh>`, o menu avisa e mostra o comando com `| bash`. A mensagem de "bash não instalado" também mostra esse comando quando não há arquivo para rodar de novo.
- Testes em `tests/menu.test.sh`: rota remota com `curl` de mentira e o script entrando pelo pipe (confere a URL do tarball com `MENU_REF`, que o script chamado roda com o terminal como stdin, e que a pasta temporária some), download que falha (código 1, mensagem, nada sobra) e `curl | sh`.
- `README.md`: seção "Rodar sem clonar (`curl | bash`)" no lugar do "Planejado"; ajustes na tabela de arquivos e na nota sobre `curl | bash` do `setup.sh`.

### Decisões e limites

- **Tarball em vez de `git clone`:** o pedido era não precisar de clone, e o `git` pode nem estar instalado numa máquina nova. Custo: sem histórico, e `curl`/`wget` + `tar` viram requisito só da rota remota (o Termux e as distros comuns já os têm; no Alpine o `busybox` traz `wget` e `tar`).
- **Sem checksum:** a rota remota executa o que o GitHub entregar para o `MENU_REF`. Com `main`, é o que estiver lá na hora; só um commit completo é imutável. A URL e o `MENU_REF` têm de apontar para o mesmo ref (a URL traz o `menu.sh`, `MENU_REF` traz o resto); o menu não tem como descobrir a URL de onde foi lido.
- **Enquanto o `menu.sh` não estiver na `main`**, a URL da `main` dá 404: use o nome da branch na URL e em `MENU_REF` (por exemplo `.../menu-remoto/menu.sh | MENU_REF=menu-remoto bash`).
- **O `setup.sh` continua clonando o repo para `~/Minhas-Paradas`** (dotfiles), com o `git` que ele instala; não reaproveita a pasta temporária do menu.
- **Testado:** `bash -n`; `tests/menu.test.sh`; shellcheck (só avisos informativos, um deles já existia); `bash <(curl ...)` (com `cat` no lugar do curl); download real do tarball do GitHub pelo pipe, com `curl` e sem `curl` (`wget`): rodou o `nvidia.sh` de dentro da pasta temporária, que sumiu ao sair; ref inexistente (404 → mensagem e código 1, nada sobra); `dash menu.sh` num arquivo normal reexecuta em bash. **Não testado:** Termux, proot, Alpine (`wget` do busybox) e WSL reais; o setup completo, o NVIDIA instalar e o OXWM por essa rota.

## [0.8.0] - 2026-11-06

Branch `menu-cli`, PR #17.

### Adicionado

- **`menu.sh`: menu em tela cheia (TUI), em bash puro.** Caixas de bordas arredondadas ("Minhas-Paradas", "Sistema", "Descrição"), seleção destacada com `❯`, cor salmão, navegação por `↑`/`↓` (ou `k`/`j`) e `Enter`; `q` sai. Cada item roda o script escolhido como processo filho e **volta sempre à tela inicial**, mostrando o código de saída. Itens: setup, simulação, mirrors, reverter temas Minecraft, NVIDIA detectar/instalar/simular, OXWM, reiniciar, desligar, fechar o terminal atual (SIGHUP no shell que chamou o menu) e sair. Sem dependência nova (nada de `dialog`/`whiptail`/`gum`: tem de funcionar no Termux e no Alpine). A largura segue o terminal (36 a 72 colunas, cabe no Termux em pé). Lê as teclas de `/dev/tty`. As teclas de letra do menu antigo (`1` a `8`, `r`, `d`, `e`) deixaram de existir.
- **"Tem certeza que deseja <ação>?"** Diálogo com botões `Sim`/`Não` (`←`/`→`, `Enter`; `s`/`y` confirma; `n`, `q` e `Esc` cancelam). **O padrão é Não**, então `Enter` direto cancela. Vale para os itens que alteram o sistema (setup, mirrors, reverter temas, instalar NVIDIA, instalar OXWM, reiniciar, desligar, fechar o terminal); simulações e a detecção da NVIDIA não perguntam.
- **Termux e proot: Reiniciar e Desligar somem do menu.** Detecção: `PREFIX` do Termux, kernel com `proot` no nome, ou processo rastreado por ptrace (`TracerPid`); `FORCE_PROOT=1` força, `FORCE_PROOT=0` desliga a parte do ptrace (mesmos nomes do `setup.sh`).
- **`setup.sh --sem-encerrar`.** Não pergunta "Deseja encerrar a sessão?" no fim. Necessário porque a pergunta fecha o primeiro shell acima do script, que sob o menu seria o próprio menu. O menu usa a flag na opção de setup; fora do menu nada muda.
- **`menu.sh` checa o bash.** O começo é POSIX puro (o ash do Alpine só lê a sintaxe de bash depois): se houver bash, reexecuta; se não houver, avisa e mostra o comando de instalação (apk, apt-get, dnf, zypper ou pacman) e sai com código 1. Teste novo em `tests/menu.test.sh` (dash com um PATH sem bash).
- **`menu.sh`: Reiniciar e Desligar no WSL.** Reiniciar/desligar por dentro do WSL não faz nada útil, então no WSL (kernel com `microsoft` ou `wsl`, a mesma detecção do `setup.sh`) os itens ficam, mas sem a pergunta e sem chamar `reboot`/`poweroff`: mostram para rodar `wsl --shutdown` no Windows.
- `tests/menu.test.sh`: roda o menu com scripts de mentira e teclas lidas de um arquivo, com `reboot`, `poweroff` e `sudo` de mentira no PATH (nunca reinicia a máquina). Confere: a flag `--sem-encerrar`; o código de saída de um filho que falha; o "Tem certeza" (padrão Não, `Esc`, setas, `Sim` chamando o `reboot` de mentira); itens ocultos no Termux/proot (3 formas de detectar) e o aviso do WSL; a largura igual de todas as linhas das caixas (rótulos com acento); e a checagem do bash.
- `README.md`: seção "Menu" (teclas, itens, confirmação, onde somem Reiniciar/Desligar) e linhas na tabela de arquivos.

### Planejado (feito na 0.9.0, `menu-remoto`)

- **Menu pela internet com `curl`** (`curl -fsSL <URL> | bash`): implementado na 0.9.0 (2026-11-06), com tarball em vez de clone.

### Decisões e limites

- **O menu escolhe o script, não cada etapa.** O `setup.sh` é um bloco só; dividir em etapas escolhíveis exigiria mexer em ~2700 linhas e não foi feito.
- **Não há opção "só instalar os temas Minecraft":** `--temas-minecraft` só responde a pergunta e o resto do setup roda junto. Só a reversão existe como item.
- **A confirmação aparece também onde o script já pergunta** (por exemplo, o `nvidia.sh install` pede confirmação de novo). Foi escolha minha: "Tem certeza" em tudo que altera o sistema, sem olhar o que cada script faz por dentro.
- **Testado:** `bash -n`; `tests/menu.test.sh` (e o teste falha de propósito quando se quebra a ocultação de Reiniciar/Desligar, o botão padrão ou a largura das caixas); o menu real num terminal 256 cores (tmux, 56 colunas): tela inicial, diálogo, `Esc` e navegação. **Não testado:** Termux, proot, Alpine e WSL reais; a detecção do proot por ptrace (`TracerPid`); reiniciar, desligar e fechar o terminal de verdade; as opções de setup, NVIDIA instalar e OXWM em máquina real. Terminais não UTF-8 (console do Linux sem fonte unicode) mostram as bordas quebradas.

## [0.7.0] - 2026-11-04

Branch `mirrors-sh`, PR #15.

### Adicionado

- **`mirrors.sh` e `setup.sh --mirrors`.** Refazem só a etapa de mirrors depois do setup inicial (pacman: ranking + `pacman -Syyu`; Termux: medição + `pkg --check-mirror update`), sem instalar nem alterar mais nada. O `mirrors.sh` é um atalho de 1 linha para o `setup.sh --mirrors`, então a lógica continua em um lugar só. `--mirrors` liga `FORCE_MIRRORS=1`; aceita `--dry-run`. Outros gerenciadores (apt, dnf, zypper, apk): avisa e sai.
- `README.md`: seção "Ranquear os mirrors de novo", tabelas de arquivos e de opções.

### Decisões e limites

- **Não duplica código:** extrair as funções para um arquivo à parte exigiria mexer em ~250 linhas do `setup.sh` (que depende de `run`, `log`, `SUDO`, detecção de proot/ALARM). Por isso o `mirrors.sh` só chama o `setup.sh`.
- **Testado:** `bash -n` e `--dry-run` em apt (avisa e sai), Termux simulado e Arch Linux ARM em proot simulado (fluxo completo do rate-mirrors em `[dry]`). **Não testado:** Arch desktop real (a reexecução com sudo repassa `--mirrors`, mas não foi exercitada) nem os ramos de root em máquina real.

## [0.6.1] - 2026-11-04

Branch `termux-mirror-rapido`, PR #14.

### Corrigido (Termux)

- **A escolha do mirror era lenta e parecia travar.** `termux_mirror` testava os mirrors um por vez, com até 8 s de espera cada: com vários fora do ar ou lentos a etapa levava minutos. Agora os testes rodam **em paralelo** (`--connect-timeout 3`, `-m 5`), então a etapa leva no máximo ~5 s.
- O ranking usava `sort -n` no locale do usuário; com `pt_BR` a vírgula decimal ordenava os tempos errado. Agora é `LC_ALL=C sort -n`.
- Mirrors repetidos (a pasta `mirrors` tem links como `default` apontando para um que já está lá) eram contados duas vezes e ocupavam vagas dos 3 do conjunto; agora são deduplicados pela URL.

### Decisões e limites

- **Testado:** `bash -n` e a função isolada contra servidores locais (um rápido, um lento, um link duplicado, um recusando conexão), com `LANG=pt_BR.UTF-8`: ~1,6 s no total e ordem correta. **Não testado:** o Termux real (a causa dos travamentos que você viu é inferida do código; se continuar travando, mande a saída do script) nem um mirror que descarta pacotes sem responder (o timeout de 3 s cobre, mas não foi simulado).
- Continua medindo latência e não banda (veja o README).

## [0.6.0] - 2026-11-04

Branch `termux-proot-x86_64`, PR #13.

### Adicionado (Termux em x86_64)

- **`termux_proot_distro` por arquitetura.** O `danhunsaker/archlinuxarm` só existe para ARM, então num Termux x86_64 (ex.: celular Android emulado) o `proot-distro install` falhava. Agora, se `uname -m` for `x86_64` (ou `amd64`), o padrão vira a imagem oficial `archlinux:latest` com o nome local `archlinux`; em ARM nada muda (`danhunsaker/archlinuxarm:latest`, `archlinuxarm`). `TERMUX_PROOT_IMAGE` e `TERMUX_PROOT_NAME` continuam mandando.
- `README.md`: tabela de variáveis e seção de proot atualizadas.

### Decisões e limites

- **Só x86_64 ganhou imagem própria.** i686 e ARM de 32 bits seguem com a imagem de ARM (comportamento de antes): se o `install` falhar, o script avisa e registra no resumo final.
- **Testado:** `bash -n` e `--dry-run` simulando o Termux (`TERMUX_VERSION`, `UNAME_M=x86_64` e `aarch64`, e com os dois overrides). **Não testado:** o download e o `login` reais no Termux x86_64, nem se o `setup.sh` dentro do Arch x86_64 do proot é detectado como proot (deve cair no critério do nome do kernel; se não, `FORCE_PROOT=1`).

## [0.5.0] - 2026-11-04

Branch `rate-mirrors-derivadas`, PR #12.

### Adicionado (mirrors por distro)

- **CachyOS:** `mirrors_cachyos` roda o `cachyos-rate-mirrors` (instala o pacote se faltar), com backup `*.bak` da `mirrorlist` e da `cachyos-mirrorlist`, e fecha com `pacman -Syyu`. Roda sem opções: o script do CachyOS é um wrapper do `rate-mirrors` com opções fixas.
- **EndeavourOS** e **Artix:** passam pelo mesmo fluxo do Arch (`rate-mirrors`), com os subcomandos `arch` e `artix` (`--protocol https --max-delay=21600`). A `endeavouros-mirrorlist` e a `mirrorlist-arch` do Artix não são tocadas.
- **Manjaro:** `mirrors_manjaro` usa o `pacman-mirrors --fasttrack 5` do sistema e fecha com `pacman -Syyu`.
- **Fedora:** `tune_dnf` grava `max_parallel_downloads=10` no `/etc/dnf/dnf.conf` (mantém o valor se já existir). Não liga `fastestmirror`.
- **Plano B do binário:** se `pacman -S rate-mirrors` falhar mesmo depois do `-Syu`, usa `download_rate_mirrors` (versão e sha256 fixos), em vez de desistir.
- Funções auxiliares `mirrors_backup_once` e `mirrors_upgrade` (o `-Syyu` deixou de ser repetido em cada fluxo). Variáveis de teste `CACHYOS_MIRRORLIST_FILE` e `DNF_CONF`.
- `README.md`: seção "Antes de tudo" virou uma tabela por distro; tabela de gerenciadores, de variáveis e proot atualizadas.

### Corrigido

- `SKIP_MIRRORS` e `FORCE_MIRRORS` não atravessavam o `sudo` na reexecução como root (o `sudo env` só repassava uma lista fixa de variáveis); agora são repassadas.

### Mudou de comportamento

- No **proot**, `prepare_proot_pacman` também ranqueia mirrors em EndeavourOS, Artix, CachyOS e Manjaro (antes só ALARM e Arch).

### Decisões e limites

- **Debian e Ubuntu: nada foi implementado, de propósito.** O `rate-mirrors` não lista subcomando para eles e o `apt` não tem o que reordenar sem fixar um mirror. Se quiser, dá para fazer um `netselect-apt` opcional (Debian), mas é decisão sua.
- **Testado:** `bash -n`; `--dry-run` em Arch, EndeavourOS, Artix, CachyOS, Manjaro, Garuda e Fedora; fluxos reais (sem `--dry-run`) com `pacman`, `cachyos-rate-mirrors` e `pacman-mirrors` falsos (backup uma vez só, pulo na segunda rodada, `FORCE_MIRRORS=1`, falha da ferramenta sem `-Syyu`, pacote ausente, `SKIP_MIRRORS=1`); `tune_dnf` em `dnf.conf` com `[main]`, sem `[main]`, vazio, inexistente e com valor já definido; e a linha de comando `artix`/`arch` aceita pelo binário real v0.34.1.
- **Não foi testado em sistema real** (CachyOS, Manjaro, Artix, EndeavourOS, Fedora). O ranking de verdade não foi visto: o ambiente de teste não alcança os mirrors.
- **Não conferi:** o nome do pacote `cachyos-rate-mirrors` nos repositórios do CachyOS (só uso se o comando não existir), se o wrapper grava o cabeçalho `# ARGS:` (sem ele o ranking refaz a cada execução) e se o `rate-mirrors` existe nos repositórios do Artix (se não existir, cai no binário da release).
- O Pamac do Manjaro pode reescrever a mirrorlist toda semana por um timer próprio; o script não mexe nele.

## [0.4.0] - 2026-11-04

Branch `rate-mirrors-alarm`, PR #11.

### Adicionado (Arch Linux ARM)

- **`rate-mirrors` no Arch Linux ARM (aarch64), desktop e proot.** Antes a etapa só rodava no Arch puro x86_64 (`ID=arch`). Agora `optimize_mirrors` também roda quando `IS_ALARM=1` e usa o subcomando `archarm`. O pacote não existe no ARM, então `download_rate_mirrors` baixa o binário estático `rate-mirrors-v0.34.1-aarch64-unknown-linux-musl` da release do GitHub, confere o sha256 (fixado em `RATE_MIRRORS_SHA256_AARCH64`) e o executa de um diretório temporário, removido ao sair. Sem `--protocol https` (a lista do ARM é toda `http`) e sem `--max-delay` (opção só do subcomando `arch`).
- **No proot** (`prepare_proot_pacman`) o ranking roda depois do chaveiro e antes do upgrade; o `-Syyu` dele substitui o `-Syu` (pulado quando `PACMAN_SYNCED=1`). Se o `-Syyu` falhar no proot, só avisa (como o `-Syu` já fazia); no desktop continua parando o script.
- Constantes novas: `RATE_MIRRORS_VERSION`, `RATE_MIRRORS_SHA256_AARCH64`, `RATE_MIRRORS_SHA256_X86_64` (as duas últimas só servem a quem rodar o fluxo de download em x86_64; no Arch x86_64 o pacote do `extra` continua sendo usado). `SKIP_MIRRORS=1` e `FORCE_MIRRORS=1` valem para o ARM também.
- `README.md`: seção "Antes de tudo", passo 1 do proot e tabela de variáveis atualizados.

### Corrigido

- A checagem "a mirrorlist já foi gerada pelo rate-mirrors" procurava `# ARGS: rate-mirrors`, mas o binário da release se chama `rate_mirrors` (com `_`) e aparece com o caminho completo no cabeçalho. Agora casa `# ARGS: .*rate[-_]mirrors`; sem isso o ranking refaria tudo a cada execução no ARM.

### Decisões e limites

- **Versão e sha256 fixos** de propósito: o binário roda como root, então o download não segue "latest". Para atualizar, troque a versão e os dois hashes (`sha256sum` dos `.tar.gz` da release).
- **Não foi testado num Arch Linux ARM real.** Foi testado com `--dry-run` (ALARM em proot, Arch x86_64, CachyOS que pula, armv7 que avisa) e com um `pacman` falso, baixando e executando de verdade o binário x86_64 da mesma release (download, sha256, extração, subcomando `archarm`, backup da mirrorlist, segunda rodada que pula, sha256 adulterado que recusa, `-Syyu` falhando no proot e no desktop). O binário aarch64 só teve o sha256 conferido, não foi executado. Nessa simulação o teste de velocidade não alcançou os mirrors, então o ranking real (ordem por velocidade) não foi visto.
- Derivadas do Arch que o `rate-mirrors` também suporta (CachyOS, EndeavourOS, Manjaro, Artix) **não** foram incluídas: seguem mantendo a mirrorlist delas.
- O `rate-mirrors` imprime o resultado inteiro no terminal durante o ranking (comportamento dele, já era assim no Arch).

## [0.3.0] - 2026-11-03

Branch `termux-proot-archlinuxarm`, PR #10.

### Adicionado (Termux)

- **`proot-distro` em `TERMUX_EXTRA_PACKAGES`** (junto com o `termux-services`).
- **`termux_proot_distro`.** Depois dos pacotes extras, roda `proot-distro install --name archlinuxarm danhunsaker/archlinuxarm:latest`. Pula se `archlinuxarm` já aparece em `proot-distro list` ou se o `proot-distro` não ficou instalado; se o `install` falhar, avisa e registra a falha no resumo final em vez de parar o script.
- Variáveis novas: `SKIP_TERMUX_PROOT=1`, `TERMUX_PROOT_IMAGE` (padrão `danhunsaker/archlinuxarm:latest`) e `TERMUX_PROOT_NAME` (padrão `archlinuxarm`). Documentadas no `--help` e no README.

- **`sudo` no proot.** Nas distros em proot o `gustavo` agora entra no grupo `wheel`, o `sudo` é instalado (`ensure_sudo`) e liberado por `/etc/sudoers.d/10-gustavo` (`configure_sudo`, mesmo caminho das distros de desktop, validado com `visudo`). Antes o script pulava tudo isso porque o setuid não funciona no proot.
- **`check_proot_sudo`.** No fim da fase do sistema, roda `sudo -n true` como o `gustavo` (via `su`): se executar, ou se só pedir senha, loga sucesso; se falhar por outro motivo (ex.: `effective uid is not 0`), avisa com a mensagem do sudo e manda abrir uma sessão como root. O setup do `gustavo` (`--user-phase`) continua rodando sem `sudo`.

### Decisões e limites

- **Não foi verificado num proot real se o `sudo` executa**; a documentação do `proot-distro` não fala de setuid. Por isso o teste automático no fim em vez de prometer que funciona. Se falhar, o `sudo` fica instalado e sem uso.
- O `proot-distro` atual instala qualquer imagem OCI por referência (`usuário/imagem:tag`), por isso o "codinome" do danhunsaker é passado direto, com `--name` fixando o nome local. Versões antigas do `proot-distro` não têm `--name`.
- O script não entra no container nem roda o `setup.sh` lá dentro: esse passo continua manual (`proot-distro login archlinuxarm` e `bash setup.sh`).
- Testes simulados: `--dry-run` com `pkg` falso como usuário comum, e a função com um `proot-distro` falso (instala, já instalado, `install` falhando, ausente, `SKIP_TERMUX_PROOT=1`, imagem e nome personalizados). Para o sudo: `--dry-run` com `FORCE_PROOT=1` e `check_proot_sudo` com um `su` falso nos três desfechos (executa, pede senha, `effective uid is not 0`). Nada disso rodou num Termux real nem baixou a imagem de verdade.

## [0.2.0] - 2026-11-02

Branch `termux-upgrade-repos`, PR #9.

### Adicionado (Termux)

- **Mirror mais rápido (`termux_mirror`).** O `setup.sh` mede o tempo de resposta de cada mirror de `$PREFIX/etc/termux/mirrors`, copia os 3 mais rápidos para `$PREFIX/etc/termux/mirrors-setup`, aponta `chosen_mirrors` para essa pasta e roda `pkg --check-mirror update`. Antes o `pkg` sorteava (com peso) um mirror entre os que respondiam, sem olhar a velocidade. Roda antes do upgrade, para o upgrade já baixar do mirror escolhido. Com mirrors mortos ou sem a pasta `mirrors`, mantém o mirror atual.
- **`termux_upgrade`.** `pkg update` e `pkg upgrade -y` antes de qualquer instalação, com `--force-confdef --force-confold` (o `pkg` repassa os argumentos ao `apt full-upgrade`) para o dpkg manter os seus arquivos de configuração em vez de parar numa pergunta. Se falhar, o script para e sugere `termux-change-repo`.
- **`termux_repos`.** Habilita `x11-repo`, `root-repo` e `tur-repo` (pula os já habilitados) e roda `pkg update` de novo para os pacotes novos aparecerem.
- **`termux_extra_packages`.** Instala o `termux-services` (lista editável em `TERMUX_EXTRA_PACKAGES`).
- Variáveis novas: `SKIP_TERMUX_MIRROR`, `TERMUX_MIRROR_COUNT` (padrão 3), `SKIP_TERMUX_UPGRADE` e `SKIP_TERMUX_REPOS`.

### Documentação

- `README.md`: nova seção "Termux" com a ordem dos passos e as ressalvas, e as variáveis novas na tabela.
- `CHANGELOG.md`: este arquivo.

### Decisões e limites

- `science-repo`, `game-repo` e `unstable-repo` ficam de fora: foram incorporados ao repositório principal do Termux.
- O `tur-repo` não é oficial; o Termux não dá suporte aos pacotes dele.
- A medição de mirrors olha latência (baixa só o arquivo `Release`), não banda.
- Testes simulados: `--dry-run`, `pkg` e `curl` falsos e um `PREFIX` de mentira (mirrors vivos, mortos e lentos, nenhum mirror respondendo, sem a pasta `mirrors`, `pkg update` falhando).

### Teste 1: Termux da Play Store (`googleplay.2026.10.09`, aarch64, repositório `termux.net`)

- **Funcionou:** `pkg update` e `pkg upgrade` (nada a atualizar numa instalação nova), `x11-repo`, `root-repo` e `tur-repo` habilitados (cada um seguido do `pkg update`), `zsh`, `git`, `curl`, `fastfetch`, `micro`, `fzf`, `zoxide` e `termux-services` (com o `runit`), oh-my-zsh, powerlevel10k e plugins, dotfiles, `EDITOR`/`VISUAL` e a fonte MesloLGS NF. Nenhum pacote falhou.
- **Mirror não exercitado:** esta build **não tem a pasta `$PREFIX/etc/termux/mirrors`** (o `termux-tools` dela é o 3.0.9 e o repositório é o `termux.net`, diferentes dos do F-Droid). O script avisou, manteve o mirror atual e seguiu: só o caminho de fallback foi validado aí.
- **Erro do powerlevel10k:** no primeiro `zsh`, `fetching gitstatusd` terminou em `gitstatus failed to initialize`. Causa **não confirmada**. A hipótese é que o `gitstatusd` baixado em `~/.cache/gitstatus` não executa nessa build: o anúncio oficial de 2024 (discussão #4000 do `termux-app`) diz que ela usa um contorno (`system_linker_exec`) para as restrições de execução do Android 10+, com problemas não resolvidos. Não ocorreu no F-Droid.
- A build da Play Store é um **fork não oficial** (organização `termux-play-store`); pelo mesmo anúncio, as fontes oficiais são o F-Droid e o GitHub.
- O `pkg update` extra depois de cada repositório é redundante nos repositórios que já se atualizam sozinhos na instalação (o `tur-repo` baixa a própria lista), mas é inofensivo.

### Teste 2: Termux do F-Droid (1.118.3, aarch64)

- **O mirror funcionou num aparelho real:** mediu os mirrors, deixou `mirror.mwt.me`, `mirrors.krnk.org` e `tmx.xvx.my.id` (0,065 a 0,084 s) em `mirrors-setup`, e o `pkg` escolheu `mirrors.krnk.org`.
- **Ganho de velocidade não comprovado:** antes da etapa o `pkg` tinha sorteado `mirrors.cbrx.io` (7,5 MB em 7 s, cerca de 1,1 MB/s); depois, `mirrors.krnk.org` baixou 22,6 MB em 27 s (cerca de 0,8 MB/s). Foi uma execução só, e a diferença de latência entre os 3 escolhidos (19 ms) é ruído.
- **Mirror oficial fora do conjunto:** o CDN oficial (`packages-cf.termux.dev`, peso 10) respondeu "ok", mas não ficou entre os 3 mais rápidos; o conjunto ficou só com mirrors de voluntários. O script ignora o `WEIGHT`.
- **Bug encontrado:** o `pkg upgrade` parou nas perguntas do dpkg sobre `openssl.cnf`, `sources.list` e `bash.bashrc`, porque `DEBIAN_FRONTEND=noninteractive` não cobre arquivos de configuração. O log recebido termina na terceira pergunta, então **não se sabe como essa execução terminou**.

### Corrigido

- `termux_upgrade` passa `--force-confdef --force-confold` ao `apt`; o `--force-confold` também preserva o `sources.list` com o mirror escolhido.
- README e CHANGELOG afirmavam que o `DEBIAN_FRONTEND=noninteractive` bastava para não haver perguntas do dpkg. Não bastava.

## [0.1.0] - 2026-10-25

Ponto de partida da numeração: o estado do repositório antes de este changelog existir (commits de 2026-09-28 a 2026-10-25; PRs mesclados #1, #2, #3, #7 e #8: `wsl-sem-bootloader`, `pacman-multilib-cachyos`, `apk-alpine`, `oxwm-multidistro` e `kernel-cachyos-fedora`). Sem entradas detalhadas: o changelog só começou na 0.2.0.
