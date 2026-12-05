-- cobertura.lua — planejado contra feito, por projeto e no total.
--
--   lua5.4 cobertura.lua registro.lua
--   lua5.4 cobertura.lua registro.lua --roadmap ../../poliglota/ROADMAP.md
--
-- ## Por que esta ferramenta existe
--
-- O portfólio tem 14 projetos e ~130 linguagens planejadas, e a contagem de
-- "quantas já estão feitas" foi respondida à mão três vezes nesta sessão — e
-- **errada uma delas**, porque eu contei a mesma linguagem duas vezes em dois
-- projetos.
--
-- A conta tem três armadilhas que um humano erra e um programa não:
--
--   1. **sobreposição** — Rust aparece no P01 e no P03; conta uma vez no total
--      e duas na soma por projeto;
--   2. **ferramentas que não são linguagens** — Makefile, CMake, YAML,
--      Dockerfile estão no plano e não contam como "linguagem dominada";
--   3. **planejado contra feito** — o plano lista 15 itens para o P01, dos
--      quais 12 são linguagens de fato.
--
-- ## Por que em Lua
--
-- Porque o registro é **dado declarativo que precisa ser lido por código**, e
-- essa é a razão de Lua existir. O arquivo `registro.lua` é uma tabela Lua
-- literal: nem parser, nem schema, nem biblioteca de YAML. O programa faz
-- `dofile` e tem a estrutura na mão, com comentários e tudo.
--
-- É o mesmo papel que Lua tem em Nginx, Redis e Neovim: a configuração é
-- programa.
--
-- ## O que ela NÃO faz
--
-- Não decide se uma linguagem está "dominada" — isso é julgamento, e está
-- registrado à mão no `registro.lua` com a evidência ao lado. A ferramenta faz
-- a **conta**, que é onde o humano erra.

local function uso(codigo)
  io.stderr:write([[
cobertura.lua - planejado contra feito, por projeto

uso:
  cobertura.lua <registro.lua> [--roadmap <ROADMAP.md>]

Sem --roadmap, usa so o que o registro declara como planejado.
]])
  os.exit(codigo or 2)
end

-- ------------------------------------------------------------- argumentos

local caminho_registro, caminho_roadmap
local formato = "humano"

do
  local i = 1
  while i <= #arg do
    local a = arg[i]
    if a == "--roadmap" then
      i = i + 1
      caminho_roadmap = arg[i] or uso()
    elseif a == "--tsv" then
      -- Saida para OUTRO PROGRAMA ler, e nao para humano.
      --
      -- Existe porque a macro em LibreOffice Basic (basic/Cobertura.bas)
      -- monta uma planilha a partir destes numeros, e fazer o Basic analisar
      -- a tabela alinhada por espacos seria pedir para quebrar na primeira
      -- vez que um nome de projeto crescesse.
      --
      -- TSV e nao CSV: nenhum campo aqui tem tabulacao, e varios podem ter
      -- virgula. Escolher o separador que os dados nao contem elimina a
      -- necessidade de escapar -- e escapar e onde parsers artesanais erram.
      formato = "tsv"
    elseif a == "--ajuda" then
      uso(0)
    elseif a:sub(1, 1) == "-" then
      io.stderr:write("opcao desconhecida: " .. a .. "\n")
      os.exit(2)
    else
      caminho_registro = a
    end
    i = i + 1
  end
end

if not caminho_registro then uso() end

-- ------------------------------------------------------------- o registro
--
-- `dofile` em vez de parser: o registro É um programa Lua que devolve uma
-- tabela. Se tiver erro de sintaxe, o Lua diz onde -- melhor que qualquer
-- mensagem que eu escreveria.

local ok, registro = pcall(dofile, caminho_registro)

if not ok then
  io.stderr:write("erro ao ler " .. caminho_registro .. ": " .. tostring(registro) .. "\n")
  os.exit(1)
end

if type(registro) ~= "table" or not registro.projetos then
  io.stderr:write(caminho_registro .. ": esperava uma tabela com campo 'projetos'\n")
  os.exit(1)
end

