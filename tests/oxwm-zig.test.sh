#!/usr/bin/env bash
# Teste do oxwm-setup.sh: o oxwm sai sempre da fonte, com o Zig 0.16.0 do tarball oficial (sem AUR, sem zig dos repos).
# Parte 1: --dry-run em cada família de distro e arquitetura (URL, SHA-256, ordem, nada de oxwm-git/paru/yay).
# Parte 2: execução de verdade com curl, sudo, git e pacman de mentira, tudo dentro de uma pasta temporária (OXWM_PREFIX):
#          instala o zig, compila com o caminho completo (ignora um zig de outra versão no PATH), reaproveita um zig já
#          instalado e aborta quando o SHA-256 não confere. Não usa a rede nem escreve fora da pasta temporária.
# Uso: bash tests/oxwm-zig.test.sh
set -u
here=$(dirname "$(readlink -f -- "${BASH_SOURCE[0]}")")
repo=$(dirname "$here")
command -v xz >/dev/null && command -v tar >/dev/null || { echo "pulado: o teste precisa de xz e tar"; exit 0; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/home" "$tmp/fake" "$tmp/t"
fail=0
bad() { echo "FALHOU: $*"; fail=1; }
has()   { grep -qF -- "$1" <<<"$out" || { bad "faltou \"$1\""; echo "$out" | tail -12; }; }
hasnt() { ! grep -qF -- "$1" <<<"$out" || bad "não devia ter \"$1\""; }

x64=70e49664a74374b48b51e6f3fdfbf437f6395d42509050588bd49abe52ba3d00
a64=ea4b09bfb22ec6f6c6ceac57ab63efb6b46e17ab08d21f69f3a48b38e1534f17

# ─── Parte 1: --dry-run ──────────────────────────────────────────────────────────────────────────────────────────────────────
osr() { printf '%b\n' "$2" > "$tmp/os-$1"; }
osr arch 'ID=arch'; osr debian 'ID=ubuntu\nID_LIKE=debian'; osr fedora 'ID=fedora'
osr suse 'ID=opensuse-tumbleweed\nID_LIKE="suse opensuse"'; osr alpine 'ID=alpine'
# gerenciadores de pacote de mentira que "acham" tudo, para a lista de instalação sair completa
for c in pacman apt-cache dnf zypper apk; do printf '#!/bin/sh\necho x\n' > "$tmp/fake/$c"; chmod +x "$tmp/fake/$c"; done

dry() {  # família [UNAME_M]
  out=$(HOME="$tmp/home" PATH="$tmp/fake:$PATH" OS_RELEASE_FILE="$tmp/os-$1" UNAME_M="${2:-x86_64}" \
        bash "$repo/oxwm-setup.sh" --dry-run --startx 2>&1 </dev/null); rc=$?
}
for fam in arch debian fedora suse alpine; do
  dry "$fam"
  [[ $rc == 0 ]] || bad "$fam: --dry-run saiu com $rc"
  has "https://ziglang.org/download/0.16.0/zig-x86_64-linux-0.16.0.tar.xz"
  has "$x64"
  has "ln -sf /usr/local/lib/zig-0.16.0/zig /usr/local/bin/zig"
  has "/usr/local/bin/zig"   # o build chama o zig pelo caminho completo
  hasnt oxwm-git; hasnt paru; hasnt yay; hasnt "AUR"
  grep -E '(pacman|apt-get|dnf|zypper|apk) .*[ ]zig([ ]|$)' <<<"$out" >/dev/null && bad "$fam: o zig dos repos não devia ser instalado"
  # ordem: dependências, tarball, conferência, instalação, clone, build, cópia
  order=$(grep -n -E 'curl -fL|sha256sum -c|ln -sf|git clone|build -Doptimize|cp -a' <<<"$out" | cut -d: -f1 | tr '\n' ' ')
  [[ $(grep -c -E 'curl -fL|sha256sum -c|ln -sf|git clone|build -Doptimize|cp -a' <<<"$out") == 6 ]] || bad "$fam: faltou um passo (curl, sha256sum, ln, git clone, build ou cp)"
  [[ $order == "$(printf '%s\n' $order | sort -n | tr '\n' ' ')" ]] || bad "$fam: passos fora de ordem: $order"
done
dry arch aarch64; has "zig-aarch64-linux-0.16.0.tar.xz"; has "$a64"; hasnt "$x64"
dry arch riscv64; [[ $rc == 1 ]] || bad "arquitetura sem tarball devia sair com 1 (saiu com $rc)"; has riscv64

# ─── Parte 2: execução de verdade, dentro de $tmp ──────────────────────────────────────────────────────────────────────────────
pfx=$tmp/pfx; log=$tmp/log; : > "$log"
# sudo de mentira: só executa o que mexe na pasta temporária; o resto (pacman, /etc/X11) é só registrado
cat > "$tmp/fake/sudo" <<'EOF'
#!/bin/sh
case "$*" in *"$FAKE_ROOT"*) exec "$@" ;; *) echo "sudo(ignorado) $*" >> "$FAKE_LOG" ;; esac
EOF
# curl de mentira: gera um tarball com a mesma estrutura do oficial (zig-x86_64-linux-0.16.0/zig)
cat > "$tmp/fake/curl" <<'EOF'
#!/bin/sh
while [ $# -gt 0 ]; do case $1 in -o) o=$2; shift ;; *) u=$1 ;; esac; shift; done
echo "curl $u" >> "$FAKE_LOG"
d=$(mktemp -d); mkdir "$d/zig-x86_64-linux-0.16.0"
cat > "$d/zig-x86_64-linux-0.16.0/zig" <<'EOZ'
#!/bin/sh
echo "zig($0) $*" >> "$FAKE_LOG"
case $1 in
  version) echo 0.16.0 ;;
  build) while [ $# -gt 0 ]; do [ "$1" = --prefix ] && p=$2; shift; done; mkdir -p "$p/bin" && echo oxwm > "$p/bin/oxwm" && chmod +x "$p/bin/oxwm" ;;
esac
EOZ
chmod +x "$d/zig-x86_64-linux-0.16.0/zig"
tar -cJf "$o" -C "$d" zig-x86_64-linux-0.16.0; rm -rf "$d"
EOF
cat > "$tmp/fake/git" <<'EOF'
#!/bin/sh
echo "git $*" >> "$FAKE_LOG"
for a; do d=$a; done; mkdir -p "$d"   # o último argumento do clone é a pasta de destino
EOF
# um zig de outra versão no PATH não pode ser usado (é o caso do zig 0.17.x dos repos)
mkdir "$tmp/decoy"; printf '#!/bin/sh\necho "DECOY $*" >> "$FAKE_LOG"; echo 0.17.1\n' > "$tmp/decoy/zig"
chmod +x "$tmp/fake/sudo" "$tmp/fake/curl" "$tmp/fake/git" "$tmp/decoy/zig"
# sha256sum de mentira (só o caminho de sucesso): aceita; sem ele vale o real, que não confere com o tarball de mentira
mkdir "$tmp/okhash"; printf '#!/bin/sh\ncat >/dev/null\n' > "$tmp/okhash/sha256sum"; chmod +x "$tmp/okhash/sha256sum"

real() {  # [dir com sha256sum de mentira] ; responde "s" ao "Continuar?"
  out=$(printf 's\n' | HOME="$tmp/home" TMPDIR="$tmp/t" PATH="$tmp/decoy:${1:+$1:}$tmp/fake:$PATH" FAKE_ROOT="$tmp" FAKE_LOG="$log" \
        OXWM_PREFIX="$pfx" OS_RELEASE_FILE="$tmp/os-arch" UNAME_M=x86_64 bash "$repo/oxwm-setup.sh" --startx 2>&1); rc=$?
}

# SHA-256 que não confere: aborta antes de instalar qualquer coisa
real
[[ $rc == 1 ]] || bad "SHA-256 errado devia sair com 1 (saiu com $rc)"
has "SHA-256 do tarball do Zig não confere"
[[ ! -e $pfx/lib ]] && ! grep -q "git clone" "$log" || bad "com o SHA-256 errado não devia instalar o zig nem clonar o oxwm"
[[ -z $(ls -A "$tmp/t") ]] || bad "a pasta temporária devia ser apagada ao abortar: $(ls -A "$tmp/t")"

# SHA-256 ok: instala o zig, compila com o caminho completo e instala o oxwm e a config
: > "$log"; real "$tmp/okhash"
[[ $rc == 0 ]] || { bad "instalação saiu com $rc"; echo "$out" | tail -12; }
[[ -x $pfx/lib/zig-0.16.0/zig && -L $pfx/bin/zig ]] || bad "o zig devia ficar em \$PREFIX/lib/zig-0.16.0 com link em \$PREFIX/bin/zig"
[[ $(FAKE_LOG="$log" "$pfx/bin/zig" version) == 0.16.0 ]] || bad "o link do zig não funciona"
[[ -x $pfx/bin/oxwm ]] || bad "o oxwm devia ser copiado para \$PREFIX/bin"
cmp -s "$repo/.config/oxwm/config.lua" "$tmp/home/.config/oxwm/config.lua" || bad "o config.lua devia ser copiado igual ao do repo"
grep -q "^zig($pfx/bin/zig) build -Doptimize=ReleaseSmall" "$log" || bad "o build devia chamar $pfx/bin/zig pelo caminho completo: $(grep '^zig' "$log" | tr '\n' '|')"
! grep -q DECOY "$log" || bad "o zig do PATH (outra versão) foi usado"
[[ $(grep -c '^curl https://ziglang.org/download/0.16.0/zig-x86_64-linux-0.16.0.tar.xz$' "$log") == 1 ]] || bad "devia baixar o tarball do zig uma vez"
grep -q "^git clone --depth 1 https://github.com/tonybanters/oxwm" "$log" || bad "devia clonar o oxwm"
! grep -q -E 'paru|yay|oxwm-git' "$log" || bad "não devia chamar paru, yay nem o oxwm-git"
[[ -z $(ls -A "$tmp/t") ]] || bad "a pasta temporária devia ser apagada ao sair: $(ls -A "$tmp/t")"

# zig 0.16.0 já instalado: não baixa de novo
: > "$log"; real "$tmp/okhash"
[[ $rc == 0 ]] || bad "segunda execução saiu com $rc"
! grep -q '^curl https://ziglang.org' "$log" || bad "com o zig 0.16.0 já instalado não devia baixar o tarball de novo"
has "já instalado"

(( fail )) && exit 1
echo "ok: oxwm-setup.sh (zig 0.16.0 por tarball)"
