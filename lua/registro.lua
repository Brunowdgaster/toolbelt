-- registro.lua — o estado declarado do portfólio, lido por cobertura.lua.
--
-- Este arquivo é **dado**, não código: ele devolve uma tabela. A decisão de
-- considerar uma linguagem "feita" é julgamento humano e fica aqui, com a
-- evidência ao lado. A ferramenta faz a conta, que é onde o humano erra.
--
-- ## O critério de "feita"
--
-- Uma linguagem conta quando tem, naquele projeto:
--
--   * código que faz trabalho real (não hello-world);
--   * verificação automatizada que falha se o código quebrar;
--   * uma seção de README explicando as decisões e o que a linguagem deu ou
--     cobrou.
--
-- Porte declarado como porte conta. Script de build não conta — é ferramenta,
-- não produto.
--
-- ## Por que `itens_no_plano` é separado de `planejadas`
--
-- O ROADMAP lista itens que não são linguagens: Makefile, CMake, YAML,
-- Dockerfile, Nix. `itens_no_plano` é a contagem literal do ROADMAP, e serve
-- para `cobertura.lua --roadmap` detectar que o plano mudou. `planejadas` é
-- quantas daquelas são linguagens de fato.

return {
  meta = 100,

  projetos = {
    P01 = {
      nome = "metal-vm",
      em_poucas_palavras = [[
**Um programa que executa outros programas.**

Um computador só entende as instruções do seu próprio processador. Uma
*máquina virtual* é um programa que **finge ser um processador**: ela lê uma
lista de instruções simplificadas — chamada *bytecode* — e as executa uma por
uma. É assim que Java e Python funcionam por baixo.

Aqui essa máquina foi escrita **dez vezes, em dez linguagens diferentes**. As
dez têm de executar o mesmo programa e chegar ao mesmo resultado — e um
programa confere isso, em vez de alguém confiar.]],
      ferramentas = [[
Dez compiladores, um por porte, e **nenhum deles escolhido por gosto**: cada
um existe porque responde a uma pergunta sobre modelo de memória. Do `apt`
vêm `gcc`/`g++`, `nim`, `gnat` (Ada), `ldc` (D), `clang`, `gforth` (Forth),
`valac` (Vala) e o `wabt` (que monta o porte em WebAssembly escrito à mão).
Zig, Odin e V vêm de *release* oficial no GitHub, extraídos em
`~/toolchains/`. O Rust vem do `rustup`.

As duas ferramentas que mais importam aqui não compilam nada: `cmake` declara
o build, e o par **`gcc-aarch64-linux-gnu`/`gcc-riscv64-linux-gnu` + `qemu-user`**
permite *executar* o mesmo bytecode em **ARM64 e RISC-V** sem ter essas
máquinas — é o que transforma "o código é portável" em um teste que roda.]],
      desenvolvimento = [[
O eixo é um só: a mesma máquina virtual, dez vezes, e `cmp` entre as saídas.
Isso é mais severo que testes unitários — não há margem de interpretação em
"os bytes são iguais".

E o projeto mede o que as linguagens **não** têm em comum: o porte em Vala
vaza memória em ciclos de referência (**22,2 MB contra 3,3 MB do C**, medido
com `/usr/bin/time`), porque contagem de referência pura não coleta ciclos.
Essa divergência é mantida e documentada, não corrigida: ela é o conteúdo.]],
      itens_no_plano = 16,  -- inclui Makefile, CMake, Nix
      -- 13 e ACIMA do plano: o plano pedia 12, e o WebAssembly entrou depois
      -- porque o plano do P02 pede ".wat escrito a mao" e a VM do P01 e o
      -- lugar onde isso tem contrato e harness. Contar 13/12 seria rotulo
      -- correndo na frente do conteudo; o campo diz 13 e o comentario diz por
      -- que o plano era 12.
      planejadas = 15,
      feitas = {
        "Vala",  -- ports/vala/fvm.vala: o DECIMO porte do nucleo minimo,
                 -- 11/11 na primeira execucao.
                 --
                 -- Entrou porque faltava um ponto no espectro de MODELOS DE
                 -- MEMORIA que este projeto existe para comparar: contagem de
                 -- referencia DA LINGUAGEM. O porte em C++ ja tinha contagem
                 -- de referencia, mas DE BIBLIOTECA -- `shared_ptr<Array>`
                 -- escrito no tipo. Aqui nao existe ponteiro inteligente
                 -- nenhum no arquivo: o modelo de memoria inteiro da VM esta
                 -- na palavra `class` da linha que declara `Arr`.
                 --
                 -- MEDIDO ANTES DE ESCREVER, porque a pilha da VM e um array
                 -- de struct e se a copia de struct nao contasse a
                 -- referencia a pilha viraria ponteiro solto:
                 --
                 --   vivos apos sair do escopo:      1  <- contou
                 --   ainda legivel? id=7 itens[0]=99    <- nao e lixo
                 --   vivos apos sobrescrever slot:   0  <- liberou
                 --
                 -- E O PRECO, medido em vez de descrito (ciclo.sh). A ISA
                 -- define closure como ARRAY COMUM, entao uma closure que
                 -- capture a si mesma E um ciclo, e contagem de referencia
                 -- pura nao coleta ciclos. Duas entradas que diferem por UMA
                 -- instrucao, 25 instrucoes e 200.000 alocacoes cada:
                 --
                 --   Vala (refcount)   22,2 MB   3,7 MB   6,0x
                 --   C (mark & sweep)   3,3 MB   3,3 MB   1,0x
                 --
                 -- Mesma saida nas duas: nao e trabalho, e vazamento. Mesma
                 -- situacao do porte em C++, e diferente do ORC do Nim.
                 --
                 -- DUAS REGRAS QUE O COMPILADOR NAO EXPLICA:
                 --   * `base` e palavra reservada (designa a classe base), e
                 --     os doze erros resultantes nunca dizem a causa -- dizem
                 --     "Relational operation not supported for types `int'
                 --     and `GLib.Object'";
                 --   * nome de tipo com menos de tres caracteres e recusado:
                 --     "Enum name `Op' is too short". O valac deriva simbolos
                 --     C do nome do tipo. A unica regra do porte que vem de o
                 --     Vala ser, no fim, um gerador de C.
                 --
                 -- E A VANTAGEM INJUSTA, dita de proprio punho: o Vala gera C
                 -- e deixa `/` e `%` para o compilador C, entao os casos
                 -- `sinais` e `naocobertos` passam POR CONSTRUCAO. O
                 -- portfolio mediu que o Algol 68 da -7 MOD 2 = 1 e o
                 -- Modula-2 da -1; um porte que compila para C nao pode
                 -- discordar do C.
        "C",     -- implementacao de referencia: VM + GC + montador
        "Rust",  -- segunda referencia, arena com handles, zero unsafe
        "Nim",   -- porte, 255 linhas, 9/9
        "Odin",  -- porte, virtual.Arena e context.allocator, 9/9
        "D",     -- porte, SumType exaustivo, 9/9
        "V",     -- porte, handle+arena imposto pelo tipo-soma, 9/9
        "Ada",   -- porte, subtipos restritos, 9/9
        "C++",   -- porte, shared_ptr (NAO coleta ciclo, ao contrario do ORC), 9/9
        "Zig",   -- porte, alocador na assinatura e comptime na tabela, 9/9
        "Assembly x86-64", -- ports/asm: o SUBCONJUNTO, sem libc, 4/4
        "Assembly ARM64",  -- idem, sob qemu-user: cset em vez de setcc+movzx
        "Assembly RISC-V", -- idem: slt em UMA instrucao, e nenhum flag
        "Forth",           -- ports/forth/fvm.fs: 358 linhas de gforth, 11/11.
                           --
                           -- Unico porte em que a linguagem anfitria tem a
                           -- mesma FORMA que a hospedada: a Forge VM e uma
                           -- maquina de pilha, Forth e uma linguagem de
                           -- pilha. E a resposta medida e "ajuda menos do
                           -- que parece": a pilha do Forth NAO pode ser a
                           -- pilha da VM, porque os valores da VM sao
                           -- ETIQUETADOS e a pilha do Forth guarda celulas
                           -- cruas. A pilha da VM e um vetor em memoria,
                           -- como nos outros nove.
                           --
                           -- O que Forth deu foi o DESPACHO: `'` pega o
                           -- token de execucao, `,` grava numa tabela,
                           -- `EXECUTE` salta. Computed goto NO PADRAO -- o C
                           -- precisa de `&&label`, que e extensao do GCC, e
                           -- e por isso que o p01 mantem um build com
                           -- `switch`.
                           --
                           -- E a SONDA e o achado que vale mais que o porte.
                           -- Antes da primeira linha, quatro perguntas ao
                           -- gforth; TRES mudaram o codigo:
                           --   TRUE vale -1 (todos os bits), nao 1;
                           --   `/` e `MOD` truncam para BAIXO (-7 2 / = -4)
                           --     e o C trunca para ZERO (-3) -> SM/REM;
                           --   locais {: :} nao existem no 0.7.3.
                           -- Sem a sonda o porte usaria `/`, daria 11/11
                           -- MESMO ASSIM, e carregaria defeito silencioso:
                           -- nenhum caso dividia um negativo.
        "WebAssembly",     -- ports/wasm/fvm.wat: 557 linhas de WAT a mao ->
                           -- 2954 bytes de .wasm, 10/10 na primeira execucao.
                           --
                           -- O host em node faz TRES coisas (ler o arquivo,
                           -- copiar para a memoria linear, escrever a saida).
                           -- O .wat faz o resto, inclusive conferir o magic,
                           -- decodificar o cabecalho e FORMATAR os decimais e
                           -- os arrays. Se o host formatasse, o porte estaria
                           -- medindo JavaScript.
                           --
                           -- O que a linguagem deu: memoria linear
                           -- little-endian E zerada POR ESPECIFICACAO -- os
                           -- portes em Assembly ganharam o little-endian do
                           -- processador, este ganha da especificacao, que
                           -- valeria num host big-endian tambem.
                           --
                           -- O que cobrou: nao existe `switch`. `br_table` e
                           -- a unica ramificacao de varias vias, e salta para
                           -- o FIM de um bloco -- entao a ordem dos opcodes
                           -- fica codificada no ANINHAMENTO, e errar um nivel
                           -- nao e erro de sintaxe. Rotulo com o numero do
                           -- opcode e `br_table` com rotulo REPETIDO (os 5
                           -- aritmeticos e as 6 comparacoes em um tratador
                           -- cada) baixaram de 33 blocos para 24.
      },
      -- O DECIMO caso, e os cinco portes que ele reprovou.
      --
      -- Contei os mnemonicos dos nove .fasm contra o enum Op: 29 dos 32
      -- opcodes eram exercitados. SWAP, LE e NE NUNCA foram -- ou seja,
      -- nenhum dos nove portes tinha essas tres instrucoes verificadas.
      --
      -- "Os portes concordam" e "o conjunto exercita o que diz exercitar" sao
      -- duas afirmacoes diferentes, e so a primeira estava medida.
      --
      -- tests/cases/naocobertos.fasm fechou o conjunto, com a saida esperada
      -- escrita A MAO a partir do ISA e so depois comparada com o C (que
      -- concordou). Gerar o esperado pelo C mediria concordancia, nao
      -- correcao.
      --
      -- Reprovou CINCO: Nim, Odin, D, V e Ada agrupavam EQ e NE com os
      -- aritmeticos e chamavam o coercitor para inteiro, que RECUSA array --
      -- onde o ISA diz que objetos comparam por IDENTIDADE. C, C++, Zig, Rust
      -- e o porte novo em WebAssembly sempre acertaram.
      --
      -- Corrigido nos cinco; os nove portes agora dao 10/10.
      --
      -- As 12 linguagens do plano estao feitas. Faltam os tres itens de BUILD
      -- (Makefile, CMake, Nix), que o itens_no_plano conta e que nao sao
      -- linguagens de programacao.
      --
      -- Os portes em Assembly sao um SUBCONJUNTO declarado -- pilha,
      -- aritmetica, saltos, locais, PRINT -- com suite propria, porque o
      -- plano pede "Assembly no dispatch loop com medicao" e opcodes de heap
      -- mediriam o alocador.
    },

    P02 = {
      nome = "forge-lang",
      em_poucas_palavras = [[
**Uma linguagem de programação criada do zero.**

Quando você escreve um programa, algo precisa ler o texto que você digitou,
conferir se ele faz sentido e traduzi-lo para instruções que a máquina
executa. Esse "algo" é um **compilador**, e é ele que está aqui.

A linguagem criada tem uma característica incomum: você **nunca precisa dizer
se uma coisa é número ou texto** — o compilador descobre sozinho, e reclama se
você se contradisser. O que ele produz roda na máquina virtual do projeto
**P01**, sem alteração.

E o mesmo verificador foi escrito **nove vezes**, em nove linguagens, porque
*"meu compilador funciona"* só vale se outra implementação concordar.]],
      ferramentas = [[
Uma linguagem funcional com inferência de tipos, e **nove verificadores
independentes** do mesmo algoritmo — porque "meu type-checker funciona" só
vale se outra implementação concordar. Do `apt`: `ghc` (Haskell), `ocaml`,
`swi-prolog`, `sbcl` (Common Lisp), `clojure`, `racket`, `emacs-nox` (Emacs
Lisp) e o `wabt`, que monta o *backend* WebAssembly. O `.NET` entra pela ação
oficial, para o verificador em F#.

O `wabt` merece nota: ele estava instalado no **trabalho errado** da CI, e por
isso o *backend* WebAssembly **nunca era verificado** — enquanto o log exibia
`wat2wasm --version` e fazia a cobertura *parecer* existir. Corrigido, com
`FORGE_EXIGE=1` para que ausência de ferramenta passe a ser falha.]],
      desenvolvimento = [[
Nove implementações do mesmo verificador, em nove famílias de linguagem
diferentes, conferidas contra o mesmo corpus de programas — os que devem
passar e os que devem ser **rejeitados**, com a mensagem certa.

A lição mais cara deste repositório foi sobre o próprio placar: ele dizia
*"suite completa (39 verificacoes)"* quando já eram **57**. Um rótulo escrito
à mão não acompanha o código, então hoje o número é **contado** e há guarda
que falha se o rótulo e a contagem divergirem.]],
      itens_no_plano = 15,
      planejadas = 15,
      feitas = {
        "Emacs Lisp",  -- ports/elisp/forge-check.el: NONO porte, 23/23 byte a
                   -- byte. O quinto Lisp, e so entrou por responder tres
                   -- perguntas que nenhuma das outras oito linguagens
                   -- responde:
                   --
                   -- (1) O LIMITE DE RECURSAO E UM NUMERO, E E BAIXO.
                   --     max-lisp-eval-depth = 1600; o porte aguenta 208
                   --     expressoes encadeadas e estoura em 224, contra 20000
                   --     da referencia e 960 do Clojure. Folga de 26x, a mais
                   --     apertada de todos -- e CONHECIDA.
                   --     E o estouro e CAPTURAVEL (excessive-lisp-nesting e
                   --     erro Lisp comum, nao morte do processo). O porte
                   --     poderia elevar o limite; nao faz, porque esconder o
                   --     proprio limite nao responderia a pergunta.
                   --
                   -- (2) `defvar` TEM ESCOPO DINAMICO mesmo com
                   --     lexical-binding: t. Medido: (let ((d 2)) (le-d)) da
                   --     2 -- um let numa funcao muda o que OUTRA le.
                   --     Impossivel nos outros oito. Usado de proposito: o
                   --     contador de variaveis frescas reinicia por `let` em
                   --     vez da mutacao do Clojure. A conveniencia e o risco
                   --     sao o MESMO mecanismo.
                   --
                   -- (3) UM UNICO ESPACO DE NOMES GLOBAL, sem modulos.
                   --
                   -- ACHADO: `[[:space:]]` NAO casa com nova linha. Ela e
                   -- definida pela TABELA DE SINTAXE DO BUFFER, nao pelo
                   -- POSIX. O porte recusou o primeiro arquivo com "caractere
                   -- inesperado " -- parecia truncado, e o caractere era o
                   -- fim de linha, que imprime vazio.
                   --
                   -- O `-Q` e requisito de CORRECAO: sem ele os arquivos de
                   -- site imprimem "Loading ..." em stdout e quebram a
                   -- comparacao byte a byte.
                   --
                   -- E o porte mais LONGO (472 linhas contra 349 do Clojure),
                   -- e isso NAO e culpa da linguagem: `pcase` esta no nucleo
                   -- e teria encurtado. As 472 sao minha escolha de cond+eq.
                   -- Dizer "nao tem casamento de padrao" seria FALSO, e a
                   -- pergunta do custo de nao ter match ja e a do Common Lisp.
                   --
                   -- De quebra corrigiu um numero que eu havia PUBLICADO
                   -- errado no porte Clojure: o limite.sh dele media o maior
                   -- caso de tests/ com `grep -c ';'` (linhas, nao
                   -- ocorrencias) e so em tests/ok/, dando 5. O real e 8, e a
                   -- folga publicada caiu de 192x para 120x. Apareceu porque
                   -- duas medicoes minhas discordaram sobre o mesmo fato.
        "Clojure",  -- ports/clojure/forge_check.clj: OITAVO porte do
                   -- verificador, 23/23 byte a byte na primeira execucao --
                   -- incluindo a ordem de numeracao das variaveis frescas e o
                   -- texto exato das seis mensagens de erro.
                   --
                   -- Ja havia tres Lisps, entao a vaga exigia uma pergunta
                   -- nova. Clojure traz duas restricoes que nenhuma das outras
                   -- sete linguagens tem: a JVM nao elimina chamada de cauda
                   -- (`recur` e explicito), e mutacao e explicita (um `atom`
                   -- onde o Racket usa uma `box`).
                   --
                   -- O limite esta MEDIDO em ports/clojure/limite.sh:
                   -- referencia Haskell aguenta 20000 expressoes encadeadas, o
                   -- porte aguenta 960 e estoura em 1024, e o maior caso de
                   -- tests/ tem 5. Folga de 192x -- confortavel, e conhecida
                   -- em vez de presumida.
                   --
                   -- E o numero que eu escrevi primeiro estava ERRADO: "6000".
                   -- Vinha de medir o limite bruto de quadros da JVM (4968 a
                   -- 5000, com uma funcao de um quadro por nivel) e
                   -- transportar. O real e 5x menor porque o parser gasta
                   -- varios quadros por nivel da linguagem. Era a mesma
                   -- MEDICAO, aplicada ao problema errado.
                   --
                   -- E o porte mais CURTO dos tres Lisps (349 linhas contra
                   -- 397 do Racket e 415 do CL), e a causa e exatamente o que
                   -- se perde: o Racket declara doze struct, o Clojure usa
                   -- mapas com :tag e nao declara nada. Um :tag errado nao e
                   -- erro -- cai no case default. A concisao e a rede de
                   -- seguranca ausente sao o MESMO fato.
                   --
                   -- Pego no caminho: VERDE POR OMISSAO. Registrei o porte nas
                   -- tabelas CMD/COMO e rodei por nome (23/23), mas a corrida
                   -- completa usa uma lista ORDEM separada e nao o incluia --
                   -- o placar dizia "todos os portes" sem te-lo rodado. Agora
                   -- ha guarda: toda chave de CMD tem de estar na ORDEM.
        "WebAssembly",  -- hs/src/Wat.hs: SEGUNDO backend do compilador.
                   --
                   -- O NOME foi corrigido de "WebAssembly (WAT)" para
                   -- "WebAssembly". Eu o registrei com o sufixo e o
                   -- cobertura.lua contou como linguagem DISTINTA -- mas o
                   -- P01 ja tem WebAssembly em ports/wasm/fvm.wat, 557
                   -- linhas de WAT a mao. E a MESMA linguagem sob dois
                   -- nomes, e a contagem subiu de 92 para 93 sem que
                   -- nenhuma linguagem nova tivesse entrado.
                   --
                   -- A inflacao durou um commit porque fui conferir a lista
                   -- completa antes de escolher a proxima linguagem. Se eu
                   -- tivesse continuado contando, a meta de 100 teria sido
                   -- alcancada com 99.
                   --
                   -- Ha agora uma guarda no cobertura.lua contra nomes que
                   -- diferem so por sufixo entre parenteses.
                   -- O mesmo .fg da o mesmo numero na VM do p01 e no
                   -- WebAssembly.
                   --
                   -- A decisao que vale: o backend se liga a AST e NAO ao
                   -- bytecode, e nao e a via mais facil -- e a unica que
                   -- funciona. Os dois sao maquina de pilha, entao a tentacao
                   -- e traduzir instrucao por instrucao; funciona ate chegar
                   -- em IJmp/IJz.
                   --
                   -- O WebAssembly NAO TEM salto arbitrario. Nao existe goto:
                   -- so block/loop/if/br, que saltam para o fim de um bloco
                   -- que ENVOLVE o salto. E restricao deliberada da
                   -- especificacao, para garantir fluxo redutivel.
                   --
                   -- Traduzir o bytecode exigiria RECONSTRUIR a estrutura de
                   -- controle que a geracao de bytecode acabou de DESTRUIR --
                   -- o problema do relooper. A AST ainda tem essa estrutura.
                   --
                   -- Duas metades que valem o mesmo: 8 programas de primeira
                   -- ordem com saida IDENTICA a da VM, e 8 de ordem superior
                   -- RECUSADOS citando motivo concreto. A suite exige que as
                   -- duas sejam nao vazias -- se um dia aceitar tudo ou
                   -- recusar tudo, o placar continuaria verde e seria mentira.
                   --
                   -- Dois runtimes sobre o mesmo .wasm (node e wasm-interp),
                   -- comparados por PADRAO DE BITS: o wasm-interp imprime i64
                   -- sem sinal, e o -7 sai como 18446744073709551609. Comparar
                   -- texto cru acusaria divergencia em todo negativo, com a
                   -- divergencia no IMPRESSOR e nao no programa.
                   --
                   -- Duas nao-equivalencias DECLARADAS: `gc` e identidade (nao
                   -- ha heap no subconjunto), e div_s/rem_s travam em divisao
                   -- por zero enquanto a VM tem comportamento proprio.
        "Haskell", -- compilador completo, Hindley-Milner total
        "OCaml",   -- porte do verificador, 23/23 byte a byte
        "F#",      -- porte do verificador, 23/23, 496 linhas
        "Standard ML", -- porte do verificador, 23/23, 497 linhas. Fecha a
                   -- familia ML: os QUATRO dialetos ficam dentro de 29 linhas
                   -- um do outro (SML 497, F# 496, Haskell 494, OCaml 468),
                   -- e os tres primeiros dentro de TRES. `op` e palavra
                   -- RESERVADA em SML, e foi a unica coisa que impediu o
                   -- arquivo de compilar
        "Prolog",  -- porte do verificador, 23/23, 338 linhas -- e a
                   -- expectativa REFUTADA: o `=/2` nao faz teste de
                   -- ocorrencia, e `unify_with_occurs_check/2` nao e o
                   -- padrao. O ganho veio do PARSER (DCG), nao da unificacao
        "Racket",  -- porte do verificador, 23/23, 397 linhas -- a primeira
                   -- linguagem DINAMICA: a estrutura do algoritmo sobrevive
                   -- inteira, e o que se perde e a rede. `var` e `app` sao
                   -- FORMAS DE PADRAO do racket/match, e o sombreamento
                   -- virou um curinga sem nenhum aviso
        "Coq",     -- proofs/coq/Ocorrencia.v: NAO e um oitavo porte, e um
                   -- artefato de outro TIPO. Os sete portes implementam o
                   -- Algoritmo W; este PROVA que o teste de ocorrencia e
                   -- necessidade logica: se v ocorre propriamente em t,
                   -- nenhuma substituicao unifica Var v com t.
                   --
                   -- `Print Assumptions` respondeu "Closed under the global
                   -- context" -- lista de axiomas VAZIA. O verifica.sh exige
                   -- essa linha e falha sem ela, porque compilar NAO e
                   -- provar: um arquivo com `Admitted` compila e aceita o
                   -- enunciado sem prova nenhuma.
                   --
                   -- A substituicao e funcao TOTAL, nao lista associativa --
                   -- mais geral, e cobre as que nenhuma lista finita
                   -- representa.
                   --
                   -- E o corolario instanciado fecha o achado do porte em
                   -- Prolog: `?- t0 = (t0 -> t1).` devolve "sim" onde o Coq
                   -- prova que nao ha resposta.
                   --
                   -- NAO conta Agda: o arquivo esta escrito e NAO foi
                   -- verificado por compilador nenhum (a instalacao falhou
                   -- duas vezes). Esta dito no topo do arquivo, no
                   -- proofs/PROVA.md e na CI, que exige Coq e nao Agda.
        "Scheme",  -- porte do verificador em R7RS, 23/23, 549 linhas -- e a
                   -- expectativa CORRIGIDA pela decomposicao: eu ia escrever
                   -- "38% mais verboso porque nao tem match", e 105 das 152
                   -- linhas extras sao BIBLIOTECA PADRAO (71 de registros
                   -- contra 15 de struct, 53 de funcoes de lista contra 4
                   -- requires). O custo do match e ~47 linhas, 12% -- a
                   -- parte MENOR. E o mesmo arquivo roda em Guile e em MIT
                   -- Scheme, byte a byte; o MIT cobrou um import errado
                   -- (`char-whitespace?` esta em `(scheme char)`) que o
                   -- Guile aceitara em 23/23
        "Common Lisp", -- porte do verificador, 23/23, 415 linhas. A UNICA
                   -- diferenca de desenho em relacao ao Racket e nao ter
                   -- casamento de padrao, e isso custa 18 linhas (4,5%) --
                   -- menos do que eu esperava. O preco e de legibilidade.
                   -- Em troca: o sistema de condicoes, que nenhuma das
                   -- outras cinco tem
      },
    },

    P03 = {
      nome = "otp-mesh",
      em_poucas_palavras = [[
**Um servidor que atende muita gente ao mesmo tempo — e a pergunta é
quanta.**

Pense num aplicativo de mensagens onde todos veem quem está online. Cada
pessoa conectada ocupa um pedacinho do servidor. A pergunta prática é: **quantas
cabem antes de tudo cair?**

A resposta aqui é **700 mil ao mesmo tempo, num notebook comum** — e o número
não foi copiado de documentação: ele é criado e contado na máquina que roda o
teste.

A segunda pergunta é o que acontece quando as coisas dão errado. O teste
**mata 30% das conexões de uma vez**, e o sistema tem de se reorganizar sozinho
sem perder as outras.]],
      ferramentas = [[
Concorrência de verdade, medida: **700 mil processos supervisionados**. O
alicerce é a plataforma BEAM (`erlef/setup-beam`), que dá Erlang, Elixir e
Gleam — três linguagens sobre a mesma máquina virtual, o que permite comparar
*linguagem* sem trocar de *runtime*. Go entra pela ação oficial como o
contraponto de modelo (goroutines e canais contra o modelo de atores), Rust e
Java pelo seu, e o **OpenTofu** descreve a infraestrutura de forma declarativa
— é a alternativa livre ao Terraform, e a escolha dela é deliberada.

Nenhuma dessas ferramentas simula carga: o número de processos é **criado e
contado** na máquina que roda a suíte.]],
      desenvolvimento = [[
A afirmação central deste repositório é um número, e número exige medição.
A suíte sobe os processos, supervisiona, mata, observa o reinício e **conta**
— então o `700 mil` do título não é citação de documentação, é o que a sua
máquina reportou.

É o maior README do portfólio (mais de 1700 linhas) porque concorrência é
onde a intuição falha mais, e cada afirmação vem com o experimento que a
sustenta.]],
      itens_no_plano = 12,  -- inclui YAML, Dockerfile, Nix, Bash
      planejadas = 8,
      feitas = {
        "Elixir",
        "Erlang",
        "Gleam",
        "Go",
        "Rust",    -- NIF; tambem conta no P01, e a sobreposicao aparece
        "Scala",
        "Clojure",
        "HCL",
      },
    },
    P04 = {
      nome = "webstack",
      em_poucas_palavras = [[
**A mesma página da web, gerada por catorze linguagens diferentes.**

A página é simples de propósito: uma **tabela de orçamento**, com itens,
valores e um total. O que não é simples é a exigência — as catorze versões têm
de produzir um resultado **idêntico caractere por caractere**.

Isso parece burocracia, e é justamente o contrário: é onde as diferenças
aparecem. Cada linguagem arredonda, formata número e trata texto do seu jeito,
e essas escolhas ficam invisíveis até duas delas discordarem.

Uma delas discordou. O achado está documentado: a mesma fonte, compilada para
dois destinos, passa a devolver um total **negativo** a partir de um valor
exato — de uma entrada positiva.]],
      ferramentas = [[
A mesma *view* HTML gerada em catorze linguagens, e comparada com `cmp`.
As ferramentas foram escolhidas para cobrir **modelos de execução
diferentes** sobre a mesma tarefa: `php-cli` e `ruby` (interpretados),
`crystal` (compilado com a sintaxe de Ruby), `python3-venv`, Node pela ação
oficial, Dart pela `dart-lang/setup-dart`, e o **Haxe**, que compila *uma*
fonte para **dois alvos** (JavaScript e PHP). O `php-mbstring` existe porque
o alvo PHP do Haxe o exige — e o compilador sai com código 0 sem avisar que
falta.

O Haxe é a ferramenta que mais rendeu: ele devia provar "escreva uma vez,
rode em qualquer lugar", e **provou o contrário**, com número.]],
      desenvolvimento = [[
Catorze implementações, uma referência, e igualdade **byte a byte** — sem
tolerância, porque HTML ou bate ou não bate.

E o achado foi onde elas **deixam** de bater: o alvo JavaScript do Haxe
compila `Std.int` para `x | 0`, que é uma operação de **32 bits**, e a partir
de **214.748.364.800 centavos** ele inverte o sinal — uma entrada positiva
produz um total **negativo**, em silêncio, enquanto o alvo PHP acerta. Um
centavo abaixo, os dois concordam. O limiar está medido num script que falha
nas duas direções.]],
      itens_no_plano = 14,
      -- 12, e nao 11: o `planejadas` dizia 11 porque o GraphQL era OMITIDO da
      -- lista para nao contar duas vezes com o P10. Agora ele esta listado
      -- (convencao do P03), e o numero acompanha -- senao a validacao do
      -- cobertura.lua reclama de 12 feitas com 11 planejadas, que foi
      -- exatamente o que aconteceu ao corrigir isto.
      planejadas = 14,
      feitas = {
        "Haxe",  -- haxe/View.hx: UMA fonte, DOIS alvos -- JavaScript e PHP,
                 -- que este projeto ja tem como implementacoes INDEPENDENTES.
                 -- Os dois identicos a referencia E entre si, na primeira
                 -- execucao.
                 --
                 -- A pergunta que so este arquivo pode fazer: "escreva uma
                 -- vez, rode em qualquer lugar" SOBREVIVE A UM cmp? Para a
                 -- referencia, sim. Fora dela, nao -- e o ponto exato esta
                 -- medido.
                 --
                 -- ACHADO 1: o Int do Haxe e o inteiro do ALVO. Eu supus que
                 -- o limite do alvo JS fosse 2^53, por o Number do JavaScript
                 -- ser Float64. ERRADO: o Std.int() do alvo JS compila para
                 -- `x | 0`, operacao de 32 BITS, trinta e duas potencias
                 -- antes. Medido com UM CENTAVO de diferenca:
                 --
                 --     centavos        alvo JS             alvo PHP
                 --     214748364799     2.147.483.647,99    2.147.483.647,99
                 --     214748364800    -2.147.483.648,00    2.147.483.648,00
                 --
                 -- O alvo JS INVERTE O SINAL do total a partir de uma entrada
                 -- positiva. Nao e perda de precisao: e wraparound, com
                 -- compilacao em codigo 0 e execucao em codigo 0. O limiar
                 -- exato e R$ 2.147.483.648,00 = Int32::MAX * 100 centavos.
                 --
                 -- E e precisamente o que o crystal/view.cr do mesmo
                 -- diretorio chama de indefensavel: entre promover (Ruby),
                 -- levantar (Crystal) e dar a volta (C), o alvo JavaScript do
                 -- Haxe faz a terceira, calado.
                 --
                 -- ACHADO 2: o compilador pega o LITERAL e nao pega o DADO.
                 -- `moeda(214748364800)` da "Float should be Int" -- ele SABE
                 -- que nao cabe. O mesmo valor por haxe.Json.parse como
                 -- Dynamic atribuido a Int passa sem conferencia nenhuma, e e
                 -- esse o caminho do main(), porque o dado vem de FORA.
                 --
                 -- ACHADO 3: o alvo JS nao tem Sys ("requires a system
                 -- platform"), e `-D nodejs` nao muda nada -- ele presume
                 -- NAVEGADOR. Sao seis funcoes com #if js no topo, uma por
                 -- operacao de E/S, para imprimir uma linha. A alternativa
                 -- idiomatica (hxnodejs do haxelib) exigiria rede e outro
                 -- gerenciador de pacotes; o remendo a mao deixa a COSTURA
                 -- VISIVEL, que e o assunto.
                 --
                 -- ACHADO 4: o alvo PHP usa mb_internal_encoding na
                 -- inicializacao e o compilador NAO avisa -- sai com codigo 0
                 -- e o programa morre ao rodar. Resolvido com php-mbstring, e
                 -- a suite pula com a causa nomeada.
                 --
                 -- E uma nota de processo: a primeira versao tinha um
                 -- "Float should be Int" que passou DESPERCEBIDO, porque o
                 -- node continuou respondendo certo com o JavaScript gerado
                 -- ANTES do erro. Compilacao que falha nao apaga o artefato
                 -- anterior. A suite agora apaga a saida antes e confere o
                 -- codigo dos dois alvos.
        "Crystal",  -- crystal/view.cr: o EXPERIMENTO CONTROLADO do projeto.
                    -- Identico a referencia byte a byte na primeira execucao.
                    --
                    -- As outras comparacoes do p04 trocam sintaxe,
                    -- biblioteca, runtime e tipos DE UMA VEZ: se o PHP
                    -- divergir do JavaScript, a causa pode ser qualquer uma
                    -- das quatro. Crystal tem a sintaxe do Ruby quase
                    -- caractere por caractere, com tipos estaticos e
                    -- compilacao nativa -- entao view.cr ao lado de view.rb
                    -- ISOLA o sistema de tipos como unica variavel. E a
                    -- comparacao que o resto do projeto nao consegue fazer.
                    --
                    -- ACHADO: o Integer do Ruby e ILIMITADO, o Int32 do
                    -- Crystal nao.
                    --
                    --     ruby    -e 'a=2_000_000_000; puts a+a' -> 4000000000
                    --     crystal -e 'a=2_000_000_000; puts a+a' -> OverflowError
                    --
                    -- Int32::MAX = 2147483647, que em CENTAVOS da
                    -- R$ 21.474.836,47. Um orcamento acima disso funciona em
                    -- Ruby e estoura em Crystal.
                    --
                    -- E o mesmo na leitura do JSON:
                    --     ...["n"].as_i    -> OverflowError para 9e9
                    --     ...["n"].as_i64  -> 9000000000
                    -- O as_i NAO e "pegar o inteiro": e "pegar como Int32", e
                    -- falha num valor que o JSON representa sem problema.
                    --
                    -- A escolha de Int64 e PROVADA e nao afirmada: o
                    -- crystal/limite_inteiro.sh gera um mutante que troca
                    -- Int64->Int32 e as_i64->as_i SO NAS LINHAS DE CODIGO --
                    -- nunca nos comentarios, que e onde uma mutacao mediria a
                    -- prosa. Erro cometido neste mesmo portfolio, no item do
                    -- m4, e evitado aqui de proposito.
                    --
                    -- O Crystal LEVANTA em vez de dar a volta. Entre as tres
                    -- respostas ao estouro -- promover (Ruby), levantar
                    -- (Crystal), dar a volta (C) -- a unica indefensavel e a
                    -- terceira, e nenhuma deste par a escolhe.
                    --
                    -- E O QUE O COMPILADOR RECUSA DO CODIGO RUBY: o idioma
                    -- `(h[k] || 0)` existe porque no Ruby chave ausente
                    -- devolve nil. No Crystal h["ausente"] LEVANTA KeyError,
                    -- e o `|| 0` nunca seria alcancado. A traducao certa e
                    -- fetch(k, 0_i64). E o padrao do porte inteiro: o Crystal
                    -- nao recusa o Ruby por ser diferente, recusa os lugares
                    -- onde o Ruby dependia de nil como valor de DADO.
        "JavaScript",   -- js/view.js: a referencia, sem transpilacao
        "TypeScript",   -- ts/view.ts: e os 4 bugs que o tsc recusa, com codigo
        "CoffeeScript", -- coffee/view.coffee: o arquivo arqueologico, que roda
        "PHP",          -- php/view.php: o legado, com strangler-fig
        "Ruby",         -- ruby/view.rb: o painel administrativo
        "HTML",         -- dados/esperado/view.html: o alvo que todos acertam
        "CSS",          -- css/orcamento.css: artefato gerado e verificado
        "Sass",         -- sass/orcamento.scss: e a decisao de que nao se paga
        "Elm",          -- View.elm: MVU e ports, e o PRECO da garantia
        "PureScript",   -- Main.purs: classes de tipo, e o FFI que quebrou
        "Dart",         -- view.dart: sound null safety, e quatro alvos
        "GraphQL", -- esquema.graphql: o contrato de tipos; tambem conta no P10
      },
      -- COMPLETO, 12 de 12. O GraphQL esta LISTADO acima e tambem conta no
      -- P10; o cobertura.lua desduplica. Antes ele era omitido daqui, e o
      -- projeto aparecia como 11 de 12 -- subestimando a si mesmo, porque o
      -- `graphql/esquema.graphql` existe neste repositorio.
      --
      -- A tabela de bundle size que o plano promete NAO existe ainda: medir
      -- exige empacotar com minificacao e tree-shaking iguais nos tres, e
      -- feito errado o numero compara configuracao de bundler em vez de
      -- linguagem. Entra quando o procedimento estiver escrito.
    },
    P05 = {
      nome = "datalab",
      em_poucas_palavras = [[
**Traçar a linha que melhor passa por uma nuvem de pontos.**

É a ferramenta mais básica de análise de dados: você tem medições espalhadas e
quer a tendência. Isso se chama **regressão linear**, e está por baixo de
previsão de vendas, de preço de imóvel e de quase todo gráfico com uma seta.

Aqui a mesma conta é feita em várias linguagens — das usadas por estatísticos
às usadas em engenharia — e o projeto confere duas coisas: se todas chegam ao
mesmo número, e **quanto cada uma custa** em tempo e memória.

A segunda pergunta é a que costuma ser ignorada, e é a que decide se um método
serve fora do exemplo de brinquedo.]],
      ferramentas = [[
O mesmo modelo estatístico em várias linguagens, e **o que o algoritmo
custa**. As ferramentas cobrem culturas distintas de computação numérica:
Julia (`julia-actions/setup-julia`), R, Python científico, Scala/Spark,
`maxima` para álgebra **simbólica** — que resolve exatamente o que as outras
resolvem por aproximação — e `octave`, dialeto livre de MATLAB.

A escolha do Maxima é o ponto: ter uma resposta **exata** ao lado das
numéricas transforma "o resultado está certo" de opinião em comparação.]],
      desenvolvimento = [[
Não basta o modelo dar o mesmo número: o projeto mede **o custo** — tempo e
memória — porque é isso que decide se um método serve fora do exemplo de
brinquedo.

E a comparação tem uma terceira voz deliberada: quando duas implementações
numéricas concordam, elas podem estar erradas juntas. O resultado simbólico
do Maxima não tem como errar do mesmo jeito.]],
      itens_no_plano = 11,
      planejadas = 10,
      feitas = {
        "Maxima",  -- maxima/exato.mac: NAO e a 14a implementacao a comparar
                   -- entre pares. E o EIXO.
                   --
                   -- As treze eram comparadas entre si, com tolerancia
                   -- declarada, porque ponto flutuante de 64 bits nao soma
                   -- associativamente. Pergunta certa para "elas concordam?",
                   -- mas concordancia nao e correcao: se as treze
                   -- compartilhassem um erro, a concordancia seria perfeita e
                   -- o resultado errado.
                   --
                   -- O Maxima resolve o mesmo OLS em racionais EXATOS. Os
                   -- dados sao decimais exatos; lidos como fracoes, a solucao
                   -- fechada sai sem um unico arredondamento:
                   -- b0 = 1233/1400 = 0,880714285714285714...
                   --
                   -- O detalhe que faz isso funcionar: dec2rat trabalha sobre
                   -- a STRING. `read_matrix` leria 4.1 como double, e
                   -- `rationalize` daria o exato DAQUELE FLOAT --
                   -- 4,0999999999999996447..., nao 41/10. O erro entraria
                   -- antes da primeira conta.
                   --
                   -- O ACHADO: a escolha de algoritmo e invisivel ate deixar
                   -- de ser. No caso bem condicionado (k~22) as familias
                   -- QR/SVD e equacoes normais sao INDISTINGUIVEIS (fator
                   -- 0,75 -- as normais chegam a ser melhores). No
                   -- mal-condicionado as normais sao 360 000 vezes piores,
                   -- porque formar XtX eleva ao QUADRADO o numero de
                   -- condicao. A suite verifica as DUAS metades; um limiar
                   -- comum pegaria so a segunda e contaria a historia errada.
                   --
                   -- Efeito colateral honesto: o esperado/bem.json guardado
                   -- divergia do exato no 13o digito. Continua dentro da
                   -- tolerancia e segue valido -- mas "esperado" ali significa
                   -- "o que uma implementacao produziu", nao "o valor certo".
                   --
                   -- Entra tambem como substituto livre do Wolfram, que o
                   -- plano previa junto com MATLAB/SAS/Stata: tres pagos, o
                   -- quarto exige cadastro. Mas a vaga se justifica pelo que
                   -- so ele faz, nao por ser traducao.
        "Fortran", -- modelo.f90: os DOIS algoritmos, a mao, no mesmo arquivo
        "R",       -- modelo.R: a formula como objeto de primeira classe
        "Octave",  -- modelo.m: algebra linear como sintaxe (dialeto MATLAB)
        "hansl",   -- modelo.inp: no lugar do Stata, que e pago
        "Julia",   -- modelo.jl: as DUAS familias, e a descoberta de que tres
                   -- fatoracoes de equacoes normais erram por uma ordem de
                   -- grandeza de diferenca ENTRE SI
        "Python",  -- referencia.py: a referencia com SVD; tambem conta no P10
        "SQL",     -- modelo.sql: equacoes normais por Cramer, e o achado de
                   -- que ate o AJUSTE erra 40%; tambem conta no P10
        "Mojo",    -- modelo.mojo: onde a tese do p05 PARA de valer -- mesmo
                   -- algoritmo que Fortran e Scala, mesmo numero no caso bem
                   -- (1,4e-14) e 3,5x pior no mal (1,2e-02), porque ali XtX e
                   -- numericamente singular e o erro deixa de ser reprodutivel
        "Scala",   -- modelo.scala: os MESMOS dois algoritmos do Fortran, a
                   -- mao e sem biblioteca -- e os numeros batem (1,4e-08 e
                   -- 3,4e-03 nos dois), fechando o experimento: mesmo
                   -- algoritmo em linguagens diferentes da o mesmo erro
      },
      -- Python e SQL estao LISTADOS, e nao omitidos, seguindo a convencao que
      -- o P03 usa para o Rust: o cobertura.lua desduplica, e o progresso por
      -- projeto passa a dizer a verdade.
      --
      -- Antes eles eram omitidos "para nao contar duas vezes", e o efeito era
      -- o P05 aparecer como 5/10 enquanto o README dele dizia 7/10 -- e o
      -- README estava certo, porque sao implementacoes reais no repositorio.
      --
      -- Falta UMA: o Spark (sobre a Scala que ja esta feita). Wolfram e SAS
      -- exigem cadastro (Wolfram Engine e SAS OnDemand) e estao fora.
      --
      -- Esta linha dizia "Faltam Scala/Spark, Mojo, Wolfram e SAS" -- com
      -- Mojo e Scala LISTADOS COMO FEITOS oito linhas acima, no mesmo bloco.
      -- E o mesmo defeito achado no P13 em 2026-12-03: uma lista de
      -- pendencias que contradiz a lista de feitos ao lado dela. Ninguem le
      -- as duas juntas, entao a contradicao sobrevive. Corrigido 2026-12-03.
    },
    P06 = {
      nome = "gpu-arena",
      em_poucas_palavras = [[
**A mesma conta, feita por uma placa de vídeo.**

Uma placa de vídeo não é mais rápida que o processador por ser "melhor": ela é
diferente. Em vez de fazer uma conta muito rápido, ela faz **milhares de contas
iguais ao mesmo tempo**. O programinha que roda nela se chama *kernel* — nada a
ver com o kernel do Linux.

Escrever esse programinha exige uma linguagem própria, e existem várias,
incompatíveis entre si. Aqui o mesmo cálculo foi escrito em várias delas.

**Esta máquina não tem placa NVIDIA nem é um Mac**, e esse é o ponto deste
repositório: ele separa o que **executou de verdade**, o que apenas **compilou
e foi validado**, e o que **não roda aqui** — e nunca apresenta o terceiro como
se fosse o primeiro.]],
      ferramentas = [[
O mesmo *kernel* de computação, executado onde dá — e este é o repositório
que mais **declara o que não roda**. Sem GPU NVIDIA e sem máquina Apple,
CUDA, Triton e Metal não executam, e isso está escrito, não escondido.

O que roda, roda de verdade: `glslangValidator` e `spirv-tools` compilam e
**validam** GLSL e HLSL para SPIR-V **sem placa de vídeo**, e `spirv-dis`
desmonta o módulo para que afirmações sobre ele sejam `grep -c` em vez de
promessa. OpenMP e C puro dão a base de comparação na CPU.]],
      desenvolvimento = [[
A honestidade aqui é o produto. Cada item traz um **nível declarado**:
*executado*, *compilado e validado*, ou *não executável nesta máquina* — e o
terceiro nunca é apresentado como os outros dois.

Compilar sem executar parece pouco, mas não é vazio: um módulo SPIR-V
validado prova que o código é *bem-formado* para a GPU, e a contagem de
instruções de ponto flutuante no desmontado prova propriedades do kernel que
nem a execução mostraria tão claramente.]],
      itens_no_plano = 9,
      planejadas = 8,  -- as 7 APIs de GPU mais o host em C
      feitas = {
        "OpenCL",  -- kernel.cl: o UNICO que executa nesta maquina, via POCL na
                   -- CPU. Erro relativo de 2,53e-12 contra a referencia em C,
                   -- com tolerancia de 1e-5 DERIVADA dos 4 ulp que o OpenCL
                   -- garante para `sin` -- sete ordens de folga
        "GLSL",    -- kernel.comp: compilado para SPIR-V. 10 Load / 3 Store
        "HLSL",    -- kernel.hlsl: o MESMO calculo, 3 Load / 1 Store. A
                   -- sequencia aritmetica e IDENTICA (Sin>Cos>FMul>FMul>FAdd)
                   -- e o movimento de dados difere -- medido e NAO exigido,
                   -- porque exigi-lo reprovaria dois modulos corretos
        "C",       -- referencia.c (a referencia, com sinf) e host_opencl.c (o
                   -- host, com todo retorno verificado); tambem conta no P01
        "WGSL",    -- kernel.wgsl: o terceiro SPIR-V, pelo `naga` (o
                   -- glslangValidator nao aceita WGSL). Sonda antes de
                   -- comparar: ele USA GLSL.std.450 Sin, entao a comparacao
                   -- e legitima.
                   --
                   -- E trouxe um QUARTO contrato de precisao, de especie
                   -- diferente: erro ABSOLUTO <= 2^-11 e so em [-pi, pi],
                   -- contra os bounds RELATIVOS e sem intervalo do OpenCL
                   -- (4 ulp) e do CUDA (2 ulp) -- e contra o silencio total
                   -- do GLSL e do HLSL. Fora do intervalo a especificacao diz
                   -- "undefined", nao "pior".
                   --
                   -- Medido contra os dados: 0 de 1.000.000 fora de [-pi,pi].
                   -- Cobre 100%, por COINCIDENCIA -- os dados sao anteriores.
                   --
                   -- E quitou uma divida: o KERNEL.md listava WGSL como feito
                   -- desde o primeiro commit (d171db9), com o diretorio
                   -- inexistente, enquanto o README dizia "a fazer".
      },
      -- Falta WGSL, via `naga` (crate Rust) -- nao depende de hardware.
      --
      -- CUDA, Triton e Metal estao BLOQUEADAS POR HARDWARE: as duas primeiras
      -- exigem GPU NVIDIA, a terceira exige macOS. NAO sao "a fazer" --
      -- nenhuma depende de mais trabalho meu, e a suite declara isso em toda
      -- execucao. Se o nvcc aparecer, o CUDA entra como
      -- compilado-nao-executado, nunca na mesma tabela de quem executou.
      --
      -- O p06 era scaffold VAZIO antes de 2026-12-02. A suite tem 7
      -- verificacoes em TRES niveis que nao se misturam: executado (compara
      -- NUMERO), compilado (compara CODIGO) e bloqueado (DECLARA a ausencia).
    },
    P07 = {
      nome = "engine",
      em_poucas_palavras = [[
**A parte de um jogo que decide onde as coisas estão.**

Num jogo, a cada quadro algo precisa calcular para onde cada objeto se moveu,
no que ele bateu e como quicou. Essa parte é a **física**, e ela é o motor do
jogo tanto quanto o desenho na tela.

A pergunta que este projeto faz é: **se você rodar a mesma partida duas vezes,
com os mesmos comandos, acontece exatamente a mesma coisa?** Isso se chama
*determinismo*, e é o que permite salvar um replay, ou jogar online sem que as
duas telas discordem. Quando falta, o bug é invisível até a partida importar.

Cinco implementações independentes — incluindo uma na engine **Godot** e duas
que rodam dentro de uma placa de vídeo — precisam chegar ao **mesmo estado,
byte a byte**, depois de 600 quadros.]],
      ferramentas = [[
Motor próprio contra Godot, comparados em **determinismo** — a única coisa
medível numa comparação de motores. `g++` compila o motor, `godot3-server`
roda a versão em GDScript **sem janela**, `lua5.4` é a quarta implementação e
o sistema de *mods*, o `.NET 10` (ação oficial) é a quinta, e
`glslang-tools` + `spirv-tools` compilam e validam os passos em GLSL e HLSL
para SPIR-V.

Cada ferramenta prova algo que as outras não: o `.NET` com
`CheckForOverflowUnderflow` faz a aritmética **levantar** no estouro — é a
única das cinco capaz de provar que *nenhuma multiplicação* estourou. O Lua
é a única onde um `float` vazado é possível **e** detectável (`math.type`),
porque `string.format("%d", 3.0)` imprime `3` e o vazamento seria invisível
na comparação byte a byte.]],
      desenvolvimento = [[
Cinco implementações independentes, 600 *ticks*, e o mesmo estado **byte a
byte**. O placar não é escrito à mão: ele é **contado** em tempo de execução,
e vale `quatro` quando o Godot está ausente.

Os *shaders* fazem **3 dos 4 passos** da simulação, e o motivo é o conteúdo:
o passo 4 resolve colisões iterando pares em ordem lexicográfica, e troca de
velocidades **não comuta** — invocações de *compute shader* não têm ordem
definida, então é exatamente ali que paralelismo e determinismo se
contradizem. O `frontend` HLSL do glslang não tem `int64_t`, o que forçou
emular o produto em *limbs* de 16 bits — verificado contra `int64` nos
**7299** pares reais.]],
      itens_no_plano = 7,
      planejadas = 6,
      feitas = {
        "Lua",   -- lua/sim.lua: a QUARTA implementacao, e o sistema de mods
                 -- que o plano pede. Byte a byte com o C++ na primeira
                 -- execucao, nos dois modos.
                 --
                 -- ACHADO: `string.format("%d", 3.0)` imprime "3". Um float de
                 -- valor inteiro SAI IGUAL a um inteiro, entao a saida -- que
                 -- e o que o cmp deste projeto compara -- nao distingue os
                 -- dois. Um mod que fizesse `v / 2` em vez de `v // 2`
                 -- passaria em todo tick de resultado par.
                 --
                 -- Mas o Lua 5.4 tem math.type. Das cinco implementacoes, e a
                 -- UNICA onde o vazamento de float e possivel E detectavel de
                 -- dentro: C++/C#/GDScript tem tipo estatico, e o inteiro do
                 -- Python nao tem subtipo. A guarda aborta com codigo 70, e o
                 -- modo --tipos demonstra que ela dispara.
                 --
                 -- E o `//` do Lua e PISO, como o do Python: a divisao
                 -- truncada tem de ser ESCRITA, entao ele e uma quarta
                 -- OPINIAO e nao um quarto sotaque.
        "C#",    -- csharp/Sim.cs: a QUINTA, e a unica que LEVANTA no estouro.
                 --
                 -- O que ela NAO traz, dito primeiro: o `/` do C# trunca em
                 -- direcao a zero igual ao C++, entao Tdiv e UMA BARRA e a
                 -- concordancia na divisao vem DE GRACA. Mesmo registro do
                 -- porte em Vala do p01 -- concordancia gratuita nao e
                 -- evidencia.
                 --
                 -- O que ela traz: CheckForOverflowUnderflow. Das cinco,
                 -- C++/Lua/GDScript dao a volta em silencio e o Python nunca
                 -- estoura (e por isso tambem nunca avisa). So esta levanta,
                 -- entao bater byte a byte nos 600 ticks diz MAIS que "o mesmo
                 -- resultado": diz que nenhuma multiplicacao estourou. O modo
                 -- --estouro prova que o checked esta ligado.
        "GLSL",  -- glsl/passo.comp: os passos 1 a 3 de um tick em ponto fixo,
                 -- nivel COMPILADO (nao ha GPU nem driver Vulkan aqui, e o
                 -- nivel declarado e o mesmo do p06-gpu-arena).
                 --
                 -- A afirmacao verificavel sem GPU e justamente o eixo do
                 -- projeto: o modulo SPIR-V nao contem UMA instrucao de ponto
                 -- flutuante. Isso e CONTAGEM no desmontado, e o confere.sh
                 -- falha se nao for zero -- e falha tambem se o spirv-dis
                 -- faltar, em vez de pular.
                 --
                 -- Usa int64_t atras de GL_ARB_gpu_shader_int64, porque o
                 -- produto chega a 9,98e10.
        "HLSL",  -- hlsl/passo.hlsl: o mesmo passo, e o ACHADO -- o HLSL aqui
                 -- NAO TEM int64_t. Quem o implementa e o DXC, sem pacote
                 -- livre nesta distribuicao; o frontend de HLSL do
                 -- glslangValidator nao o conhece:
                 --
                 --   RWStructuredBuffer<int64_t> v : register(u0);
                 --   error at column 26, HLSL parsing failed
                 --
                 -- E 32 bits nao bastam. A simulacao foi instrumentada e deu
                 -- 7.299 pares distintos em mul(): a entre -1.692.064 e
                 -- 1.692.064, b sempre 1092 ou 58982, produto maximo
                 -- 99.801.318.848 -- acima do int32 E do uint32. O ESTADO cabe
                 -- em 32 bits; so o produto nao.
                 --
                 -- Entao emula em limbs de 16 bits, e o termo que decide e
                 -- `al*bl`: chega a 3,87e9, que estoura int32 e CABE em
                 -- uint32. Por isso a emulacao e em `uint`.
                 --
                 -- E ela e VERIFICADA contra int64 nos 7.299 pares reais, na
                 -- CPU, onde se pode executar: zero divergencias. O script
                 -- tambem falha se o produto couber em int32, porque ai a
                 -- emulacao seria complicacao gratuita.
                 --
                 -- Os dois shaders fazem 3 dos 4 passos: o passo 4 percorre
                 -- pares em ordem lexicografica, e invocacoes de shader nao
                 -- tem ordem entre si. Nao e "dificil de paralelizar" -- e
                 -- onde paralelismo e determinismo se contradizem.
        "GDScript",  -- gdscript/sim.gd: a MESMA simulacao dentro do Godot
                     -- 3.6.2, headless, e identica ao C++ byte a byte.
                     --
                     -- E o outro lado da comparacao que o plano promete --
                     -- motor proprio contra engine pronta -- e ela so vale
                     -- sobre algo MEDIVEL. Num motor isso e determinismo:
                     -- a condicao de existencia de lockstep multiplayer, de
                     -- replays que nao sao video e de testes de regressao de
                     -- gameplay. E e o que mais se perde sem ninguem notar,
                     -- porque um jogo nao-deterministico PARECE funcionar em
                     -- sessao unica.
                     --
                     -- Dois tropecos que valeram o tempo: o ponto de entrada
                     -- de um script `-s` e `_initialize()` e nao `main()` (o
                     -- SceneTree entra no loop e roda para sempre -- travou
                     -- 10 min), e a saida vai para ARQUIVO porque o engine
                     -- escreve banner em stdout antes do script rodar.
                     --
                     -- A build certa e `godot3-server`: headless de verdade,
                     -- sem renderizador. O `godot3` comum sobe OpenGL mesmo
                     -- com --no-window.
                     --
                     -- A CI NAO verifica isto: o espelho do runner nao
                     -- carrega Godot. Estabelecido com evidencia depois de
                     -- dois palpites meus -- `Components: main universe
                     -- restricted multiverse` e 180113 nomes no indice, e
                     -- nenhum pacote godot. Declarado no README em vez de
                     -- contornado com um check verde vazio.

        "C++",       -- cpp/engine.cpp: o motor. Ja constava no p01-metal-vm,
                     -- entao nao avanca a contagem -- mas foi escrito aqui e
                     -- fingir o contrario seria o tipo de rotulo que este
                     -- portfolio persegue.
                     --
                     -- A decisao central: ZERO float. Q16.16 em int64, e
                     -- `mul` por DIVISAO e nunca `>>`, porque deslocamento de
                     -- negativo e piso e divisao e truncamento (-3>>16 = -1,
                     -- -3/65536 = 0) -- medido nas duas linguagens antes de
                     -- escrever simulacao.
                     --
                     -- E a prova de que a regra importa e MEDIDA, nao
                     -- professada: a mesma fonte sob -O0, -O2, -ffast-math e
                     -- -march=native da 1 resultado em ponto fixo e 3 com
                     -- double.
      },
      --
      -- Falta Unreal Blueprints, que exige conta Epic e dezenas de GB, e
      -- esta FORA das 6 planejadas por isso.
      --
      -- ESTE COMENTARIO FICOU PARADO POR UMA SESSAO INTEIRA. Ele dizia
      -- "Faltam C#, Lua, HLSL, GLSL" depois de eu ter acrescentado as
      -- quatro em `feitas`, no mesmo dia, no mesmo bloco deste arquivo.
      --
      -- Quem achou foi a guarda do "Faltam" que eu escrevi em seguida,
      -- para o defeito equivalente do P08 -- e na primeira rodada ela
      -- achou TRES projetos com o mesmo problema, incluindo este, que eu
      -- acabara de editar.
      --
      -- E a licao nao e "sou desatento": e que prosa ao lado de lista
      -- SEMPRE descola, porque nada obriga as duas a andarem juntas. A
      -- guarda obriga.
      --
      -- NAO ha render, janela nem GIF: o nucleo e headless de proposito,
      -- porque e a parte que da para verificar e a que custa caro quando
      -- esta errada.
    },
    P08 = {
      nome = "tri-mobile",
      em_poucas_palavras = [[
**Um aplicativo que funciona sem internet — e o problema que isso cria.**

Um diário de treino no celular precisa funcionar na academia, onde o sinal
falha. Então cada aparelho anota as coisas **localmente** e sincroniza depois.
Isso se chama *offline-first*.

E aí aparece o problema de verdade: **dois aparelhos editaram a mesma coisa
sem rede, cada um à sua maneira. Quando eles se encontram, qual versão vale?**

Se a regra que decide isso tiver qualquer falha, o aplicativo **apaga treinos
em silêncio** — e ninguém percebe até precisar do histórico. É o pior defeito
possível num diário.

Este repositório resolve exatamente essa regra, e a escreve **cinco vezes**,
nas cinco linguagens reais de aplicativo móvel. As cinco têm de chegar ao
mesmo estado final — inclusive quando a sincronização acontece em **ordens
diferentes**.]],
      ferramentas = [[
Cinco implementações do mesmo núcleo de sincronização, e as ferramentas são
os **toolchains reais de aplicativo móvel** — sem aparelho. `default-jdk` e
`kotlin` dão o par Android (legado em Java, código novo em Kotlin, que num
app real convivem de verdade); `gobjc` + `libgnustep-base-dev` dão
Objective-C **sem Xcode**, com o Foundation do GNUstep; `swiftlang` dá Swift
**em Linux**, do `apt`; e o Dart vem do repositório `apt` **oficial do
Google**, porque o SDK não está no do Ubuntu.

O GNUstep rende um achado próprio: o GCC implementou as adições de 2006 do
Objective-C e **nunca** os literais `@[]`/`@{}` nem os blocos `^{ }`, que
vieram do Clang em 2012. A diferença para o Objective-C de hoje não é de
versão, é de **era** — e está medida recurso a recurso.]],
      desenvolvimento = [[
A pergunta que decide se o app presta é: *dois aparelhos que editaram
offline e sincronizaram em **ordens diferentes** chegam ao mesmo estado?* Se
a resposta for "quase sempre", o app perde dados em silêncio — o pior defeito
possível num diário, porque ninguém percebe até precisar do histórico.

A suíte prova independência de ordem em **20 permutações**, idempotência, e
igualdade byte a byte entre as cinco. Há também uma implementação
**deliberadamente defeituosa** que a suíte precisa **reprovar** — porque um
verificador que nunca reprova nada não é evidência de nada.

O achado: o spec fixa que preenchimento é *qualquer byte `≤ 0x20`*, e o
`trim()` padrão das linguagens fecha **1 a 3** — só o do Java concorda. O
spec foi escrito contra o comportamento de **uma** delas, e quem usasse a
biblioteca erraria em três de quatro.]],
      itens_no_plano = 5,
      planejadas = 5,
      feitas = {
        "Dart",  -- dart/sincroniza.dart: o nucleo pela QUINTA vez, e o P08
                 -- fecha 5/5. Identico ao Java byte a byte nos 8 cenarios na
                 -- primeira rodada, com as tres propriedades valendo.
                 --
                 -- NAO SOBE AS DISTINTAS: o Dart ja conta no P04
                 -- (ts/.../view.dart). Fechar o P08 move o total por projeto,
                 -- nao a cobertura de linguagem -- sao eixos diferentes.
                 --
                 -- Dart 3.14.0 do repositorio apt OFICIAL do Google. O SDK
                 -- nao esta no apt do Ubuntu: os pacotes com "dart" no nome
                 -- de la sao a biblioteca de robotica DART e o Dart Sass.
                 --
                 -- O QUE ELE ACRESCENTA: o quarto dado do trim(), e o placar
                 -- fecha 1 A 3 --
                 --
                 --   Java    trim()                            remove  SIM
                 --   Kotlin  trim()                            remove  nao
                 --   Swift   trimmingCharacters(.whitespaces)   remove  nao
                 --   Dart    trim()                            remove  nao
                 --
                 -- e isso diz algo sobre o SPEC e nao sobre as linguagens: a
                 -- regra normativa ("preenchimento e qualquer byte <= 0x20")
                 -- coincide exatamente com o trim() do JAVA, e tres das
                 -- quatro discordam dela por omissao. O spec foi escrito
                 -- contra o comportamento de UMA delas. Quem implementasse
                 -- "usando a biblioteca" erraria em tres de quatro.
                 --
                 -- O QUE ELE NAO ACRESCENTA, medido e rotulado: a String do
                 -- Dart e UTF-16 como a do Java, entao a armadilha de
                 -- grapheme cluster do Swift NAO se repete -- "e"+U+0301 da
                 -- 1 no Swift e 2 no Dart e no Java. E uma concordancia que
                 -- vem DE GRACA, e dizer isso vale mais que insinuar o
                 -- contrario.
                 --
                 -- E O QUE NAO ESTA AQUI: o plano prometia tamanho de
                 -- binario, tempo de startup e FIDELIDADE DE UI. Das quatro,
                 -- uma esta feita -- o nucleo. Nao ha Flutter, widget, APK
                 -- nem tela, e o ROADMAP marca essa tabela como NAO
                 -- CUMPRIDA.
        "Swift",  -- swift/Sincroniza.swift: o nucleo pela QUARTA vez, e
                  -- identico ao Java byte a byte nos 8 cenarios na primeira
                  -- rodada, com as tres propriedades valendo.
                  --
                  -- `swiftlang` 6.1.3 do apt do Ubuntu. Sem Xcode, sem
                  -- SwiftUI, sem IPA -- o nucleo de juncao e a unica parte
                  -- verificavel sem aparelho, e o repositorio declara isso.
                  --
                  -- ESTE ITEM ESTAVA MARCADO COMO BLOQUEADO POR ERRO MEU. A
                  -- declaracao da suite dizia "faltam Swift (sem toolchain
                  -- gratuito aqui)", e era falso: o pacote esta no apt,
                  -- livre e sem cadastro. Classifiquei sem rodar
                  -- `apt-cache policy`.
                  --
                  -- O QUE SO O SWIFT ACRESCENTA: o terceiro dado da
                  -- divergencia de trim() que o c08 mede. O spec fixa
                  -- "preenchimento e qualquer byte <= 0x20", e:
                  --
                  --   Java   trim()                       remove 0x01  SIM
                  --   Kotlin trim()                       remove 0x01  nao
                  --   Swift  .trimmingCharacters(.whitespaces)         nao
                  --
                  -- `.whitespaces` e um conjunto UNICODE, e 0x01 nao e
                  -- espaco em Unicode. Medido: o valor cru de 7 bytes sai
                  -- com 5 pelo spec e com 7 pela biblioteca. Entao o trim
                  -- de biblioteca do Swift esta ERRADO para este spec, e o
                  -- apara() e uma desigualdade sobre bytes escrita a mao --
                  -- uma desigualdade nao pode discordar de si mesma.
                  --
                  -- E UMA ARMADILHA QUE E SO DELE: `Character` em Swift e um
                  -- extended grapheme cluster. A mesma string "e" + U+0301
                  -- da QUATRO contagens:
                  --
                  --   s.count (graphemes)      1
                  --   s.unicodeScalars.count   2
                  --   s.utf16.count            2
                  --   s.utf8.count             3
                  --
                  -- Num formato de largura fixa em BYTES isso decide o
                  -- parse: Java corta por code unit UTF-16, C por byte,
                  -- Swift por grapheme. Por isso o leLog() trabalha em
                  -- [UInt8] e nunca indexa String por Character.
        "Objective-C",  -- objc/sincroniza.m: o par do Java, o iOS legado.
                        -- Tambem identico byte a byte nos 8 cenarios.
                        --
                        -- Sem Xcode nem Clang da Apple: GCC 15.2.0 com o
                        -- Foundation do GNUstep 1.31.1. A diferenca para o
                        -- Objective-C de hoje nao e de VERSAO, e de ERA, e
                        -- foi medida recurso a recurso com um programa
                        -- minimo por linha:
                        --
                        --   @"literal", @selector, @try      SIM
                        --   for (id x in colecao)            SIM  (2006)
                        --   propriedade.ponto                SIM  (2006)
                        --   @[] @{} @(42)                    NAO  (Clang 2012)
                        --   colecao[0]                       NAO  (Clang 2012)
                        --   @autoreleasepool                 NAO
                        --   blocos ^{ }                      NAO
                        --
                        -- O GCC implementou as adicoes de 2006 e nunca os
                        -- literais nem os blocos da era Clang. Ter MEDIDO
                        -- isso antes de escrever evitou achar cada limite
                        -- por tentativa e erro -- a primeira sonda morreu
                        -- em @autoreleasepool, e o proprio GCC sugeriu
                        -- NSAutoreleasePool.
                        --
                        -- Sem blocos, o comparador de precedencia TEM de ser
                        -- um metodo do objeto. E como NSMutableDictionary
                        -- nao tem ordem de insercao, o porte itera sobre as
                        -- CHAVES ORDENADAS em vez de fingir que tem --
                        -- ganho acidental: o resultado deixa de depender de
                        -- ordem nenhuma.
        "Kotlin",  -- kotlin/Sincroniza.kt: o MESMO nucleo, e a saida sai
                   -- identica ao Java byte a byte nos 8 cenarios. Num app
                   -- real essa duplicacao existe de verdade -- o legado em
                   -- Java e o codigo novo em Kotlin convivem -- e "os dois
                   -- concordam?" e a pergunta que ninguem faz ate perder
                   -- dados.
                   --
                   -- Sondar as duas ANTES de escrever achou uma divergencia
                   -- real: o trim() do Java remove todo char <= 0x20, de
                   -- controle inclusive; o do Kotlin usa Char.isWhitespace()
                   -- e deixa 0x01 passar. Com espaco comum os dois
                   -- concordam, e "concordam nos dados que temos" e a
                   -- garantia que este portfolio recusa.
                   --
                   -- A correcao foi em TRES lugares e nenhum e comentario: o
                   -- spec passou a FIXAR a regra <= 0x20; o porte escreve o
                   -- predicado do Java a mao; e o cenario c08 tem um byte de
                   -- controle, com uma variante que TEM de divergir.
                   --
                   -- A primeira versao dessa prova nao provava nada: o sed
                   -- que gerou a defeituosa renomeou a PROPRIA funcao
                   -- auxiliar, e as chamadas seguiam indo para a semantica do
                   -- Java com outro nome. Ela concordou. Uma mutacao que nao
                   -- muta devolve um verde que PARECE informacao.
                   --
                   -- O kotlinc do apt e 1.3-SNAPSHOT, de 2019, e a restricao
                   -- e concreta: maxWithOrNull nao existe (entrou no 1.4).
        "Java",  -- java/Sincroniza.java: o nucleo de sincronizacao, que e o
                 -- papel que o plano da a Java -- o MODULO LEGADO, a
                 -- realidade de todo app Android com mais de cinco anos.
                 --
                 -- O projeto comeca pelo que custa dados do usuario, e nao
                 -- pela tela: a juncao de logs offline. Tres niveis que nao
                 -- se misturam -- resposta certa contra esperado/ DERIVADO
                 -- DO SPEC a mao, independencia de ordem sobre todas as n!
                 -- permutacoes mais idempotencia, e a prova de que o
                 -- verificador REPROVA uma implementacao com defeito.
                 --
                 -- A derivacao a mao achou DOIS defeitos de uma vez: a regra
                 -- da lapide comparava com a precedencia completa em vez de
                 -- so o relogio (o c03 devolvia a edicao no lugar de
                 -- APAGADO), e o gerador tinha seq repetido, fazendo o c06
                 -- perder um evento em silencio.
                 --
                 -- E uma promessa MINHA caiu: o spec prometia testar
                 -- ASSOCIATIVIDADE, que nao e bem-tipada aqui -- a juncao
                 -- recebe logs e devolve ESTADO, e estado nao e log. Para
                 -- juncao n-aria a pergunta certa e independencia de ordem.
                 -- A correcao foi tirar a promessa, nao fingir o teste.
      },
      --
      -- Nao falta nenhuma das 5: o P08 esta completo em 2026-12-05.
      --
      -- E A GUARDA DO "Faltam" PEGOU A MINHA PROPRIA OMISSAO, vinte
      -- minutos depois de eu a escrever: esta linha dizia "Faltam Swift
      -- e Dart" logo depois de eu ter acrescentado o Swift em `feitas`,
      -- no mesmo bloco, na mesma sessao. Pela segunda vez no mesmo dia.
      --
      -- Isso nao e um elogio a guarda e sim a prova da necessidade dela:
      -- eu sabia que o defeito existia, eu tinha acabado de escrever o
      -- codigo que o detecta, e cometi o defeito de novo na edicao
      -- seguinte. Prosa ao lado de lista descola, sempre.
      --
      -- ESTE COMENTARIO ESTAVA ERRADO DE DUAS FORMAS, e ficou verde por
      -- muitas rodadas. Ele dizia:
      --
      --   "Faltam Kotlin, Swift, Objective-C e Dart. Kotlin (1.3.31) e
      --    Objective-C (gobjc) ESTAO no apt (...); Swift exige baixar o
      --    toolchain"
      --
      -- 1. Kotlin e Objective-C estao em `feitas` LOGO ACIMA. O
      --    comentario listava como faltando duas linguagens que o
      --    proprio bloco declara prontas.
      --
      -- 2. "Swift exige baixar o toolchain" e FALSO: o pacote
      --    `swiftlang` 6.1.3 esta no apt do Ubuntu, livre e sem
      --    cadastro. Eu classifiquei o Swift como bloqueado SEM
      --    SONDAR o apt, e a classificacao errada custou o item.
      --
      -- O (1) e detectavel, e agora e detectado: o cobertura.lua le
      -- este arquivo como TEXTO e falha se um nome na lista depois de
      -- "Faltam" tambem estiver em `feitas` do mesmo projeto.
      --
      -- O (2) nao tem guarda possivel -- nenhum programa sabe o que eu
      -- deixei de sondar. O que resta e a regra: antes de escrever
      -- "bloqueado", rodar `apt-cache policy`.
      --
      -- Dart ja conta no P04 (view.dart), entao fecha-lo aqui nao sobe
      -- as linguagens distintas.
      --
      -- NADA aqui vai para um aparelho: nao ha SDK do Android nem Xcode
      -- nesta maquina. A tabela LOC/startup/tamanho que o ROADMAP promete
      -- esta marcada como NAO CUMPRIDA, e nao como feita.
    },
    P09 = {
      nome = "silicon",
      em_poucas_palavras = [[
**A peça que faz as contas dentro de um processador.**

Todo processador tem, lá no fundo, um circuito que soma, subtrai e compara
números. Ele se chama **ALU** (*unidade lógico-aritmética*), e é a peça sobre a
qual todo o resto é construído.

Circuito não se programa: ele se **descreve**. Existem linguagens só para
isso, e elas vêm de duas culturas de engenharia diferentes que quase não
conversam.

Aqui a mesma ALU é descrita **três vezes**, nessas três linguagens, e um
programa confere se as três fazem a **mesma conta**: 5400 operações, e o
resultado precisa bater **exatamente** — número inteiro ou bate ou não bate.

Para duas delas o projeto vai além de testar: ele **prova matematicamente** que
são equivalentes para **todas** as entradas possíveis, não só para as 5400
testadas.]],
      ferramentas = [[
Hardware descrito em três linguagens, **simulado sem FPGA**. `iverilog` e
`verilator` simulam Verilog por dois caminhos independentes (dois simuladores
que podem discordar, e a discordância seria o achado), `ghdl` simula VHDL, e
`yosys` faz **prova formal de equivalência** por SAT — não comparação de
amostras, mas demonstração para **todas** as entradas. `tcl` dirige essa
prova, porque Tcl é a linguagem real de *tooling* de EDA.

Para o firmware: `gcc-riscv64-unknown-elf` compila e `qemu-user` **executa**
Assembly RISC-V na própria ISA. E `micropython` roda a mesma ALU no
interpretador que caberia num microcontrolador.]],
      desenvolvimento = [[
4200 casos (5400 com o corpus completo), igualdade **exata** — a ALU é
inteira, e inteiro ou bate ou não bate. A referência é em C, e há uma segunda
em Python como **terceira voz**: se a referência em C tivesse um erro, as três
descrições de hardware poderiam concordar com ela e estarem todas erradas
juntas, com placar verde.

O corpus inclui **seletores inválidos de propósito** (`0x9`, `0xf`), e a
suíte **falha** se eles estiverem ausentes — porque o que a ALU faz diante de
uma operação *indefinida* também é parte da especificação, e hardware que faz
qualquer coisa ali é hardware não verificado.

O MicroPython trouxe o eixo que o plano pedia, em bytes: o idioma normal do
Python — acumular numa lista e `join` — **não cabe** no heap padrão
(`MemoryError` em **48.600 bytes**, numa máquina com gigabytes livres), e a
correção não foi aumentar o heap, foi trocar para fluxo.]],
      itens_no_plano = 10,
      planejadas = 8,
      feitas = {
        "Python", -- micropython/alu.py e python/compara.py.
                  --
                  -- O ITEM DO PLANO ERA "MicroPython", e ele esta cumprido:
                  -- o micropython/alu.py roda a ALU inteira no MicroPython
                  -- 1.26.1, identica a referencia em C nos 5400 casos.
                  --
                  -- MAS ESTA REGISTRADO COMO "Python", DE PROPOSITO. O
                  -- MicroPython nao e outra linguagem: ele IMPLEMENTA a
                  -- linguagem Python (um subconjunto dela). Registra-lo como
                  -- "MicroPython" levaria as distintas de 101 para 102 sem
                  -- que nada de novo tivesse entrado -- exatamente o que a
                  -- guarda de sufixo-entre-parenteses do cobertura.lua existe
                  -- para impedir, so por um buraco que ela nao cobre.
                  --
                  -- E NAO alarguei a guarda, porque a regra obvia ("um nome
                  -- termina com outro") daria falso positivo em
                  -- SystemVerilog/Verilog -- que sao duas linguagens
                  -- legitimas, as duas DESTE projeto. A propria guarda diz
                  -- que nao tenta adivinhar sinonimos, e ela esta certa.
                  --
                  -- O caso e diferente do Octave, registrado no p05 como
                  -- distinto com a nota "(dialeto MATLAB)": o Octave e uma
                  -- linguagem separada compativel com MATLAB, enquanto o
                  -- MicroPython se propoe a SER Python.
                  --
                  -- O ACHADO: o idioma normal do CPython -- acumular numa
                  -- lista e `join` no fim -- NAO CABE no heap padrao do
                  -- MicroPython. 5400 casos dao
                  --
                  --   MemoryError: memory allocation failed, allocating
                  --   48600 bytes
                  --
                  -- numa maquina com gigabytes livres. A correcao nao foi
                  -- aumentar o heap (num microcontrolador nao ha
                  -- `-X heapsize`): foi trocar o idioma para FLUXO, com
                  -- memoria constante.
                  --
                  -- E o eixo que o plano pedia, medido sobre o MESMO arquivo
                  -- nos dois interpretadores:
                  --
                  --   CPython 3.14       10,1 MB RSS   0,07 s   7,2 MB
                  --   MicroPython 1.26    5,1 MB RSS   0,19 s   0,8 MB
                  --
                  -- nove vezes menor, metade da memoria, seis vezes mais
                  -- lento.
        "Makefile",  -- Makefile + tools/mede_incremental.sh: o BUILD como
                   -- grafo de dependencias, e nao como sequencia.
                   --
                   -- O verifica.sh reconstruia tudo a cada execucao, porque um
                   -- script e uma sequencia. Isso funciona, e esconde um erro
                   -- inteiro de classe: o corpus DEPENDE do gerador, e essa
                   -- relacao existia so na ordem das linhas 59 e 60. Se a
                   -- ordem quebrasse, o sintoma seria conferir a nova
                   -- referencia contra o corpus ANTIGO -- e passar.
                   --
                   -- Tres propriedades medidas com `make -n`, que imprime o
                   -- plano sem executar (entao nao cronometra nada e nao varia
                   -- com a carga da maquina):
                   --   plano vazio com tudo em dia      -> converge
                   --   touch alu.v -> so iverilog       -> isolamento
                   --   touch referencia.c -> gera+roda  -> transitividade
                   --
                   -- E as tres podem falhar: `make mutantes`.
                   --
                   -- M2 NASCEU INCAPAZ DE MUTAR. Eu o escrevi ao contrario --
                   -- tb_icarus passando a depender dos outros fontes. A
                   -- checagem continuou verde e ESTAVA CERTA: acrescentar
                   -- dependencias a um alvo faz ELE ser refeito quando ELAS
                   -- mudam, nao o contrario. Mutei a aresta na direcao oposta
                   -- a da afirmacao. Terceira mutacao incapaz de mutar neste
                   -- portfolio.
                   --
                   -- Dois defeitos antes de rodar uma vez:
                   --
                   -- (1) O ALVO QUE A RECEITA NUNCA CRIA. Minha regra de VHDL
                   -- era `build/ghdl/tb_alu:` com `ghdl -e -o $@`. O
                   -- verifica.sh JA explicava: backend MCODE, `ghdl -e` nao
                   -- produz binario. O efeito e pior que o -o inutil -- um
                   -- alvo que nao aparece esta SEMPRE velho, entao o VHDL
                   -- seria reanalisado sempre, destruindo em silencio a
                   -- propriedade incremental que o arquivo existe para
                   -- declarar. Saida: arquivo-selo build/ghdl/.analisado.
                   --
                   -- (2) `CC ?= gcc` E UM NO-OP. O make -n mostrou `cc`. O ?=
                   -- so atribui se a variavel nao estiver definida, e o make
                   -- PREDEFINE CC = cc (e CXX, AR, RM). Dava no mesmo por
                   -- acidente, porque no Debian cc e link para gcc.
                   --
                   -- A fronteira e o conteudo: um Makefile e bom em "o que
                   -- depende de que" e ruim em "afirme isto e diga POR QUE" --
                   -- sem secoes, sem placar, para no primeiro erro. Por isso o
                   -- shell das medicoes esta em tools/*.sh e nao em receitas.
        "Assembly RISC-V",  -- asm/alu.S: a ISA como AUTORIDADE, e nao mais um
                   -- porte. 4200 de 4200 identicos na primeira execucao.
                   --
                   -- As tres descricoes de hardware eram conferidas contra
                   -- c/referencia.c, que e uma LEITURA MINHA da
                   -- especificacao. A referencia em Python confere a em C e as
                   -- duas concordam -- mas as duas sao minhas. Se eu tivesse
                   -- lido errado, as cinco concordariam e estariam erradas
                   -- juntas. Mesmo problema que o Maxima resolveu no p05.
                   --
                   -- Agora cada operacao e executada pela INSTRUCAO
                   -- correspondente, num emulador independente escrito por
                   -- outras pessoas.
                   --
                   -- O ACHADO: a mascara de 5 bits dos deslocamentos esta no
                   -- SILICIO. O C escreve `& 31` a mao (sem isso, `x << 32` e
                   -- comportamento INDEFINIDO: x86 mascara e devolve x, ARM
                   -- devolve zero); Verilog e VHDL escrevem `b[4:0]`; o
                   -- Assembly nao escreve nada, porque `sll rd, rs1, rs2` usa
                   -- rs2[4:0] por definicao da codificacao. Das quatro, e a
                   -- unica em que a regra nao precisa ser reafirmada.
                   --
                   -- Provado por mutacao POSITIVA: acrescentar a mascara a mao
                   -- nao pode mudar nada, e o corpus tem 909 deslocamentos com
                   -- b >= 32 -- a suite CONTA esses casos em vez de supor que
                   -- existem. Negativas: srl->sra diverge em 134, slt->sltu em
                   -- 173.
                   --
                   -- E um comentario meu estava ERRADO: eu afirmava que `sra`
                   -- em vez de `srl` no escreve_hex8 faria valores negativos
                   -- sairem como ffffffff... A saida ficou identica, porque o
                   -- `andi 0xF` seguinte descarta exatamente os bits em que as
                   -- duas diferem. Mutacao incapaz de mutar, retirada da suite
                   -- com a razao. O comentario foi corrigido, nao apagado.
                   --
                   -- Sem libc por NECESSIDADE: nao ha libc rv32 empacotada, e
                   -- o programa fala com o kernel por ecall. Efeito colateral
                   -- bom: o parser de hex e a formatacao sao codigo RV32I
                   -- visivel, e o arquivo mede a linguagem, nao a libc.
                   --
                   -- qemu-riscv32 e nao spike: o spike desta distribuicao
                   -- responde --help com saida VAZIA e trava sem argumento.
        "Verilog",        -- alu.v: `>>>` so e aritmetico com $signed(), sem aviso
        "SystemVerilog",  -- alu.sv: always_comb EXIGE o que always @(*) so sugere
        "VHDL",           -- alu.vhd: signed/unsigned sao TIPOS, misturar nao compila
        "C",              -- referencia.c: o espelho, com as mesmas armadilhas de sinal
        "Tcl",            -- tcl/equivalencia.tcl: a lingua do ferramental de
                          -- silicio (Vivado, Quartus, OpenROAD, Yosys), aqui
                          -- fazendo o que faz na industria: DIRIGINDO a
                          -- ferramenta.
                          --
                          -- E subiu o projeto um nivel: de equivalencia por
                          -- SIMULACAO (4200 vetores) para PROVA FORMAL por
                          -- miter + SAT -- 6789 variaveis, 18751 clausulas,
                          -- cobrindo as 2^68 entradas. A ALU e combinacional,
                          -- o que torna isso possivel.
                          --
                          -- O solver REPROVA a alu_defeituosa.v e exibe a
                          -- entrada que separa: sel=2 (SLT), `a` positivo e
                          -- `b` negativo -- exatamente a armadilha que o
                          -- arquivo documenta. Ninguem escolheu esse vetor.
                          --
                          -- DOIS achados do Tcl-no-Yosys:
                          --
                          --  1. `prep -top miter` antes do `sat` fazia a
                          --     prova COLAPSAR para 2 variaveis e 4 clausulas
                          --     e ainda imprimir SUCCESS. Um miter mal
                          --     construido daria o mesmo verde. Trocado por
                          --     `hierarchy`, e o script agora LE o tamanho do
                          --     problema no log e recusa provas vazias;
                          --
                          --  2. ONZE dos doze passes testados do Yosys somem
                          --     no modo Tcl -- proc, rename, read, eval,
                          --     trace, exec, history, info, split, select,
                          --     stat sao built-in do Tcl e ofuscam o passe,
                          --     sem aviso. So `write` escapa. A forma segura
                          --     e `yosys <passe>`.
                          --
                          -- O VHDL NAO entra na prova: exige o
                          -- ghdl-yosys-plugin, ausente nesta maquina.
      },
      -- A ALU do RV32I, 4200 casos, QUATRO simulacoes de TRES linguagens: o
      -- mesmo Verilog passa por Icarus (interpreta) e Verilator (traduz para
      -- C++). Dois mecanismos independentes concordando dizem que o resultado
      -- nao depende de um simulador.
      --
      -- Python entra na soma do P09? NAO. O `compara.py` roda a ALU de novo
      -- como terceira opiniao sobre a REFERENCIA, e isso e verificacao, nao
      -- implementacao -- contar seria inflar. O Python ja conta no P05 e P10.
      --
      -- O C conta porque e uma das implementacoes comparadas, nao a cola.
      --
      -- O projeto prova EQUIVALENCIA FUNCIONAL por simulacao. Nada foi para
      -- FPGA, e o README diz isso com todas as letras.
      --
      -- E o conjunto prova que DETECTA: `alu_defeituosa.v` tem duas
      -- armadilhas de proposito, e o passo passa quando a comparacao falha.
    },
    P10 = {
      nome = "query-lab",
      em_poucas_palavras = [[
**A mesma pergunta feita a um banco de dados, de oito jeitos.**

A pergunta é concreta: *dentro de uma rede de pessoas, quem são os amigos de
amigos que movimentaram dinheiro?* Qualquer rede social ou banco faz esse tipo
de consulta o tempo todo.

O que muda é **como** você pergunta. Existem linguagens de consulta
diferentes, e três maneiras bem distintas de guardar os dados: em tabelas, em
grafo (pontos ligados por linhas) e em formato de documento.

Aqui a mesma pergunta é escrita em **oito linguagens**, sobre os três modelos,
e todas têm de devolver **a mesma resposta** — verificado por programa.

O interessante não é qual é mais rápida: é que *"a mesma pergunta"* é uma
afirmação que precisa ser provada, e às vezes não se sustenta.]],
      ferramentas = [[
A mesma pergunta respondida em oito linguagens sobre **três motores de
dados**: `sqlite3` (embutido), `postgresql` (servidor) e processamento em
arquivo. A escolha de ter três é o conteúdo — a mesma consulta em SQL não dá
o mesmo plano, nem o mesmo custo, nem às vezes o mesmo resultado, e é aí que
mora a surpresa.

`jq` entra como a ferramenta de consulta sobre JSON, e GraphQL como a camada
que reformula a pergunta. O ponto não é qual é mais rápido: é que *"a mesma
pergunta"* é uma afirmação que precisa de verificação.]],
      desenvolvimento = [[
Oito implementações, uma resposta esperada, e comparação direta. O projeto
não aceita "aproximadamente igual": agregação sobre os mesmos dados é
determinística, e qualquer divergência é defeito ou achado — nunca ruído.

O `roda.sh` **para o PostgreSQL do sistema antes de subir o seu**, para que a
suíte não dependa do estado da sua máquina — essa é a diferença entre um teste
e uma coincidência.]],
            -- 8 -> 9: o ROADMAP foi EMENDADO, e nao contornado. O projeto se
      -- propoe a comparar MODELOS DE DADOS, e faltava o quarto -- o
      -- documento, que e o mais comum em producao hoje. Lacuna do plano
      -- original, nao acrescimo para engordar a contagem.
      --
      -- O cobertura.lua recusou a 9a linguagem com 8 planejadas, que e o
      -- comportamento certo: a alternativa seria eu subir `planejadas` em
      -- silencio e o ROADMAP ficar mentindo.
      itens_no_plano = 9,
      planejadas = 9,
      feitas = {
        "jq",  -- jq/alcance.jq: o QUARTO modelo de dados do projeto, e o unico
               -- que nao estava no plano. O p10 comparava relacional, grafo e
               -- RDF; faltava o DOCUMENTO, que e o mais comum em producao.
               --
               -- O jq e o caso extremo dele: sem esquema, sem indice, sem
               -- otimizador e sem EXPLAIN. As outras secoes da suite trazem o
               -- plano de cada motor; esta nao traz, e a AUSENCIA e a
               -- informacao.
               --
               -- As tres dificuldades que o sql/alcance.sql declara --
               -- espelhar a aresta, controlar o ciclo, contar os saltos --
               -- reaparecem todas em jq, num paradigma sem relacao com SQL.
               -- E a tese do projeto medida outra vez: a dificuldade esta no
               -- MODELO, nao na sintaxe. O jq acrescenta uma quarta: nao ha
               -- estado mutavel, e o conjunto de visitados tem de ser passado
               -- adiante a cada passo.
               --
               -- Contraste deliberado com o bc do p13: o bc NAO tem string e
               -- o shell tem de recortar o registro; o jq tem, e parseia o
               -- proprio CSV. A suite verifica que nenhum cut/awk/python
               -- entra no caminho, porque sem isso ela mediria o shell.
               --
               -- O ACHADO: o mutante que remove o espelhamento da aresta NAO
               -- muda a resposta partindo da Ana -- e nem em jq nem em SQL,
               -- medido nos dois. A Ana tem o menor id e o esquema declara
               -- CHECK (a < b), entao toda travessia a partir dela sobe de id
               -- por RESTRICAO e nenhuma aresta e atravessada ao contrario. A
               -- dificuldade numero 1 do projeto nunca era exercida por
               -- nenhuma implementacao. Partindo da Gabi: 7 pessoas com
               -- espelho, 2 sem.
               --
               -- Por isso o no inicial e PARAMETRO. Nao e generalidade
               -- gratuita: e o que torna a guarda verificavel.
               --
               -- PENDENTE e declarado: Cypher, SPARQL, GraphQL e Python
               -- continuam exercitando so a partir da Ana.
        "Python",   -- referencia.py: o BFS sem magica que as outras 7 conferem
        "SQL",      -- alcance.sql: o MESMO arquivo em SQLite e PostgreSQL
        "PL/pgSQL", -- transferir.sql: atomicidade, e a classe QL de ERRCODE
        "Cypher",   -- alcance.cypher: travessia como primitiva, em Kuzu
        "SPARQL",   -- alcance.rq: o padrao NAO limita repeticao, e a inferencia
        "GraphQL",  -- esquema.graphql: o que o modelo NAO expressa, medido
        "T-SQL",    -- transferir.sql: um ROLLBACK aninhado DESTROI a transacao
                    -- do chamador (medido); 11 casos
        "PL/SQL",   -- transferir.sql: SELECT INTO e estrito por padrao, e todo
                    -- DDL faz COMMIT (medido); 11 casos
      },
      -- As 8 estao feitas. As imagens sao de 2,21 GB (SQL Server) e 13,8 GB
      -- (Oracle), MEDIDAS -- o registro antigo dizia 1,5 e 2,5, e o do Oracle
      -- errava por mais de cinco vezes.
      --
      -- O CI roda OS DOIS, o Oracle num job separado.
      --
      -- Eu havia dispensado o PL/SQL do CI dizendo que 13,8 GB "nao cabem nos
      -- ~14 GB do runner". Acrescentei um passo que mede o disco para dar
      -- evidencia a isso, e ele mediu 91 GB LIVRES -- refutando a afirmacao
      -- que eu fui buscar nele. O job separado existe pelo tempo do download,
      -- nao pelo espaco.
    },
    P11 = {
      nome = "chain",
      em_poucas_palavras = [[
**Um programa que guarda dinheiro e não pode ser consertado depois.**

Um *contrato inteligente* é um programa que vive numa blockchain. Ele recebe e
devolve dinheiro de verdade, e tem uma característica brutal: **depois de
publicado, não dá para corrigir**. Um erro de arredondamento vira prejuízo
permanente.

Aqui um "cofre" simples — que aceita depósitos e saques — é escrito **duas
vezes**, em duas linguagens diferentes com filosofias de segurança opostas, e
as duas são executadas **no mesmo estado, lado a lado**, com milhares de
sequências de operações sorteadas.

E há uma **terceira voz**: um sistema de álgebra que calcula o valor
**exato**. Porque quando as duas versões concordam, elas podem estar erradas
**juntas** — e aritmética com casas decimais truncadas é exatamente onde
contratos perdem dinheiro.]],
      ferramentas = [[
O mesmo cofre em **Solidity e Vyper**, com *fuzzing* diferencial. As duas
rodam na mesma EVM, então a comparação isola a **linguagem** — e o modelo de
segurança diferente de cada uma é exatamente o que o `diff` revela.

A ferramenta mais importante é a terceira: **`pari-gp`**, um sistema de
álgebra computacional, serve de **autoridade aritmética**. Quando Solidity e
Vyper concordam, podem estar errados juntos — aritmética de ponto fixo com
divisão truncada é onde contratos perdem dinheiro. O PARI/GP calcula o valor
**exato**, e não tem como errar do mesmo jeito.]],
      desenvolvimento = [[
Catorze casos dirigidos e **200 sequências de fuzzing semeado** (2000 na
CI, com outra semente — porque reusar a semente é testar o mesmo caminho duas
vezes). E **duas divergências são exigidas**: o Vyper *tem de* recusar laço
ilimitado, e o cofre sem guarda *tem de* ser drenável. Um verificador que só
confirma o que já funciona não mede nada.

Este repositório era um esqueleto vazio até 2026-12-01. Três itens do plano
(Move, Cairo, Rust/Solana) seguem pendentes, e o motivo está declarado: eles
exigem **executar binários de toolchain baixados**, o que o ambiente de
desenvolvimento nega por política de permissão — não por custo.]],
      itens_no_plano = 6,
      planejadas = 5,  -- o 6o item do plano e o harness diferencial, nao uma
                       -- linguagem: ele e Python, que ja conta no P05 e P10.
      feitas = {
        "PARI/GP",  -- gp/exato.gp + python/contra_exato.py: a TERCEIRA VOZ,
                   -- porque concordancia nao e correcao.
                   --
                   -- O projeto comparava Solidity com Vyper na mesma EVM. E
                   -- forte, e e concordancia: as duas emitem as MESMAS
                   -- instrucoes SDIV e SMOD, entao um erro de entendimento
                   -- sobre negativos apareceria identico nas duas e invisivel
                   -- ao diferencial.
                   --
                   -- O gp/exato.gp nao executa EVM nenhuma: calcula o saldo em
                   -- inteiros EXATOS E ILIMITADOS a partir da especificacao
                   -- escrita, e e a AUTORIDADE. Os 14 casos dirigidos
                   -- concordam com ele, e nao apenas entre si.
                   --
                   -- ACHADO: a ferramenta trazida como verdade exata DISCORDA
                   -- da EVM por padrao.
                   --     -7 div 2 -> PARI -4 (piso)   | EVM -3 (trunca)
                   --     -7 mod 2 -> PARI  1 (nao-neg)| EVM -1 (dividendo)
                   -- Os dois operadores obvios erram, e erram exatamente nos
                   -- casos negativos, que sao os que o projeto testa. Uma
                   -- verdade de referencia assim seria PIOR que nenhuma,
                   -- porque carregaria autoridade. O modelo usa
                   -- truncate(a/b) sobre o racional exato.
                   --
                   -- E a mesma armadilha que o README ja registrava do lado
                   -- Python (-98 // 2 dava -49 nas tres e nao provava nada,
                   -- porque -98 e par). O PARI/GP entrou na tabela existente
                   -- AO LADO do Python, no mesmo lado errado.
                   --
                   -- A guarda pode falhar: --mutante troca truncamento por
                   -- piso e e detectado em 3 casos. O mutante e GERADO por
                   -- substituicao, nao versionado -- um arquivo paralelo
                   -- ficaria defasado e passaria a ser detectado por outro
                   -- motivo, ou por nenhum.
                   --
                   -- O que so o inteiro ilimitado enxerga: (1) o produto
                   -- intermediario estoura por si no Solidity 0.8 mesmo
                   -- quando o resultado caberia, e decidir isso exige o
                   -- produto EXATO; (2) int256.min / -1 vale 2^255 e nao
                   -- cabe -- sem o teto a mao, o modelo acusaria os dois
                   -- contratos de errados quando o errado seria o modelo.
                   --
                   -- Sintaxe: o GP le por LINHA LOGICA e precisa de { } para
                   -- expressoes multilinha. Sem elas ele PULA o arquivo, e o
                   -- erro seguinte e pior -- em PARI variavel indefinida nao
                   -- e erro, e um POLINOMIO, e o sintoma vira
                   -- "incorrect type in gtos (t_POL)" numa linha sa.
        "Solidity", -- Cofre.sol: a referencia, e o guarda de reentrancia
                    -- escrito a MAO -- tres linhas de `modifier` que o cofre
                    -- sem elas deixa drenar 3 ETH que nao sao do atacante
        "Vyper",    -- cofre.vy: 36% MENOS bytecode (1278 contra 2010), e NAO
                    -- TEM `/` para inteiros. O operador e `//`, do Python, com
                    -- a semantica da EVM: -7 // 2 da -3 aqui e -4 em Python,
                    -- e nada avisa. `@nonreentrant` e uma decoracao onde o
                    -- Solidity precisa de tres linhas.
      },
      -- Faltam Move, Cairo e Rust-para-VM-nao-EVM. Nenhum depende de cadastro:
      -- scarb (Cairo) e os CLIs de Move e Solana sao downloads publicos.
      --
      -- O p11 era scaffold VAZIO antes de 2026-12-01. A suite tem 14 casos
      -- dirigidos, 200 sequencias de fuzzing semeado (2000 no CI, com outra
      -- semente) e DUAS divergencias exigidas: o Vyper tem de recusar laco
      -- ilimitado, e o cofre sem guarda tem de ser drenavel.
    },

    P12 = {
      nome = "toolbelt",
      em_poucas_palavras = [[
**As ferramentas que cuidam do próprio portfólio.**

Este é o único dos catorze cujo "usuário" é o portfólio em si. Ele faz o
trabalho chato que, se fosse feito à mão, estaria errado: **conta as
linguagens** de todos os projetos, confere se o plano e a realidade combinam, e
audita os arquivos de automação dos outros treze repositórios.

E o mais importante: ele **se recusa a contar errado**. Se dois nomes de
linguagem forem a mesma coisa escrita de dois jeitos, ele falha em vez de
somar os dois. Se um projeto disser *"falta X"* numa linha e listar X como
pronto na linha de cima, ele falha e aponta o arquivo.

Essa última guarda, ao ser escrita, encontrou **três projetos** com esse
defeito — e pegou o erro do próprio autor vinte minutos depois.

Cada ferramenta está na linguagem que é a escolha natural daquele terreno, e
não na mais moderna.]],
      ferramentas = [[
Este repositório é a **higiene do próprio portfólio**, e as ferramentas
refletem isso. `lua5.4` roda o `registro.lua` e o `cobertura.lua`, que são a
**fonte de verdade da contagem de linguagens** — inclusive do número que
aparece neste bloco. `m4` gera regras de build por macro, `nix` dá o ambiente
reprodutível, `tcl` e `expect` automatizam interação, e o
`libreoffice-script-provider-python` dá **LibreOffice Basic** — que entrou no
lugar do VBA, porque VBA exige Microsoft Office, que é **pago**, e a regra
declarada é não usar nada pago.

A macro **não** usa `Option VBASupport`, de propósito: o objetivo é a API
nativa UNO, não VBA fingido.]],
      desenvolvimento = [[
O `cobertura.lua` não conta linguagens: ele **se recusa** a contar errado.
Ele falha quando dois nomes diferem só por sufixo entre parênteses (o que já
inflou a contagem de 92 para 93 de graça com `WebAssembly (WAT)`), e falha
quando o comentário *"Faltam X"* de um projeto lista algo que está na lista
de feitos ao lado.

Essa segunda guarda achou **três projetos** contraditórios na primeira rodada
— e pegou a **omissão do próprio autor** vinte minutos depois de ter sido
escrita. Prosa ao lado de lista descola, sempre; a guarda obriga as duas a
andarem juntas.]],
      itens_no_plano = 16,  -- inclui Makefile, Nix, Dockerfile, YAML, HCL
      -- 11 linguagens: as 10 previstas mais o LibreOffice Basic, que entrou no
      -- lugar do VBA.
      --
      -- O VBA exige Microsoft Office, que e PAGO, e a regra declarada e
      -- "nenhum recurso pago". O LibreOffice Basic e livre (MPL-2.0), roda
      -- headless, e cobre o mesmo terreno -- mas e OUTRO DIALETO, e esta
      -- rotulado como tal. A macro NAO usa Option VBASupport, de proposito:
      -- o objetivo e a API nativa UNO, nao VBA fingido.
      planejadas = 12,
      feitas = {
        "m4",  -- m4/apt.m4 + m4/confere.sh: as TRES REGRAS de instalacao
               -- apt, em um lugar em vez de 34.
               --
               -- O PROBLEMA, MEDIDO ANTES DE ESCREVER: os 15 repositorios
               -- tinham 34 invocacoes de apt-get install nos workflows.
               -- Cinco usavam --no-install-recommends, ZERO usavam
               -- < /dev/null, ZERO tinham as tres. Depois de aplicar: 34/34
               -- em treze repositorios.
               --
               -- Nenhuma das 34 quebrava a CI. UMA quebrou, e o custo foi
               -- medido: o emacs-nox do p02 RECOMENDA o Postfix, cujo debconf
               -- abre um dialogo. Num processo sem TTY ele nao falha -- ele
               -- ESPERA. O download ja tinha terminado e o apt ficou parado
               -- 25 MINUTOS sem nenhuma saida, enquanto eu procurava um
               -- problema de rede que nao existia.
               --
               -- POR QUE m4 E NAO UM SCRIPT: o produto e TEXTO para colar num
               -- YAML, e nenhum dos 15 repositorios pode depender de uma
               -- ferramenta deste projeto para que a CI dele rode. Um workflow
               -- que depende de outro repositorio para se montar e pior que a
               -- duplicacao que ele resolve. O m4 gera uma vez, o texto vai
               -- commitado, e a CI nao sabe que o m4 existe -- que e o que um
               -- processador de macro E: expansao antes de qualquer execucao,
               -- a mesma relacao do cpp com o C.
               --
               -- E nao houve NADA A INSTALAR: o m4 ja estava presente. Nada a
               -- desinstalar no fim.
               --
               -- ACHADO 1: em m4, nome de macro errado NAO E ERRO.
               --     printf 'FOO(1)' | m4  ->  FOO(1), codigo 0
               -- Macro indefinida sai como TEXTO LITERAL. E `m4 -E`, que
               -- promete tornar avisos fatais, tambem da zero -- porque isto
               -- nem chega a ser aviso. Escrever PACOTES() em vez de PACOTE()
               -- produziria uma linha daquelas dentro do YAML, que a CI
               -- executaria como comando.
               --
               -- ACHADO 2, QUE O GREP NAO PEGARIA: a primeira versao emitia
               -- `- name: $1` sem aspas, e um titulo tem dois-pontos. Saiu
               -- YAML INVALIDO, sem nenhuma macro pendente, com o m4 em
               -- codigo 0. Por isso a guarda PARSEIA em vez de grepar: um
               -- gerador de texto estruturado cuja guarda e textual verifica a
               -- forma que ELE escolheu, nao a que o consumidor exige.
               --
               -- ACHADO 3, O MUTANTE QUE PASSOU: o bloco run gerado EXPLICA
               -- as tres regras em comentarios e as menciona pelo nome, e a
               -- primeira versao da guarda procurava a string em qualquer
               -- lugar do bloco. O mutante que tira SO a linha da flag e
               -- DEIXA o comentario passou. Uma guarda que casa a propria
               -- documentacao fica verde exatamente quando o texto
               -- explicativo esta bem escrito -- quanto melhor eu
               -- documentasse a flag, menos ela mediria. Quarta mutacao deste
               -- portfolio a medir a guarda em vez do codigo, e a primeira em
               -- que o defeito era o PROPRIO TEXTO EXPLICATIVO.
               --
               -- O QUE A CORRECAO REVELOU, e o resultado que justifica a
               -- ferramenta melhor que os 34 consertos: aplicar
               -- --no-install-recommends era um risco DECLARADO antes de
               -- acontecer, com o conserto previsto. Aconteceu em UM dos 15.
               -- Treze passaram, inclusive o p02 com onze instalacoes e o
               -- emacs-nox. O p05 caiu com 7 falhas, todas a jusante de "o
               -- referencial exato falhou".
               --
               --     $ apt-cache show maxima | grep Recommends
               --     Recommends: maxima-share, gnuplot-x11
               --
               -- O maxima/exato.mac faz load(stringproc) para ler o CSV, e o
               -- stringproc mora no maxima-share -- que vinha de carona pelo
               -- Recommends. A dependencia SEMPRE existiu; o que mudou e que
               -- agora esta ESCRITA. Depender de um Recommends e depender de
               -- uma decisao de empacotamento de terceiros que ninguem
               -- prometeu manter, e quando ela muda o sintoma aponta para o
               -- MODELO ESTATISTICO e nao para o apt.
        "Perl", -- lint_medicoes.pl: numero publicado sem dispersao ao lado
        "AWK",  -- estatistica.awk: faixa, dispersao e a regra de decisao
        "Lua",  -- cobertura.lua: esta propria conta
        "Raku", -- gramatica_fasm.raku: 9/9 contra o desmontador em C
        "Tcl",  -- dirige_repl.exp: 12 interacoes com REPL de verdade
        "Nix",  -- flake.nix: 4 devShells, versao escolhida por motivo medido
        "Groovy", -- relatorio.groovy: saida dos verificadores em JUnit XML
        "PowerShell", -- Audita-Repos.ps1, com par em bash: as duas concordam
        "Bash", -- bash/audita-repos.sh: o par POSIX do PowerShell
        "AutoHotkey", -- Verifica-Ambiente.ahk: nomeia a causa que o calibra.sh so sente
        "LibreOffice Basic", -- Cobertura.bas: a cobertura como planilha com =SUM() de verdade
      },
    },
    P13 = {
      nome = "legacy-bridge",  -- o nome do repositorio no GitHub, e ele
                              -- ESTAVA ERRADO: dizia "legacy".
                              --
                              -- Treze dos catorze nomes casavam com o
                              -- diretorio e com o repo remoto; este nao.
                              -- Quem achou foi o apresenta.lua, que usa
                              -- `nome` para montar o caminho do README e
                              -- o link para o GitHub -- e reportou
                              -- "README ausente: ../p13-legacy/README.md".
                              --
                              -- O campo nunca tinha sido USADO para
                              -- resolver um caminho antes; so aparecia no
                              -- relatorio, onde um nome errado passa.
                              -- Dado que ninguem consome nao e verificado.
      em_poucas_palavras = [[
**Programas de banco escritos nos anos 1970, e como trocá-los sem quebrar
nada.**

Bancos, folhas de pagamento e sistemas de governo ainda rodam, hoje, código
escrito em **COBOL** décadas atrás. Ele funciona, ninguém mais quer mexer, e
substituí-lo é arriscado por um motivo simples: **como provar que o programa
novo faz exatamente o que o velho fazia?**

"A gente revisou o código" não é prova.

Aqui um processamento bancário em lote é escrito em COBOL — com os arquivos de
largura fixa da época — e **reescrito em linguagens modernas**. A prova é que
os dois produzem **o mesmo arquivo de saída, byte por byte**.

O projeto também usa linguagens que foram padrão e hoje quase ninguém
conhece, porque é exatamente com elas que o problema real aparece.]],
      ferramentas = [[
A ponte com o legado, e as ferramentas são **as linguagens que ainda rodam
folha de pagamento no mundo real**: `gnucobol` compila COBOL, `regina-rexx`
dá REXX, `fp-compiler` dá Pascal, `algol68g` dá **Algol 68** — o ancestral de
quase tudo — e o `.NET` (ação oficial) representa o lado migrado.
`postgresql` e `sqlite3` guardam os dados dos dois lados.

Nenhuma dessas escolhas é nostalgia: o ponto é que migração de legado se
verifica comparando **saída**, e para comparar saída é preciso o sistema
antigo **rodando**.]],
      desenvolvimento = [[
O lote em COBOL e o lote migrado produzem o **mesmo arquivo**, byte a byte.
É a única forma honesta de dizer que uma migração está correta — "revisamos o
código" não é verificação.

O repositório carrega uma correção minha registrada: eu havia **comitado o
`.Random.seed`** do R, um artefato que muda a cada execução e deixava o
repositório sujo a toda rodada, escondendo mudança de verdade. Está
`gitignore`d e removido do índice, com a causa escrita.]],
      itens_no_plano = 11,
      planejadas = 11,
      feitas = {
        "Algol 68",  -- algol68/juros.a68: a unica linguagem do portfolio SEM
                     -- NENHUM tipo decimal. Tem INT e REAL -- inteiro binario
                     -- e ponto flutuante binario -- e nada mais. Nao ha
                     -- PACKED-DECIMAL, nao ha DECIMAL, nao ha escala
                     -- arbitraria. Isso faz dela o caso puro da tese do
                     -- projeto: sem tipo decimal, a unica saida correta e
                     -- fazer tudo em CENTAVOS. Identico ao COBOL byte a byte.
                     --
                     -- O ACHADO E UM LIMITE DA PROPRIA TESE. Escrevi uma
                     -- variante em REAL esperando que divergisse, como o
                     -- double.dat e o pascal_double.dat ja fazem. Ela NAO
                     -- divergiu -- nem no corpus, nem em entradas feitas a mao
                     -- para estourar a mantissa, nem nos casos de meio exato.
                     --
                     -- E nao foi sorte: e impossivel, por duas razoes
                     -- independentes que se demonstram.
                     --
                     -- 1. O FORMATO DE SAIDA IMPEDE A PERDA DE PRECISAO. O
                     --    campo de juros e S9(7)V99, nove digitos, entao
                     --    |juros| <= 999999999 centavos e saldo*taxa <= 1,2e14.
                     --    Um REAL de 64 bits tem 53 bits de mantissa, e
                     --    2^53 = 9,007e15 -- SETENTA E CINCO VEZES maior.
                     --    Qualquer entrada que estourasse a mantissa daria um
                     --    juros que NAO CABE no registro, e o lote a recusa
                     --    antes de calcular.
                     --
                     -- 2. O ROUND DO ALGOL 68 JA E A REGRA DO COBOL. Medido
                     --    nos quatro casos de meio exato: 0,5 -> 1,
                     --    -0,5 -> -1, 1,5 -> 2, 2,5 -> 3. Meio para LONGE de
                     --    zero, igual ao ROUNDED. O C-sharp daria 0, 0, 2, 2.
                     --
                     -- A variante foi REMOVIDA. Teste que passa sem poder
                     -- falhar e pior que teste nenhum -- terceira mutacao
                     -- incapaz de mutar descartada neste portfolio, e a
                     -- primeira em que o motivo e DEMONSTRAVEL em vez de
                     -- circunstancial.
                     --
                     -- O que ficou e a medicao do erro onde ele de fato
                     -- existe: somar 0,01 cem vezes IMPRIME
                     -- 1.00000000000000000 com dezessete casas, e a comparacao
                     -- acc = 1,0 da NAO. Diferenca: 6,66e-16. Em centavos, com
                     -- INT, exato. Um relatorio com duas casas mostraria 1,00
                     -- e estaria errado, e nenhuma inspecao visual o pegaria.
                     --
                     -- ACHADO DE SINTAXE: um comentario em Algol 68 NAO PODE
                     -- CITAR OS DELIMITADORES DELE. Tres tentativas, tres
                     -- sintomas que todos apontaram para o lugar errado:
                     --   * a forma breve C-O casa como PREFIXO, entao a
                     --     palavra C-O-B-O-L fecha o comentario na terceira
                     --     letra -> "unworthy character" na linha 64, que
                     --     comeca com "Como", DUAS linhas depois da causa;
                     --   * a cerquilha de "C-sharp" e a terceira forma, e abre
                     --     um comentario dentro da longa -> "unterminated
                     --     comment";
                     --   * e a nota que EXPLICAVA isso nao podia nomear os
                     --     delimitadores, porque nomea-los fechava o
                     --     comentario que a continha -> tag "COBOL" has not
                     --     been declared.
                     -- Num projeto sobre migracao de COBOL para .NET, os
                     -- delimitadores de comentario da linguagem sao exatamente
                     -- as duas palavras que o texto precisa citar.
                     --
                     -- ACHADO: AND NAO FAZ CURTO-CIRCUITO. E um OPERADOR, nao
                     -- uma estrutura de controle, e os dois lados sao sempre
                     -- avaliados. A guarda `saldo /= 0 AND taxa > max int OVER
                     -- saldo` da "division by zero" com saldo zero -- e o erro
                     -- acusou a linha escrita para impedi-lo. ANDTH e ANDF
                     -- existem no Genie mas avisam "and-function is an
                     -- extension": nao sao padrao. Mesma classe de erro que
                     -- uma migracao real encontra -- a construcao existe nas
                     -- duas linguagens, com a mesma aparencia e semantica
                     -- diferente.
        "bc",  -- bc/juros.sh + bc/arred.bc: o QUINTO modelo aritmetico do
               -- projeto, e identico ao COBOL byte a byte.
               --
               -- O valor dele aqui nao e a precisao arbitraria: e a AUSENCIA.
               -- Nao ha round(), nao ha modo de arredondamento, nao ha padrao
               -- da linguagem para herdar sem perceber. O COBOL traz ROUNDED
               -- (meio para longe de zero) de berco; o C# traz Math.Round
               -- (meio para o PAR) de berco; no bc a regra e sete linhas que
               -- alguem escreveu de proposito.
               --
               -- Por isso a definicao vive em arquivo separado e a suite a
               -- TROCA por duas variantes, que respondem perguntas
               -- diferentes: truncar quebra 6 contas (qualquer fracao >=
               -- meio), e meio-para-o-PAR erra SO na conta 00000003, o
               -- empate declarado, onde os juros caem de 0,01 para 0,00
               -- porque zero e par. Essa segunda e literalmente a migracao
               -- COBOL -> .NET quebrando, e um conjunto de dados sem empate
               -- nao notaria.
               --
               -- A primeira versao dessa prova provou a afirmacao ERRADA: eu
               -- mutei a truncagem esperando que quebrasse o empate, e ela
               -- quebrou a conta 00000001. A guarda pegou porque eu havia
               -- afirmado QUAL conta deveria quebrar -- uma assercao vaga
               -- teria passado verde com a explicacao errada dentro.
               --
               -- E o bc nao tem string (`x = "abc"` da syntax error): o shell
               -- recorta o registro e o bc calcula, que e como ele aparece em
               -- scripts de producao ha quarenta anos.
        "COBOL",  -- juros.cob: o lote original, e a especificacao executavel
        "C#",     -- Juros.cs: com decimal, identico ao COBOL byte a byte
        "VB.NET", -- Juros.vb: a ponte que as empresas de fato usaram
        "Object Pascal", -- juros.pas: Currency bate, e o FPC avalia literal real em Single
        "SQL",           -- juros.sql: O MESMO arquivo em dois motores -- o
                         -- PostgreSQL bate byte a byte com o COBOL e o SQLite
                         -- erra 13 das 14 contas, porque la NUMERIC e
                         -- AFINIDADE e nao tipo, e integer/integer trunca.
                         -- Tambem conta no P10; o cobertura.lua desduplica.
        "REXX",          -- juros.rexx: a linguagem de script do mainframe, e
                         -- a quinta implementacao identica ao COBOL byte a
                         -- byte. Decimal de precisao arbitraria NATIVO, mas
                         -- com `numeric digits` PADRAO de 9 -- menor que os
                         -- 12 digitos significativos do saldo. O porte
                         -- declara 25, e a suite PROVA que precisa: gera a
                         -- mesma implementacao com o padrao e exige que
                         -- falhe.
                         --
                         -- Duas armadilhas de E/S, as duas silenciosas:
                         -- `lineout 'STDERR'` CRIA um arquivo chamado
                         -- STDERR (o certo e `<stderr>`), e `PROCEDURE` sem
                         -- `EXPOSE` esconde as globais -- uma variavel
                         -- indefinida em REXX vale o PROPRIO NOME, entao a
                         -- mensagem foi parar num arquivo `ERRO`.
      },
      --
      -- O C# conta: ele existe so aqui, e um comentario antigo afirmava o
      -- contrario.
      -- Por isso a conta publicada dizia 45 linguagens distintas quando sao
      -- 46 -- achado por auditoria do CONTEXTO.md em 2026-11-16. O README do
      -- P13 sempre disse "3 das 9"; era este arquivo que estava errado.
      -- Faltam PL/I, RPG, ABAP e Apex.
      --
      -- A conta 00000015 (2026-12-03): o FORMATO.md declara o saldo como
      -- 9(10)V99 e as 14 contas nao passavam de 900.000,00 -- OITO digitos
      -- significativos. O limite declarado nunca tinha sido exercitado. A
      -- conta nova tem doze, e achou um defeito no caminho `double` do
      -- Object Pascal: um `/ 100.0` literal fazia a divisao em SINGLE, e a
      -- afirmacao central do projeto ("os dois double erram identicamente,
      -- o defeito e do tipo") era falsa pelo motivo errado. (Este comentario dizia "Faltam
      -- Object Pascal, PL/I, ..." depois que o Object Pascal ja estava em
      -- `feitas` logo acima -- uma lista de pendencias que contradiz a lista
      -- de feitos no MESMO bloco. Corrigido em 2026-12-03.)
      --
      -- RPG, ABAP e Apex exigem conta gratuita (PUB400, SAP BTP,
      -- Salesforce), e o PL/I espera uma decisao: o Iron Spring PL/I e livre
      -- e sem cadastro, mas executar o binario recem-baixado foi recusado
      -- pelo classificador de modo automatico.
    },
    P14 = {
      nome = "first-code",
      em_poucas_palavras = [[
**Como se ensina alguém a programar pela primeira vez.**

A ideia é antiga e boa: dar à pessoa uma **tartaruga** que anda e desenha na
tela. "Ande 100 passos, vire 90 graus, repita 4 vezes" desenha um quadrado — e
a pessoa aprende repetição e coordenadas **sem gastar atenção com sintaxe**.

Aqui há cinco lições com essa progressão, e cada uma é escrita em **seis
linguagens criadas para ensinar**, separadas por quarenta anos de história —
de uma dos anos 1960 às de arrastar blocos com o mouse, de hoje.

As seis têm de produzir **o mesmo desenho**, conferido por programa.

E o repositório diz o que cada uma resolve **e o que ela esconde**: a tartaruga
ensina sem atrapalhar, mas certas linguagens obrigam a declarar coisas que
outras deixam implícitas — e isso é decisão de projeto, não acidente.]],
      ferramentas = [[
A mesma lição, seis linguagens, pensada para quem está começando — e as
ferramentas foram escolhidas por **clareza pedagógica**, não por modernidade.
`ucblogo` dá Logo com gráficos de tartaruga (e `xvfb` permite renderizar
**sem monitor**, na CI), `fp-compiler` dá Pascal, `gm2` dá **GNU Modula-2** —
a linguagem desenhada *para ensinar* estrutura — e `nodejs`/`npm` dão o
JavaScript que o aluno encontrará depois.

O `xvfb` é o detalhe que torna isso verificável: sem ele, "o Logo desenha" é
uma afirmação sobre uma janela que ninguém viu.]],
      desenvolvimento = [[
Seis implementações da mesma lição, com uma trilha de leitura para quem
nunca programou — e a verificação é a mesma dos outros treze repositórios,
sem desconto por ser material introdutório.

A razão de existir é dizer o que linguagem de ensino resolve e o que ela
esconde: a tartaruga do Logo ensina coordenadas e repetição sem sintaxe no
caminho, e o Modula-2 obriga a declarar o que o Python deixa implícito. São
decisões de projeto de **linguagem**, não acidentes — e o repositório as
nomeia.]],
      itens_no_plano = 6,
      planejadas = 6,
      feitas = {
        "Modula-2",  -- modula2/licoes.mod: as cinco licoes, identicas a
                     -- referencia na primeira execucao.
                     --
                     -- POR QUE AQUI: o Modula-2 (1978) e literalmente a
                     -- linguagem que Wirth escreveu DEPOIS do Pascal (1970),
                     -- na ETH, PARA ENSINAR. O projeto ja tem Pascal, entao o
                     -- par nao e "mais uma linguagem": e a progressao de
                     -- conceitos do proprio curriculo, aplicada ao projetista
                     -- em vez do aluno.
                     --
                     -- A AFIRMACAO QUE EU ERREI. Escrevi no cabecalho que `/`
                     -- sobre INTEGER era ERRO DE TIPO no Modula-2,
                     -- transportando a regra do Pascal. Medido:
                     --
                     --     360 DIV 7 = 51
                     --     360 /   7 = 51      <-- compila, sem aviso
                     --
                     -- E a verdade e PIOR para uma linguagem de ensino que a
                     -- afirmacao falsa: o operador que o aluno escreve por
                     -- INSTINTO trunca em silencio, e nada avisa. Por isso
                     -- existe modula2/afirmacoes.sh, que mede cada item da
                     -- comparacao com o Pascal num programa minimo -- e a
                     -- suite EXIGE 360/7 = 51, para que um gm2 futuro que
                     -- passe a avisar mude a cor do teste em vez de deixar o
                     -- README errado.
                     --
                     -- O QUE O gm2 DE FATO RECUSA, medido:
                     --   END com o nome errado                    RECUSA
                     --   'frente' tendo definido 'Frente'         RECUSA
                     --   dois FROM IMPORT do mesmo nome           RECUSA
                     --   RETURN sem valor em funcao com resultado RECUSA
                     --   RETURN com valor em proc sem resultado   RECUSA
                     --
                     -- Os quatro primeiros sao o ponto da linguagem: todo
                     -- bloco fecha com o NOME e o compilador CONFERE. E a
                     -- resposta de Wirth ao erro mais comum do Pascal --
                     -- begin/end desbalanceados que compilam e fecham o bloco
                     -- no lugar errado.
                     --
                     -- O "name clash" merece nota: importar o mesmo nome de
                     -- dois modulos e ERRO, nao sombreamento silencioso --
                     -- que e o que um `using namespace` do C++ ou um
                     -- `import *` do Python fariam calados.
                     --
                     -- OS NEGATIVOS DISCORDAM DE OUTRA LINGUAGEM DAQUI:
                     --     -7 DIV 2 = -3   (trunca para zero, nao piso)
                     --     -7 MOD 2 = -1   (sinal do dividendo)
                     -- O MOD DISCORDA do Algol 68 do p13, onde da 1 (sempre
                     -- nao-negativo), e CONCORDA com o C e o SMOD da EVM. Tres
                     -- linguagens da mesma familia, tres respostas. Nenhuma
                     -- licao usa negativo -- esta medido porque foi procurado.
                     --
                     -- ACHADO DE EMPACOTAMENTO: a biblioteca existe em CINCO
                     -- dialetos paralelos (m2pim, m2iso, m2log, m2min, m2cor)
                     -- e os modulos NAO sao os mesmos -- NumberIO em m2pim,
                     -- WholeStr em m2iso, Conversions em m2log. Converter
                     -- texto em inteiro tem nome, assinatura e modulo
                     -- diferentes em cada um. E a fragmentacao historica da
                     -- linguagem em nome de diretorio: a norma ISO saiu em
                     -- 1996, dezoito anos depois dela.
        "Pascal",   -- licoes.pas: a referencia, com aviso tratado como erro
        "Logo",     -- licoes.lg: openwrite/setwrite porque o build e so grafico
        "Scratch",  -- gera.py + simula.py: .sb3 gerado E interpretado aqui
        "Blockly",  -- blocos.js: dois geradores, um deles emite codigo forge
        "Smalltalk", -- licoes.st: classe de verdade, em Pharo 11 headless
      },
      -- COMPLETO. O Smalltalk exigiu Pharo por download: gnu-smalltalk nao
      -- existe mais no apt, e squeak-vm + etoys instalam mas a imagem do
      -- Etoys ignora o .st. O Pharo e livre (MIT) e autocontido -- registrado
      -- em AMBIENTE.md do indice, com o comando de remocao.
    },
  },
}
