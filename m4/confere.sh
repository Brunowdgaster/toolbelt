#!/usr/bin/env bash
# confere.sh -- gera os passos com m4 e AUDITA os 15 ci.yml contra eles.
#
#     ./m4/confere.sh            # gera, confere o gerador, audita os repos
#     ./m4/confere.sh --mutante  # a guarda pode falhar?
#
# ## O que isto mede, e por que nao e o que parece
#
# A parte facil e gerar YAML. A parte que vale e a AUDITORIA: percorrer os 15
# repositorios irmaos, achar cada `apt-get install` de verdade e dizer quantos
# carregam as tres regras que o m4/apt.m4 declara.
#
# Medido antes de este arquivo existir:
#
#      5 de 38  usavam --no-install-recommends
#      0 de 38  usavam < /dev/null
#
# Nenhum desses 33 lugares quebra a CI hoje. Um deles quebrou: o `emacs-nox`
# do p02 arrastou o Postfix, cujo debconf travou um processo sem TTY por 25
# minutos com o download ja terminado. A auditoria existe porque o custo
# daquele caso foi pago e os outros 33 ainda nao.
#
# ## A guarda do GERADOR parseia, nao grepa
#
# Duas falhas silenciosas distintas apareceram ao escrever o m4/apt.m4, e as
# duas sairam com codigo 0:
#
# 1. macro com nome errado sai como TEXTO LITERAL (`FOO(1)` -> `FOO(1)`),
#    porque em m4 macro indefinida nao e erro nem aviso;
# 2. um titulo com dois-pontos produziu YAML INVALIDO sem nenhuma macro
#    pendente -- "mapping values are not allowed here".
#
# A primeira se pega com grep. A segunda NAO. Entao a conferencia carrega a
# saida num parser de YAML de verdade e exige que cada passo tenha as tres
# regras -- a forma que o CONSUMIDOR exige, nao a que o gerador escolheu.
set -uo pipefail
cd "$(dirname "$0")/.."

AZUL=$'\033[36m'; VERDE=$'\033[32m'; VERM=$'\033[31m'; CINZA=$'\033[90m'; FIM=$'\033[0m'
ok() { printf '  %sok%s    %s\n' "$VERDE" "$FIM" "$1"; }
falha() { printf '  %sFALHA%s %s\n' "$VERM" "$FIM" "$1"; FALHAS=$((FALHAS + 1)); }
nota() { printf '        %s%s%s\n' "$CINZA" "$1" "$FIM"; }
FALHAS=0

MUTANTE=0
[ "${1:-}" = "--mutante" ] && MUTANTE=1

command -v m4 >/dev/null 2>&1 || { echo 'm4 ausente' >&2; exit 127; }
command -v python3 >/dev/null 2>&1 || { echo 'python3 ausente' >&2; exit 127; }

mkdir -p build
FONTE=m4/apt.m4

if [ $MUTANTE -eq 1 ]; then
    # O mutante tira UMA das tres flags do gerador. Se a conferencia abaixo
    # continuar verde, ela nao mede nada.
    #
    # GERADO por substituicao, nao versionado: um apt_sem_flag.m4 commitado
    # ficaria defasado na primeira mudanca do gerador, e um mutante defasado
    # pode passar a ser detectado por outro motivo.
    # Tira SO a linha da flag, e DEIXA o comentario que a menciona.
    #
    # Essa escolha e o ponto do mutante. A primeira versao desta conferencia
    # procurava a string "--no-install-recommends" em qualquer lugar do bloco
    # `run`, e o bloco gerado CONTEM um comentario que explica a flag. Entao a
    # conferencia passava pelo COMENTARIO, com a flag ausente do comando.
    #
    # Uma guarda que casa a propria documentacao e pior que nenhuma: ela fica
    # verde exatamente quando o texto explicativo esta bem escrito.
    python3 - m4/apt.m4 build/apt_mutante.m4 <<'MUT'
