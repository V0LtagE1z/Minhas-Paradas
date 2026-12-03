# Litecord no Arch Linux: compilar e instalar a versão local

> **INSTRUÇÕES IMPORTANTES PARA QUALQUER IA QUE ATUALIZAR ESTE GUIA**
>
> Sempre que o usuário pedir para atualizar, revisar, adaptar ou manter este guia, não se limite a corrigir a redação nem reutilize automaticamente os comandos existentes. Faça uma nova verificação do estado atual do repositório oficial do Litecord e atualize o conteúdo técnico deste documento de acordo com o código e os arquivos existentes naquele momento.
>
> ## Procedimento obrigatório de atualização
>
> 1. **Consulte o repositório oficial atual:** abra `https://github.com/Ak4ai/Litecord` e verifique a branch relevante (normalmente `main`), o commit mais recente e a data da consulta. Não presuma que a versão mencionada em uma conversa anterior continua atual.
> 2. **Confira os arquivos que determinam o build e a instalação:** examine, quando existirem, `README.md`, `README_PT.md`, `Cargo.toml`, `Cargo.lock`, `build.rs`, `rust-toolchain.toml`/`rust-toolchain`, scripts de instalação e empacotamento, workflows de CI, arquivos `.desktop`, ícones, manifestos e documentação de dependências. Verifique também mudanças em caminhos, nomes de binários, features, targets e estrutura de diretórios.
> 3. **Revalide os comandos de compilação:** confirme o nome do binário correto nos manifestos e documentação; verifique se o comando `cargo build` continua válido, se há features ou targets obrigatórios, requisitos de toolchain e dependências nativas. Não deduza o comando apenas pelo nome do repositório.
> 4. **Revalide as dependências para Arch Linux:** confira as dependências nativas usadas pelo código e pelo processo de build, os nomes atuais dos pacotes nos repositórios oficiais do Arch e os requisitos do instalador upstream. Separe claramente dependências de compilação de dependências de execução. Não apresente uma lista inferida como se fosse uma lista oficial do mantenedor; identifique as inferências e incertezas.
> 5. **Investigue erros conhecidos à luz do código atual:** por exemplo, confira se `bindgen` ainda é usado e se `libclang` continua necessário antes de manter a instrução de instalar `clang`/definir `LIBCLANG_PATH`. Preserve instruções antigas somente quando continuarem justificadas pelo estado atual do projeto.
> 6. **Audite a instalação local:** confirme onde o binário compilado é gerado e escolha um destino de usuário apropriado, como `~/.local/bin`, quando compatível. Garanta que os comandos copiem o binário recém-compilado — e não uma versão diferente baixada da internet.
> 7. **Audite a integração gráfica:** verifique os caminhos e nomes reais do `.desktop` e do ícone no repositório; leia o conteúdo do `.desktop`; confirme `Exec`, `Icon`, categorias, classe da janela e demais campos relevantes. Ajuste o `Exec` para o caminho efetivo do binário instalado, se necessário. Não invente nomes de arquivos, dimensões de ícones ou diretórios: confirme-os nos arquivos atuais.
> 8. **Compare o instalador oficial com a instalação manual:** determine exatamente o que o script upstream faz, de onde baixa os binários, quais caminhos sobrescreve e quais dependências configura. Não recomende executar o instalador oficial sem explicar se ele substitui a compilação local ou altera arquivos do usuário.
> 9. **Verifique os comandos de manutenção e remoção:** confira se atualização via Git, recompilação, reinstalação do binário, atualização do ícone/atalho e desinstalação continuam coerentes com os caminhos descritos no guia. Evite comandos destrutivos ou links simbólicos de bibliotecas com SONAMEs diferentes sem comprovação de compatibilidade ABI.
> 10. **Valide as afirmações e as fontes:** use fontes primárias do projeto e do Arch Linux. Confira datas, versões e eventuais divergências entre `Cargo.toml`, README, changelog e Releases. Registre divergências explicitamente em vez de escolher uma versão sem evidência. Não afirme que compilou ou testou comandos se apenas os inspecionou.
> 11. **Atualize este próprio arquivo:** edite o `.md` existente, substituindo instruções obsoletas e removendo duplicações. Preserve a finalidade do guia (compilar e instalar a compilação local no Arch Linux/Hyprland), a organização útil e as instruções que ainda forem válidas. Atualize a data da revisão, a branch/commit e a versão declarada no projeto. Inclua links para as fontes consultadas.
> 12. **Entregue o arquivo atualizado:** gere e disponibilize o `.md` completo para download. Na resposta, resuma as mudanças relevantes, a versão/commit verificados e qualquer ponto que não tenha sido possível confirmar. Não entregue apenas uma lista de sugestões ou trechos soltos.
>
> ## Prompt operacional para solicitar uma atualização
>
> O usuário ou a IA pode usar o texto abaixo como instrução em uma próxima revisão:
>
> ```text
> Atualize este guia com base no estado atual do repositório oficial https://github.com/Ak4ai/Litecord.
> Faça uma nova verificação do repositório e das fontes oficiais; não confie automaticamente na versão, nos comandos ou nas dependências registrados na revisão anterior.
> Revise o README, Cargo.toml, Cargo.lock, build.rs, scripts de instalação, CI, arquivos .desktop, ícones, dependências nativas e documentação relevante. Confirme os nomes dos pacotes no Arch Linux.
> Verifique se todos os comandos de instalação, compilação, execução, integração ao menu, atualização e desinstalação continuam corretos. Diferencie dependências de build e runtime, dependências oficiais e inferidas, e a instalação da minha compilação local da instalação de binários das Releases.
> Corrija o conteúdo diretamente neste arquivo Markdown, remova instruções obsoletas, atualize data, versão, branch/commit e fontes, registre divergências e incertezas e não alegue testes que não foram executados. Preserve o objetivo de compilar e instalar a versão local do Litecord no Arch Linux com integração ao menu gráfico. Ao terminar, entregue o arquivo .md completo para download e resuma o que mudou.
> ```

