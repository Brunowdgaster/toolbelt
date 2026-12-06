#!/usr/bin/env lua
-- apresenta.lua -- gera o bloco de apresentacao de cada README, do registro.
--
--     lua lua/apresenta.lua lua/registro.lua P07        # imprime um
--     lua lua/apresenta.lua lua/registro.lua --todos    # imprime os 14
--     lua lua/apresenta.lua lua/registro.lua --escreve .. # grava nos READMEs
--     lua lua/apresenta.lua lua/registro.lua --confere .. # falha se descolou
--
-- ## Por que GERAR e nao escrever a mao
--
-- O pedido e que cada README se apresente: que diga que o repositorio e um de
-- catorze, que a finalidade do conjunto e cobertura de linguagens, QUAIS sao
-- as linguagens daquele projeto, com que ferramentas e como foi feito.
--
-- Escrever isso catorze vezes a mao cria catorze listas que precisam andar
-- junto com o registro -- e prosa ao lado de lista DESCOLA. Este portfolio ja
-- pagou por isso varias vezes: rotulos de CI parados, "os cinco portes" com
-- dez no disco, "Faltam Kotlin" com Kotlin pronto trinta linhas acima.
--
-- Entao o bloco e gerado do `registro.lua`, que ja e a fonte de verdade da
-- contagem, e o modo `--confere` falha se algum README tiver descolado. A
-- lista nao pode mentir porque ninguem a escreve.
--
-- ## E o que este programa NAO faz
--
-- Ele nao escreve o conteudo tecnico de nenhum README -- so o bloco entre os
-- marcadores. Tudo o que esta fora dos marcadores e escrito a mao e continua
-- intocado, inclusive as secoes que ja explicavam ferramentas em detalhe.

local INICIO = "<!-- APRESENTACAO: gerado por p12-toolbelt/lua/apresenta.lua -->"
local FIM = "<!-- FIM APRESENTACAO -->"
local USUARIO = "Brunowdgaster"
local INDICE = "poliglota"

local caminho_registro, alvo, raiz = ...
if not caminho_registro or not alvo then
  io.stderr:write("uso: apresenta.lua REGISTRO.lua (PNN|--todos|--escreve DIR|--confere DIR)\n")
  os.exit(64)
end

local ok, registro = pcall(dofile, caminho_registro)
if not ok or type(registro) ~= "table" or not registro.projetos then
  io.stderr:write("ERRO: nao consegui ler " .. caminho_registro .. "\n")
  os.exit(65)
end

-- ------------------------------------------------------------------- numeros
--
-- Recalculados aqui, do mesmo jeito que o cobertura.lua faz: se o bloco
-- citasse um numero escrito a mao, ele seria exatamente o defeito que este
-- programa existe para impedir.