import sys
B = chr(92)
ent, sai = sys.argv[1], sys.argv[2]
linhas = open(ent, encoding="utf-8").read().split(chr(10))
alvo = [k for k, l in enumerate(linhas)
        if l.strip() == "--no-install-recommends " + B]
if len(alvo) != 1:
    sys.stderr.write("a linha da flag nao esta unica: %d%s" % (len(alvo), chr(10)))
    sys.exit(2)
del linhas[alvo[0]]
open(sai, "w", encoding="utf-8", newline=chr(10)).write(chr(10).join(linhas))
MUT
    if cmp -s m4/apt.m4 build/apt_mutante.m4; then
        echo "o mutante nao mutou: a ancora da flag mudou no apt.m4" >&2
        exit 2
    fi
    FONTE=build/apt_mutante.m4
fi

printf '\n%som gerador de texto, e a guarda que o parseia%s\n' "$AZUL" "$FIM"

if m4 "$FONTE" m4/passos.m4 > build/passos.yml 2> build/m4.err; then
    ok "o m4 expandiu os passos (codigo 0)"
else
    falha "o m4 falhou"
    head -4 build/m4.err | sed 's/^/        /'
fi

# 1. macro nao expandida -- o caso que o grep PEGA.
if grep -nE '^[^#]*[A-Z_]{3,}\(' build/passos.yml > build/pendentes.txt 2>/dev/null; then
    falha "sobrou macro nao expandida na saida"
    nota "em m4 isso NAO e erro: macro indefinida sai como texto, codigo 0"
    head -3 build/pendentes.txt | sed 's/^/        /'
else
    ok "nenhuma macro ficou pendente na saida"
fi

# 2. a conferencia que o grep NAO pega: parsear como YAML e exigir as regras.
python3 - build/passos.yml <<'PY' > build/auditoria.txt 2>&1
import sys, yaml
try:
    import yaml
except ImportError:
    print("SEM_PYYAML")
    sys.exit(0)
texto = open(sys.argv[1], encoding="utf-8").read()
try:
    d = yaml.safe_load("jobs:\n  t:\n    steps:\n" + texto)
    passos = d["jobs"]["t"]["steps"]
except Exception as e:
    print("INVALIDO %s" % str(e).split("\n")[0])
    sys.exit(0)
REGRAS = ("--no-install-recommends", "DEBIAN_FRONTEND=noninteractive", "< /dev/null")
def comandos(bloco):
    """So as linhas de COMANDO do bloco run, sem os comentarios.

    O bloco gerado explica as tres regras em comentarios de shell, e as
    menciona pelo nome. Conferir o bloco inteiro faria a guarda casar a
    propria documentacao: ela ficaria verde com a flag ausente do comando,
    desde que o comentario sobre a flag continuasse bem escrito.

    Medido: o mutante que tira SO a linha da flag e deixa o comentario passou
    pela primeira versao desta funcao.
    """
    return chr(10).join(l for l in bloco.split(chr(10))
                        if not l.lstrip().startswith("#"))

ruins = []
for p in passos:
    cmd = comandos(p.get("run", ""))
    faltam = [r for r in REGRAS if r not in cmd]
    if faltam:
        ruins.append((p.get("name", "?"), faltam))
print("PASSOS %d" % len(passos))
for nome, faltam in ruins:
    print("RUIM %s :: %s" % (nome, ", ".join(faltam)))
PY

res=$(head -1 build/auditoria.txt)
case "$res" in
    SEM_PYYAML)
        nota "pyyaml ausente: a conferencia estrutural foi PULADA" ;;
    INVALIDO*)
        falha "a saida gerada NAO e YAML valido"
        nota "e o modo de falha que o grep acima nao pega"
        nota "${res#INVALIDO }" ;;
    PASSOS*)
        n=${res#PASSOS }
        ruins=$(grep -c '^RUIM ' build/auditoria.txt)
        if [ "$ruins" -eq 0 ]; then
            ok "os $n passos gerados parseiam como YAML e carregam as 3 regras"
        else
            falha "$ruins de $n passos gerados nao carregam as 3 regras"
            grep '^RUIM ' build/auditoria.txt | head -4 | sed 's/^RUIM /        /'
        fi ;;
    *)
        falha "a conferencia estrutural nao disse nada reconhecivel"
        head -3 build/auditoria.txt | sed 's/^/        /' ;;