---

**Revisão do repositório:** 01/12/2026  
**Branch consultada:** `main`  
**Commit HEAD consultado:** `332dd878a058d989b777aaa8d3285be3dbeebb40` (26/11/2026)  
**Versão em `Cargo.toml`:** `1.4.0-beta`  
**Release mais recente verificada:** `v1.4.0` (publicada em 26/11/2026)  
**Ambiente de referência:** Arch Linux x86_64 com Hyprland e shell Fish.

Este guia compila o Litecord a partir do código-fonte oficial e instala **essa compilação local** em `~/.local/bin`, com o ícone e o atalho do próprio projeto. Ele não usa o binário da Release para substituir o build local.

> **Importante:** o `install.sh` oficial baixa `litecord-linux-x64.tar.gz` da Release mais recente e remove/substitui `~/.local/bin/litecord`. Não execute esse instalador no fluxo abaixo, porque ele troca o binário que você acabou de compilar por outro baixado do GitHub.

Repositório: <https://github.com/Ak4ai/Litecord>

---

## 1. O que foi conferido nesta revisão

Na consulta de 01/12/2026, o estado observado da branch `main` foi:

- `Cargo.toml` e `Cargo.lock` declaram o pacote `litecord` como `1.4.0-beta`, com Rust Edition `2021`.
- A página de Releases redireciona para a Release mais recente `v1.4.0`, publicada em 26/11/2026. O sufixo `-beta` consta no manifesto e no changelog, enquanto a tag de Release é `v1.4.0`; a diferença de nomenclatura foi registrada, não presumida como um build diferente.
- O `Cargo.toml` declara o binário principal `litecord` em `src/main.rs` e também vários binários de teste. Portanto, o uso explícito de `--bin litecord` continua correto e evita ambiguidade.
- `README_PT.md` recomenda `cargo build --release --bin litecord`. O workflow de build de Release também usa esse comando para Linux. Para desenvolvimento, use `cargo run --bin litecord`, em vez do `cargo run` sem seleção de binário.
- `Cargo.lock` ainda contém `cameras 0.1.5` → `v4l` → `v4l2-sys-mit 0.3.0` → `bindgen 0.65.1`. Portanto, o erro anterior `Unable to find libclang` continua relevante: mantenha `clang` instalado. Se o bindgen não localizar a biblioteca, `LIBCLANG_PATH=/usr/lib` continua sendo uma tentativa de correção apropriada no Arch.
- `Cargo.lock` também contém `nasm-rs` na cadeia do `openh264-sys2`; o workflow atual de empacotamento Arch instala `nasm` e `cmake`. Esses pacotes foram incluídos na preparação do build.
- O workflow `.github/workflows/build.yml` tem uma lista de dependências Arch usada na criação do AppImage. Ela inclui toolchain, GTK, ALSA, OpenSSL, X11, XKB/Wayland, Fontconfig/FreeType, PipeWire, GStreamer e bibliotecas gráficas. A lista deste guia se baseia nessa referência oficial e separa as ferramentas específicas de empacotamento das que interessam ao build/uso local.
- O projeto usa `tray-icon 0.24` e a cadeia de bandeja `muda`/`libappindicator`; o workflow de AppImage para Arch instala `libayatana-appindicator`. O instalador Linux também tenta instalar dependências da bandeja e XDO.
- O Linux carrega o GStreamer do sistema em tempo de execução por meio de `libloading`; GStreamer não é uma biblioteca de link obrigatória para o comando Cargo conforme o comentário do `Cargo.toml`, mas os plugins do sistema habilitam a decodificação por hardware documentada no changelog.
- `build.rs` compila `ui/appwindow.slint` e consulta o Git para inserir hash, branch e estado de alterações no build. Compile a partir de um clone Git completo, não de um ZIP sem `.git`.
- O repositório contém `assets/litecord.desktop` e `assets/app_icon.png`. O `.desktop` usa `Exec=litecord` e `Icon=litecord`; o instalador oficial gera uma entrada semelhante, com caminho absoluto para o binário.
- O `install.sh` continua sendo um instalador de binário de Release. Ele baixa `litecord-linux-x64.tar.gz`, remove o executável anterior em `~/.local/bin/litecord`, instala outro, grava ícones em `~/.local/share/icons/hicolor/256x256/apps` e `~/.local/share/icons`, e gera um `.desktop`. Ele também tenta criar um link de `libxdo.so.4` para `libxdo.so.3`; este guia não reproduz essa operação, porque SONAMEs diferentes não garantem compatibilidade ABI.
- O repositório agora também possui `uninstall.sh`. Ele remove os arquivos de instalação nos caminhos acima e pergunta se deve apagar configurações, contas salvas e cache. As opções `--keep-data` e `--purge` controlam essa escolha.

