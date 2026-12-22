#!/bin/sh
# assina o list.txt: gera o list.sig (64 bytes: r||s, ECDSA P-256 sobre o SHA-256 do arquivo).
#
# uso:  tools/signlist.sh <chave-privada.pem> [list.txt] [list.sig]
#       (padrao: ./list.txt e ./list.sig; o list.sig fica ao lado do list.txt)
# precisa de: openssl, sed, awk, tr.
set -eu

key=${1:?uso: signlist.sh <chave-privada.pem> [list.txt] [list.sig]}
list=${2:-list.txt}
sig=${3:-$(dirname "$list")/list.sig}

command -v openssl >/dev/null 2>&1 || { echo "falta o openssl" >&2; exit 1; }
[ -f "$key" ] || { echo "chave nao encontrada: $key" >&2; exit 1; }
[ -f "$list" ] || { echo "lista nao encontrada: $list" >&2; exit 1; }

# hexa -> bytes (so printf/awk: o POSIX nao tem \x nem strtonum)
hex2bin() {
    awk 'BEGIN { d = "0123456789abcdef" }
         { $0 = tolower($0)
           for (i = 1; i <= length($0); i += 2) {
               v = (index(d, substr($0, i, 1)) - 1) * 16 + (index(d, substr($0, i + 1, 1)) - 1)
               printf "\\%03o", v } }' | { read -r s || :; printf "$s"; }
}

tmp=$(mktemp)
trap 'rm -f "$tmp" "$tmp.out"' EXIT INT TERM

openssl dgst -sha256 -sign "$key" -out "$tmp" "$list"

# a assinatura vem em DER (dois INTEGER, r e s); cada um vira 32 bytes, completando com zeros a esquerda
: > "$tmp.out"
n=0
for h in $(openssl asn1parse -inform DER -in "$tmp" | grep INTEGER | sed 's/.*://'); do
    h=$(printf '%s' "$h" | sed 's/^0*//')
    printf '%064s' "$h" | tr ' ' 0 | hex2bin >> "$tmp.out"
    n=$((n + 1))
done
[ "$n" = 2 ] && [ "$(wc -c < "$tmp.out" | tr -d ' ')" = 64 ] || { echo "ERRO: assinatura inesperada" >&2; exit 1; }

cp "$tmp.out" "$sig"
echo "assinado: $sig"
