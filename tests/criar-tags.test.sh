#!/usr/bin/env bash
# Teste do criar-tags.sh: um repo git temporário com merges "Merge pull request #N from ..." e um CHANGELOG de mentira.
# Confere a tag certa de cada versão (o PR #5 não pode cair no #50), o commit citado, a versão sem PR, o PR ainda não
# mesclado, o --dry-run, a segunda execução, a tag anotada, o --enviar (para um remoto local), o clone raso e a opção
# inválida. Não usa a rede nem mexe no repo de verdade.
# Uso: bash tests/criar-tags.test.sh
set -u
here=$(dirname "$(readlink -f -- "${BASH_SOURCE[0]}")")
repo=$(dirname "$here")
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
w="$tmp/w"
g() { git -C "$w" -c user.name=teste -c user.email=teste@teste "$@"; }

git init -q -b main "$w"
g commit -q --allow-empty -m "inicio"
g commit -q --allow-empty -m "Merge pull request #5 from a/cinco";       c5=$(g rev-parse HEAD)
g commit -q --allow-empty -m "Merge pull request #50 from a/cinquenta";  c50=$(g rev-parse HEAD)
g commit -q --allow-empty -m "direto na main";                           cd=$(g rev-parse HEAD)
cat > "$w/CHANGELOG.md" <<EOF
# Changelog

## [0.4.0] - 2026-01-04

Branch \`d\`, PR #99.

## [0.3.0] - 2026-01-03

Branch \`c\`, PR #50.

## [0.2.0] - 2026-01-02

Branch \`b\`, commit \`${cd:0:7}\` na \`main\`.

## [0.1.1] - 2026-01-01

Branch \`a\`, PR #5.

## [0.1.0] - 2026-01-01

Ponto de partida. PRs mesclados #1 e #2.
EOF
cp "$repo/criar-tags.sh" "$w/"

fail=0
run() { out=$(bash "$w/criar-tags.sh" "$@" 2>&1 </dev/null); rc=$?; }
has()   { grep -qF -- "$1" <<<"$out" || { echo "FALHOU: faltou \"$1\""; echo "$out" | tail -12; fail=1; }; }
hasnt() { ! grep -qF -- "$1" <<<"$out" || { echo "FALHOU: não devia ter \"$1\""; fail=1; }; }
rc_is() { [[ $rc == "$1" ]] || { echo "FALHOU: saiu com $rc (esperado $1)"; echo "$out" | tail -12; fail=1; }; }
same()  { [[ $1 == "$2" ]] || { echo "FALHOU: $3: $1 != $2"; fail=1; }; }

# --dry-run: mostra o que faria e não cria nada; o PR #99 ainda não foi mesclado (código 1)
run --dry-run
rc_is 1; has "[dry] criaria v0.3.0 em ${c50:0:7}"; has "[!!] v0.4.0"
same "$(g tag)" "" "dry-run criou tag"

# execução de verdade
run
rc_is 1; has "v0.3.0 criada"; has "[!!] v0.4.0"; has "[..] v0.1.0: sem PR nem commit"; has "para enviar"
same "$(g rev-parse 'v0.3.0^{commit}')" "$c50" "v0.3.0 (PR #50)"
same "$(g rev-parse 'v0.1.1^{commit}')" "$c5" "v0.1.1 (PR #5 não pode cair no #50)"
same "$(g rev-parse 'v0.2.0^{commit}')" "$cd" "v0.2.0 (commit citado)"
same "$(g cat-file -t v0.3.0)" "tag" "tag anotada"
same "$(g tag | tr '\n' ' ')" "v0.1.1 v0.2.0 v0.3.0 " "tags criadas"

# segunda execução: nada novo
run
has "v0.3.0 já existe"; hasnt "criada"; hasnt "para enviar"
same "$(g tag | wc -l | tr -d ' ')" "3" "segunda execução mudou as tags"

# commit que não está na main não vira tag
g checkout -q -b lateral; g commit -q --allow-empty -m "só na lateral"; fora=$(g rev-parse --short HEAD); g checkout -q main
sed -i "s/PR #99/commit \`$fora\`/" "$w/CHANGELOG.md"
run; rc_is 1; has "[!!] v0.4.0"
sed -i "s/commit \`$fora\`/PR #99/" "$w/CHANGELOG.md"

# PR mesclado + --enviar (remoto local): sobem todas as tags
g commit -q --allow-empty -m "Merge pull request #99 from a/d"; c99=$(g rev-parse HEAD)
git init -q --bare "$tmp/origin.git"; g remote add origin "$tmp/origin.git"
run --enviar
rc_is 0; has "v0.4.0 criada"
same "$(g rev-parse 'v0.4.0^{commit}')" "$c99" "v0.4.0 (PR #99)"
same "$(git -C "$tmp/origin.git" tag | sort | tr '\n' ' ')" "v0.1.1 v0.2.0 v0.3.0 v0.4.0 " "tags no remoto"

# clone raso: recusa
git clone -q --depth 1 "file://$w" "$tmp/raso"; cp "$repo/criar-tags.sh" "$tmp/raso/"
out=$(bash "$tmp/raso/criar-tags.sh" 2>&1); rc=$?
rc_is 1; has "clone raso"

# opção inválida
run --nada; rc_is 2; has "opção desconhecida"

[[ $fail == 0 ]] && echo "criar-tags: tudo certo" || { echo "criar-tags: FALHOU"; exit 1; }