**Limite da verificação:** foram inspecionados os manifestos, lockfile, scripts, assets, changelog, READMEs e workflows relevantes para compilar/instalar no Linux. A compilação não foi executada nesta sessão; os comandos foram verificados contra os arquivos do repositório e o pipeline de build, não testados no computador do usuário.

---

## 2. Instalar ferramentas e dependências no Arch

Atualize o sistema antes de instalar dependências:

```bash
sudo pacman -Syu
```

### 2.1. Ferramentas e bibliotecas para compilar

A lista abaixo segue os pacotes Arch usados pelo workflow oficial de AppImage e os requisitos nativos do build Linux. Ela inclui dependências do compilador e bibliotecas que os crates precisam localizar por `pkg-config`:

```bash
sudo pacman -S --needed \
  base-devel \
  git \
  rustup \
  clang \
  cmake \
  nasm \
  pkgconf \
  alsa-lib \
  openssl \
  gtk3 \
  libayatana-appindicator \
  xdotool \
  libx11 \
  libxcb \
  libxkbcommon \
  libxkbcommon-x11 \
  wayland \
  fontconfig \
  freetype2
```

Por que esses pacotes estão aqui:

| Pacote | Motivo |
|---|---|
| `base-devel` | Compilador C/C++, `make` e ferramentas de build nativas usadas por dependências Rust. |
| `git` | Clonar/atualizar o projeto; `build.rs` consulta commit, branch e estado do repositório. |
| `rustup` | Instalar e selecionar a toolchain estável do Rust. |
| `clang` | Fornece `libclang`, necessário ao `bindgen` usado indiretamente por `v4l2-sys-mit`. Resolve o erro anterior de `Unable to find libclang`. |
| `cmake` e `nasm` | Ferramentas usadas na cadeia nativa de compilação de codecs, incluindo `openh264-sys2`/`nasm-rs`. |
| `pkgconf` | Fornece `pkg-config`, usado para localizar bibliotecas e cabeçalhos do sistema. |
| `alsa-lib` | Biblioteca de áudio usada pela cadeia CPAL/ALSA. |
| `openssl` | Biblioteca nativa usada pelo suporte TLS configurado com `native-tls`. |
| `gtk3` e `libayatana-appindicator` | GTK e integração da bandeja/indicador do aplicativo. |
| `xdotool` | Pacote Arch que fornece a biblioteca XDO usada pela cadeia de atalhos/controle X11. |
| `libx11`, `libxcb` | Bibliotecas da integração X11/XCB presentes no workflow Linux. |
| `libxkbcommon`, `libxkbcommon-x11` e `wayland` | Bibliotecas de teclado e protocolo de janela necessárias à pilha Winit/Slint para X11 e Wayland. |
| `fontconfig` e `freetype2` | Bibliotecas de fontes usadas pela pilha gráfica. |

