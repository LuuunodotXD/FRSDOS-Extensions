#!/bin/sh
# gera o list.txt do repositorio de extensoes (FRSDOS-Extensions) a partir dos .zip da pasta pkg/.
#
# uso:  tools/mklist.sh [pasta-dos-zips] [list.txt]      (padrao: ./pkg  e  ./list.txt)
#
# cada zip precisa ter o manifest.txt na raiz (name, version, type, info...). o nome do zip tem que ser
# "<name>.zip". a linha de cada pacote fica assim (tamanhos em bytes):
#   nome|versao|tamanho_do_zip|tamanho_instalado|sha256|tipo|info
# o #serial sobe 1 a cada vez que o script roda (o em c recusa lista com serial menor que o local).
# precisa de: bsdtar, sha256sum (ou shasum), wc, awk.

set -eu

dir=${1:-pkg}
out=${2:-list.txt}

[ -d "$dir" ] || { echo "pasta nao encontrada: $dir" >&2; exit 1; }
command -v bsdtar >/dev/null 2>&1 || { echo "falta o bsdtar" >&2; exit 1; }

if command -v sha256sum >/dev/null 2>&1; then
    sha() { sha256sum "$1" | awk '{print $1}'; }
else
    sha() { shasum -a 256 "$1" | awk '{print $1}'; }
fi

# pega "chave=valor" do manifest (so a primeira ocorrencia)
kv() { printf '%s\n' "$1" | tr -d '\r' | awk -F= -v k="$2" '$1 == k { sub(/^[^=]*=/, ""); print; exit }'; }

serial=0
if [ -f "$out" ]; then
    old=$(sed -n 's/^#serial=\([0-9][0-9]*\).*/\1/p' "$out" | head -n 1)
    [ -n "$old" ] && serial=$old
fi
serial=$((serial + 1))

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT INT TERM

found=0
for zip in "$dir"/*.zip; do
    [ -f "$zip" ] || continue
    found=1
    base=$(basename "$zip" .zip)

    # tenta manifest.txt na raiz; se nao achar, tenta ./manifest.txt (zips antigos)
    man=$(bsdtar -xOf "$zip" manifest.txt 2>/dev/null || \
          bsdtar -xOf "$zip" ./manifest.txt 2>/dev/null) || {
        echo "ERRO: $zip nao tem manifest.txt na raiz" >&2; exit 1;
    }
    name=$(kv "$man" name)
    ver=$(kv "$man" version)
    type=$(kv "$man" type)
    info=$(kv "$man" info)

    [ "$name" = "$base" ] || { echo "ERRO: $zip: name=$name no manifest, mas o arquivo se chama $base.zip" >&2; exit 1; }
    case $name in *[!a-z0-9_]*|'') echo "ERRO: $zip: nome invalido (1 a 8 de a-z 0-9 _)" >&2; exit 1 ;; esac
    [ ${#name} -le 8 ] || { echo "ERRO: $zip: nome com mais de 8 letras" >&2; exit 1; }
    [ -n "$ver" ] || { echo "ERRO: $zip: sem version" >&2; exit 1; }
    case $type in app|cmd|data) ;; *) echo "ERRO: $zip: type tem que ser app, cmd ou data" >&2; exit 1 ;; esac

    zsize=$(wc -c < "$zip" | tr -d ' ')
    # soma a coluna de tamanho (5) da listagem detalhada do bsdtar
    isize=$(bsdtar --numeric-owner -tvf "$zip" | awk '{ sum += $5 } END { print sum+0 }')
    sum=$(sha "$zip")
    info=$(printf '%s' "$info" | tr '|' '/')

    printf '%s|%s|%s|%s|%s|%s|%s\n' "$name" "$ver" "$zsize" "$isize" "$sum" "$type" "$info" >> "$tmp"
    echo "ok: $name $ver ($zsize bytes, instalado $isize)"
done

[ "$found" = 1 ] || { echo "nenhum .zip em $dir" >&2; exit 1; }

{
    echo "#serial=$serial"
    echo "# name|version|zip_size|installed_size|sha256|type|info"
    sort "$tmp"
} > "$out"

echo "gerado: $out (serial $serial)"

# se a variavel FRSDOS_KEY apontar pra chave privada, ja assina (gera o list.sig ao lado)
if [ -n "${FRSDOS_KEY:-}" ]; then
    "$(dirname "$0")/signlist.sh" "$FRSDOS_KEY" "$out"
else
    echo "cade a key seu atrasa boia? nao tem como assinar, o sistema vai recusar lista sem assinatura (usa tools/signlist.sh)." >&2
fi
