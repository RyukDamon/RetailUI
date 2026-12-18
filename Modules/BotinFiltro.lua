-- Filtro del botín por clase y rol, como el de la Guía de aventura de Retail. Lo usa la página
-- de cada jefe del mapa (MapaJefes.lua); se puede quitar: sin este archivo se ve todo el botín.
--  * Clase: el tipo de armadura (a nivel 80) y las armas que puede usar, y la línea «Clases:»
--    de los objetos que la traen (fichas de conjunto, por ejemplo).
--  * Rol: por las estadísticas del objeto. Defensa, esquivar, parar o bloqueo: tanque. Poder con
--    espíritu o maná cada 5 s: sanador. Fuerza, agilidad o poder de ataque: daño físico...
--  * Sin datos del objeto todavía (no llegó del servidor), se muestra.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Filtro = {}
DF.BotinFiltro = Filtro

Filtro.CLASES = { 'WARRIOR', 'PALADIN', 'DEATHKNIGHT', 'HUNTER', 'ROGUE', 'SHAMAN', 'DRUID', 'PRIEST', 'MAGE', 'WARLOCK' }

-- Roles que puede hacer cada clase
local ROLES = {
    WARRIOR = { tanque = true, dps = true }, PALADIN = { tanque = true, sanador = true, dps = true },
    DEATHKNIGHT = { tanque = true, dps = true }, HUNTER = { dps = true }, ROGUE = { dps = true },
    SHAMAN = { sanador = true, dps = true }, DRUID = { tanque = true, sanador = true, dps = true },
    PRIEST = { sanador = true, dps = true }, MAGE = { dps = true }, WARLOCK = { dps = true },
}
Filtro.ROLES = ROLES

-- Rol de cada rama de talentos (1, 2, 3)
local RAMAS = {
    WARRIOR = { 'dps', 'dps', 'tanque' }, PALADIN = { 'sanador', 'tanque', 'dps' }, DEATHKNIGHT = { 'tanque', 'dps', 'dps' },
    HUNTER = { 'dps', 'dps', 'dps' }, ROGUE = { 'dps', 'dps', 'dps' }, SHAMAN = { 'dps', 'dps', 'sanador' },
    DRUID = { 'dps', 'tanque', 'sanador' }, PRIEST = { 'sanador', 'sanador', 'dps' }, MAGE = { 'dps', 'dps', 'dps' },
    WARLOCK = { 'dps', 'dps', 'dps' },
}

-- Armadura a nivel 80 (número de la lista de subclases de armadura del juego:
-- 1 miscelánea, 2 tela, 3 cuero, 4 malla, 5 placas, 6 escudos, 7 tratados, 8 ídolos, 9 tótems, 10 sigilos)
local ARMADURA = {
    WARRIOR = { [5] = true, [6] = true }, PALADIN = { [5] = true, [6] = true, [7] = true },
    DEATHKNIGHT = { [5] = true, [10] = true }, HUNTER = { [4] = true }, ROGUE = { [3] = true },
    SHAMAN = { [4] = true, [6] = true, [9] = true }, DRUID = { [3] = true, [8] = true },
    PRIEST = { [2] = true }, MAGE = { [2] = true }, WARLOCK = { [2] = true },
}
-- Armas (subclases de arma del juego: 1 hacha 1M, 2 hacha 2M, 3 arco, 4 arma de fuego, 5 maza 1M,
-- 6 maza 2M, 7 arma de asta, 8 espada 1M, 9 espada 2M, 10 bastón, 11 puño, 12 miscelánea,
-- 13 daga, 14 arrojadiza, 15 ballesta, 16 varita, 17 caña de pescar)
local function Lista(...) local t = {}; for _, n in ipairs({ ... }) do t[n] = true end; return t end
local ARMAS = {
    WARRIOR = Lista(1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 14, 15),
    PALADIN = Lista(1, 2, 5, 6, 7, 8, 9), DEATHKNIGHT = Lista(1, 2, 5, 6, 7, 8, 9),
    HUNTER = Lista(1, 2, 3, 4, 7, 8, 9, 10, 11, 13, 14, 15), ROGUE = Lista(1, 3, 4, 5, 8, 11, 13, 14, 15),
    SHAMAN = Lista(1, 2, 5, 6, 10, 11, 13), DRUID = Lista(5, 6, 7, 10, 11, 13),
    PRIEST = Lista(5, 10, 13, 16), MAGE = Lista(8, 10, 13, 16), WARLOCK = Lista(8, 10, 13, 16),
}
-- Lo que se lleva en la mano izquierda (no es arma ni escudo): para los que lanzan hechizos
local SOSTENER = Lista('PALADIN', 'SHAMAN', 'DRUID', 'PRIEST', 'MAGE', 'WARLOCK')

