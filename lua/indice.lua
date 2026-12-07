#!/usr/bin/env lua
-- indice.lua -- gera a TABELA DE PROJETOS do README do indice, do registro.
--
--     lua lua/indice.lua lua/registro.lua              # imprime a tabela
--     lua lua/indice.lua lua/registro.lua --escreve ../poliglota/README.md
--     lua lua/indice.lua lua/registro.lua --confere ../poliglota/README.md
--
-- ## Por que esta ferramenta existe
--
-- A tabela de projetos do indice foi escrita e RE-escrita a mao por semanas,
-- uma celula por projeto, acrescentando um paragrafo a cada achado novo. Ela
-- chegou a 28,6 KB dos 41 KB do arquivo, e tinha dois defeitos de classe:
--
-- 1. OS NUMEROS DESCOLARAM. O registro dizia P01 15/15, P02 12/15, P07 6/6,
--    P08 5/5, P14 6/6; a tabela dizia 13/13, 8/15, 2/6, 2/5, 5/5. Cinco dos
--    catorze erravam a propria contagem, para menos -- o indice do portfolio
--    subestimava o portfolio.
--
-- 2. A TABELA NAO ERA UMA TABELA. Por ser append-only, a celula do P01
--    acumulou texto com `|` dentro e engoliu a linha do P02: um `|| P02 |` no
--    meio da celula. O GitHub nao renderizava catorze linhas, renderizava
--    dez. O defeito estava publicado e ninguem tinha olhado o resultado.
--
-- E havia um terceiro, pior que os dois: as celulas se CONTRADIZIAM por
-- dentro. A do P01 dizia "C++/Zig/Assembly pendentes" e, quarenta palavras
-- depois, "Acrescentados C++, Zig e Assembly x86-64". Prosa que so cresce
-- nunca remove a frase que deixou de ser verdade.
--
-- ## O que entra na tabela, e o que sai
--
-- Entram os dados que o registro JA e fonte de verdade: o id, o nome do
-- repositorio, a contagem, e a primeira linha do `em_poucas_palavras` -- a
-- frase em portugues claro, que e exatamente o que uma tabela de indice
-- precisa.
--
-- Sai a narrativa. Ela nao se perde: cada achado esta no README do seu
-- projeto, que e onde alguem que clicou no link quer ler. Um indice que
-- repete o conteudo dos catorze vira uma 15a copia para manter em dia -- e
-- esta ja estava desatualizada em cinco linhas.

local INICIO = "<!-- TABELA: gerada por p12-toolbelt/lua/indice.lua -->"
local FIM = "<!-- FIM TABELA -->"

-- A conta do GitHub. Esta aqui como constante porque e dado de publicacao,
-- nao do registro: o registro descreve os projetos, nao onde eles moram.
local CONTA = "Brunowdgaster"

local caminho_registro = arg[1]
local alvo = arg[2]
local arquivo = arg[3]

if not caminho_registro then
  io.stderr:write("uso: indice.lua REGISTRO.lua [--escreve|--confere ARQUIVO]\n")
  os.exit(64)
end

local registro = dofile(caminho_registro)

