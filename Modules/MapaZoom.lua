-- Zoom del mapa grande, como en Retail: la rueda del ratón acerca y aleja
-- (hacia donde está el cursor) y arrastrando con el botón izquierdo se mueve.
-- El mapa del juego (WorldMapDetailFrame) pasa a vivir dentro de un marco con
-- desplazamiento (la "vista"), que recorta lo que sobra. La vista ocupa el
-- lugar que el juego le da al mapa, y todo lo de RetailUI se cuelga de ella
-- (Mapa.Marco), así no se mueve al acercar.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Mapa = DF.Mapa

local ANCHO, ALTO = 1002, 668          -- tamaño del mapa en sus propias unidades
local MAXIMO, PASO = 4, 1.25           -- zoom máximo y cuánto cambia con cada giro
local ARRASTRE = 4                     -- píxeles para que un clic cuente como arrastre
local SOSTENER = 0.3                   -- segundos: si se sostiene el botón, no es un clic
local MANO = 'Interface\\AddOns\\RetailUI\\Textures\\UI-Cursor-Move' -- la mano del modo editar

local vista
local base, zoom = 1, 1                -- escala que pone el juego y zoom propio
local cx, cy = 0, 0                    -- esquina de arriba a la izquierda que se ve (unidades del mapa)
local moviendo                         -- evita que los ganchos se llamen a sí mismos

-----------------------------------
-- Estado

function Mapa.Marco() return vista or WorldMapDetailFrame end
function Mapa.EscalaBase() return vista and base or (WorldMapDetailFrame:GetScale() or 1) end
function Mapa.Zoom() return zoom end

