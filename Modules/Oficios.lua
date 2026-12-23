-- Buscar por profesión en la mochila y el banco: al escribir «sastrería» (o «sastre»)
-- quedan a la vista todos los objetos que tienen que ver con ella:
--  * sus recetas, sus materiales (tela, cuero, hierbas, metal...), sus bolsas y herramientas;
--  * lo que se fabrica con ella y todo lo que piden sus recetas (hilos, viales, tintas...);
--  * lo que la pide para usarse («Requiere Inscripción (425)»).
-- Esto último se aprende solo: cada vez que abres la ventana de una profesión se
-- guarda qué objetos fabrica y cuáles usa. Se comparte entre todos tus personajes.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Oficios = {}
DF.Oficios = Oficios

local guardado -- [profesión] = { [idObjeto] = 1 fabrica | 2 material }

-- Quita tildes y pasa a minúsculas, para que «sastreria» encuentre «Sastrería»
local TILDES = { ['á'] = 'a', ['é'] = 'e', ['í'] = 'i', ['ó'] = 'o', ['ú'] = 'u', ['ü'] = 'u', ['ñ'] = 'n',
    ['Á'] = 'a', ['É'] = 'e', ['Í'] = 'i', ['Ó'] = 'o', ['Ú'] = 'u', ['Ñ'] = 'n' }
local function Normal(texto)
    texto = (texto or ''):lower()
    for con, sin in pairs(TILDES) do texto = texto:gsub(con, sin) end
    return texto
end
Oficios.Normal = Normal

-- Cada profesión: sus nombres (español e inglés) y qué objetos le corresponden.
--  comerciable: subtipos de «Objeto comerciable» (trozos del nombre)
--  consumible: subtipos de «Consumible»; clases: clases enteras (gemas, glifos)
--  bolsa: trozo del nombre de sus bolsas especiales; herramientas: ids de objeto
local PROFESIONES = {
    { clave = 'sastreria', nombres = { 'sastreria', 'tailoring' },
        comerciable = { 'tela', 'cloth' }, bolsa = { 'sastre', 'tailor' } },
    { clave = 'peleteria', nombres = { 'peleteria', 'leatherworking' },
        comerciable = { 'cuero', 'leather' }, bolsa = { 'peleter', 'leather' } },
    { clave = 'herreria', nombres = { 'herreria', 'blacksmithing' },
        comerciable = { 'metal', 'elemental' }, herramientas = { 5956 } },
    { clave = 'ingenieria', nombres = { 'ingenieria', 'engineering' },
        comerciable = { 'parte', 'part', 'dispositivo', 'device', 'explosiv', 'metal' },
        bolsa = { 'ingenier', 'engineer' }, herramientas = { 6219, 10498 } },
    { clave = 'joyeria', nombres = { 'joyeria', 'jewelcrafting' },
        comerciable = { 'joyer', 'jewel', 'metal' }, clases = { 'gema', 'gem' },
        bolsa = { 'gema', 'gem' }, herramientas = { 20815 } },
    { clave = 'alquimia', nombres = { 'alquimia', 'alchemy' },
        comerciable = { 'hierba', 'herb', 'elemental' },
        consumible = { 'pocion', 'potion', 'elixir', 'frasco', 'flask' } },
    { clave = 'inscripcion', nombres = { 'inscripcion', 'inscription' },
        comerciable = { 'hierba', 'herb' }, clases = { 'glifo', 'glyph' },
        consumible = { 'pergamino', 'scroll' }, bolsa = { 'inscrip' }, herramientas = { 39505 } },
    { clave = 'encantamiento', nombres = { 'encantamiento', 'enchanting' },
        comerciable = { 'encant', 'enchant' }, consumible = { 'mejora', 'enhancement' },
        bolsa = { 'encant', 'enchant' },
        herramientas = { 6218, 6339, 11130, 11145, 16207, 22461, 22462, 22463, 44452 } },
    { clave = 'mineria', nombres = { 'mineria', 'mining' },
        comerciable = { 'metal' }, bolsa = { 'miner', 'mining' }, herramientas = { 2901 } },
    { clave = 'herboristeria', nombres = { 'herboristeria', 'herbalism' },
        comerciable = { 'hierba', 'herb' }, bolsa = { 'herbor', 'herb' } },
    { clave = 'desuello', nombres = { 'desuello', 'skinning' },
        comerciable = { 'cuero', 'leather' }, herramientas = { 7005 } },
    { clave = 'cocina', nombres = { 'cocina', 'cooking' },
        comerciable = { 'carne', 'meat' }, consumible = { 'comida', 'food' } },
    { clave = 'primeros auxilios', nombres = { 'primeros auxilios', 'first aid' },
        comerciable = { 'tela', 'cloth' }, consumible = { 'venda', 'bandage' } },
    { clave = 'pesca', nombres = { 'pesca', 'fishing' },
        armas = { 'pescar', 'fishing' } },
}
-- Los mismos criterios con los números del juego (subclases de Item.dbc). Se usan con
-- la base de objetos del addon, que sirve aunque el objeto no esté en la caché.
--  receta: subclase de receta; comerciable, consumible, bolsa, arma: subclases
local NUMEROS = {
    sastreria = { receta = 2, comerciable = { 5 } },
    peleteria = { receta = 1, comerciable = { 6 }, bolsa = { 7 } },
    herreria = { receta = 4, comerciable = { 7, 10 } },
    ingenieria = { receta = 3, comerciable = { 1, 2, 3, 7 }, bolsa = { 4 } },
    joyeria = { receta = 10, comerciable = { 4, 7 }, bolsa = { 5 }, gema = true },
    alquimia = { receta = 6, comerciable = { 9, 10 }, consumible = { 1, 2, 3 } },
    inscripcion = { receta = 11, comerciable = { 9 }, consumible = { 4 }, bolsa = { 8 }, glifo = true },
    encantamiento = { receta = 8, comerciable = { 12 }, consumible = { 6 }, bolsa = { 3 } },
    mineria = { comerciable = { 7 }, bolsa = { 6 } },
    herboristeria = { comerciable = { 9 }, bolsa = { 2 } },
    desuello = { comerciable = { 6 } },
    cocina = { receta = 5, comerciable = { 8 }, consumible = { 5 } },
    ['primeros auxilios'] = { receta = 7, comerciable = { 5 }, consumible = { 7 } },
    pesca = { receta = 9, arma = { 20 } },
}
for _, p in ipairs(PROFESIONES) do
    p.n = NUMEROS[p.clave] or {}
    for _, campo in ipairs({ 'comerciable', 'consumible', 'bolsa', 'arma' }) do
        local t = {}
        for _, v in ipairs(p.n[campo] or {}) do t[v] = true end
        p.n[campo] = t
    end
