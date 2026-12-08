# ~/.config/fish/config.fish — porte do .zshrc da "Distro Normal" (Minhas-Paradas).
# O Oh My Fish (tema e plugins) mora em conf.d/omf.fish, que o instalador dele cria e que carrega antes deste arquivo.
#
# Sem equivalente aqui (o fish já faz nativamente ou não vale a pena portar):
#   sugestões, destaque de sintaxe, busca no histórico com ↑/↓ e Alt+←/→ (histórico de pastas): vêm no fish;
#   completar sem diferenciar maiúscula/minúscula: padrão do fish;
#   powerlevel10k: use `omf theme` (o padrão do instalador é o bobthefish) ou `fish_config prompt`;
#   aliases do plugin git do oh-my-zsh: não portados (no fish use `abbr`).

# Idioma: interface em pt_BR, mensagens dos programas em inglês (igual ao .zshrc)
set -gx LANG pt_BR.UTF-8
set -gx LC_MESSAGES en_US.UTF-8

set -q EDITOR; or set -gx EDITOR micro
set -q VISUAL; or set -gx VISUAL micro

# Saudação do fish desligada: quem mostra algo ao abrir o terminal é o fastfetch
set -g fish_greeting

if status is-interactive
    if type -q fastfetch
        fastfetch
    end

    # Sugestão em cinza e aceitar com Ctrl+Espaço (o Ctrl+F já aceita por padrão no fish)
    set -g fish_color_autosuggestion 666666
    # (fish 4 trocou o nome da tecla; a sintaxe antiga -k nul vale só no 3.x)
    if test (string replace -r '\..*' '' -- $version) -ge 4
        bind ctrl-space accept-autosuggestion
    else
        bind -k nul accept-autosuggestion
    end

    # cd inteligente: o "cd" passa a usar o zoxide (igual ao --cmd cd do .zshrc)
    if type -q zoxide
        zoxide init fish --cmd cd | source
    end

    # Ctrl+T (arquivos), Ctrl+R (histórico) e Alt+C (pastas) do fzf; "fzf --fish" existe a partir do fzf 0.48
    if type -q fzf; and fzf --fish >/dev/null 2>&1
        fzf --fish | source
    end
end
