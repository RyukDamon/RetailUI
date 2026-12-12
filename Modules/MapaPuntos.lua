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
    return { x / 8, (x + 1) / 8, y / 8, (y + 1) / 8 }
end

-- [tipo] = { celda, nombre, campo de los ajustes que lo muestra }
local TIPOS = {
    dungeon    = { 0, 'Mazmorra', 'puntosLugares' },
    raid       = { 1, 'Banda', 'puntosLugares' },
    worldboss  = { 2, 'Jefe de mundo', 'puntosLugares' },
    jefe       = { 2, 'Jefe', 'puntosJefes' },      -- dentro de mazmorras y bandas (MapaJefes.lua)
    entrada    = { 0, 'Entrada y salida', 'puntosJefes' },   -- entradas y salidas dentro de mazmorras
    salida     = { 0, 'Salida', 'puntosJefes' },
    paso       = { 0, 'Paso a otro piso', 'puntosJefes' },
    -- Iconos que se pueden elegir para una entrada (MapaJefes.lua)
    -- (puertas, cuevas y portales: arte de Retail, atlas de iconos de Blizzard)
    puerta     = { 25, 'Puerta', 'puntosJefes' },
    puertaArr  = { 27, 'Puerta (subir)', 'puntosJefes' },
    puertaAba  = { 28, 'Puerta (bajar)', 'puntosJefes' },
    puertaIzq  = { 29, 'Puerta (izquierda)', 'puntosJefes' },
    puertaDer  = { 30, 'Puerta (derecha)', 'puntosJefes' },
    cuevaArr   = { 31, 'Cueva (subir)', 'puntosJefes' },
    cuevaAba   = { 32, 'Cueva (bajar)', 'puntosJefes' },
    portalInst = { 33, 'Portal', 'puntosJefes' },
    portalAzul = { 34, 'Portal azul', 'puntosJefes' },
    portalRojo = { 35, 'Portal rojo', 'puntosJefes' },
    tele       = { 26, 'Teletransportador', 'puntosJefes' },
    boat       = { 3, 'Barco', 'puntosTransporte' },
    zepp       = { 4, 'Zepelín', 'puntosTransporte' },
    tram       = { 4, 'Tranvía', 'puntosTransporte' },
    portal     = { 7, 'Portal', 'puntosPortales' },
    -- Servicios: cada uno con su casilla en el filtro (Mapa.lua dice cuáles
    -- vienen encendidos; vendedores y reparaciones vienen apagados)
    banquero   = { 8, 'Banquero', 'puntosBanco' },
    subastador = { 9, 'Subastador', 'puntosSubasta' },
    posadero   = { 10, 'Posadero', 'puntosPosada' },
    vuelo      = { 11, 'Maestro de vuelo', 'puntosVuelo' },
    establos   = { 12, 'Maestro de establos', 'puntosEstablos' },
    buzon      = { 13, 'Buzón', 'puntosBuzon' },
    reparar    = { 14, 'Reparaciones', 'puntosReparar' },
    clase      = { 15, 'Instructor de clase', 'puntosClase' },
    profesion  = { 16, 'Instructor de profesión', 'puntosProfesion' },
    batalla    = { 21, 'Maestro de batalla', 'puntosBatalla' },
    barberia   = { 22, 'Barbería', 'puntosBarberia' },
    vendedor   = { 24, 'Vendedor', 'puntosVendedor' },
}
local PORTAL_FACCION = { Alianza = 5, Horda = 6 }
Mapa.TIPOS_PUNTO = TIPOS

-- Icono de un punto (los portales de un bando llevan su color)
local function Icono(punto)
    if punto.icono then return punto.icono, punto.recorte or { 0.07, 0.93, 0.07, 0.93 } end
    local celda = TIPOS[punto.tipo][1]
    if punto.tipo == 'portal' and punto.faccion then celda = PORTAL_FACCION[punto.faccion] or celda end
    return TEXTURA, Celda(celda)
end

-- Textura y recorte del icono de un tipo (para que otros módulos usen la misma hoja)
function Mapa.IconoTipo(tipo)
    return TEXTURA, Celda(TIPOS[tipo][1])
end

-- Leyenda y filtro
local function ItemLeyenda(tipo)
    return { TIPOS[tipo][2], TEXTURA, Celda(TIPOS[tipo][1]) }