Mapa.OPCIONES_FILTRO[#Mapa.OPCIONES_FILTRO + 1] = { 'Acercar con la rueda (al recargar)', 'zoom' }

local function Grande()
    return WORLDMAP_SETTINGS and WORLDMAP_SETTINGS.size ~= WORLDMAP_WINDOWED_SIZE
end

-- Coloca el mapa dentro de la vista según el zoom y la esquina visible
local function Aplicar()
    if not vista then return end
    local visible = 1 / zoom
    cx = math.max(0, math.min(cx, ANCHO * (1 - visible)))
    cy = math.max(0, math.min(cy, ALTO * (1 - visible)))
    moviendo = true
    WorldMapDetailFrame:SetScale(base * zoom)
    WorldMapDetailFrame:ClearAllPoints()
    WorldMapDetailFrame:SetPoint('TOPLEFT', vista, 'TOPLEFT', -cx, cy)
    moviendo = false
    -- La mancha de la misión no se recorta: se esconde mientras hay zoom
    if WorldMapBlobFrame and not InCombatLockdown() then WorldMapBlobFrame:SetAlpha(zoom > 1 and 0 or 1) end
    if Mapa.RefrescarPuntos then Mapa.RefrescarPuntos() end
    Mapa.PonerFlecha()
end

function Mapa.Reiniciar()
    if zoom == 1 and cx == 0 and cy == 0 then return end
    zoom, cx, cy = 1, 0, 0
    Aplicar()
end

-- Punto del mapa (en sus unidades) bajo el cursor, y el cursor en la vista
local function BajoCursor()
    local x, y = GetCursorPosition()
    local e = vista:GetEffectiveScale()
    local px, py = x / e - vista:GetLeft(), vista:GetTop() - y / e
    return cx + px / (base * zoom), cy + py / (base * zoom), px, py
end

function Mapa.Acercar(sentido)
    if not vista or not Grande() then return end
    local nuevo = math.max(1, math.min(MAXIMO, sentido > 0 and zoom * PASO or zoom / PASO))
    if math.abs(nuevo - 1) < 0.01 then nuevo = 1 end
    if nuevo == zoom then return end
    local mx, my, px, py = BajoCursor()
    zoom = nuevo
    cx, cy = mx - px / (base * zoom), my - py / (base * zoom)
    Aplicar()
end

-----------------------------------
-- Flecha del jugador con zoom

function Mapa.PonerFlecha()
    if not (vista and PositionWorldMapArrowFrame) or zoom == 1 or Mapa.propio then return end
    local x, y = GetPlayerMapPosition('player')
    if not x or (x == 0 and y == 0) then return end
    local px, py = x * ANCHO, y * ALTO
    PositionWorldMapArrowFrame('CENTER', 'WorldMapDetailFrame', 'TOPLEFT', px * base * zoom, -py * base * zoom)
    -- Fuera de lo que se ve, se esconde (la vista recorta el mapa, pero no la flecha)
    local dentro = px >= cx and px <= cx + ANCHO / zoom and py >= cy and py <= cy + ALTO / zoom
    if ShowWorldMapArrowFrame then ShowWorldMapArrowFrame(dentro and 1 or nil) end
end

-----------------------------------
-- Arrastrar para mover (sin que el clic cambie de mapa)

-- Un clic corto entra a la zona (lo de siempre); sostener o arrastrar mueve el mapa
local arrastre
local function Empezar(_, boton)
    if boton ~= 'LeftButton' or not Grande() then return end
    local x, y = GetCursorPosition()
    arrastre = { x = x, y = y, cx = cx, cy = cy, inicio = GetTime(), movido = false }
end

local function Terminar()
    if arrastre and arrastre.movido and SetCursor then SetCursor(nil) end
    arrastre = nil
end

local function Seguir()
    if not arrastre then return end
    if not IsMouseButtonDown('LeftButton') then Terminar(); return end
    local x, y = GetCursorPosition()
    if not arrastre.movido then
        local lejos = math.abs(x - arrastre.x) + math.abs(y - arrastre.y) >= ARRASTRE
        if not lejos and GetTime() - arrastre.inicio < SOSTENER then return end
        arrastre.movido = true
        if SetCursor then pcall(SetCursor, MANO) end
    end
    local e = vista:GetEffectiveScale() * base * zoom
    cx, cy = arrastre.cx - (x - arrastre.x) / e, arrastre.cy + (y - arrastre.y) / e
    Aplicar()
end

-----------------------------------
-- Construcción

function Mapa.CrearVista()
    if vista or not WorldMapDetailFrame then return end
    vista = CreateFrame('ScrollFrame', 'RetailUIMapaVista', WorldMapFrame)
    vista:SetFrameLevel(math.max(WorldMapDetailFrame:GetFrameLevel() - 1, 1))
    base = WorldMapDetailFrame:GetScale() or 1

    -- La vista toma el lugar del mapa
    local function Lugar(...)
        vista:ClearAllPoints()
        for i = 1, WorldMapDetailFrame:GetNumPoints() do
            local p, rel, rp, x, y = WorldMapDetailFrame:GetPoint(i)
            if rel ~= vista then vista:SetPoint(p, rel, rp, (x or 0) * base, (y or 0) * base) end
        end
    end
    vista:SetWidth(ANCHO * base); vista:SetHeight(ALTO * base)
    Lugar()

    -- Lo que se dibuja sobre el mapa pasa a estar dentro (así se recorta y sigue al zoom).
    -- El juego le da al botón del mapa la misma escala que al mapa: dentro del mapa
    -- ya la hereda, así que se deja en 1. Los números de misión se colocan con
    -- la escala del juego ya multiplicada: su marco lleva 1 / esa escala.
    WorldMapButton:SetParent(WorldMapDetailFrame)
    WorldMapButton:SetScale(1)
    hooksecurefunc(WorldMapButton, 'SetScale', function(self, e) if e ~= 1 then self:SetScale(1) end end)
    if WorldMapPOIFrame then
        WorldMapPOIFrame:SetParent(WorldMapDetailFrame)
        WorldMapPOIFrame:SetScale(1 / base)
    end
    WorldMapDetailFrame:SetParent(vista)
    vista:SetScrollChild(WorldMapDetailFrame)
    Aplicar()

    -- Cuando el juego mueve o escala el mapa (mapa grande o pequeño), se mueve la vista
    local punto
    local function Mover()
        local p, rel, rp, x, y = unpack(punto)
        if type(rel) == 'string' then rel = _G[rel] end
        vista:ClearAllPoints()
        vista:SetPoint(p, rel or WorldMapFrame, rp or p, (x or 0) * base, (y or 0) * base)
    end
    hooksecurefunc(WorldMapDetailFrame, 'SetPoint', function(_, ...)
        if moviendo then return end
        punto = { ... }
        Mover()
        Aplicar()
    end)
    hooksecurefunc(WorldMapDetailFrame, 'SetScale', function(_, escala)
        if moviendo then return end
        base = escala or 1
        vista:SetWidth(ANCHO * base); vista:SetHeight(ALTO * base)
        if WorldMapPOIFrame then WorldMapPOIFrame:SetScale(1 / base) end
        if punto then Mover() end -- las distancias del punto dependen de la escala
        zoom, cx, cy = 1, 0, 0
        Aplicar()
    end)

    -- Rueda y arrastre sobre el mapa
    local boton = WorldMapButton
    boton:EnableMouseWheel(true)
    boton:SetScript('OnMouseWheel', function(_, delta) Mapa.Acercar(delta) end)
    boton:HookScript('OnMouseDown', Empezar)
    vista:SetScript('OnUpdate', Seguir)
    -- La flecha del jugador la pone el juego con la escala del mapa sin nuestro zoom: con zoom
    -- quedaba fuera de lugar (o fuera de la vista). Se vuelve a poner después del juego.
    boton:HookScript('OnUpdate', Mapa.PonerFlecha)
    -- El juego cambia de mapa al soltar el botón: si se movió el mapa, no
    local soltar = boton:GetScript('OnMouseUp')
    boton:SetScript('OnMouseUp', function(self, ...)
        local movido = arrastre and arrastre.movido
        Terminar()
        if movido then return end
        if select(1, ...) == 'LeftButton' and Mapa.UsarClic() then return end
        if soltar then return soltar(self, ...) end
    end)

    -- Al cambiar de mapa, de tamaño o al cerrar, vuelve a verse entero
    local ultimo
    local avisos = CreateFrame('Frame')
    avisos:RegisterEvent('WORLD_MAP_UPDATE')
    avisos:SetScript('OnEvent', function()
        local id, piso = Mapa.MapaActual()
        local clave = id .. ':' .. piso
        if clave ~= ultimo then ultimo = clave; Mapa.Reiniciar() end
    end)
    WorldMapFrame:HookScript('OnHide', Mapa.Reiniciar)
    for _, f in ipairs({ 'WorldMap_ToggleSizeUp', 'WorldMap_ToggleSizeDown' }) do
        if _G[f] then hooksecurefunc(f, Mapa.Reiniciar) end
    end
end