end

-- La navaja gnómica sirve para casi todo
local NAVAJA = 40772
for _, p in ipairs(PROFESIONES) do
    p.herramientas = p.herramientas or {}
    if p.clave == 'herreria' or p.clave == 'ingenieria' or p.clave == 'mineria' or p.clave == 'desuello'
        or p.clave == 'encantamiento' then
        p.herramientas[#p.herramientas + 1] = NAVAJA
    end
    local h = {}
    for _, id in ipairs(p.herramientas) do h[id] = true end
    p.herramientas = h
end

-- Profesión que se busca con el texto (al menos 3 letras, por el principio del nombre)
function Oficios.Profesion(texto)
    texto = Normal(texto)
    if #texto < 3 then return end
    for _, p in ipairs(PROFESIONES) do
        for _, n in ipairs(p.nombres) do
            if n:sub(1, #texto) == texto then return p end
        end
    end
end

-- Profesión por el nombre que da la ventana de profesión del juego
local function PorNombre(nombre)
    nombre = Normal(nombre)
    for _, p in ipairs(PROFESIONES) do
        for _, n in ipairs(p.nombres) do
            if n == nombre then return p end
        end
    end
end

local function Contiene(texto, trozos)
    if not texto or not trozos then return false end
    texto = Normal(texto)
    for _, t in ipairs(trozos) do
        if texto:find(t, 1, true) then return true end
    end
    return false
end

-- Nombres de las clases de objeto del juego (en el idioma del cliente)
local CLASES
local function Clases()
    if not CLASES and GetAuctionItemClasses then
        local c = { GetAuctionItemClasses() }
        -- Orden fijo del juego: 1 armas, 3 recipiente, 4 consumible, 6 objeto comerciable, 9 receta
        CLASES = { armas = Normal(c[1]), recipiente = Normal(c[3]), consumible = Normal(c[4]),
            comerciable = Normal(c[6]), receta = Normal(c[9]) }
    end
    return CLASES or {}
end

local function Id(enlace) return tonumber(tostring(enlace or ''):match('item:(%d+)')) end

-- La profesión que pide el objeto para usarse. El juego no la da: se lee de su ficha
local piden = {} -- [idObjeto] = clave de la profesión, o false
local lector, patron

local function Pide(enlace, id)
    if piden[id] ~= nil then return piden[id] end
    if not GetItemInfo(enlace) then return end -- aún sin datos: se reintenta
    if not lector then
        lector = CreateFrame('GameTooltip', 'DFOficiosFicha', nil, 'GameTooltipTemplate')
        -- El texto del juego («Requiere %s (%d)») convertido en patrón de búsqueda
        local formato = (ITEM_MIN_SKILL or 'Requiere %s (%d)'):gsub('%%%d%$', '%%')
        patron = '^' .. formato:gsub('[%(%)%.%+%-%*%?%[%]%^%$]', '%%%0'):gsub('%%s', '(.-)'):gsub('%%d', '%%d+') .. '$'
    end
    if not lector.SetHyperlink then return end
    lector:SetOwner(UIParent, 'ANCHOR_NONE')
    lector:ClearLines()
    lector:SetHyperlink(enlace)
    local hallado = false
    for i = 1, lector:NumLines() or 0 do
        local linea = _G['DFOficiosFichaTextLeft' .. i]
        local nombre = linea and (linea:GetText() or ''):match(patron)
        local p = nombre and PorNombre(nombre)
        if p then
            hallado = p.clave
            break
        end
    end
    piden[id] = hallado
    return hallado
end

-- ¿El objeto tiene que ver con la profesión p?
function Oficios.Relacionado(enlace, p)
    if not enlace or not p then return false end
    local id = Id(enlace)
    if id and p.herramientas[id] then return true end
    if id and Pide(enlace, id) == p.clave then return true end
    if id and guardado and guardado[p.clave] and guardado[p.clave][id] then return true end
    -- Base del addon: lo que fabrican y piden todas las recetas de la profesión
    local D = DF.Datos
    local recetas = D and D.Oficio and D.Oficio(p.clave)
    if id and recetas and (recetas.fabrica[id] or recetas.usa[id]) then return true end
    -- Por la clase del objeto (números del juego, sin depender del idioma)
    local clase, subclase
    if id and D and D.Objeto then clase, subclase = D.Objeto(id) end
    if clase then
        local K, n = D.CLASE, p.n
        if clase == K.RECETA then return subclase == n.receta end
        if clase == K.COMERCIABLE then return n.comerciable[subclase] == true end
        if clase == K.CONSUMIBLE then return n.consumible[subclase] == true end
        if clase == K.RECIPIENTE then return n.bolsa[subclase] == true end
        if clase == K.ARMA then return n.arma[subclase] == true end
        if clase == K.GEMA then return n.gema == true end
        if clase == K.GLIFO then return n.glifo == true end
        return false
    end
    -- Sin la base: por los nombres de tipo y subtipo que da el juego
    local _, _, _, _, _, tipo, subtipo = GetItemInfo(enlace)
    if not tipo then return false end
    local c = Clases()
    tipo = Normal(tipo)
    if tipo == c.receta then return Contiene(subtipo, p.nombres) end
    if tipo == c.comerciable then return Contiene(subtipo, p.comerciable) end
    if tipo == c.consumible then return Contiene(subtipo, p.consumible) end
    if tipo == c.recipiente then return Contiene(subtipo, p.bolsa) end
    if tipo == c.armas then return Contiene(subtipo, p.armas) end
    return Contiene(tipo, p.clases)
end

-- Para el buscador: ¿el texto es una profesión y el objeto tiene que ver con ella?
function Oficios.Coincide(enlace, texto)
    local p = Oficios.Profesion(texto)
    return p ~= nil and Oficios.Relacionado(enlace, p)
end

-----------------------------------
-- Aprender de la ventana de profesión: lo que fabrica y lo que usa cada receta

function Oficios.Aprender()
    if not guardado or not GetTradeSkillLine or not GetNumTradeSkills then return end
    -- No se aprende de la ventana de otro jugador (enlace de profesión)
    if IsTradeSkillLinked and IsTradeSkillLinked() then return end
    local p = PorNombre((GetTradeSkillLine()))
    if not p then return end
    local lista = guardado[p.clave] or {}
    guardado[p.clave] = lista
    for i = 1, GetNumTradeSkills() do
        local _, tipo = GetTradeSkillInfo(i)
        if tipo and tipo ~= 'header' then
            local hecho = Id(GetTradeSkillItemLink(i))
            if hecho then lista[hecho] = 1 end
            for r = 1, (GetTradeSkillNumReagents(i) or 0) do
                local material = Id(GetTradeSkillReagentItemLink(i, r))
                if material and not lista[material] then lista[material] = 2 end
            end
        end
    end
end

local eventos = CreateFrame('Frame')
eventos:RegisterEvent('PLAYER_LOGIN')
eventos:RegisterEvent('TRADE_SKILL_SHOW')
eventos:RegisterEvent('TRADE_SKILL_UPDATE')
eventos:SetScript('OnEvent', function(_, evento)
    if evento == 'PLAYER_LOGIN' then
        if DF.db then
            guardado = DF.db:RegisterNamespace('Oficios', { global = { objetos = {} } }).global.objetos
        end
        return
    end
    Oficios.Aprender()
end)