local ids = {}
for id in pairs(registro.projetos) do ids[#ids + 1] = id end
table.sort(ids)

local distintas, feitas_total, planejadas_total = {}, 0, 0
for _, id in ipairs(ids) do
  local p = registro.projetos[id]
  feitas_total = feitas_total + #p.feitas
  planejadas_total = planejadas_total + p.planejadas
  for _, l in ipairs(p.feitas) do distintas[l] = true end
end
local n_distintas = 0
for _ in pairs(distintas) do n_distintas = n_distintas + 1 end

local NUM = {
  [0] = "zero", "uma", "duas", "três", "quatro", "cinco", "seis", "sete",
  "oito", "nove", "dez", "onze", "doze", "treze", "catorze", "quinze",
}
local function numero(n) return NUM[n] or tostring(n) end

-- Ordinal por extenso, e a posicao do projeto na lista ORDENADA de ids --
-- nao o numero do PNN. Os dois coincidem hoje (P01 e o primeiro), mas sao
-- coisas diferentes: se um projeto fosse removido do registro, o PNN
-- continuaria o mesmo e a posicao mudaria. O titulo mostra o PNN, que e a
-- chave estavel; o texto mostra a posicao, que e o que se le em voz alta.
local ORD = {
  "primeiro", "segundo", "terceiro", "quarto", "quinto", "sexto", "sétimo",
  "oitavo", "nono", "décimo", "décimo primeiro", "décimo segundo",
  "décimo terceiro", "décimo quarto", "décimo quinto",
}
local function ordinal(n) return ORD[n] or ("número " .. tostring(n)) end

local function posicao(id)
  for k, v in ipairs(ids) do
    if v == id then return k end
  end
  return 0
end

-- ------------------------------------------------------------------- o bloco

local function exige(p, id, campo)
  if type(p[campo]) ~= "string" or #p[campo] == 0 then
    io.stderr:write(string.format(
      "ERRO: %s (%s) nao tem o campo `%s` no registro.\n", id, p.nome, campo))
    io.stderr:write(
      "      O bloco de apresentacao exige um paragrafo PROPRIO desse\n" ..
      "      projeto. Gerar um texto generico no lugar seria pior que a\n" ..
      "      ausencia: pareceria documentado sem documentar nada.\n")
    os.exit(66)
  end
  return p[campo]
end

local function bloco(id)
  local p = registro.projetos[id]
  if not p then
    io.stderr:write("ERRO: projeto desconhecido: " .. tostring(id) .. "\n")
    os.exit(64)
  end
  -- O `em_poucas_palavras` e o campo mais importante dos tres, e foi o
  -- ultimo a existir -- porque o defeito que ele conserta so apareceu quando
  -- alguem perguntou se um leigo entenderia os READMEs.
  --
  -- A resposta era NAO em oito dos catorze. As primeiras frases pressupunham
  -- o terreno: "processo BEAM", "contrapressao por descarte", "inferencia de
  -- Hindley-Milner", "ALU", "RV32I", "EVM", "kernel" (que nao e o do Linux).
  --
  -- E o bloco gerado nao resolvia: ele explicava o PORTFOLIO e listava as
  -- LINGUAGENS. Quem nao sabe o que e uma ALU lia "P09 de 14, oito
  -- linguagens" e continuava sem saber o que o projeto faz.
  --
  -- Entao este campo vem PRIMEIRO, antes do paragrafo do portfolio, e e
  -- obrigatorio como os outros dois: um texto generico no lugar pareceria
  -- explicado sem explicar nada.
  local poucas = exige(p, id, "em_poucas_palavras")
  local ferramentas = exige(p, id, "ferramentas")
  local desenvolvimento = exige(p, id, "desenvolvimento")

  local l = {}
  local function w(s) l[#l + 1] = s end

  w(INICIO)
  w("")
  -- A NUMERACAO FICA NO TITULO, nao so no texto. Ela nao e decoracao: e a
  -- chave que liga este repositorio ao `ROADMAP.md` e ao `CONTEXTO.md` do
  -- indice, onde o plano, o que falta e o motivo estao por PNN.
  --
  -- Sem ela, quem chega aqui por uma busca ve "um de catorze" e nao tem como
  -- descobrir QUAL dos catorze, nem achar o planejamento correspondente.
  w(string.format("## Sobre este repositório — **%s de %d**", id, #ids))
  w("")
  w("### O que este projeto faz")
  w("")
  w(poucas)
  w("")
  w("### Por que ele existe")
  w("")
  w(string.format(
    "Este é o **projeto %s — `%s`**, o %s de **%s projetos** de um portfólio",
    id, p.nome, ordinal(posicao(id)), numero(#ids)))
  w("cuja finalidade é demonstrar domínio do **maior número possível de")
  w(string.format(
    "linguagens de programação** — hoje **%d linguagens distintas**, e cada",
    n_distintas))
  w("uma **verificada por execução**, não por aparecer numa lista.")
  w("")
  w(string.format(
    "São %s projetos em **%s repositórios**: o %s é o **índice**, que guarda o",
    numero(#ids), numero(#ids + 1), ordinal(#ids + 1)))
  w("plano, o ambiente e a contagem do conjunto — e não é um projeto.")
  w("")
  w("O que isso quer dizer, concretamente: nenhuma linguagem entra na contagem")
  w("por ter um arquivo no repositório. Ela entra quando existe uma suíte que a")
  w("**roda** e compara o resultado com uma referência independente — e quando")
  w("essa suíte passa na integração contínua, numa máquina limpa. São")
  w(string.format("**%d de %d** itens feitos no conjunto.",
    feitas_total, planejadas_total))
  w("")
  w(string.format(
    "O índice — o plano dos %s projetos, o ambiente completo e a contagem",
    numero(#ids)))
  w("auditável — está em")
  w(string.format("**[%s](https://github.com/%s/%s)**, onde este repositório",
    INDICE, USUARIO, INDICE))
  w(string.format("aparece como **%s**.", id))
  w("")
  -- as linguagens deste projeto
  local fs = {}
  for i, x in ipairs(p.feitas) do fs[i] = x end
  table.sort(fs)
  w(string.format("### As %s linguagens deste projeto", numero(#fs)))
  w("")
  for _, x in ipairs(fs) do w("- **" .. x .. "**") end
  w("")
  if #fs < p.planejadas then
    w(string.format(
      "O plano deste projeto previa **%s**, e **%s** estão feitas. O que falta",
      numero(p.planejadas), numero(#fs)))
    w("está nomeado no `ROADMAP.md` do índice, com o motivo — e o motivo nunca")
    w("é *\"depois eu vejo\"*: é hardware que não existe aqui, conta paga, ou")
    w("permissão que o ambiente nega.")
    w("")
  end

  w("### As ferramentas usadas, e por quê")
  w("")
  w(ferramentas)
  w("")
  w("Toda ferramenta instalada para este portfólio está registrada no")
  w(string.format(
    "**[AMBIENTE.md](https://github.com/%s/%s/blob/main/AMBIENTE.md)**",
    USUARIO, INDICE))
  w("do índice — com versão, tamanho em disco, **o comando que a desinstala**")
  w("e o motivo de ela existir. **Nada foi pago**: a regra declarada do")
  w("portfólio é usar apenas o que é gratuito e sem cadastro.")
  w("")
  w("### Como foi desenvolvido")
  w("")
  w(desenvolvimento)
  w("")
  w("O método é o mesmo nos " .. numero(#ids) .. " repositórios: **a afirmação")
  w("vem sempre com o comando que a verifica**. Quando uma ferramenta falta, a")
  w("suíte diz `pulado` em vez de passar em silêncio — e a variável de")
  w(string.format(
    "ambiente **`%s_EXIGE=1`** transforma pulo em falha, que é o modo que a",
    id))
  w("integração contínua usa. *Verde porque a ferramenta faltou* não é verde.")
  w("")
  w(FIM)
  return table.concat(l, "\n")
end

-- ------------------------------------------------------------------ as saidas

local function caminho_readme(dir, p, id)
  -- O diretorio local e `pNN-nome`; o repositorio no GitHub e so `nome`.
  local n = tonumber(id:match("%d+"))
  return string.format("%s/p%02d-%s/README.md", dir, n, p.nome)
end

local function le(cam)
  local fh = io.open(cam, "rb")
  if not fh then return nil end
  local s = fh:read("a")
  fh:close()
  return s
end

if alvo == "--todos" then
  for _, id in ipairs(ids) do
    io.write("### ", id, " ", registro.projetos[id].nome, "\n\n")
    io.write(bloco(id), "\n\n")
  end
  os.exit(0)
end

if alvo == "--escreve" or alvo == "--confere" then
  if not raiz then
    io.stderr:write("uso: apresenta.lua REGISTRO.lua " .. alvo .. " DIRETORIO\n")
    os.exit(64)
  end
  local gravados, iguais, descolados, ausentes = 0, 0, {}, {}
  for _, id in ipairs(ids) do
    local p = registro.projetos[id]
    local cam = caminho_readme(raiz, p, id)
    local s = le(cam)
    if not s then
      ausentes[#ausentes + 1] = cam
    else
      local novo = bloco(id)
      local i, j = s:find(INICIO, 1, true)
      local k = s:find(FIM, 1, true)
      local resultado
      if i and k then
        local antigo = s:sub(i, k + #FIM - 1)
        if antigo == novo then
          iguais = iguais + 1
          resultado = nil
        else
          descolados[#descolados + 1] = cam
          resultado = s:sub(1, i - 1) .. novo .. s:sub(k + #FIM)
        end
      else
        -- Primeira vez: entra depois do titulo H1 e da linha em branco.
        descolados[#descolados + 1] = cam
        local fim_titulo = s:find("\n")
        if not fim_titulo then
          io.stderr:write("ERRO: " .. cam .. " nao tem titulo\n")
          os.exit(65)
        end
        resultado = s:sub(1, fim_titulo) .. "\n" .. novo .. "\n" ..
                    s:sub(fim_titulo + 1)
      end
      if resultado and alvo == "--escreve" then
        local fh = assert(io.open(cam, "wb"))
        fh:write(resultado)
        fh:close()
        gravados = gravados + 1
      end
    end
  end
  if #ausentes > 0 then
    io.stderr:write("README ausente (" .. #ausentes .. "):\n")
    for _, c in ipairs(ausentes) do io.stderr:write("  " .. c .. "\n") end
  end
  if alvo == "--escreve" then
    io.write(string.format("gravados: %d   ja em dia: %d\n", gravados, iguais))
    os.exit(#ausentes > 0 and 1 or 0)
  end
  if #descolados > 0 then
    io.stderr:write("ERRO: o bloco de apresentacao DESCOLOU do registro em " ..
                    #descolados .. " README(s):\n")
    for _, c in ipairs(descolados) do io.stderr:write("  " .. c .. "\n") end
    io.stderr:write("      Rode: lua lua/apresenta.lua lua/registro.lua " ..
                    "--escreve ..\n")
    os.exit(1)
  end
  io.write(string.format("os %d blocos estao em dia com o registro\n", iguais))
  os.exit(#ausentes > 0 and 1 or 0)
end

io.write(bloco(alvo), "\n")