-- Nombres del juego (en el idioma del cliente) -> número de subclase
local subclases
local function Subclases()
    -- Se guardan solo si el juego ya dio los nombres (si no, se vuelven a pedir)
    if subclases and subclases.arma then return subclases end
    subclases = { arma = nil, armadura = nil, armas = {}, armaduras = {} }
    if GetAuctionItemClasses then
        local clases = { GetAuctionItemClasses() }
        subclases.arma, subclases.armadura = clases[1], clases[2]
        for i, n in ipairs({ GetAuctionItemSubClasses(1) }) do subclases.armas[n] = i end
        for i, n in ipairs({ GetAuctionItemSubClasses(2) }) do subclases.armaduras[n] = i end
    end
    return subclases
end

-- Nombre de una clase en el idioma del juego (para la línea «Clases:»)
function Filtro.NombreClase(clase)
    local l = LOCALIZED_CLASS_NAMES_MALE
    return l and l[clase] or clase
end
local function NombresClase(clase)
    return (LOCALIZED_CLASS_NAMES_MALE or {})[clase], (LOCALIZED_CLASS_NAMES_FEMALE or {})[clase]
end

-- Tu clase y el rol de tu rama con más puntos
function Filtro.Tuyo()
    local _, clase = UnitClass('player')
    local rol, mas = nil, -1
    for rama = 1, 3 do
        local puntos = GetTalentTabInfo and select(3, GetTalentTabInfo(rama)) or 0
        if (puntos or 0) > mas then mas, rol = puntos or 0, RAMAS[clase] and RAMAS[clase][rama] end
    end
    if mas <= 0 then rol = nil end
    return clase, rol
end

-- Lector oculto para la línea «Clases:» del objeto
local lector
local function ClasesDelObjeto(enlace)
    if not ITEM_CLASSES_ALLOWED then return end
    if not lector then
        lector = CreateFrame('GameTooltip', 'RetailUIBotinFiltroLector', nil, 'GameTooltipTemplate')
    end
    lector:SetOwner(WorldFrame, 'ANCHOR_NONE')
    lector:ClearLines()
    lector:SetHyperlink(enlace)
    local patron = '^' .. ITEM_CLASSES_ALLOWED:gsub('%%s', '(.+)') .. '$'
    for i = 2, lector:NumLines() or 0 do
        local t = _G['RetailUIBotinFiltroLectorTextLeft' .. i]
        local texto = t and t:GetText()
        local lista = texto and texto:match(patron)
        if lista then return lista end
    end
end

-- Para qué sirve el objeto por sus estadísticas: tanque, sanador, hechizos (daño o sanación),
-- fuerza, agilidad, físico o nada (sin estadísticas de rol)
function Filtro.Perfil(enlace)
    local s = GetItemStats and GetItemStats(enlace)
    if not s then return 'nada' end
    local function Hay(clave) return (s[clave] or 0) > 0 end
    if Hay('ITEM_MOD_DEFENSE_SKILL_RATING_SHORT') or Hay('ITEM_MOD_DODGE_RATING_SHORT') or Hay('ITEM_MOD_PARRY_RATING_SHORT')
        or Hay('ITEM_MOD_BLOCK_RATING_SHORT') or Hay('ITEM_MOD_BLOCK_VALUE_SHORT') then
        return 'tanque'
    end
    if Hay('ITEM_MOD_SPELL_POWER_SHORT') or Hay('ITEM_MOD_INTELLECT_SHORT') then
        if Hay('ITEM_MOD_HIT_RATING_SHORT') then return 'hechizosDano' end
        if Hay('ITEM_MOD_SPIRIT_SHORT') or Hay('ITEM_MOD_MANA_REGENERATION_SHORT') then return 'sanador' end
        return 'hechizos'
    end
    if Hay('ITEM_MOD_STRENGTH_SHORT') then return 'fuerza' end
    if Hay('ITEM_MOD_AGILITY_SHORT') then return 'agilidad' end
    if Hay('ITEM_MOD_ATTACK_POWER_SHORT') or Hay('ITEM_MOD_ARMOR_PENETRATION_RATING_SHORT') or Hay('ITEM_MOD_EXPERTISE_RATING_SHORT') then
        return 'fisico'
    end
    return 'nada'
end