local ids = {}
for id in pairs(registro.projetos) do ids[#ids + 1] = id end
table.sort(ids)

-- A primeira linha do em_poucas_palavras, sem o negrito e sem o ponto final:
-- ela foi escrita como manchete ("**Um programa que executa outros
-- programas.**"), e e isso que serve numa celula.
local function manchete(p, id)
  local t = p.em_poucas_palavras
  if not t then
    io.stderr:write("ERRO: " .. id .. " nao tem em_poucas_palavras.\n")
    os.exit(66)
  end
  -- Ate a primeira linha em branco, nao ate a primeira quebra: a manchete
  -- do P03 e do P13 ocupa DUAS linhas na fonte, e cortar na quebra deixava
  -- a celula pela metade ("...e o problema que isso cria" sem o "nada.").
  local l = t:match("^%s*(.-)%s*\n%s*\n") or t
  l = l:gsub("%s*\n%s*", " ")
  l = l:gsub("^%*%*", ""):gsub("%*%*$", "")
  -- Uma celula de tabela nao pode conter `|` sem escapar. Foi assim que a
  -- tabela anterior se quebrou, entao aqui o escape e obrigatorio.
  -- A barra invertida vem de string.char(92) porque escrever "\\|" num
  -- heredoc perde uma barra no caminho -- este portfolio ja pagou tres
  -- vezes por isso.
  l = l:gsub("|", string.char(92) .. "|")
  return l
end

local function linha(id)
  local p = registro.projetos[id]
  local feitas = #p.feitas
  local alvo_n = p.planejadas
  local marca = (feitas >= alvo_n) and "✅" or "🟨"
  return string.format(
    "| **%s** | [%s](https://github.com/%s/%s) | %s | %s **%d/%d** |",
    id, p.nome, CONTA, p.nome, manchete(p, id), marca, feitas, alvo_n)
end

local function tabela()
  local t = {}
  local function w(s) t[#t + 1] = s end
  local feito, planejado, completos = 0, 0, 0
  for _, id in ipairs(ids) do
    local p = registro.projetos[id]
    feito = feito + #p.feitas
    planejado = planejado + p.planejadas
    if #p.feitas >= p.planejadas then completos = completos + 1 end
  end

  w(INICIO)
  w("")
  w("| # | repositório | o que faz | itens |")
  w("|---|---|---|---|")
  for _, id in ipairs(ids) do w(linha(id)) end
  w("")
  w(string.format(
    "**%d de %d itens (%d%%)**, e **%d dos %d projetos completos**. A coluna",
    feito, planejado, math.floor(feito / planejado * 100 + 0.5),
    completos, #ids))
  w("*itens* conta linguagens e artefatos planejados de cada projeto; a")
  w("contagem de **linguagens distintas** está na seção seguinte, porque")
  w("dezesseis linguagens aparecem em mais de um projeto e somar por projeto")
  w("as contaria duas vezes.")
  w("")
  w("Os números desta tabela são **gerados** de")
  w("[`p12-toolbelt/lua/registro.lua`](https://github.com/" .. CONTA ..
    "/toolbelt/blob/main/lua/registro.lua) por")
  w("[`lua/indice.lua`](https://github.com/" .. CONTA ..
    "/toolbelt/blob/main/lua/indice.lua), e o modo `--confere` falha se")
  w("descolarem. A versão escrita à mão errava a contagem de **cinco** dos")
  w("catorze — sempre para menos — e tinha um `|` solto numa célula que")
  w("fazia o GitHub renderizar dez linhas em vez de catorze.")
  w("")
  w(FIM)
  return table.concat(t, "\n")
end

local nova = tabela()

if not alvo then
  io.write(nova, "\n")
  os.exit(0)
end

if alvo ~= "--escreve" and alvo ~= "--confere" then
  io.stderr:write("modo desconhecido: " .. alvo .. "\n")
  os.exit(64)
end
if not arquivo then
  io.stderr:write("uso: indice.lua REGISTRO.lua " .. alvo .. " ARQUIVO\n")
  os.exit(64)
end

local fh = io.open(arquivo, "rb")
if not fh then
  io.stderr:write("ERRO: nao abriu " .. arquivo .. "\n")
  os.exit(1)
end
local s = fh:read("a")
fh:close()

local i = s:find(INICIO, 1, true)
local k = s:find(FIM, 1, true)
if not (i and k) then
  io.stderr:write("ERRO: " .. arquivo .. " nao tem os marcadores da tabela.\n" ..
    "      Insira-os em volta da tabela de projetos:\n" ..
    "        " .. INICIO .. "\n        ...\n        " .. FIM .. "\n")
  os.exit(67)
end

local antigo = s:sub(i, k + #FIM - 1)
if antigo == nova then
  io.write("a tabela do indice esta em dia com o registro\n")
  os.exit(0)
end

if alvo == "--confere" then
  io.stderr:write("ERRO: a tabela do indice DESCOLOU do registro.\n" ..
    "      Rode: lua lua/indice.lua lua/registro.lua --escreve " ..
    arquivo .. "\n")
  os.exit(1)
end

local saida = assert(io.open(arquivo, "wb"))
saida:write(s:sub(1, i - 1) .. nova .. s:sub(k + #FIM))
saida:close()
io.write("tabela gravada em " .. arquivo .. "\n")