> O workflow oficial de AppImage usa `rust` em seu contêiner Arch. Aqui usamos `rustup` porque o guia configura explicitamente a toolchain estável para o usuário; não instale `rust` e `rustup` juntos sem necessidade, pois são formas diferentes de gerenciar o compilador.

### 2.2. Dependências opcionais/recomendadas de execução multimídia

O Litecord 1.4.0 adicionou reprodução de mídia e decodificação de vídeo por hardware via GStreamer do sistema. A aplicação carrega GStreamer dinamicamente; portanto, estes pacotes não são necessários para o Cargo localizar uma biblioteca de desenvolvimento durante a compilação, mas são relevantes para as funcionalidades multimídia e integração com PipeWire:

```bash
sudo pacman -S --needed \
  mesa \
  vulkan-icd-loader \
  pipewire \
  pipewire-alsa \
  gstreamer \
  gst-plugins-base \
  gst-plugins-good \
  gst-plugin-pipewire
```

A disponibilidade de decodificação por hardware depende do driver e do plugin GStreamer correspondente à GPU. O changelog menciona `v4l2slh264dec`, VA-API e NVDEC quando disponíveis; sem GStreamer, o projeto mantém o caminho OpenH264. A variável `LITECORD_GST_DECODER` controla a seleção/desativação do decoder, mas consulte o código/documentação atual antes de definir valores específicos.

### 2.3. Ferramentas para validar e integrar o atalho

```bash
sudo pacman -S --needed desktop-file-utils hicolor-icon-theme
```

`desktop-file-utils` fornece `desktop-file-validate` e `update-desktop-database`. `hicolor-icon-theme` fornece o tema de ícones padrão usado pelo `.desktop`.

### 2.4. Ferramentas extras só para empacotar um AppImage

Não são necessárias para gerar o executável local com Cargo. O workflow oficial também instala estas ferramentas para montar o pacote portátil/AppImage:

```bash
sudo pacman -S --needed wget file strace patchelf xorg-server-xvfb
```

---

