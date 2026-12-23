# FRSDOS-Extensions

Repositório de extensões do **FreeRootSDOS**, instaláveis pelo gerenciador de extensões `em`.

Cada extensão é um arquivo `.zip` na pasta `pkg/`, e a lista de pacotes disponíveis fica no `list.txt`.

## Usando no sistema

| Comando | O que faz |
|---|---|
| `em c` | Sincroniza a lista de pacotes (`list.txt`) |
| `em b [termo]` | Procura pacotes na lista local |
| `em a <pacote>` | Baixa e instala |
| `em u [pacote]` | Atualiza um pacote (ou todos) |
| `em l` / `em i <pacote>` | Lista os instalados / mostra detalhes |
| `em r <pacote>` | Remove |
| `em z <pacote>` | Baixa só o zip, sem instalar |
| `em x <arquivo.zip>` | Instala a partir de um zip local |

No Balloon há também uma janela gráfica, **Extensões** (ícone na dock): abas Disponíveis / Instaladas / Atualizações, busca, detalhes do pacote, barra de progresso e botão para atualizar tudo.

As extensões ficam em `C:/APPS/<nome>/`. Todo executável (`.bin`, `.cha`) na raiz da pasta vira um comando, pela busca do `PATH`.
Extensões do tipo `app` também ganham um atalho no desktop do Balloon.

Ordem de busca de comandos: comandos internos, depois `C:/SYS/BIN`, a pasta atual e o `PATH`.
O `PATH` padrão é `C:/APPS/*`, e pode ser mudado com o comando `path`.

## Criando uma extensão

Uma pasta com os arquivos e um `manifest.txt` na raiz, no formato `chave=valor`:

```
name=ola
version=1.0
type=cmd
info=Exemplo: diz olá
os=0.9
author=voce
```

| Chave | Obrigatória | Descrição |
|---|---|---|
| `name` | sim | Nome do pacote: 1 a 8 caracteres entre `a-z`, `0-9` e `_`. Tem que ser igual ao nome do zip |
| `version` | sim | Versão com números separados por ponto, por exemplo `1.2.0` |
| `type` | sim | `app` (programa com atalho), `cmd` (comando) ou `data` (só arquivos) |
| `exec` | não | Programa principal (sem extensão). Padrão: o nome do pacote |
| `title` | não | Rótulo do atalho no desktop. Padrão: o nome |
| `icon` | não | Arquivo do ícone, na raiz da extensão. Sem ele, vale o ícone padrão |
| `info` | não | Descrição curta, mostrada no `em b` |
| `os` | não | Versão mínima do sistema |
| `author` | não | Autor |

**Ícone:** 48x36 pixels exatos (sem escala), em BMP, GIF, PNG ou JPEG, com nome no formato 8.3 (por exemplo `icon.png`) e fundo opaco.

Nomes de arquivo seguem o limite 8.3 do sistema de arquivos.

## Publicando

As ferramentas ficam na pasta `tools/` (shell POSIX; precisam de `bsdtar` (libarchive), `sha256sum` e `openssl`).

**Uma vez só**, gere o par de chaves que assina a lista:

```sh
tools/genkey.sh minha-chave.pem listkey.c
```

- `minha-chave.pem` é a chave **privada**: fica só com você (faça backup, não publique).
- `listkey.c` tem a chave **pública**: copie para `shell/cmd/listkey.c` no FreeRootSDOS e recompile o sistema.

Para cada publicação:

```sh
tools/mkpkg.sh exemplo/ola pkg                          # gera pkg/ola.zip
FRSDOS_KEY=minha-chave.pem tools/mklist.sh pkg pkg/list.txt   # gera pkg/list.txt e pkg/list.sig
git add pkg && git commit -m "ola 1.0" && git push
```

O `mklist.sh` confere o manifest de cada zip e sobe o `#serial` a cada execução. Com `FRSDOS_KEY` definida ele já chama o `tools/signlist.sh`, que cria o `list.sig` (64 bytes) ao lado da lista. Também dá para assinar à parte: `tools/signlist.sh minha-chave.pem pkg/list.txt`.

### Formato do `list.txt`

```
#serial=1
# name|version|zip_size|installed_size|sha256|type|info
ola|1.0|314|102|<sha256 do zip>|cmd|Exemplo: diz olá
```

Os tamanhos são em bytes. O sistema confere o SHA-256 do zip antes de instalar e só instala se houver espaço no `C:` para o zip mais o conteúdo instalado.

### Assinatura

O `list.sig` é uma assinatura ECDSA P-256 sobre o SHA-256 do `list.txt` (formato cru `r||s`, 64 bytes). O `em c` baixa os dois arquivos e **recusa a lista** se a assinatura não bater com a chave pública embutida no sistema, se o `list.sig` não existir ou se o `#serial` for menor do que o da lista local. Como cada linha da lista traz o SHA-256 do zip, quem não tem a chave privada não consegue trocar um pacote.

Para trocar a chave, gere outra com `genkey.sh`, recompile o sistema com o novo `listkey.c` e assine a lista com a chave nova. Sistemas já instalados só aceitam a chave nova depois de atualizados.

## Estrutura

```
exemplo/ola/       extensão de exemplo
tools/genkey.sh    gera o par de chaves (privada .pem + listkey.c com a pública)
tools/mkpkg.sh     monta o zip de uma extensão
tools/mklist.sh    gera o list.txt (e assina, se FRSDOS_KEY estiver definida)
tools/signlist.sh  assina o list.txt e gera o list.sig
```