esac

if [ $MUTANTE -eq 1 ]; then
    printf '\n'
    if [ $FALHAS -gt 0 ]; then
        ok "o mutante sem --no-install-recommends foi DETECTADO"
        exit 0
    fi
    falha "o mutante passou: a guarda nao mede nada"
    exit 1
fi

printf '\n%sa auditoria dos 15 repositorios irmaos%s\n' "$AZUL" "$FIM"

python3 - .. <<'PY' > build/repos.txt 2>&1
import os, re, sys
RAIZ = os.path.abspath(sys.argv[1])
B = chr(92)
REGRAS = ("--no-install-recommends", "DEBIAN_FRONTEND=noninteractive", "< /dev/null")
total = bons = 0
por_repo = []
for d in sorted(os.listdir(RAIZ)):
    y = os.path.join(RAIZ, d, ".github", "workflows", "ci.yml")
    if not os.path.isfile(y):
        continue
    s = open(y, encoding="utf-8", errors="replace").read()
    linhas = []
    # Junta as continuacoes ANTES de procurar: um `apt-get install` que
    # continua na linha seguinte com a contrabarra tem as flags na OUTRA
    # linha, e contar por linha fisica daria falso negativo.
    s = s.replace(B + "\n", " ")
    for ln in s.split("\n"):
        # So linhas de COMANDO: um `apt-get install` citado num comentario do
        # YAML nao e uma instalacao. Foi assim que a primeira medicao desta
        # auditoria contou `clojure`. e `godot3` -> como pacotes.
        nu = ln.lstrip()
        if nu.startswith("#") or "apt-get install" not in ln:
            continue
        linhas.append(ln)
    if not linhas:
        continue
    n = len(linhas)
    b = sum(1 for ln in linhas if all(r in ln for r in REGRAS))
    total += n
    bons += b
    por_repo.append((d, b, n))
print("TOTAL %d %d" % (bons, total))
for d, b, n in por_repo:
    print("REPO %s %d %d" % (d, b, n))
PY

lin=$(head -1 build/repos.txt)
if [ "${lin%% *}" != "TOTAL" ]; then
    falha "a auditoria dos repos nao rodou"
    head -4 build/repos.txt | sed 's/^/        /'
else
    set -- $lin
    bons=$2; total=$3
    printf '\n'
    while read -r _ d b n; do
        [ -n "${d:-}" ] || continue
        if [ "$b" -eq "$n" ]; then m="$VERDE"; else m="$VERM"; fi
        printf '    %-20s %s%s/%s%s\n' "$d" "$m" "$b" "$n" "$FIM"
    done < <(grep '^REPO ' build/repos.txt)
    printf '\n'
    if [ "$bons" -eq "$total" ]; then
        ok "as $total instalacoes apt do portfolio carregam as 3 regras"
    else
        falta=$((total - bons))
        falha "$falta de $total instalacoes apt NAO carregam as 3 regras"
        nota "nenhuma quebra a CI hoje. Uma quebrou: o emacs-nox do p02"
        nota "arrastou o Postfix, e o debconf dele travou 25 minutos."
        nota "O passo canonico esta em build/passos.yml."
    fi
fi

printf '\n'
if [ $FALHAS -eq 0 ]; then
    printf '  %stodas as conferencias passaram%s\n\n' "$VERDE" "$FIM"
else
    printf '  %s%d falha(s)%s\n\n' "$VERM" "$FALHAS" "$FIM"
fi
exit $((FALHAS > 0))