## 3. Configurar o Rust estável

Instale e selecione a toolchain estável:

```bash
rustup toolchain install stable
rustup default stable
```

Confira as ferramentas e a biblioteca do Clang:

```bash
rustc --version
cargo --version
rustup show active-toolchain
find /usr/lib -maxdepth 1 -name 'libclang.so*' -print
```

Se o `find` não retornar uma biblioteca `libclang.so`, confirme a instalação de `clang` antes de iniciar o build.

---

## 4. Clonar ou atualizar o código-fonte

### Primeira instalação

```bash
git clone https://github.com/Ak4ai/Litecord.git
cd Litecord
```

### Se `~/Litecord` já existe

Não clone por cima da pasta existente. Verifique alterações locais e atualize por fast-forward:

```bash
cd ~/Litecord
git status --short
git pull --ff-only
```

Se `git status --short` mostrar modificações locais que você deseja preservar, faça commit ou backup antes de atualizar. `git pull --ff-only` evita criar um merge inesperado.

Confira a versão do manifesto, o commit local e o branch:

```bash
grep -m1 '^version' Cargo.toml
git log -1 --format='%H%n%cs%n%s'
git branch --show-current
```

A versão pode avançar depois desta revisão; o conteúdo do clone é a referência real para o que será compilado.

---

## 5. Compilar o executável

Na raiz de `~/Litecord`, execute:

```bash
cargo build --release --bin litecord
```

Esse é o comando de Release documentado em `README_PT.md` e usado no workflow de build Linux. O `--bin litecord` seleciona o executável principal, em vez dos binários auxiliares de teste declarados no `Cargo.toml`.

O executável resultante deve estar em:

```text
target/release/litecord
```

### Se o bindgen não encontrar `libclang`

O erro visto na compilação anterior foi:

```text
Unable to find libclang
couldn't find any valid shared libraries matching: ['libclang.so', ...]
```

Primeiro, confirme a instalação:

```bash
sudo pacman -S --needed clang
find /usr/lib -maxdepth 1 -name 'libclang.so*' -print
```

Se `libclang.so` estiver em `/usr/lib`, mas o `bindgen` ainda não a localizar, tente:

```bash
env LIBCLANG_PATH=/usr/lib cargo build --release --bin litecord
```

Não é necessário apagar `target/` nem executar `cargo clean` apenas por causa desse erro. Corrija a dependência e repita o build.

---

## 6. Testar antes de instalar

Ainda na raiz do repositório:

```bash
./target/release/litecord
```

Para executar pelo Cargo em modo de desenvolvimento:

```bash
cargo run --bin litecord
```

O README simplifica o comando de desenvolvimento para `cargo run`, mas o `Cargo.toml` declara vários binários; selecionar `--bin litecord` torna a intenção explícita e evita uma escolha ambígua.

Se a janela abrir, encerre o processo antes de copiar o executável para o diretório de instalação.

---

## 7. Instalar a compilação local

Copie o executável recém-compilado para `~/.local/bin`:

```bash
install -Dm755 \
  ~/Litecord/target/release/litecord \
  ~/.local/bin/litecord
```

Isso instala a compilação local no espaço do usuário, sem `sudo`, e separa o aplicativo do diretório `target` do Cargo.

---

## 8. Instalar o ícone original

O repositório fornece `assets/app_icon.png`. O instalador upstream coloca o ícone na pasta Hicolor `256x256/apps` e também em `~/.local/share/icons`; o bloco abaixo replica esses destinos:

```bash
install -Dm644 \
  ~/Litecord/assets/app_icon.png \
  ~/.local/share/icons/hicolor/256x256/apps/litecord.png

install -Dm644 \
  ~/Litecord/assets/app_icon.png \
  ~/.local/share/icons/litecord.png
```

---

## 9. Instalar e ajustar o `.desktop` original

