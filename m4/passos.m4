divert(-1)
# passos.m4 -- os passos de instalacao dos 15 repositorios, declarados UMA vez.
#
#     m4 m4/apt.m4 m4/passos.m4 > build/passos.yml
#
# Cada `PASSO` aqui corresponde a um `apt-get install` real de um workflow
# deste portfolio. Os nomes de pacote foram EXTRAIDOS dos 15 ci.yml, nao
# escritos de memoria -- a extracao esta em m4/confere.sh e pode ser repetida.
#
# O terceiro argumento e o POR QUE daquele conjunto existir, e vai para o YAML
# gerado como comentario. Um passo de CI que instala seis pacotes sem dizer
# para que serve e um passo que ninguem ousa mexer.
divert(0)dnl
dnl
dnl ------------------------------------------------------------------ P01
PASSO(`ferramentas de maquina: montador, emulador, build',
      `binutils gcc-aarch64-linux-gnu gcc-riscv64-linux-gnu qemu-user cmake',
      `as sete implementacoes da VM precisam de dois alvos cruzados e do qemu
          # para executa-los na maquina de CI, que e x86')

PASSO(`as linguagens dos portes da VM',
      `nim gnat ldc clang cmake g++ binutils wabt gforth',
      `um compilador por porte. O wabt e para a versao em WebAssembly, que e
          # escrita a mao em WAT e precisa do wat2wasm')

dnl ------------------------------------------------------------------ P02
PASSO(`os compiladores dos dez portes do verificador',
      `ghc ocaml swi-prolog-nox racket sbcl clojure emacs-nox mlton guile-3.0 mit-scheme',
      `dez linguagens, cinco delas Lisps. O emacs-nox E O MOTIVO das tres
          # flags: ele recomenda o Postfix, cujo debconf travou um processo sem
          # TTY por 25 minutos')

dnl ------------------------------------------------------------------ P04
PASSO(`os tres interpretes da pilha web',
      `php-cli ruby python3-venv',
      `as tres implementacoes do mesmo servidor, comparadas entre si')

dnl ------------------------------------------------------------------ P05
PASSO(`as linguagens de analise de dados',
      `python3-numpy r-base-core octave gfortran gretl sqlite3 maxima',
      `sete ambientes numericos sobre o mesmo conjunto de dados. O maxima e
          # algebra simbolica, e entra para conferir o resultado numerico')

dnl ------------------------------------------------------------------ P06
PASSO(`OpenCL em CPU, e as ferramentas de shader',
      `pocl-opencl-icd opencl-headers ocl-icd-opencl-dev clinfo glslang-tools spirv-tools',
      `nao ha GPU na CI: o pocl executa OpenCL na CPU. Os shaders GLSL e HLSL
          # sao COMPILADOS e nao executados, que e o que glslang e spirv fazem')

dnl ------------------------------------------------------------------ P07
PASSO(`o motor de jogo em modo servidor',
      `godot3-server',
      `a variante -server e necessaria porque a CI nao tem tela; a versao normal do
          # godot3 abre janela e falha')

dnl ------------------------------------------------------------------ P08
PASSO(`Kotlin e Objective-C',
      `kotlin gobjc libgnustep-base-dev',
      `as duas linguagens principais do projeto. O GNUstep e o que permite
          # compilar Objective-C fora do macOS')

dnl ------------------------------------------------------------------ P09
PASSO(`as ferramentas de hardware e o alvo RISC-V',
      `verilator iverilog ghdl yosys tcl gcc-riscv64-unknown-elf qemu-user',
      `dois simuladores Verilog, um de VHDL e um sintetizador. O ghdl aqui usa
          # o backend MCODE, que NAO produz binario -- o -e analisa e o -r
          # executa, e por isso o Makefile usa arquivo-marca')

dnl ------------------------------------------------------------------ P10
PASSO(`os dois bancos e o jq',
      `sqlite3 postgresql postgresql-client jq',
      `o mesmo esquema nos dois motores, mais o jq para conferir os planos de
          # execucao em JSON')

dnl ------------------------------------------------------------------ P11
PASSO(`a autoridade aritmetica',
      `pari-gp',
      `inteiros exatos e ILIMITADOS contra os dois contratos EVM. Com
          # --no-install-recommends ele deixa de fora quatro pacotes de tabelas
          # de teoria de numeros sem uso aqui')

dnl ------------------------------------------------------------------ P12
PASSO(`as linguagens das ferramentas',
      `lua5.4 rakudo expect ocaml groovy libreoffice-core libreoffice-calc libreoffice-script-provider-python',
      `uma linguagem por ferramenta. O LibreOffice entra porque o VBA nao e
          # livre, e o Basic dele e o dialeto livre mais proximo')

dnl ------------------------------------------------------------------ P13
PASSO(`as linguagens de mainframe e as de migracao',
      `gnucobol algol68g regina-rexx fp-compiler postgresql postgresql-client sqlite3 bc',
      `o COBOL e a especificacao executavel; os outros sao as migracoes. O
          # algol68g e a unica linguagem aqui SEM tipo decimal nenhum')

dnl ------------------------------------------------------------------ P14
PASSO(`as linguagens de ensino',
      `fp-compiler ucblogo xvfb nodejs npm',
      `o xvfb nao e linguagem: o ucblogo desenha, e sem tela virtual ele falha
          # em vez de desenhar para o nada')

dnl -------------------------------------------------------------- poliglota
PASSO(`o Lua do verificador de cobertura',
      `lua5.4',
      `o poliglota nao tem codigo proprio alem do indice; o lua5.4 roda o
          # cobertura.lua do p12, que e a fonte de verdade da contagem')
