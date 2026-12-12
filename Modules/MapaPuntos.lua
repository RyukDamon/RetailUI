-- Puntos del mapa grande, como en Retail:
--  * Entradas de mazmorras y bandas, jefes de mundo y transportes (barcos,
--    zepelines, portales, tranvía), de Datos\MapaPuntos.lua.
--  * Servicios de las ciudades (banco, subasta, posada, vuelo...): el juego
--    no da su posición, así que se aprenden solos al hablar con cada NPC
--    y se guardan para todos los personajes.
-- Cada fuente de puntos se registra con Mapa.RegistrarFuente; la capa,
-- los iconos, la leyenda y el filtro son comunes a todas.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Mapa = DF.Mapa

local TEXTURA = 'Interface\\AddOns\\RetailUI\\Textures\\Mapa\\Puntos'

-----------------------------------
-- Tipos de punto

-- Recorte de la celda i (desde 0) de la hoja de iconos: 8 x 4 iconos de 32
local function Celda(i)
    local x, y = i % 8, math.floor(i / 8)
    return { x / 8, (x + 1) / 8, y / 4, (y + 1) / 4 }
end

-- [tipo] = { celda, nombre, campo de los ajustes que lo muestra }
local TIPOS = {
    dungeon    = { 0, 'Mazmorra', 'puntosLugares' },
    raid       = { 1, 'Banda', 'puntosLugares' },
    worldboss  = { 2, 'Jefe de mundo', 'puntosLugares' },
    boat       = { 3, 'Barco', 'puntosTransporte' },
    zepp       = { 4, 'Zepelín', 'puntosTransporte' },
    tram       = { 4, 'Tranvía', 'puntosTransporte' },
    portal     = { 7, 'Portal', 'puntosTransporte' },
    banquero   = { 8, 'Banquero', 'puntosServicios' },
    subastador = { 9, 'Subastador', 'puntosServicios' },
    posadero   = { 10, 'Posadero', 'puntosServicios' },
    vuelo      = { 11, 'Maestro de vuelo', 'puntosServicios' },
    establos   = { 12, 'Maestro de establos', 'puntosServicios' },
    buzon      = { 13, 'Buzón', 'puntosServicios' },
    reparar    = { 14, 'Reparaciones', 'puntosServicios' },
    clase      = { 15, 'Instructor de clase', 'puntosServicios' },
    profesion  = { 16, 'Instructor de profesión', 'puntosServicios' },
    batalla    = { 21, 'Maestro de batalla', 'puntosServicios' },
    barberia   = { 22, 'Barbería', 'puntosServicios' },
    vendedor   = { 24, 'Vendedor', 'puntosServicios' },
}
local PORTAL_FACCION = { Alianza = 5, Horda = 6 }
Mapa.TIPOS_PUNTO = TIPOS

-- Icono de un punto (los portales de un bando llevan su color)
local function Icono(punto)
    local celda = TIPOS[punto.tipo][1]
    if punto.tipo == 'portal' and punto.faccion then celda = PORTAL_FACCION[punto.faccion] or celda end
    return TEXTURA, Celda(celda)
end

-- Leyenda y filtro
local function ItemLeyenda(tipo)
    return { TIPOS[tipo][2], TEXTURA, Celda(TIPOS[tipo][1]) }