-- ¿Ese perfil le sirve a esa clase en ese rol?
local LANZADORES = Lista('PALADIN', 'SHAMAN', 'DRUID', 'PRIEST', 'MAGE', 'WARLOCK')
local DANO_HECHIZOS = Lista('SHAMAN', 'DRUID', 'PRIEST', 'MAGE', 'WARLOCK')
local FUERZA = Lista('WARRIOR', 'PALADIN', 'DEATHKNIGHT')
local AGILIDAD = Lista('HUNTER', 'ROGUE', 'SHAMAN', 'DRUID')
local function SirvePerfil(perfil, clase, rol)
    if perfil == 'nada' then return true end
    if perfil == 'tanque' then return rol == 'tanque' and clase ~= 'DRUID' end
    if perfil == 'sanador' then return rol == 'sanador' end
    if perfil == 'hechizos' then return (rol == 'sanador') or (rol == 'dps' and DANO_HECHIZOS[clase]) or false end
    if perfil == 'hechizosDano' then return rol == 'dps' and DANO_HECHIZOS[clase] or false end
    if perfil == 'fuerza' then return FUERZA[clase] and (rol == 'dps' or rol == 'tanque') or false end
    if perfil == 'agilidad' then return AGILIDAD[clase] and (rol == 'dps' or (rol == 'tanque' and clase == 'DRUID')) or false end
    if perfil == 'fisico' then return rol == 'dps' and not DANO_HECHIZOS[clase] or (rol == 'dps' and (clase == 'SHAMAN' or clase == 'DRUID')) or false end
    return true
end
Filtro.SirvePerfil = SirvePerfil

-- Lista de ClassLoot (Datos\BotinClases.lua): letra de cada clase y rol
local LETRAS = {
    WARRIOR = { tanque = 'a', dps = 'b' }, PALADIN = { tanque = 'c', sanador = 'd', dps = 'e' },
    DEATHKNIGHT = { tanque = 'f', dps = 'g' }, HUNTER = { dps = 'h' }, ROGUE = { dps = 'i' },
    SHAMAN = { sanador = 'j', dps = 'k' }, DRUID = { tanque = 'l', sanador = 'm', dps = 'n' },
    PRIEST = { sanador = 'o', dps = 'p' }, MAGE = { dps = 'q' }, WARLOCK = { dps = 'r' },
}
-- Letras del objeto en la lista (nil si no está)
local function LetrasDe(objeto)
    local lista = DF.BotinClases
    local id = tonumber(objeto) or tonumber(tostring(objeto):match('item:(%d+)'))
    return lista and id and lista[id]
end

-- Según la lista: true o false si el objeto está en ella; nil si no está (se decide por sus datos).
-- La lista ya tiene en cuenta armadura, armas y clases (en minúscula sirve, en mayúscula es BiS)
function Filtro.SegunLista(objeto, clase, rol)
    local letras = LetrasDe(objeto)
    if not (letras and LETRAS[clase]) then return nil end
    for r, letra in pairs(LETRAS[clase]) do
        if (not rol or r == rol) and (letras:find(letra, 1, true) or letras:find(letra:upper(), 1, true)) then return true end
    end
    return false
end

-- ¿Es BiS para esa clase (y rol, si se da)? Según los equipos de WoWSims
function Filtro.EsBis(objeto, clase, rol)
    local letras = LetrasDe(objeto)
    if not (letras and LETRAS[clase]) then return false end
    for r, letra in pairs(LETRAS[clase]) do
        if (not rol or r == rol) and letras:find(letra:upper(), 1, true) then return true end
    end
    return false
end

-- ¿El objeto le sirve a esa clase (y rol, si se da)? nil si aún no se sabe (sin datos)
function Filtro.Sirve(objeto, clase, rol)
    if not clase then return true end
    -- Lista de Datos\BotinClases.lua: si el objeto está, decide ella (incluye las piezas BiS de
    -- otra armadura, como los guantes de cuero de los guerreros en ICC)
    local segun = Filtro.SegunLista(objeto, clase, rol)
    if segun ~= nil then return segun end
    local _, enlace, _, _, _, tipo, subtipo, _, ranura = GetItemInfo(objeto)
    if not enlace then return nil end
    -- Línea «Clases:» del objeto
    local permitidas = ClasesDelObjeto(enlace)
    if permitidas then
        local m, f = NombresClase(clase)
        if not ((m and permitidas:find(m, 1, true)) or (f and permitidas:find(f, 1, true))) then return false end
    end
    local sc = Subclases()
    if tipo == sc.armadura then
        local n = sc.armaduras[subtipo]
        -- Capas, cuellos, anillos y abalorios son «Miscelánea» o tela de capa: valen para todos
        if ranura == 'INVTYPE_CLOAK' then n = nil end
        if ranura == 'INVTYPE_HOLDABLE' then
            if not SOSTENER[clase] then return false end
            n = nil
        end
        if n and n ~= 1 and not ARMADURA[clase][n] then return false end
    elseif tipo == sc.arma then
        local n = sc.armas[subtipo]
        if n and n ~= 12 and n ~= 17 and not ARMAS[clase][n] then return false end
    elseif ranura == nil or ranura == '' then
        -- No se equipa (fichas, monturas, patrones): solo cuenta la línea «Clases:»
        return true
    end
    local perfil = Filtro.Perfil(enlace)
    if rol then return SirvePerfil(perfil, clase, rol) and true or false end
    for r in pairs(ROLES[clase]) do
        if SirvePerfil(perfil, clase, r) then return true end
    end
    return false
end