-- Validação do registro. Falha alto: um campo faltando daria contagem errada
-- em silêncio, que é o erro que esta ferramenta existe para evitar.
for id, p in pairs(registro.projetos) do
  if type(p.planejadas) ~= "number" then
    io.stderr:write(("%s: 'planejadas' faltando ou nao numerico\n"):format(id))
    os.exit(1)
  end
  if type(p.feitas) ~= "table" then
    io.stderr:write(("%s: 'feitas' faltando ou nao e lista\n"):format(id))
    os.exit(1)
  end
  if #p.feitas > p.planejadas then
    io.stderr:write(("%s: %d feitas mas so %d planejadas\n")
      :format(id, #p.feitas, p.planejadas))
    os.exit(1)
  end
end

-- --------------------------------------------------------- opcional: roadmap
--
-- Confere a contagem declarada contra o ROADMAP de verdade. Se o plano mudar e
-- o registro nao, a ferramenta avisa -- em vez de reportar com confianca um
-- numero que ficou velho.

local aviso_roadmap

if caminho_roadmap then
  local fh = io.open(caminho_roadmap, "r")
  if not fh then
    io.stderr:write("nao consegui abrir " .. caminho_roadmap .. "\n")
    os.exit(1)
  end

  local itens_por_projeto = {}
  local atual

  for linha in fh:lines() do
    local id = linha:match("^###%s+(P%d+)")
    if id then atual = id end

    local lista = linha:match("^%*%*Linguagens:%*%*%s*(.+)$")
    if lista and atual then
      local n = 1
      for _ in lista:gmatch(",") do n = n + 1 end
      itens_por_projeto[atual] = n
    end
  end

  fh:close()

  local divergencias = {}
  for id, p in pairs(registro.projetos) do
    local no_plano = itens_por_projeto[id]
    if no_plano and p.itens_no_plano and no_plano ~= p.itens_no_plano then
      table.insert(divergencias,
        ("%s: registro diz %d itens no plano, ROADMAP tem %d")
          :format(id, p.itens_no_plano, no_plano))
    end
  end

  if #divergencias > 0 then
    table.sort(divergencias)
    aviso_roadmap = divergencias
  end
end

-- ------------------------------------------------------------------ a conta

local ids = {}
for id in pairs(registro.projetos) do table.insert(ids, id) end
table.sort(ids)

-- Conjunto de linguagens distintas: é aqui que a sobreposição é resolvida.
-- Rust no P01 e no P03 entra uma vez.
local distintas, ocorrencias = {}, {}

for _, id in ipairs(ids) do
  for _, ling in ipairs(registro.projetos[id].feitas) do
    if not distintas[ling] then
      distintas[ling] = true
      ocorrencias[ling] = {}
    end
    table.insert(ocorrencias[ling], id)
  end
end

local n_distintas = 0
for _ in pairs(distintas) do n_distintas = n_distintas + 1 end

-- --------------------------------------------- guarda: nomes quase iguais
--
-- Nomes que diferem SO por um sufixo entre parenteses sao quase sempre a
-- mesma linguagem contada duas vezes, e o efeito e inflar o total de
-- distintas sem que nada de novo tenha entrado.
--
-- Isso aconteceu: o P02 recebeu "WebAssembly (WAT)" quando o P01 ja tinha
-- "WebAssembly" -- a mesma linguagem, em ports/wasm/fvm.wat, com 557 linhas
-- de WAT a mao. A contagem foi de 92 para 93 de graca.
--
-- Durou um commit porque eu fui conferir a lista completa antes de escolher a
-- linguagem seguinte. Sem isso, a meta de 100 teria sido declarada com 99.
--
-- A guarda e deliberadamente estreita: ela nao tenta adivinhar sinonimos
-- ("JS" e "JavaScript"), porque um palpite errado recusaria trabalho legitimo.
-- Ela pega exatamente o padrao que me pegou.
do
  local base = {}
  for l in pairs(distintas) do
    local nu = l:match("^(.-)%s*%b()$")
    if nu and #nu > 0 then
      base[nu] = l
    end
  end
  local colisoes = {}
  for l in pairs(distintas) do
    if base[l] then
      colisoes[#colisoes + 1] = string.format("%q e %q", l, base[l])
    end
  end
  if #colisoes > 0 then
    io.stderr:write("ERRO: nomes que diferem so por sufixo entre parenteses --\n")
    for _, c in ipairs(colisoes) do
      io.stderr:write("      " .. c .. "\n")
    end
    io.stderr:write("      Quase sempre e a MESMA linguagem contada duas vezes,\n")
    io.stderr:write("      e isso infla o total de distintas de graca.\n")
    os.exit(1)
  end
end

-- ------------------------------- guarda: "Faltam X" com X em `feitas`
--
-- Cada projeto traz, depois das `feitas`, um comentario dizendo o que ainda
-- falta e por que. Esse comentario e prosa: nada o obriga a acompanhar a
-- lista, e ele PAROU.
--
-- O bloco do P08 dizia "Faltam Kotlin, Swift, Objective-C e Dart" enquanto
-- Kotlin e Objective-C estavam em `feitas` TRINTA LINHAS ACIMA. Ficou verde
-- por muitas rodadas, porque nada comparava as duas coisas.
--
-- E a comparacao e possivel: comentario nao existe em tempo de execucao, mas
-- o registro e um ARQUIVO, e este programa ja recebeu o caminho dele.
--
-- A guarda e estreita de proposito, pelo mesmo motivo da de parenteses: ela
-- le so a lista entre "Faltam" e o primeiro ponto, e so acusa um nome que
-- esta LITERALMENTE em `feitas` do mesmo projeto. O resto do paragrafo
-- costuma citar linguagens prontas como contexto ("Kotlin ESTA no apt"), e
-- acusar isso seria recusar texto correto.
do
  local fh = io.open(caminho_registro, "r")
  if fh then
    local fonte = fh:read("a")
    fh:close()
    local erros = {}
    for _, id in ipairs(ids) do
      local p = registro.projetos[id]
      -- O bloco deste projeto: de `PNN = {` ate o proximo `PNN = {`.
      local i = fonte:find(id .. "%s*=%s*{")
      if i then
        local j = fonte:find("P%d%d%s*=%s*{", i + 1) or #fonte
        local bloco = fonte:sub(i, j)
        -- A lista depois de "Faltam", ate o primeiro ponto. O `--` de cada
        -- linha de comentario e removido para que a lista possa quebrar
        -- linha, que e o caso real.
        -- O `%-%- Faltam` exige que "Faltam" venha IMEDIATAMENTE depois
        -- do `-- ` da linha de comentario, e isso e estrutural, nao
        -- estetico.
        --
        -- A PRIMEIRA versao desta guarda usava `match("Faltam([^.]*)%.")` e
        -- deu QUATRO falsos positivos na primeira rodada -- todos no texto
        -- que o proprio comentario CITA para narrar o erro antigo:
        --
        --   P05: -- Esta linha dizia "Faltam Scala/Spark, Mojo, (...)"
        --   P08: --   "Faltam Kotlin, Swift, Objective-C e Dart (...)"
        --
        -- Os dois comentarios estao CERTOS: eles documentam a correcao. A
        -- guarda acusava a documentacao da correcao como se fosse o defeito.
        --
        -- E esta e a QUARTA vez que uma guarda minha casa com o texto que a
        -- explica -- a do rotulo de CI do P01 grepou os numeros de dentro do
        -- proprio comentario que narrava o erro. A licao e sempre a mesma:
        -- ancorar em estrutura (aqui, a posicao na linha de comentario), e
        -- nunca em prosa que pode citar a si mesma.
        --
        -- A declaracao viva comeca a linha: `-- Faltam ...`. A citada vem
        -- com indentacao e aspas: `--   "Faltam ...`. A primeira casa, a
        -- segunda nao.
        local lista = bloco:match("%-%- Faltam([^.]*)%.")
        if lista then
          lista = lista:gsub("%-%-", " ")
          -- Nome inteiro, sem casar dentro de outro: "C" nao pode casar
          -- dentro de "Clojure".
          --
          -- A fronteira `%f[%w]`/`%f[%W]` do Lua NAO resolve sozinha, e isso
          -- foi medido: a primeira versao pegou "Lua", "GLSL" e "HLSL" mas
          -- DEIXOU PASSAR "C#" -- o `#` ja e nao-alfanumerico, entao a
          -- fronteira do fim nunca ocorre depois dele.
          --
          -- Um portfolio com C#, C++, F# e Objective-C nao pode ter uma
          -- guarda que so funciona para nomes sem pontuacao. Entao a busca e
          -- literal, e a vizinhanca e conferida a mao.
          local function nome_inteiro(texto, nome)
            local de = 1
            while true do
              local i, j = texto:find(nome, de, true)
              if not i then return false end
              local antes = i > 1 and texto:sub(i - 1, i - 1) or " "
              local depois = texto:sub(j + 1, j + 1)
              if depois == "" then depois = " " end
              if not antes:match("%w") and not depois:match("%w") then
                return true
              end
              de = i + 1
            end
          end
          for _, ling in ipairs(p.feitas) do
            if nome_inteiro(lista, ling) then
              erros[#erros + 1] = string.format(
                '%s: "Faltam ... %s ..." mas %q esta em `feitas`',
                id, ling, ling)
            end
          end
        end
      end
    end
    if #erros > 0 then
      io.stderr:write('ERRO: comentario "Faltam" contradiz a lista `feitas` --\n')
      for _, e in ipairs(erros) do
        io.stderr:write("      " .. e .. "\n")
      end
      io.stderr:write("      O comentario parou e a lista andou. Corrija o\n")
      io.stderr:write("      comentario, que e o que um leitor humano le.\n")
      os.exit(1)
    end
  end
end

local soma_feitas, soma_planejadas = 0, 0
for _, id in ipairs(ids) do
  local p = registro.projetos[id]
  soma_feitas = soma_feitas + #p.feitas
  soma_planejadas = soma_planejadas + p.planejadas
end

-- ---------------------------------------------------------------- relatório

-- A saida TSV sai antes do relatorio humano e termina o programa: os dois
-- formatos nunca se misturam no mesmo fluxo, porque quem le por programa nao
-- tem como ignorar uma linha decorativa.
if formato == "tsv" then
  -- Cabecalho com nome de coluna: a macro do Basic acha as colunas por nome,
  -- nao por posicao. Acrescentar uma coluna no fim nao quebra o consumidor.
  print("projeto\tnome\tfeitas\tplanejadas")
  for _, id in ipairs(ids) do
    local p = registro.projetos[id]
    print(("%s\t%s\t%d\t%d"):format(id, p.nome or "", #p.feitas, p.planejadas))
  end
  -- As DISTINTAS vao numa linha propria, com projeto "=DISTINTAS", porque
  -- elas nao sao a soma das colunas -- a sobreposicao de Rust entre P01 e P03
  -- conta uma vez. E justamente o numero que a planilha NAO pode calcular
  -- somando, e e por isso que ele vem de fora.
  print(("=DISTINTAS\t\t%d\t%d"):format(n_distintas, registro.meta or 100))
  os.exit(0)
end

local function barra(feito, total, largura)
  if total == 0 then return ("-"):rep(largura) end
  local cheio = math.floor(feito / total * largura + 0.5)
  return ("#"):rep(cheio) .. ("."):rep(largura - cheio)
end

print()
print(("%-6s %-10s %10s %8s %s"):format("proj", "nome", "feitas/plan", "pct", "progresso"))
print(("-"):rep(62))

for _, id in ipairs(ids) do
  local p = registro.projetos[id]
  local pct = p.planejadas > 0 and (#p.feitas / p.planejadas * 100) or 0
  print(("%-6s %-10s %6d/%-4d %7.0f%% %s")
    :format(id, p.nome or "", #p.feitas, p.planejadas, pct,
            barra(#p.feitas, p.planejadas, 16)))
end

print(("-"):rep(62))
print(("%-6s %-10s %6d/%-4d %7.0f%% %s")
  :format("TOTAL", "", soma_feitas, soma_planejadas,
          soma_planejadas > 0 and (soma_feitas / soma_planejadas * 100) or 0,
          barra(soma_feitas, soma_planejadas, 16)))
print()

-- A diferença entre a soma e o conjunto é a sobreposição, e é o número que a
-- contagem à mão erra.
print(("linguagens DISTINTAS: %d   (a soma por projeto da %d)")
  :format(n_distintas, soma_feitas))

local repetidas = {}
for ling, onde in pairs(ocorrencias) do
  if #onde > 1 then
    table.sort(onde)
    table.insert(repetidas, ("%s (%s)"):format(ling, table.concat(onde, ", ")))
  end
end

if #repetidas > 0 then
  table.sort(repetidas)
  print(("  sobreposicao em %d: %s"):format(#repetidas, table.concat(repetidas, "; ")))
else
  print("  sem sobreposicao entre projetos")
end

if registro.meta then
  local faltam = registro.meta - n_distintas
  print()
  if faltam > 0 then
    print(("meta: %d linguagens. Faltam %d."):format(registro.meta, faltam))
  else
    print(("meta de %d linguagens ATINGIDA."):format(registro.meta))
  end
end

if aviso_roadmap then
  print()
  print("AVISO: o registro divergiu do ROADMAP.")
  for _, d in ipairs(aviso_roadmap) do print("  " .. d) end
  print("  O plano mudou e o registro nao -- corrija antes de confiar na conta.")
  os.exit(1)
end

os.exit(0)
