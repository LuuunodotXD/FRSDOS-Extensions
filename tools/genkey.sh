#!/bin/sh
# gera o par de chaves que assina a lista de extensoes (ECDSA P-256).
#
# uso:  tools/genkey.sh <chave-privada.pem> <listkey.c>
#
#   - a chave privada (.pem) fica SO com voce: nao vai pro repositorio, nao vai pro sistema.
#   - o listkey.c gerado entra no FreeRootSDOS (shell/cmd/listkey.c), trocando o que la existe.
#     Depois e so recompilar o sistema.
# precisa de: openssl, od, tail, awk.
set -eu

key=${1:?uso: genkey.sh <chave-privada.pem> <listkey.c>}
out=${2:?uso: genkey.sh <chave-privada.pem> <listkey.c>}

command -v openssl >/dev/null 2>&1 || { echo "falta o openssl" >&2; exit 1; }
[ ! -e "$key" ] || { echo "ERRO: $key ja existe (nao vou sobrescrever uma chave privada)" >&2; exit 1; }

umask 077
openssl ecparam -name prime256v1 -genkey -noout -out "$key"

# os ultimos 65 bytes do DER da chave publica sao o ponto 0x04|X|Y
pub=$(openssl ec -in "$key" -pubout -outform DER 2>/dev/null | tail -c 65 | od -An -v -tx1 | tr -d '\n')

{
    echo '#include "listkey.h"'
    echo
    echo '// Gerado pelo tools/genkey.sh. E so a chave PUBLICA (a privada nunca entra aqui).'
    echo 'const uint8_t LIST_PUBKEY[65] = {'
    printf '%s\n' "$pub" | awk '{
        for (i = 1; i <= NF; i++) {
            if ((i - 1) % 8 == 0) printf "    ";
            printf "0x%s%s", $i, (i < NF ? "," : "");
            if (i % 8 == 0 || i == NF) printf "\n"; else printf " ";
        } }'
    echo '};'
} > "$out"

chmod 600 "$key"
echo "chave privada: $key   (GUARDE e faca backup; nao publique)"
echo "chave publica: $out   (copie para shell/cmd/listkey.c e recompile o sistema)"