O arquivo atual do projeto fica em `assets/litecord.desktop`. Ele define `Name=Litecord`, `Exec=litecord`, `Icon=litecord`, `Terminal=false`, as categorias, `StartupWMClass=litecord` e palavras-chave.

Copie o arquivo para o diretório de aplicativos do usuário:

```bash
install -Dm644 \
  ~/Litecord/assets/litecord.desktop \
  ~/.local/share/applications/litecord.desktop
```

Ajuste `Exec` para o caminho absoluto da compilação instalada. Assim, o lançador gráfico não depende do `PATH` herdado do Fish:

```bash
sed -i \
  "s|^Exec=litecord$|Exec=\"$HOME/.local/bin/litecord\"|" \
  ~/.local/share/applications/litecord.desktop
```

Confira as entradas:

```bash
grep -E '^(Name|Exec|Icon|Terminal|Type|Categories|StartupWMClass|StartupNotify|Keywords)=' \
  ~/.local/share/applications/litecord.desktop
```

Valide o arquivo e atualize o banco de dados de aplicações:

```bash
desktop-file-validate ~/.local/share/applications/litecord.desktop
update-desktop-database ~/.local/share/applications
```

Se o ícone não aparecer imediatamente, feche e reabra o lançador. O `.desktop` usa `Icon=litecord`, que corresponde ao arquivo instalado na pasta Hicolor.

---

## 10. Adicionar `~/.local/bin` ao PATH do Fish

Para iniciar o aplicativo digitando apenas `litecord` no terminal Fish:

```fish
fish_add_path ~/.local/bin
```

Teste:

```fish
command -v litecord
litecord
```

O atalho gráfico não depende dessa etapa, pois o campo `Exec` já aponta para o caminho absoluto do executável.

---

## 11. Verificação final

Confirme a existência e as permissões do executável:

```bash
ls -lh ~/.local/bin/litecord
file ~/.local/bin/litecord
```

Verifique dependências dinâmicas ausentes:

```bash
ldd ~/.local/bin/litecord | grep 'not found' || echo 'Nenhuma dependência dinâmica ausente foi identificada.'
```

Se houver `not found`, instale o pacote Arch que fornece exatamente a biblioteca indicada. A ausência de `not found` no `ldd` não garante todas as funcionalidades: GStreamer é carregado dinamicamente, e plugins de mídia podem não aparecer como dependências ELF diretas.

Procure **Litecord** no lançador de aplicativos do Hyprland. Se não aparecer imediatamente, reabra o lançador.

---

## 12. Atualizar o Litecord no futuro

Para buscar as alterações mais recentes do projeto, recompilar e substituir somente o executável instalado:

```bash
cd ~/Litecord
git status --short
git pull --ff-only
cargo build --release --bin litecord
install -Dm755 target/release/litecord ~/.local/bin/litecord
```

Se o `git status --short` mostrar modificações locais, preserve-as antes de atualizar. Se o projeto mudar o ícone ou o `.desktop`, repita também as etapas 8 e 9. Se esses assets não mudarem, o atalho existente continua válido.

**Não execute `install.sh` para atualizar sua compilação local.** O instalador oficial baixa o arquivo `litecord-linux-x64.tar.gz`, remove `~/.local/bin/litecord` e coloca o binário da Release nesse caminho.

---

## 13. Instalador e desinstalador oficiais: diferenças importantes

### `install.sh`

O script oficial:

1. verifica `curl` e `tar`;
2. tenta instalar dependências Linux (no Arch inclui `xdotool`, `libayatana-appindicator`, `libappindicator-gtk3`, `clang`, `gst-plugins-good` e `gst-plugin-pipewire`);
3. consulta a API do GitHub para localizar a Release mais recente;
4. baixa o asset `litecord-linux-x64.tar.gz`;
5. remove e substitui `~/.local/bin/litecord`;
6. instala o ícone e gera o `.desktop` com `Exec` apontando para o executável instalado.