end
Mapa.LEYENDA_EXTRA = Mapa.LEYENDA_EXTRA or {}
for _, it in ipairs({
    { seccion = 'Lugares' }, 'dungeon', 'raid', 'worldboss', 'jefe',
    { seccion = 'Transporte' }, 'boat', 'zepp', 'portal', 'tram',
    { seccion = 'Servicios de las ciudades' },
    'banquero', 'subastador', 'posadero', 'vuelo', 'establos', 'buzon',
    'reparar', 'vendedor', 'clase', 'profesion', 'batalla', 'barberia',
}) do
    Mapa.LEYENDA_EXTRA[#Mapa.LEYENDA_EXTRA + 1] = type(it) == 'string' and ItemLeyenda(it) or it
end
local opciones = {
    { titulo = 'Puntos del mapa' },
    { 'Mazmorras, bandas y jefes', 'puntosLugares' },
    { 'Jefes dentro de las mazmorras', 'puntosJefes' },
    { 'Barcos, zepelines y tranvía', 'puntosTransporte' },
    { 'Portales', 'puntosPortales' },
    { titulo = 'Servicios de las ciudades' },
}
for _, tipo in ipairs({ 'clase', 'profesion', 'banquero', 'buzon', 'subastador', 'barberia', 'vuelo',
    'posadero', 'establos', 'batalla', 'reparar', 'vendedor' }) do
    opciones[#opciones + 1] = { TIPOS[tipo][2], TIPOS[tipo][3] }
end
for _, o in ipairs(opciones) do
    Mapa.OPCIONES_FILTRO[#Mapa.OPCIONES_FILTRO + 1] = o
end

-----------------------------------
-- Mapa que se ve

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
        elseif idVisto and idVisto > 0 then Mapa.IrAMapa(idVisto)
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

-- Fuente 2: los NPC de servicios. Los que trae el addon (Datos\NPCsConocidos.lua)
-- y los que aprende este jugador; si están en los dos, gana lo aprendido.
local function Aprendidos() return Mapa.global and Mapa.global.npcs end
Mapa.RegistrarFuente('servicios', {
    Obtener = function(id, piso)
        local lista, vistos = {}, {}
        local function Agregar(zona, aprendido)
            for clave, p in pairs(zona or {}) do
                if not vistos[clave] and (p.piso or 0) == (piso or 0) then
                    vistos[clave] = true
                    p.clave, p.zona, p.aprendido = clave, id, aprendido
                    lista[#lista + 1] = p
                end
            end
        end
        local npcs = Aprendidos()
        Agregar(npcs and npcs[id], true)
        Agregar(DF.NPCsConocidos and DF.NPCsConocidos[id], false)
        Agregar(Mapa.NPCsCiudad(id), false)
        return lista
    end,
})

-- NPC de las capitales (Datos\NPCsCiudades.lua): se clasifican por su título la
-- primera vez que se mira la ciudad. Los NPC de un mismo lugar con el mismo
-- servicio forman un solo punto (una tienda).
local ciudades = {}
function Mapa.NPCsCiudad(id)
    if ciudades[id] then return ciudades[id] end
    local datos = DF.NPCsCiudades and DF.NPCsCiudades[id]
    if not datos then return end
    local puntos = {}
    for i, lugar in ipairs(datos) do
        local grupos = {}
        for _, npc in ipairs(lugar[4]) do
            local tipo, icono, recorte = Mapa.Clasificar(npc[3])
            if tipo then
                local g = tipo .. (icono or '')
                local p = grupos[g]
                if p then
                    p.otros = p.otros or {}
                    p.otros[#p.otros + 1] = npc[2] .. (npc[3] and (', ' .. npc[3]) or '')
                else
                    p = { x = lugar[1], y = lugar[2], piso = lugar[3], tipo = tipo, icono = icono, recorte = recorte,
                        nombre = npc[2], sub = npc[3] }
                    grupos[g] = p
                    -- La clave del NPC es la misma que al aprenderlo: si se aprendió, gana lo aprendido
                    puntos['npc' .. npc[1]] = p
                end
            end
        end
    end
    ciudades[id] = puntos
    return puntos
end

-----------------------------------
-- Capa de iconos sobre el mapa

local capa, pines = nil, {}
function Mapa.Pines() return pines end

local function Tooltip(pin)
    local p = pin.punto
    if p.Tooltip then return p.Tooltip(pin, p) end
    GameTooltip:SetOwner(pin, 'ANCHOR_RIGHT')
    GameTooltip:SetText(p.nombre or TIPOS[p.tipo][2], 1, 0.82, 0)
    if p.sub then GameTooltip:AddLine(p.sub, 0.7, 0.7, 0.7) end
    if p.nombre and p.nombre ~= TIPOS[p.tipo][2] then GameTooltip:AddLine(TIPOS[p.tipo][2], 1, 1, 1) end
    if p.nivel then GameTooltip:AddLine('Nivel ' .. p.nivel, 1, 1, 1) end
    for _, otro in ipairs(p.otros or {}) do GameTooltip:AddLine(otro, 0.9, 0.9, 0.9) end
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
    if p.Clic then return p.Clic(pin, p, boton) end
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

-- Arrastrar un punto: solo los que traen Mover (por ejemplo, jefes en modo Colocar).
-- Mientras se arrastra, el icono sigue al cursor; al soltar se llama a Mover(punto, x, y).
local function SeguirCursor(pin)
    local cx, cy = GetCursorPosition()
    local e = capa:GetEffectiveScale()
    pin:ClearAllPoints()
    pin:SetPoint('CENTER', capa, 'TOPLEFT', cx / e - capa:GetLeft(), cy / e - capa:GetTop())
end
local function EmpezarArrastre(pin)
    if not (pin.punto and pin.punto.Mover) then return end
    GameTooltip:Hide()
    pin.arrastrando = true
    pin:SetScript('OnUpdate', SeguirCursor)
end
local function SoltarArrastre(pin)
    if not pin.arrastrando then return end
    pin.arrastrando = nil
    pin:SetScript('OnUpdate', nil)
    local x, y = Mapa.CursorEnMapa()
    if x then pin.punto.Mover(pin.punto, x, y) end
    Mapa.RefrescarPuntos()
end

local function NuevoPin()
    local pin = CreateFrame('Button', nil, capa)
    pin:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    pin:RegisterForDrag('LeftButton')
    pin:SetScript('OnDragStart', EmpezarArrastre)
    pin:SetScript('OnDragStop', SoltarArrastre)
    pin.icono = pin:CreateTexture(nil, 'ARTWORK')
    pin.icono:SetAllPoints()
    local brillo = pin:CreateTexture(nil, 'HIGHLIGHT')
    brillo:SetAllPoints()
    brillo:SetTexture(TEXTURA)
    brillo:SetBlendMode('ADD')
    brillo:SetAlpha(0.5)
    pin.brillo = brillo
    -- Número del punto (jefes), abajo a la derecha del icono
    pin.numero = pin:CreateFontString(nil, 'OVERLAY')
    pin.numero:SetFont(STANDARD_TEXT_FONT, 11, 'OUTLINE')
    pin.numero:SetPoint('BOTTOMRIGHT', 4, -2)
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
        -- Los iconos van dentro del mapa: se compensa el zoom para que no crezcan
        local tam = 20 / math.sqrt(math.max(Mapa.EscalaBase(), 0.4)) / (Mapa.Zoom and Mapa.Zoom() or 1)
        for _, fuente in ipairs(fuentes) do
            for _, p in ipairs(fuente.Obtener(id, piso) or {}) do
                local tipo = TIPOS[p.tipo]
                if tipo and (Mostrar(tipo[3]) or p.Mover) then
                    n = n + 1
                    local pin = pines[n] or NuevoPin()
                    if pin.arrastrando then pin.arrastrando = nil; pin:SetScript('OnUpdate', nil) end
                    pines[n] = pin
                    pin.punto = p
                    local textura, recorte = Icono(p)
                    pin.icono:SetTexture(textura); pin.icono:SetTexCoord(unpack(recorte))
                    pin.brillo:SetTexCoord(unpack(recorte))
                    -- p.color tiñe el icono (las salidas de mazmorra van en rojo)
                    pin.icono:SetVertexColor(unpack(p.color or { 1, 1, 1 }))
                    -- p.escala agranda o achica un punto (los jefes tienen su tamaño en los ajustes)
                    local t = tam * (p.escala or 1)
                    pin:SetWidth(t); pin:SetHeight(t)
                    pin.numero:SetFont(STANDARD_TEXT_FONT, math.max(9, math.floor(11 * math.sqrt(p.escala or 1))), 'OUTLINE')
                    pin.numero:SetText(p.numero or '')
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
-- Aprender los NPC
--  * Al hablar con ellos (banco, subasta, vuelo, vendedor...): el juego dice qué son.
--  * Al pasar el ratón por encima estando cerca: se sabe qué son por su título
--    ("Instructor de herrería", "Maestro de vuelo"...).
-- La posición es la del jugador, que está a pocos pasos del NPC.

-- Lo que hace el NPC pesa más que lo que vende: un posadero también vende
local PRIORIDAD = { vendedor = 1, reparar = 2 }

local PROFESIONES = {
    { 'alquimia', 'Trade_Alchemy' }, { 'herrer', 'Trade_BlackSmithing' }, { 'forja', 'Trade_BlackSmithing' },
    { 'encantamiento', 'Trade_Engraving' }, { 'ingenier', 'Trade_Engineering' },
    { 'herborister', 'Trade_Herbalism' }, { 'miner', 'Trade_Mining' },
    { 'desuello', 'INV_Misc_Pelt_Wolf_01' }, { 'peleter', 'Trade_LeatherWorking' },
    { 'sastrer', 'Trade_Tailoring' }, { 'joyer', 'INV_Misc_Gem_02' },
    { 'inscripci', 'INV_Inscription_Tradeskill01' }, { 'cocina', 'INV_Misc_Food_15' },
    { 'primeros auxilios', 'Spell_Holy_SealOfSacrifice' }, { 'pesca', 'Trade_Fishing' },
}
local function Profesion(titulo)
    for _, p in ipairs(PROFESIONES) do
        if titulo:find(p[1]) then return 'Interface\\Icons\\' .. p[2] end
    end
end

-- Clases según cómo se nombran en los títulos («Instructora de magos»)
local CLASES = {
    { 'guerrer', 'WARRIOR' }, { 'paladin', 'PALADIN' }, { 'cazador', 'HUNTER' }, { 'pícar', 'ROGUE' },
    { 'sacerdot', 'PRIEST' }, { 'caballero', 'DEATHKNIGHT' }, { 'chamán', 'SHAMAN' }, { 'chaman', 'SHAMAN' },
    { 'mag[oa]', 'MAGE' }, { 'portal', 'MAGE' }, { 'brujo', 'WARLOCK' }, { 'bruja', 'WARLOCK' }, { 'druida', 'DRUID' },
}
local function Clase(titulo)
    for _, c in ipairs(CLASES) do
        if titulo:find(c[1]) then return c[2] end
    end
end

-- Qué es un NPC según su título: tipo y, si tiene, icono propio
local REGLAS = {
    { 'banquer', 'banquero' }, { 'subastador', 'subastador' }, { 'posader', 'posadero' },
    { 'taberner', 'posadero' }, { 'de vuelo', 'vuelo' }, { 'de grifos', 'vuelo' },
    { 'de hipogrifos', 'vuelo' }, { 'jinetes del viento', 'vuelo' }, { 'de murciélagos', 'vuelo' },
    { 'de dracohalcones', 'vuelo' }, { 'establos', 'establos' }, { 'de batalla', 'batalla' },
    { 'barber', 'barberia' }, { 'peluquer', 'barberia' }, { 'reparaci', 'reparar' }, { 'herrer', 'reparar' },
    { 'armer', 'reparar' }, { 'armadura', 'reparar' },
    { 'mercader', 'vendedor' }, { 'proveedor', 'vendedor' }, { 'vendedor', 'vendedor' },
    { 'comerciante', 'vendedor' }, { 'suministros', 'vendedor' }, { 'artículos', 'vendedor' },
    { 'pertrechos', 'vendedor' }, { 'componentes', 'vendedor' }, { 'alimentos', 'vendedor' },
    { 'objetos comerciables', 'vendedor' }, { 'intendente', 'vendedor' }, { 'camarer', 'vendedor' },
}
function Mapa.Clasificar(titulo)
    if not titulo then return end
    local t = strlower(titulo)
    if t:find('^instructora? de vuelo') then return end -- enseña a volar, no es maestro de vuelo
    if (t:find('^instructora? ') or t:find('^maestr[oa] ')) and not t:find('vuelo') then
        local icono = Profesion(t)
        if icono then return 'profesion', icono end
        local clase = Clase(t)
        if clase and t:find('^instructora? ') then
            local c = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[clase]
            if c then return 'clase', 'Interface\\WorldStateFrame\\Icons-Classes', c end
            return 'clase'
        end
    end
    for _, r in ipairs(REGLAS) do
        if t:find(r[1], 1, true) then return r[2] end
    end
end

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
    local npcs = Aprendidos()
    if not npcs or not TIPOS[tipo] then return end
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
    local npcs = Aprendidos()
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