end
Mapa.LEYENDA_EXTRA = Mapa.LEYENDA_EXTRA or {}
for _, it in ipairs({
    { seccion = 'Lugares' }, 'dungeon', 'raid', 'worldboss',
    { seccion = 'Transporte' }, 'boat', 'zepp', 'portal', 'tram',
    { seccion = 'Servicios (se aprenden al hablar con ellos)' },
    'banquero', 'subastador', 'posadero', 'vuelo', 'establos', 'buzon',
    'reparar', 'vendedor', 'clase', 'profesion', 'batalla', 'barberia',
}) do
    Mapa.LEYENDA_EXTRA[#Mapa.LEYENDA_EXTRA + 1] = type(it) == 'string' and ItemLeyenda(it) or it
end
for _, o in ipairs({
    { titulo = 'Puntos del mapa' },
    { 'Mazmorras, bandas y jefes', 'puntosLugares' },
    { 'Barcos, zepelines y portales', 'puntosTransporte' },
    { 'Servicios de las ciudades', 'puntosServicios' },
}) do
    Mapa.OPCIONES_FILTRO[#Mapa.OPCIONES_FILTRO + 1] = o
end

-----------------------------------
-- Mapa que se ve

-- Identifica el mapa que se ve: areaID y piso
function Mapa.MapaActual()
    local id = GetCurrentMapAreaID and GetCurrentMapAreaID() or 0
    local piso = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    return id, piso
end

-- Lleva el mapa a otro (por areaID), como la ruta y los eventos
function Mapa.IrAMapa(id, piso)
    if not (id and SetMapByID) then return end
    SetMapByID(id)
    if piso and piso > 0 and SetDungeonMapLevel then SetDungeonMapLevel(piso) end
end

-- Posición del jugador en su zona, sin cambiar el mapa que se está mirando
function Mapa.PosicionJugador()
    if not (SetMapToCurrentZone and GetPlayerMapPosition) then return end
    local abierto = WorldMapFrame and WorldMapFrame:IsShown()
    local c, z = GetCurrentMapContinent(), GetCurrentMapZone()
    local idVisto, pisoVisto = Mapa.MapaActual()
    SetMapToCurrentZone()
    local x, y = GetPlayerMapPosition('player')
    local id, piso = Mapa.MapaActual()
    if abierto and (id ~= idVisto or piso ~= pisoVisto) then
        if z and z > 0 then SetMapZoom(c, z)
        elseif idVisto and idVisto > 0 then SetMapByID(idVisto)
        else SetMapZoom(c or -1) end
        if pisoVisto and pisoVisto > 0 then SetDungeonMapLevel(pisoVisto) end
    end
    if not x or (x == 0 and y == 0) then return end
    return id, piso, x, y
end

-----------------------------------
-- Fuentes de puntos

-- fuente = { Obtener = function(areaID, piso) return { puntos } end }
-- Cada punto: { x, y, tipo, nombre, sub, nivel, faccion, mapa, destinos, aprendido }
local fuentes = {}
function Mapa.RegistrarFuente(nombre, fuente)
    fuentes[#fuentes + 1] = fuente
    fuente.nombre = nombre
end

-- Fuente 1: los datos fijos, por zona
local porZona
local function Indexar()
    porZona = {}
    for _, p in ipairs(DF.DatosPuntos or {}) do
        local lista = porZona[p.zona] or {}
        lista[#lista + 1] = p
        porZona[p.zona] = lista
    end
end

local FACCION = { Alliance = 'Alianza', Horde = 'Horda' }
Mapa.RegistrarFuente('lugares', {
    Obtener = function(id, piso)
        if not porZona then Indexar() end
        if piso and piso > 1 then return end -- las coordenadas son del primer piso
        local propia = FACCION[UnitFactionGroup('player') or '']
        local lista = {}
        for _, p in ipairs(porZona[id] or {}) do
            if not p.faccion or p.faccion == propia then lista[#lista + 1] = p end
        end
        return lista
    end,
})

-- Fuente 2: los NPC aprendidos
local function Aprendidos() return Mapa.global and Mapa.global.npcs end
Mapa.RegistrarFuente('servicios', {
    Obtener = function(id, piso)
        local npcs = Aprendidos()
        local zona = npcs and npcs[id]
        if not zona then return end
        local lista = {}
        for clave, p in pairs(zona) do
            if (p.piso or 0) == (piso or 0) then
                p.clave, p.zona, p.aprendido = clave, id, true
                lista[#lista + 1] = p
            end
        end
        return lista
    end,
})

-----------------------------------
-- Capa de iconos sobre el mapa

local capa, pines = nil, {}

local function Tooltip(pin)
    local p = pin.punto
    GameTooltip:SetOwner(pin, 'ANCHOR_RIGHT')
    GameTooltip:SetText(p.nombre or TIPOS[p.tipo][2], 1, 0.82, 0)
    if p.sub then GameTooltip:AddLine(p.sub, 0.7, 0.7, 0.7) end
    if p.nombre and p.nombre ~= TIPOS[p.tipo][2] then GameTooltip:AddLine(TIPOS[p.tipo][2], 1, 1, 1) end
    if p.nivel then GameTooltip:AddLine('Nivel ' .. p.nivel, 1, 1, 1) end
    if p.faccion then GameTooltip:AddLine(p.faccion, 1, 1, 1) end
    if p.mapa then
        GameTooltip:AddLine('Clic: ver el mapa de la mazmorra', 0, 1, 0)
    elseif p.destinos and #p.destinos == 1 then
        GameTooltip:AddLine('Clic: ver ' .. (p.destinos[1][2] or 'el destino') .. ' en el mapa', 0, 1, 0)
    elseif p.destinos then
        GameTooltip:AddLine('Clic: elegir el destino', 0, 1, 0)
    end
    if p.aprendido then
        GameTooltip:AddLine('Aprendido al hablar con él', 0.5, 0.5, 0.5)
        GameTooltip:AddLine('Mayús + clic derecho: olvidar este punto', 0.5, 0.5, 0.5)
    end
    GameTooltip:Show()
end

local function Clic(pin, boton)
    local p = pin.punto
    if boton == 'RightButton' then
        if p.aprendido and IsShiftKeyDown() then
            local zona = Aprendidos()[p.zona]
            if zona then zona[p.clave] = nil end
            GameTooltip:Hide()
            Mapa.RefrescarPuntos()
        end
        return
    end
    if p.mapa then
        Mapa.IrAMapa(p.mapa)
    elseif p.destinos and #p.destinos == 1 then
        Mapa.IrAMapa(p.destinos[1][1])
    elseif p.destinos then
        local opciones = {}
        for _, d in ipairs(p.destinos) do
            opciones[#opciones + 1] = { texto = d[2] or '?', ir = function() Mapa.IrAMapa(d[1]) end }
        end
        Mapa.AbrirMenu(pin, opciones)
    end
end

local function NuevoPin()
    local pin = CreateFrame('Button', nil, capa)
    pin:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    pin.icono = pin:CreateTexture(nil, 'ARTWORK')
    pin.icono:SetAllPoints()
    local brillo = pin:CreateTexture(nil, 'HIGHLIGHT')
    brillo:SetAllPoints()
    brillo:SetTexture(TEXTURA)
    brillo:SetBlendMode('ADD')
    brillo:SetAlpha(0.5)
    pin.brillo = brillo
    pin:SetScript('OnEnter', Tooltip)
    pin:SetScript('OnLeave', function() GameTooltip:Hide() end)
    pin:SetScript('OnClick', Clic)
    return pin
end

local function Mostrar(campo)
    local db = Mapa.Ajustes()
    return db and db[campo] ~= false
end

function Mapa.RefrescarPuntos()
    if not capa then return end
    local n = 0
    if WorldMapFrame:IsShown() then
        local id, piso = Mapa.MapaActual()
        local ancho, alto = WorldMapDetailFrame:GetWidth(), WorldMapDetailFrame:GetHeight()
        -- En el mapa pequeño los iconos se achican menos que el mapa
        local tam = 20 / math.sqrt(math.max(WorldMapDetailFrame:GetScale() or 1, 0.4))
        for _, fuente in ipairs(fuentes) do
            for _, p in ipairs(fuente.Obtener(id, piso) or {}) do
                local tipo = TIPOS[p.tipo]
                if tipo and Mostrar(tipo[3]) then
                    n = n + 1
                    local pin = pines[n] or NuevoPin()
                    pines[n] = pin
                    pin.punto = p
                    local textura, recorte = Icono(p)
                    pin.icono:SetTexture(textura); pin.icono:SetTexCoord(unpack(recorte))
                    pin.brillo:SetTexCoord(unpack(recorte))
                    pin:SetWidth(tam); pin:SetHeight(tam)
                    pin:ClearAllPoints()
                    pin:SetPoint('CENTER', capa, 'TOPLEFT', p.x * ancho, -p.y * alto)
                    pin:Show()
                end
            end
        end
    end
    for i = n + 1, #pines do pines[i]:Hide() end
end

local function CrearCapa()
    if capa or not WorldMapButton then return end
    capa = CreateFrame('Frame', 'RetailUIMapaPuntos', WorldMapButton)
    capa:SetAllPoints(WorldMapDetailFrame)
    -- Debajo de los números de misión (WORLDMAP_POI_FRAMELEVEL) y del jugador
    capa:SetFrameLevel((WORLDMAP_POI_FRAMELEVEL or 100) - 5)
    capa:RegisterEvent('WORLD_MAP_UPDATE')
    capa:SetScript('OnEvent', Mapa.RefrescarPuntos)
    WorldMapFrame:HookScript('OnShow', Mapa.RefrescarPuntos)
    hooksecurefunc(WorldMapDetailFrame, 'SetScale', Mapa.RefrescarPuntos)
    Mapa.AlCambiar(function(campo)
        if type(campo) == 'string' and campo:find('^puntos') then Mapa.RefrescarPuntos() end
    end)
end

-----------------------------------
-- Aprender los NPC al hablar con ellos

-- Lo que hace el NPC pesa más que lo que vende: un posadero también vende
local PRIORIDAD = { vendedor = 1, reparar = 2 }

-- Título del NPC (<Banquero>), de la segunda línea de su descripción
local lector
local function Titulo()
    if not lector then
        lector = CreateFrame('GameTooltip', 'RetailUIMapaLector', nil, 'GameTooltipTemplate')
        lector:SetOwner(WorldFrame, 'ANCHOR_NONE')
    end
    lector:ClearLines()
    lector:SetUnit('npc')
    local linea = _G['RetailUIMapaLectorTextLeft2']
    local texto = linea and linea:GetText()
    if texto and texto:find('^<.*>$') then return texto:sub(2, -2) end
end

local function IdNPC()
    local guid = UnitGUID('npc')
    if not guid then return end
    return tonumber(guid:sub(7, 12), 16)
end

function Mapa.Aprender(tipo, nombre, sub, conUnidad)
    local npcs = Aprendidos()
    if not npcs or not TIPOS[tipo] then return end
    local id, piso, x, y = Mapa.PosicionJugador()
    if not id or id == 0 then return end
    local clave
    if conUnidad then
        local npc = IdNPC()
        clave = npc and ('npc' .. npc) or UnitName('npc')
        nombre = nombre or UnitName('npc')
        sub = sub or Titulo()
    end
    -- Sin NPC (buzón, sillón de barbería): uno por lugar
    clave = clave or string.format('%s:%.2f:%.2f', tipo, x, y)
    if not clave then return end
    npcs[id] = npcs[id] or {}
    local viejo = npcs[id][clave]
    if viejo and (PRIORIDAD[viejo.tipo] or 9) > (PRIORIDAD[tipo] or 9) then return end
    npcs[id][clave] = { tipo = tipo, nombre = nombre, sub = sub,
        x = math.floor(x * 1000 + 0.5) / 1000, y = math.floor(y * 1000 + 0.5) / 1000, piso = piso }
    Mapa.RefrescarPuntos()
end

local TIPOS_CHARLA = { binder = 'posadero', battlemaster = 'batalla', banker = 'banquero', taxi = 'vuelo' }
local APRENDER = {
    BANKFRAME_OPENED = function() Mapa.Aprender('banquero', nil, nil, true) end,
    GUILDBANKFRAME_OPENED = function() Mapa.Aprender('banquero', 'Banco de la hermandad') end,
    AUCTION_HOUSE_SHOW = function() Mapa.Aprender('subastador', nil, nil, true) end,
    TAXIMAP_OPENED = function() Mapa.Aprender('vuelo', nil, nil, true) end,
    PET_STABLE_SHOW = function() Mapa.Aprender('establos', nil, nil, true) end,
    MAIL_SHOW = function() Mapa.Aprender('buzon', 'Buzón') end,
    BARBER_SHOP_OPEN = function() Mapa.Aprender('barberia', 'Barbería') end,
    MERCHANT_SHOW = function()
        Mapa.Aprender(CanMerchantRepair and CanMerchantRepair() and 'reparar' or 'vendedor', nil, nil, true)
    end,
    TRAINER_SHOW = function()
        Mapa.Aprender(IsTradeskillTrainer and IsTradeskillTrainer() and 'profesion' or 'clase', nil, nil, true)
    end,
    GOSSIP_SHOW = function()
        local opciones = { GetGossipOptions() }
        for i = 2, #opciones, 2 do
            local tipo = TIPOS_CHARLA[opciones[i]]
            if tipo then Mapa.Aprender(tipo, nil, nil, true); return end
        end
    end,
}

local aprender = CreateFrame('Frame')
for evento in pairs(APRENDER) do aprender:RegisterEvent(evento) end
aprender:RegisterEvent('PLAYER_LOGIN')
aprender:SetScript('OnEvent', function(_, evento)
    if evento == 'PLAYER_LOGIN' then
        -- Después de que Mapa.lua prepare el mapa (también en PLAYER_LOGIN)
        aprender:SetScript('OnUpdate', function(self)
            self:SetScript('OnUpdate', nil)
            local db = Mapa.Ajustes()
            if Mapa.desactivadoPor or not (db and db.activado) then return end
            CrearCapa()
        end)
        return
    end
    if not Mapa.global then return end
    local ok, err = pcall(APRENDER[evento])
    if not ok and DF.Herramientas and DF.Herramientas.Depurar then DF.Herramientas.Depurar(err) end
end)