Como ele substitui o arquivo instalado, não o use no fluxo de compilação local deste guia. O script também tenta criar um link simbólico `libxdo.so.3` apontando para `libxdo.so.4`. Este guia não faz isso: números de SONAME diferentes não comprovam compatibilidade ABI.

### `uninstall.sh`

O repositório também fornece `uninstall.sh`. Ele remove o binário em `~/.local/bin/litecord`, o `.desktop`, o ícone em Hicolor 256×256, a cópia do ícone em `~/.local/share/icons/litecord.png` e o autostart, se existir. Depois pergunta se também deve remover configurações, contas salvas e cache.

Para baixar e inspecionar o script antes de executá-lo:

```bash
curl -fsSLo /tmp/litecord-uninstall.sh \
  https://raw.githubusercontent.com/Ak4ai/Litecord/main/uninstall.sh
less /tmp/litecord-uninstall.sh
bash /tmp/litecord-uninstall.sh
```

Opções disponíveis no script atual:

```bash
bash /tmp/litecord-uninstall.sh --keep-data
bash /tmp/litecord-uninstall.sh --purge
```

- `--keep-data`: remove o aplicativo, mas preserva configurações, contas salvas e cache.
- `--purge`: remove também os dados do usuário, incluindo `~/.config/litecord`, `~/.cache/litecord` e arquivos `~/.litecord_*` encontrados pelo script.

Não use `--purge` sem ter certeza de que deseja apagar esses dados.

---

## 14. Solução de problemas

### `Unable to find libclang`

```bash
sudo pacman -S --needed clang
find /usr/lib -maxdepth 1 -name 'libclang.so*' -print
env LIBCLANG_PATH=/usr/lib cargo build --release --bin litecord
```

### Biblioteca dinâmica ausente ao iniciar

```bash
ldd ~/.local/bin/litecord | grep 'not found'
```

Instale o pacote que fornece a biblioteca exata. Não crie links simbólicos entre SONAMEs diferentes apenas para eliminar o aviso.

### Atenção a `libxdo.so`

O instalador oficial contém uma tentativa de criar um link `libxdo.so.4` → `libxdo.so.3` para binários das Releases que podem ter sido compilados contra outra versão. Para uma compilação local feita no próprio Arch, o linker usa as bibliotecas presentes durante o build. Não replique o link manualmente: SONAMEs diferentes não significam compatibilidade ABI.

### Atalho não aparece no lançador

```bash
desktop-file-validate ~/.local/share/applications/litecord.desktop
cat ~/.local/share/applications/litecord.desktop
```

Confira se `Exec` aponta para `~/.local/bin/litecord` e se `Icon=litecord` corresponde aos arquivos instalados na etapa 8. Reabra o lançador depois de validar.

### Compartilhamento de tela no Hyprland/Wayland

O build usa a integração `ashpd` para screencast e depende de uma sessão PipeWire e de um portal XDG compatível com Hyprland. Verifique os serviços da sessão, se instalados:

```bash
systemctl --user status pipewire wireplumber xdg-desktop-portal xdg-desktop-portal-hyprland
```

A disponibilidade e o nome do serviço do portal dependem da configuração da sessão. Isso é uma dependência de runtime/ambiente gráfico, não um erro do compilador Rust.

### Decodificação de vídeo por hardware

O Litecord 1.4.0 pode usar GStreamer do sistema para decodificar transmissões por hardware, se os plugins e drivers apropriados estiverem disponíveis. Sem GStreamer, o changelog informa que o aplicativo mantém o caminho OpenH264. A variável `LITECORD_GST_DECODER` pode selecionar ou desativar o decoder; confira os valores aceitos no código atual antes de configurar manualmente.

---

## 15. Arquivos instalados

| Componente | Caminho |
|---|---|
| Executável instalado | `~/.local/bin/litecord` |
| Atalho | `~/.local/share/applications/litecord.desktop` |
| Ícone Hicolor | `~/.local/share/icons/hicolor/256x256/apps/litecord.png` |
| Cópia adicional do ícone | `~/.local/share/icons/litecord.png` |
| Código-fonte | `~/Litecord` |
| Executável do build | `~/Litecord/target/release/litecord` |

