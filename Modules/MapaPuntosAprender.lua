-- Aprender los NPC jugando (herramienta para armar los datos del mapa).
--  * Al hablar con ellos (banco, subasta, vuelo, vendedor...): el juego dice qué son.
--  * Al pasar el ratón por encima estando cerca: se sabe qué son por su título
--    ("Instructor de herrería", "Maestro de vuelo"...).
-- La posición es la del jugador, que está a pocos pasos del NPC. Se guarda en
-- Mapa.global.npcs y gen/npcs.lua lo pasa a Datos\NPCsConocidos.lua.
-- Si se borra este archivo (y su línea del .toc), el mapa sigue mostrando los NPC
-- que trae el addon y los ya aprendidos; solo deja de aprender nuevos.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Mapa = DF.Mapa
if not (Mapa and Mapa.NPCsAprendidos and Mapa.Clasificar) then return end

-- Lo que hace el NPC pesa más que lo que vende: un posadero también vende
local PRIORIDAD = { vendedor = 1, reparar = 2 }

-- Título del NPC: segunda línea de su descripción, si no es la del nivel
local lector
local function Titulo(unidad)
    if not lector then
        lector = CreateFrame('GameTooltip', 'RetailUIMapaLector', nil, 'GameTooltipTemplate')
        lector:SetOwner(WorldFrame, 'ANCHOR_NONE')
    end
    lector:ClearLines()
    lector:SetUnit(unidad)
    local linea = _G['RetailUIMapaLectorTextLeft2']
    local texto = linea and linea:GetText()
    if not texto or texto:find('^' .. (LEVEL or 'Nivel')) or texto:find('^Nivel') then return end
    return (texto:gsub('^<(.*)>$', '%1'))
end

local function IdNPC(unidad)
    local guid = UnitGUID(unidad)
    if not guid then return end
    return tonumber(guid:sub(7, 12), 16)
end

-- Guarda un punto aprendido. unidad: 'npc' o 'mouseover' (nil para buzón y barbería)
function Mapa.Aprender(tipo, unidad, nombre, icono)
    local npcs = Mapa.NPCsAprendidos()
    if not npcs or not Mapa.TIPOS_PUNTO[tipo] then return end
    local clave, sub, recorte
    if unidad then
        local npc = IdNPC(unidad)
        clave = npc and ('npc' .. npc) or UnitName(unidad)
        nombre = nombre or UnitName(unidad)
        sub = Titulo(unidad)
        if tipo == 'profesion' or tipo == 'clase' then
            local t, i, r = Mapa.Clasificar(sub)
            if t == tipo then icono, recorte = i, r end
        end
    end
    local id, piso, x, y = Mapa.PosicionJugador()
    if not id or id == 0 then return end
    -- Sin NPC (buzón, sillón de barbería): uno por lugar
    clave = clave or string.format('%s:%.2f:%.2f', tipo, x, y)
    npcs[id] = npcs[id] or {}
    local viejo = npcs[id][clave]
    if viejo and (PRIORIDAD[viejo.tipo] or 9) > (PRIORIDAD[tipo] or 9) then return end
    npcs[id][clave] = { tipo = tipo, nombre = nombre, sub = sub, icono = icono or (viejo and viejo.icono), recorte = recorte,
        x = math.floor(x * 1000 + 0.5) / 1000, y = math.floor(y * 1000 + 0.5) / 1000, piso = piso }
    Mapa.RefrescarPuntos()
end

-- Al pasar el ratón por un NPC cercano (a unos 10 metros) con un título conocido
local function Mirar()
    local u = 'mouseover'
    if not UnitExists(u) or UnitIsPlayer(u) or UnitPlayerControlled(u) then return end
    if not (CheckInteractDistance and CheckInteractDistance(u, 3)) then return end
    local tipo, icono = Mapa.Clasificar(Titulo(u))
    if not tipo then return end
    -- Si ya se conoce con ese tipo, no hace falta volver a mirar dónde está
    local npc = IdNPC(u)
    local npcs = Mapa.NPCsAprendidos()
    if npc and npcs then
        for _, zona in pairs(npcs) do
            local p = zona['npc' .. npc]
            if p and p.tipo == tipo then return end
        end
    end
    Mapa.Aprender(tipo, u, nil, icono)
end

local TIPOS_CHARLA = { binder = 'posadero', battlemaster = 'batalla', banker = 'banquero', taxi = 'vuelo' }
local APRENDER = {
    UPDATE_MOUSEOVER_UNIT = Mirar,
    BANKFRAME_OPENED = function() Mapa.Aprender('banquero', 'npc') end,
    GUILDBANKFRAME_OPENED = function() Mapa.Aprender('banquero', nil, 'Banco de la hermandad') end,
    AUCTION_HOUSE_SHOW = function() Mapa.Aprender('subastador', 'npc') end,
    TAXIMAP_OPENED = function() Mapa.Aprender('vuelo', 'npc') end,
    PET_STABLE_SHOW = function() Mapa.Aprender('establos', 'npc') end,
    MAIL_SHOW = function() Mapa.Aprender('buzon', nil, 'Buzón') end,
    BARBER_SHOP_OPEN = function() Mapa.Aprender('barberia', nil, 'Barbería') end,
    MERCHANT_SHOW = function()
        Mapa.Aprender(CanMerchantRepair and CanMerchantRepair() and 'reparar' or 'vendedor', 'npc')
    end,
    TRAINER_SHOW = function()
        Mapa.Aprender(IsTradeskillTrainer and IsTradeskillTrainer() and 'profesion' or 'clase', 'npc')
    end,
    GOSSIP_SHOW = function()
        local opciones = { GetGossipOptions() }
        for i = 2, #opciones, 2 do
            local tipo = TIPOS_CHARLA[opciones[i]]
            if tipo then Mapa.Aprender(tipo, 'npc'); return end
        end
    end,
}

-- Mayús + clic derecho en un punto aprendido: olvidarlo
Mapa.ExtenderPuntos({
    Tooltip = function(p)
        if p.aprendido then GameTooltip:AddLine('Mayús + clic derecho: olvidar este punto', 0.5, 0.5, 0.5) end
    end,
    ClicDerecho = function(_, p)
        if not (p.aprendido and IsShiftKeyDown()) then return end
        local zona = Mapa.NPCsAprendidos()[p.zona]
        if zona then zona[p.clave] = nil end
        GameTooltip:Hide()
        Mapa.RefrescarPuntos()
        return true
    end,
})

local aprender = CreateFrame('Frame')
for evento in pairs(APRENDER) do aprender:RegisterEvent(evento) end
aprender:SetScript('OnEvent', function(_, evento)
    if not Mapa.global then return end
    local ok, err = pcall(APRENDER[evento])
    if not ok and DF.Herramientas and DF.Herramientas.Depurar then DF.Herramientas.Depurar(err) end
end)
