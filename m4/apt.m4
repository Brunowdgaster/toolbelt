divert(-1)
# apt.m4 -- as tres regras de instalacao apt, em UM lugar em vez de 38.
#
#     m4 m4/apt.m4 m4/passos.m4
#
# ## O problema MEDIDO que isto resolve
#
# Os 15 repositorios deste portfolio tem 38 invocacoes de `apt-get install`
# nos workflows de CI. Medido antes de escrever este arquivo:
#
#      5 de 38  usam --no-install-recommends
#      0 de 38  usam < /dev/null
#      8 de 15  mencionam DEBIAN_FRONTEND em algum lugar, nenhum em todas
#
# As tres regras nao sao estilo. Cada uma me custou tempo real:
#
# 1. --no-install-recommends
#    O `emacs-nox` RECOMENDA o Postfix, um servidor de correio. Instalar o
#    emacs sem esta flag arrasta o Postfix.
#
# 2. DEBIAN_FRONTEND=noninteractive
#    O debconf do Postfix abre um DIALOGO de configuracao. Num processo sem
#    TTY ele nao falha: ele ESPERA. O download ja tinha terminado e o apt
#    ficou parado 25 MINUTOS, sem nenhuma saida, enquanto eu procurava um
#    problema de rede que nao existia.
#
# 3. < /dev/null
#    Cinto e suspensorio da 2: se algum pacote ainda tentar ler stdin, ele
#    recebe EOF e falha em vez de bloquear. Uma CI travada gasta o limite de
#    minutos inteiro antes de morrer por timeout.
#
# ## Por que m4, e nao um script
#
# O produto aqui e TEXTO para colar num YAML, e nenhum dos repositorios pode
# depender de uma ferramenta deste projeto para que a CI dele rode. Um gerador
# em Python ou shell exigiria que o passo gerado fosse produzido na hora, ou
# que o repositorio importasse algo -- e um workflow que depende de outro
# repositorio para se montar e pior que a duplicacao que ele resolve.
#
# O m4 gera o texto UMA vez, o texto vai commitado em cada CI, e a CI nao sabe
# que o m4 existe. E o que um processador de macro e: expansao de texto antes
# de qualquer execucao -- a mesma relacao que o `cpp` tem com o C.
#
# E ele esta instalado em toda parte. Nao houve nada a instalar para este item
# do portfolio, e nao ha nada a desinstalar.
#
# ## O ACHADO: em m4, nome de macro errado NAO e erro
#
# Medido no GNU M4 1.4.21:
#
#     $ printf 'FOO(1)\n' | m4 ; echo $?
#     FOO(1)
#     0
#
# Uma macro indefinida nao e erro nem aviso: ela sai como TEXTO LITERAL, com
# codigo de saida 0. E `m4 -E`, que promete tornar avisos fatais, tambem da
# zero -- porque isto nem chega a ser aviso.
#
# A consequencia para um gerador de YAML e seria: escrever `PACOTES(...)` em
# vez de `PACOTE(...)` produziria um arquivo com a linha `PACOTES(...)` dentro,
# que e YAML invalido ou -- pior -- um comando de shell sem sentido que a CI
# executaria. O gerador "funcionaria" e o defeito apareceria so na CI.
#
# Por isso `confere.sh` procura, na SAIDA, qualquer coisa com a forma de macro
# nao expandida. A linguagem nao oferece nada melhor, entao a guarda e externa.
#
# ## E O SEGUNDO MODO DE FALHA SILENCIOSA, que o grep nao pegaria
#
# A primeira versao deste arquivo emitia `- name: $1` sem aspas, e um dos
# titulos tem dois-pontos:
#
#     - name: ferramentas de maquina: montador, emulador, build
#
# Isso e YAML INVALIDO -- "mapping values are not allowed here" --, nao tem
# nenhuma macro nao expandida, e o m4 saiu com CODIGO 0. O grep do paragrafo
# acima nao acusaria nada.
#
# E por isso que `confere.sh` nao grepa a saida: ele a PARSEIA com um parser
# de YAML de verdade. Um gerador de texto estruturado cuja guarda e textual
# verifica a forma que ele mesmo escolheu, e nao a que o consumidor exige.
#
# ## Sobre o `divert(-1)`
#
# Tudo entre `divert(-1)` e `divert(0)` e DESCARTADO em vez de impresso. E
# assim que se escreve um cabecalho de comentario em m4 sem que ele apareca na
# saida -- o `#` do m4 (`changecom`) comenta ate o fim da linha mas o texto
# AINDA SAI, o que e o oposto do que se espera de um comentario.

# ---------------------------------------------------------------- as macros

# REGRA(n) -- so para documentacao, nao sai no YAML.
define(`REGRA', `')

# PASSO(titulo, pacotes, por_que)
#
# Produz o passo YAML completo e canonico. A indentacao e de 6 espacos para o
# `- name:` porque e a profundidade de `jobs.<job>.steps` em todos os
# workflows deste portfolio -- conferido, nao suposto.
define(`PASSO', `      - name: "$1"
        run: |
          # $3
          #
          # As tres flags abaixo nao sao estilo. Ver m4/apt.m4 no p12-toolbelt:
          #   --no-install-recommends : o emacs-nox arrasta o Postfix sem ela
          #   DEBIAN_FRONTEND=...     : o debconf do Postfix abriu um dialogo e
          #                             travou um processo sem TTY por 25 min
          #   < /dev/null             : se algo ainda ler stdin, recebe EOF e
          #                             falha, em vez de bloquear a CI inteira
          sudo apt-get update -qq
          sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
              --no-install-recommends \
              $2 < /dev/null')

# VERSAO(comando) -- a conferencia de que o pacote de fato chegou.
#
# Existe porque "o apt saiu com zero" nao e o mesmo que "a ferramenta roda":
# neste portfolio o `ghdl` instalou e o backend dele nao produzia binario, e o
# `gp --version` nem existe. Um passo que instala e nao confere mede o apt.
define(`VERSAO', `
          $1')
divert(0)dnl