### Desinstalação manual sem apagar configurações

Para remover somente os arquivos instalados por este guia:

```bash
rm -f ~/.local/bin/litecord \
  ~/.local/share/applications/litecord.desktop \
  ~/.local/share/icons/hicolor/256x256/apps/litecord.png \
  ~/.local/share/icons/litecord.png

update-desktop-database ~/.local/share/applications
```

Esse procedimento não remove o clone `~/Litecord`, as dependências instaladas pelo Pacman nem os dados/configurações do Litecord.

---

## Fontes consultadas

### Projeto Litecord

- [Repositório Litecord](https://github.com/Ak4ai/Litecord)
- [README em português](https://github.com/Ak4ai/Litecord/blob/main/README_PT.md)
- [`Cargo.toml`](https://github.com/Ak4ai/Litecord/blob/main/Cargo.toml)
- [`Cargo.lock`](https://github.com/Ak4ai/Litecord/blob/main/Cargo.lock)
- [`build.rs`](https://github.com/Ak4ai/Litecord/blob/main/build.rs)
- [`install.sh`](https://github.com/Ak4ai/Litecord/blob/main/install.sh)
- [`uninstall.sh`](https://github.com/Ak4ai/Litecord/blob/main/uninstall.sh)
- [`assets/litecord.desktop`](https://raw.githubusercontent.com/Ak4ai/Litecord/main/assets/litecord.desktop)
- [`assets/app_icon.png`](https://raw.githubusercontent.com/Ak4ai/Litecord/main/assets/app_icon.png)
- [`CHANGELOG.md`](https://github.com/Ak4ai/Litecord/blob/main/CHANGELOG.md)
- [Workflow de build e Releases](https://github.com/Ak4ai/Litecord/blob/main/.github/workflows/build.yml)
- [Workflow de verificação CI](https://github.com/Ak4ai/Litecord/blob/main/.github/workflows/ci.yml)
- [Release mais recente verificada: v1.4.0](https://github.com/Ak4ai/Litecord/releases/tag/v1.4.0)
- [Commit verificado](https://github.com/Ak4ai/Litecord/commit/332dd878a058d989b777aaa8d3285be3dbeebb40)

### Pacotes Arch Linux

- [`clang`](https://archlinux.org/packages/extra/x86_64/clang/)
- [`gtk3`](https://archlinux.org/packages/extra/x86_64/gtk3/)
- [`alsa-lib`](https://archlinux.org/packages/extra/x86_64/alsa-lib/)
- [`xdotool`](https://archlinux.org/packages/extra/x86_64/xdotool/)
- [`libayatana-appindicator`](https://archlinux.org/packages/extra/x86_64/libayatana-appindicator/)
- [`libxkbcommon`](https://archlinux.org/packages/extra/x86_64/libxkbcommon/)
- [`libxkbcommon-x11`](https://archlinux.org/packages/extra/x86_64/libxkbcommon-x11/)
- [`wayland`](https://archlinux.org/packages/extra/x86_64/wayland/)
- [`fontconfig`](https://archlinux.org/packages/extra/x86_64/fontconfig/)
- [`freetype2`](https://archlinux.org/packages/extra/x86_64/freetype2/)
- [`libx11`](https://archlinux.org/packages/extra/x86_64/libx11/)
- [`libxcb`](https://archlinux.org/packages/extra/x86_64/libxcb/)
- [`gst-plugins-good`](https://archlinux.org/packages/extra/x86_64/gst-plugins-good/)
- [`gst-plugin-pipewire`](https://archlinux.org/packages/extra/x86_64/gst-plugin-pipewire/)
- [`desktop-file-utils`](https://archlinux.org/packages/extra/x86_64/desktop-file-utils/)
