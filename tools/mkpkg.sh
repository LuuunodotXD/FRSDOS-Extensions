#!/bin/sh
# monta o zip de uma extensao: tools/mkpkg.sh <pasta-da-extensao> [pasta-de-saida]
# a pasta precisa ter manifest.txt (name= igual ao nome da pasta) e os arquivos na RAIZ do zip.
set -eu
src=${1:?uso: mkpkg.sh <pasta-da-extensao> [saida]}
out=${2:-pkg}
name=$(basename "$src")
[ -f "$src/manifest.txt" ] || { echo "falta $src/manifest.txt" >&2; exit 1; }
command -v bsdtar >/dev/null 2>&1 || { echo "falta o bsdtar" >&2; exit 1; }
mkdir -p "$out"
outzip=$(cd "$out" && pwd)/$name.zip
rm -f "$outzip"
# lista todos os arquivos/diretorios relativos, sem o prefixo "./",
# e manda o bsdtar arquivar exatamente essa lista (sem recursao).
(cd "$src" && find . -mindepth 1 -print | sed 's|^\./||' | \
    bsdtar -a -cf "$outzip" --no-recursion -T -)
echo "gerado: $out/$name.zip"
