-- Mapa del mundo en ventana (como el de ElvUI), con el arte de Blizzard:
--  * El mapa grande ya no tapa la pantalla de negro ni impide moverse
--    y se puede achicar. Va en una ventana como la de Retail (borde de metal,
--    retrato) con el registro de misiones a la derecha (MapaMisiones.lua).
--  * El mapa pequeño se puede arrastrar a donde quieras.
--  * Coordenadas del jugador y del cursor, y transparencia al caminar.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Mapa = {}
DF.Mapa = Mapa
-- Marco del que se cuelga lo que va sobre el mapa y escala que le da el juego;
-- MapaZoom.lua los cambia por la vista con zoom
function Mapa.Marco() return WorldMapDetailFrame end
function Mapa.EscalaBase() return WorldMapDetailFrame:GetScale() or 1 end

-- Punto del mapa bajo el cursor (0 a 1), o nada si está fuera
function Mapa.CursorEnMapa()
    local m = WorldMapDetailFrame
    local cx, cy = GetCursorPosition()
    local e = m:GetEffectiveScale()
    local px = (cx / e - m:GetLeft()) / m:GetWidth()
    local py = (m:GetTop() - cy / e) / m:GetHeight()
    if px >= 0 and py >= 0 and px <= 1 and py <= 1 then return px, py end
end

-- Otros módulos pueden quedarse con un clic en el mapa (por ejemplo, para
-- colocar algo): fn(x, y) devuelve true si lo usó, y entonces el mapa no cambia
local alClic = {}
function Mapa.AlClicMapa(fn) alClic[#alClic + 1] = fn end
function Mapa.UsarClic()
    local x, y = Mapa.CursorEnMapa()
    if not x then return end
    for _, fn in ipairs(alClic) do
        if fn(x, y) then return true end
    end
end

local PREDETERMINADO = {
    -- tamanoPuntos y opacidadPuntos no van aquí: si el jugador no los cambió, se usa
    -- lo que trae el addon (Datos\Jefes.lua, DF.TamanosMapa, lo deja «Unir jefes.bat»)
    activado = true,
    escala = 115,       -- tamaño del mapa grande (%)
    escalaChica = 100,  -- tamaño del mapa pequeño (%)
    transparencia = false, -- volverse transparente al caminar (apagado por defecto)
    opacidad = 60,      -- opacidad al moverte (%)
    objetivos = true,   -- mostrar los objetivos y la lista de misiones
    panel = true,       -- registro de misiones abierto al lado del mapa (botón de la esquina)
    coordenadas = true,
    puntosLugares = true,    -- entradas de mazmorras y bandas, jefes de mundo
    puntosTransporte = true, -- barcos, zepelines, portales y tranvía
    puntosPortales = true,
    puntosJefes = true,      -- jefes numerados dentro de mazmorras y bandas
    -- Servicios de las ciudades: los importantes encendidos, vendedores y reparaciones no
    puntosClase = true, puntosProfesion = true, puntosBanco = true, puntosBuzon = true,
    puntosSubasta = true, puntosBarberia = true, puntosVuelo = true, puntosPosada = true,
    puntosEstablos = true, puntosBatalla = true, puntosReparar = false, puntosVendedor = false,
    zoom = true,             -- acercar con la rueda (MapaZoom.lua; se aplica al recargar)  -- NPC de las ciudades (se aprenden al hablar con ellos)
    texto = 100,        -- tamaño de los textos del mapa: lista, coordenadas y descripción (%)
}

local FUENTE = 'Fonts\\FRIZQT__.TTF'

local db
local nada = function() end

-- Tamaño de los iconos: el del jugador si lo cambió; si no, el que trae el addon
function Mapa.TamanoPuntos()
    return db and db.tamanoPuntos or (DF.TamanosMapa and DF.TamanosMapa.puntos) or 1.3
end
-- Los de dentro de las mazmorras van fijos (200 %)
function Mapa.TamanoJefes()
    return 2.8
end
-- Cuánto se ven los portales, portones, cofres y demás puntos (1 = color entero; menos, difuminados)
function Mapa.OpacidadPuntos()
    return db and db.opacidadPuntos or (DF.TamanosMapa and DF.TamanosMapa.opacidad) or 1
end
local oyentes = {}

local function Grande()
    return WORLDMAP_SETTINGS and WORLDMAP_SETTINGS.size ~= WORLDMAP_WINDOWED_SIZE
end

-- El juego abre el mapa grande como "pantalla completa", y eso oculta toda la
-- interfaz (UIParent)... y el mapa con ella, porque ahora vive dentro de UIParent.
-- Se le dice que es una ventana central, en la tabla y en sus atributos
local function VentanaCentral()
    if UIPanelWindows and UIPanelWindows['WorldMapFrame'] then
        UIPanelWindows['WorldMapFrame'].area = 'center'
        UIPanelWindows['WorldMapFrame'].allowOtherPanels = true
    end
    WorldMapFrame:SetAttribute('UIPanelLayout-area', 'center')
    WorldMapFrame:SetAttribute('UIPanelLayout-allowOtherPanels', true)
end

-- Menú de áreas (pisos) en el mapa pequeño: arriba a la izquierda, dentro del mapa
local function ColocarAreas()
    if not WorldMapLevelDropDown or Grande() then return end
    WorldMapLevelDropDown:ClearAllPoints()
    WorldMapLevelDropDown:SetPoint('TOPLEFT', Mapa.Marco(), 'TOPLEFT', -14, 2)
end

-- Tamaño de los textos del mapa
local function AplicarTextos()
    local f = (db and db.texto or 100) / 100
    if WorldMapQuestDetailScrollChildFrame then
        -- 0,9 es el tamaño original del juego
        WorldMapQuestDetailScrollChildFrame:SetScale(0.9 * f)
        WorldMapQuestRewardScrollChildFrame:SetScale(0.9 * f)
        -- Con letra más grande, los recuadros de descripción y recompensas se
        -- ensanchan en la misma proporción (usan también el espacio bajo la lista),
        -- así el texto no se corta y no hay que desplazarse a los costados
        if WorldMapQuestDetailScrollFrame then WorldMapQuestDetailScrollFrame:SetWidth(300 * math.max(1, f)) end
        if WorldMapQuestRewardScrollFrame then WorldMapQuestRewardScrollFrame:SetWidth(323 * math.max(1, f)) end
    end
    if Mapa.coordenadas then
        Mapa.coordenadas.jugador:SetFont(FUENTE, math.floor(13 * f + 0.5), 'OUTLINE')
        Mapa.coordenadas.cursor:SetFont(FUENTE, math.floor(13 * f + 0.5), 'OUTLINE')
    end
    if Mapa.panel then Mapa.panel:Tamano(f) end
end
Mapa.AplicarTextos = AplicarTextos

-- Tamaño y comportamiento del mapa grande: centrado, sin fondo negro y dejando otras ventanas abiertas
local function Ajustar()
    if not db or not db.activado or not WorldMapFrame then return end
    if Mapa.desactivadoPor then return end
    VentanaCentral()
    ColocarAreas()
    if Grande() then
        WorldMapFrame:SetScale((db.escala or 100) / 100)
    else
        WorldMapFrame:SetScale((db.escalaChica or 100) / 100)
    end
    if Mapa.VistaMisiones then Mapa.VistaMisiones() end
    if Mapa.coordenadas then Mapa.coordenadas:Colocar() end
end
Mapa.Ajustar = Ajustar

-----------------------------------
-- Coordenadas

local function CrearCoordenadas()
    local c = CreateFrame('Frame', 'DFMapaCoordenadas', WorldMapFrame)
    c:SetFrameLevel((WORLDMAP_POI_FRAMELEVEL or 100) + 100)
    c.jugador = c:CreateFontString(nil, 'OVERLAY', 'NumberFontNormal')
    c.jugador:SetTextColor(1, 0.82, 0)
    c.cursor = c:CreateFontString(nil, 'OVERLAY', 'NumberFontNormal')
    c.cursor:SetTextColor(1, 0.82, 0)

    function c:Colocar()
        self.jugador:ClearAllPoints()
        self.cursor:ClearAllPoints()
        -- Abajo a la izquierda, dentro del mapa; el cursor justo encima
        self.jugador:SetPoint('BOTTOMLEFT', Mapa.Marco(), 'BOTTOMLEFT', 6, 6)
        self.cursor:SetPoint('BOTTOMLEFT', self.jugador, 'TOPLEFT', 0, 3)
        if db and db.coordenadas then self:Show() else self:Hide() end
    end

    local espera = 0
    c:SetScript('OnUpdate', function(self, dt)
        espera = espera + dt
        if espera < 0.05 then return end
        espera = 0
        local x, y = GetPlayerMapPosition('player')
        -- En los mapas propios, la posición estimada (con ~ porque es aproximada)
        local _, piso, ex, ey
        if Mapa.propio and Mapa.PosicionEstimada then _, piso, ex, ey = Mapa.PosicionEstimada() end
        if ex and piso == Mapa.propio.piso then
            self.jugador:SetFormattedText('Jugador: ~%.1f, %.1f', ex * 100, ey * 100)
        elseif x and (x ~= 0 or y ~= 0) and not Mapa.propio then
            self.jugador:SetFormattedText('Jugador: %.2f, %.2f', x * 100, y * 100)
        else
            self.jugador:SetText('Jugador: --')
        end
        if Mapa.Marco():IsMouseOver() then
            local cx, cy = GetCursorPosition()
            local escala = WorldMapDetailFrame:GetEffectiveScale()
            local ancho, alto = WorldMapDetailFrame:GetWidth(), WorldMapDetailFrame:GetHeight()
            local izquierda, arriba = WorldMapDetailFrame:GetLeft(), WorldMapDetailFrame:GetTop()
            local px = (cx / escala - izquierda) / ancho
            local py = (arriba - cy / escala) / alto
            if px >= 0 and py >= 0 and px <= 1 and py <= 1 then
                self.cursor:SetFormattedText('Cursor: %.2f, %.2f', px * 100, py * 100)
                return
            end
        end
        self.cursor:SetText('')
    end)
    return c
end

-----------------------------------
-- Ventana como la de Retail: borde de metal con retrato, título arriba, los
-- menús de zona en la franja de arriba y el panel de misiones a la derecha
-- (MapaMisiones.lua). Solo en el mapa grande; el pequeño queda como está.

local BANDA_ARRIBA = 67 -- franja de arriba: título y menús de zona
local ANCHO_PANEL = 330

local function ListaActiva()
    return db and db.activado and db.objetivos and WatchFrame and WatchFrame.showObjectives
end

local function CrearVentana()
    -- El fondo (roca y franja del título) se dibuja en el propio marco del mapa:
    -- así siempre queda debajo del mapa, sea cual sea el orden de niveles que
    -- el juego dé a sus marcos al abrirlo
    local v = CreateFrame('Frame', 'RetailUIMapaVentana', WorldMapFrame)
    v:SetPoint('TOPLEFT', Mapa.Marco(), 'TOPLEFT', -2, BANDA_ARRIBA)
    v:SetPoint('BOTTOMRIGHT', Mapa.Marco(), 'BOTTOMRIGHT', 3, -3)
    -- El borde va por encima del mapa y del panel, pero debajo de los puntos de misión
    v:SetFrameLevel((WORLDMAP_POI_FRAMELEVEL or 100) - 2)
    local H = DF.Herramientas
    local ajustes = H and H.Ajustes and H.Ajustes() or {}
    local metal = ajustes.piel ~= 'dorado' and H and H.Borde9
    v.fondos = {}
    local fondo = WorldMapFrame:CreateTexture(nil, 'BACKGROUND')
    v.fondos[1] = fondo
    if metal then
        fondo:SetTexture('Interface\\AddOns\\RetailUI\\Bandas\\Media\\FrameGeneral\\UI-Background-Rock')
        if fondo.SetHorizTile then fondo:SetHorizTile(true); fondo:SetVertTile(true) end
        fondo:SetPoint('TOPLEFT', v, 'TOPLEFT', 2, -21)
        fondo:SetPoint('BOTTOMRIGHT', v, 'BOTTOMRIGHT', -2, 2)
        -- Borde de metal con retrato (texturas propias: se ve sin parches)
        H.Borde9(v, 'retrato')
        local retrato = v:CreateTexture(nil, 'ARTWORK')
        retrato:SetWidth(61); retrato:SetHeight(61)
        retrato:SetPoint('TOPLEFT', -6, 8)
        retrato:SetTexture('Interface\\QuestFrame\\UI-QuestLog-BookIcon')
        v.retrato = retrato
    else
        -- Piel dorada: borde fino y fondo de la ventana de logros
        fondo:SetPoint('TOPLEFT', v, 'TOPLEFT', 4, -4)
        fondo:SetPoint('BOTTOMRIGHT', v, 'BOTTOMRIGHT', -4, 4)
        if ajustes.piel == 'dorado' then
            fondo:SetTexture('Interface\\AchievementFrame\\UI-Achievement-AchievementBackground')
        else
            fondo:SetTexture(0.03, 0.03, 0.035, 1)
        end
        v:SetBackdrop({ edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border', edgeSize = 16,
            insets = { left = 4, right = 4, top = 4, bottom = 4 } })
        v:SetBackdropBorderColor(0.75, 0.75, 0.75, 1)
    end
    for _, t in ipairs(v.fondos) do t:Hide() end
    v:SetScript('OnShow', function(self) for _, t in ipairs(self.fondos) do t:Show() end end)
    v:SetScript('OnHide', function(self) for _, t in ipairs(self.fondos) do t:Hide() end end)
    v.titulo = v:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    v.titulo:SetPoint('TOP', 0, -6)
    v:Hide()

    -- Los nombres «Continente» y «Zona» de encima de los menús chocan con el título
    for _, menu in ipairs({ WorldMapContinentDropDown, WorldMapZoneDropDown }) do
        for _, r in ipairs({ menu:GetRegions() }) do
            if r:GetObjectType() == 'FontString' and (r:GetText() == CONTINENT or r:GetText() == ZONE) then
                r:Hide()
            end
        end
    end
    return v
end

-- Piezas del mapa grande del juego que la ventana nueva reemplaza
local function PiezasJuego(mostrar)
    local alfa = mostrar and 1 or 0
    for i = 1, 18 do
        local t = _G['WorldMapFrameTexture' .. i]
        if t then t:SetAlpha(alfa) end
    end
    if WorldMapFrameTitle then WorldMapFrameTitle:SetAlpha(alfa) end
    if mostrar then
        if WorldMapQuestShowObjectives then WorldMapQuestShowObjectives:Show() end
        return
    end
    -- La descripción y las recompensas pasan al panel en la parte 2
    for _, f in ipairs({ WorldMapQuestDetailScrollFrame, WorldMapQuestRewardScrollFrame, WorldMapTrackQuest,
        WorldMapQuestShowObjectives, WorldMapZoneMinimapDropDown }) do
        if f then f:Hide() end
    end
end

-- Menús del juego (continente, zona, piso y alejar): el mapa chico los usa,
-- el grande los cambia por la barra de ruta
local function MenusJuego(mostrar)
    for _, f in ipairs({ WorldMapContinentDropDown, WorldMapZoneDropDown, WorldMapZoomOutButton }) do
        if f then if mostrar then f:Show() else f:Hide() end end
    end
    -- El menú de pisos solo si el mapa tiene pisos (el juego lo vuelve a mostrar
    -- al cambiar de mapa; Ajustar corre después y lo esconde otra vez)
    local pisos = mostrar and GetNumDungeonMapLevels and GetNumDungeonMapLevels() > 0
    if WorldMapLevelDropDown then
        if pisos then WorldMapLevelDropDown:Show() else WorldMapLevelDropDown:Hide() end
    end
    for _, f in ipairs({ WorldMapLevelUpButton, WorldMapLevelDownButton }) do
        if f then f:Hide() end -- el mapa chico no los usa
    end
end

-- Mapa pequeño con la ventana de Retail: se esconden su marco viejo y sus menús,
-- y el título de la ventana sirve para arrastrarlo (con el botón del juego)
local function MapaChico(v)
    PiezasJuego(false)
    for _, f in ipairs({ WorldMapFrameMiniBorderLeft, WorldMapFrameMiniBorderRight }) do
        if f then f:SetAlpha(0) end
    end
    MenusJuego(false)
    v:ClearAllPoints()
    v:SetPoint('TOPLEFT', Mapa.Marco(), 'TOPLEFT', -2, BANDA_ARRIBA)
    v:SetPoint('BOTTOMRIGHT', Mapa.Marco(), 'BOTTOMRIGHT', 3, -3)
    v.titulo:SetText('Mapa del mundo')
    v:Show()
    if Mapa.ruta then Mapa.ruta:Show(); Mapa.ruta:Refrescar() end
    if Mapa.filtro then Mapa.filtro:Show() end
    local nivel = v:GetFrameLevel() + 10
    WorldMapFrameCloseButton:ClearAllPoints()
    WorldMapFrameCloseButton:SetPoint('TOPRIGHT', v, 'TOPRIGHT', 2, 2)
    WorldMapFrameCloseButton:SetFrameLevel(nivel)
    if WorldMapFrameSizeUpButton then
        WorldMapFrameSizeUpButton:ClearAllPoints()
        WorldMapFrameSizeUpButton:SetPoint('RIGHT', WorldMapFrameCloseButton, 'LEFT', 8, 0)
        WorldMapFrameSizeUpButton:SetFrameLevel(nivel)
    end
    if WorldMapTitleButton then
        WorldMapTitleButton:ClearAllPoints()
        WorldMapTitleButton:SetPoint('TOPLEFT', v, 'TOPLEFT', 60, 0)
        WorldMapTitleButton:SetPoint('TOPRIGHT', v, 'TOPRIGHT', -50, 0)
        WorldMapTitleButton:SetHeight(24)
        WorldMapTitleButton:SetFrameLevel(nivel)
    end
end

local function ColocarVentana()
    local v = Mapa.ventana
    if not v then return end
    -- Una capa más arriba, como en Retail: en la del juego (MEDIUM) los beneficios y
    -- perjuicios, que están en la misma capa, se dibujaban encima del mapa
    if WorldMapFrame:GetFrameStrata() ~= 'HIGH' then WorldMapFrame:SetFrameStrata('HIGH') end
    if not Grande() then
        -- Mapa pequeño: la misma ventana de Retail, sin el registro de misiones
        MapaChico(v)
        return
    end
    for _, f in ipairs({ WorldMapFrameMiniBorderLeft, WorldMapFrameMiniBorderRight }) do
        if f then f:SetAlpha(1) end
    end
    local conPanel = Mapa.panel and Mapa.panel:IsShown()
    v:ClearAllPoints()
    v:SetPoint('TOPLEFT', Mapa.Marco(), 'TOPLEFT', -2, BANDA_ARRIBA)
    if conPanel then
        v:SetPoint('BOTTOMRIGHT', Mapa.panel, 'BOTTOMRIGHT', 3, -3)
    else
        v:SetPoint('BOTTOMRIGHT', Mapa.Marco(), 'BOTTOMRIGHT', 3, -3)
    end
    v.titulo:SetText(conPanel and 'Mapa y registro de misiones' or 'Mapa del mundo')
    v:Show()
    PiezasJuego(false)

    -- La barra de ruta reemplaza los menús de continente, zona y piso
    MenusJuego(false)
    if Mapa.ruta then Mapa.ruta:Show(); Mapa.ruta:Refrescar() end
    if Mapa.filtro then Mapa.filtro:Show() end
    local nivel = v:GetFrameLevel() + 10
    WorldMapFrameCloseButton:ClearAllPoints()
    WorldMapFrameCloseButton:SetPoint('TOPRIGHT', v, 'TOPRIGHT', 2, 2)
    WorldMapFrameCloseButton:SetFrameLevel(nivel)
    if WorldMapFrameSizeDownButton then
        WorldMapFrameSizeDownButton:ClearAllPoints()
        WorldMapFrameSizeDownButton:SetPoint('RIGHT', WorldMapFrameCloseButton, 'LEFT', 8, 0)
        WorldMapFrameSizeDownButton:SetFrameLevel(nivel)
    end

    -- La ventana queda centrada en la pantalla: se mueve la guía del juego,
    -- de la que cuelgan el mapa y todo lo demás
    local s = Mapa.EscalaBase()
    local izq, arriba
    if WORLDMAP_SETTINGS.size == WORLDMAP_FULLMAP_SIZE then
        izq, arriba = 10, -69
    else
        izq, arriba = 512 - 726 * s, -99 * s
    end
    local L = izq - 2
    local R = izq + 1002 * s + (conPanel and ANCHO_PANEL or 0) + 3
    local T = arriba + BANDA_ARRIBA
    local B = arriba - 668 * s - 3
    local cx, cy = (L + R) / 2 - 512, (T + B) / 2 + 384
    WorldMapPositioningGuide:ClearAllPoints()
    WorldMapPositioningGuide:SetPoint('CENTER', WorldMapFrame, 'CENTER', -cx, -cy)
end
Mapa.ColocarVentana = ColocarVentana

-- Botón de la esquina del mapa que abre o cierra el registro de misiones (como Retail)
local FLECHAS = 'Interface\\AddOns\\RetailUI\\Textures\\Mapa\\PanelFlechas'
local function CrearBotonPanel()
    local b = CreateFrame('Button', 'RetailUIMapaBotonPanel', WorldMapFrame)
    b:SetWidth(32); b:SetHeight(32)
    b:SetPoint('BOTTOMRIGHT', Mapa.Marco(), 'BOTTOMRIGHT', -2, 1)
    b:SetFrameLevel((WORLDMAP_POI_FRAMELEVEL or 100) + 5)
    b:SetNormalTexture(FLECHAS)
    b:SetPushedTexture(FLECHAS)
    b:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
    b:GetHighlightTexture():SetTexCoord(0.1, 0.9, 0.1, 0.9)
    function b:Actualizar()
        -- Abierto: flecha para cerrar; cerrado: flecha para abrir
        local x = (db and db.panel ~= false) and 0 or 0.5
        self:GetNormalTexture():SetTexCoord(x, x + 0.25, 0, 0.25)
        self:GetPushedTexture():SetTexCoord(x + 0.25, x + 0.5, 0, 0.25)
        self:Show()
    end
    b:SetScript('OnClick', function(self)
        db.panel = db.panel == false
        Mapa.Ajustar()
        if GameTooltip:IsOwned(self) then self:GetScript('OnEnter')(self) end
    end)
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(db.panel ~= false and 'Ocultar el registro de misiones' or 'Mostrar el registro de misiones', 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    b:Hide()
    return b
end

-- Con la lista activa, el mapa grande queda siempre en la vista con misiones
-- (aunque la zona no tenga) y la lista del juego se cambia por el panel
local forzando = false
local function VistaMisiones()
    if not Mapa.panel then return end
    if ListaActiva() and Grande() then
        if WORLDMAP_SETTINGS.size == WORLDMAP_FULLMAP_SIZE and not forzando then
            forzando = true
            WorldMapFrame_SetQuestMapView()
            if not InCombatLockdown() then
                WorldMapBlobFrame:SetScale(WORLDMAP_QUESTLIST_SIZE)
                WorldMapBlobFrame.xRatio = nil
            end
            forzando = false
        end
        WorldMapQuestScrollFrame:Hide()
        if db.panel ~= false then
            Mapa.panel:Show()
            Mapa.panel:Pedir()
        else
            Mapa.panel:Hide()
        end
        if Mapa.botonPanel then Mapa.botonPanel:Actualizar() end
    else
        Mapa.panel:Hide()
        if Mapa.botonPanel then Mapa.botonPanel:Hide() end
    end
    ColocarVentana()
end
Mapa.VistaMisiones = VistaMisiones

-----------------------------------
-- Transparencia al moverte

local movimiento = CreateFrame('Frame')
movimiento:Hide()
local esperaMov = 0
movimiento:SetScript('OnUpdate', function(_, dt)
    esperaMov = esperaMov + dt
    if esperaMov < 0.2 then return end
    esperaMov = 0
    if not WorldMapFrame:IsShown() then return end
    local alfa = 1
    if db.transparencia and (db.opacidad or 100) < 100 and GetUnitSpeed('player') ~= 0 and not WorldMapPositioningGuide:IsMouseOver() then
        alfa = db.opacidad / 100
    end
    if WorldMapFrame:GetAlpha() ~= alfa then
        WorldMapFrame:SetAlpha(alfa)
        if WorldMapBlobFrame.SetFillAlpha then
            WorldMapBlobFrame:SetFillAlpha(128 * alfa)
            WorldMapBlobFrame:SetBorderAlpha(192 * alfa)
        end
    end
end)

-----------------------------------
-- La mancha de las misiones (WorldMapBlobFrame) es protegida: en combate se
-- saca del mapa para no bloquear acciones, y se devuelve al salir (igual que ElvUI)

local blob = CreateFrame('Frame')
local blobVisible, blobEscala
local function BlobOcultar() blobVisible = nil end
local function BlobMostrar() blobVisible = true end
blob:SetScript('OnEvent', function(_, evento)
    if evento == 'PLAYER_REGEN_DISABLED' then
        blobVisible = WorldMapFrame:IsShown() and WorldMapBlobFrame:IsShown()
        WorldMapBlobFrame:SetParent(nil)
        WorldMapBlobFrame:ClearAllPoints()
        WorldMapBlobFrame:SetPoint('TOP', UIParent, 'BOTTOM')
        WorldMapBlobFrame:Hide()
        WorldMapBlobFrame.Hide = BlobOcultar
        WorldMapBlobFrame.Show = BlobMostrar
        WorldMapBlobFrame.SetFrameLevel = nada
        WorldMapBlobFrame.SetScale = nada
        blobEscala = nil
    else
        WorldMapBlobFrame.SetFrameLevel = nil
        WorldMapBlobFrame.SetScale = nil
        WorldMapBlobFrame.Hide = nil
        WorldMapBlobFrame.Show = nil
        local nivel = WorldMapDetailFrame:GetFrameLevel() + 1
        WorldMapBlobFrame:SetParent(WorldMapFrame)
        WorldMapBlobFrame:ClearAllPoints()
        WorldMapBlobFrame:SetPoint('TOPLEFT', WorldMapDetailFrame)
        WorldMapBlobFrame:SetScale(blobEscala or WORLDMAP_SETTINGS.size)
        WorldMapBlobFrame:SetFrameLevel(nivel)
        WorldMapBlobFrame:SetFrameLevel(nivel) -- dos veces para pasar el límite de 256
        if blobVisible then WorldMapBlobFrame:Show() end
        local elegida = WORLDMAP_SETTINGS.selectedQuest
        if elegida then WorldMapBlobFrame:DrawQuestBlob(elegida.questId, false) end
        if blobVisible then
            WorldMapBlobFrame_CalculateHitTranslations()
            if elegida and not elegida.completed then WorldMapBlobFrame:DrawQuestBlob(elegida.questId, true) end
        end
    end
end)

-----------------------------------
-- Inicio

-- Si otro addon ya cambia el mapa, no se toca para no pelear con él
local OTROS = { 'ElvUI', 'Mapster', 'Carbonite', 'MetaMap' }

local function Iniciar()
    if db or not DF.db or not WorldMapFrame then return end
    local ns = DF.db:RegisterNamespace('Mapa', { profile = PREDETERMINADO, global = { npcs = {} } })
    db = ns.profile
    Mapa.global = ns.global -- compartido por todos los personajes (NPC aprendidos)
    if Mapa.PodarJefes then Mapa.PodarJefes() end
    if not db.activado then return end
    for _, nombre in ipairs(OTROS) do
        if IsAddOnLoaded(nombre) then
            Mapa.desactivadoPor = nombre
            return
        end
    end

    -- Sin pantalla negra detrás y siempre dentro de UIParent (para que se pueda escalar)
    BlackoutWorld:SetTexture(nil)
    WorldMapFrame:SetParent(UIParent)
    WorldMapFrame.SetParent = nada
    -- Se puede caminar con el mapa abierto, y los clics fuera del mapa llegan al juego
    WorldMapFrame:EnableKeyboard(false)
    WorldMapFrame.EnableKeyboard = nada
    WorldMapFrame:EnableMouse(false)
    WorldMapFrame.EnableMouse = nada

    -- El mapa pequeño se puede arrastrar desde su título
    -- (solo la primera vez: ToggleAdvanced devuelve el mapa a su lugar inicial)
    if not GetCVarBool('advancedWorldMap') then
        SetCVar('advancedWorldMap', 1)
        if WorldMapFrame_ToggleAdvanced then WorldMapFrame_ToggleAdvanced() end
    end

    -- Objetivos en el mapa: así aparece la lista de misiones al lado del mapa grande
    if db.objetivos and not GetCVarBool('questPOI') then
        SetCVar('questPOI', 1)
        if WorldMapQuestShowObjectives then
            WorldMapQuestShowObjectives:SetChecked(true)
            WorldMapQuestShowObjectives_Toggle()
        end
    end

    -- Los menús desplegables abiertos desde el mapa escalado salen a su tamaño normal
    DropDownList1:HookScript('OnShow', function(self)
        if self:GetScale() ~= UIParent:GetScale() then self:SetScale(UIParent:GetScale()) end
    end)
    hooksecurefunc(WorldMapDetailFrame, 'SetScale', function(_, escala) blobEscala = escala end)

    -- El mapa dentro de una vista con zoom (MapaZoom.lua): todo lo demás se cuelga de ella
    if Mapa.CrearVista and db.zoom ~= false then Mapa.CrearVista() end
    Mapa.coordenadas = CrearCoordenadas()
    Mapa.ventana = CrearVentana()
    Mapa.panel = Mapa.CrearPanel((WORLDMAP_POI_FRAMELEVEL or 100) - 10)
    Mapa.panel:SetPoint('TOPLEFT', Mapa.Marco(), 'TOPRIGHT', 0, 0)
    Mapa.panel:SetPoint('BOTTOMLEFT', Mapa.Marco(), 'BOTTOMRIGHT', 0, 0)
    Mapa.botonPanel = CrearBotonPanel()
    Mapa.ruta = Mapa.CrearRuta(Mapa.ventana)
    Mapa.filtro = Mapa.CrearFiltro()
    Mapa.CrearPestanas(Mapa.ventana, Mapa.panel)
    VentanaCentral()
    AplicarTextos()
    WorldMapFrame:HookScript('OnShow', Ajustar)
    for _, f in ipairs({ 'ToggleMapFramerate', 'WorldMap_ToggleSizeUp', 'WorldMap_ToggleSizeDown',
        'WorldMapFrame_SetQuestMapView', 'WorldMapFrame_SetFullMapView', 'WorldMapFrame_SetMiniMode', 'WorldMapLevelDropDown_Update' }) do
        if _G[f] then hooksecurefunc(f, Ajustar) end
    end

    if WorldMapQuestShowObjectives then WorldMapQuestShowObjectives:HookScript('OnClick', Ajustar) end
    if WorldMapFrame_DisplayQuests then hooksecurefunc('WorldMapFrame_DisplayQuests', VistaMisiones) end
    blob:RegisterEvent('PLAYER_REGEN_ENABLED')
    blob:RegisterEvent('PLAYER_REGEN_DISABLED')
    movimiento:Show()
    Ajustar()
end

-- Para el menú de opciones
function Mapa.Ajustes()
    Iniciar()
    return db
end

function Mapa.Cambiar(campo, valor)
    Iniciar()
    if not db then return end
    db[campo] = valor
    if campo == 'texto' then AplicarTextos() end
    if campo == 'objetivos' and WorldMapQuestShowObjectives then
        SetCVar('questPOI', valor and 1 or 0)
        WorldMapQuestShowObjectives:SetChecked(valor)
        WorldMapQuestShowObjectives_Toggle()
        if WorldMapFrame:IsShown() then WorldMapFrame_UpdateMap() end
    end
    Ajustar()
    for _, fn in ipairs(oyentes) do fn(campo, valor) end
end

-----------------------------------
-- Número del mapa que se ve
-- Las tablas de RetailUI (Datos\Mapas.lua, puntos, eventos) usan los números de
-- WorldMapArea.dbc, pero GetCurrentMapAreaID y SetMapByID pueden usar otra
-- numeración según el cliente. El nombre interno del mapa (GetMapInfo) no
-- cambia: con él se sabe el número real y la diferencia con el del juego.
local desfase = 0     -- lo que suma GetCurrentMapAreaID al número de la tabla
local desfaseIr = 0   -- lo que hay que sumar para SetMapByID (puede no ser el mismo)

-- Abre el mapa por número y comprueba que llegó; si no, corrige la diferencia
local function AbrirPorNumero(id)
    if not SetMapByID then return end
    SetMapByID(id + desfaseIr)
    local visto = Mapa.MapaActual()
    if visto and visto ~= id and math.abs(id - visto) <= 2 then
        local prueba = desfaseIr + (id - visto)
        SetMapByID(id + prueba)
        if Mapa.MapaActual() == id then desfaseIr = prueba end
    end
end

function Mapa.MapaActual()
    -- Mazmorra antigua que el juego no trae (MapaPropio.lua)
    if Mapa.propio then return Mapa.propio.id, Mapa.propio.piso end
    local crudo = GetCurrentMapAreaID and GetCurrentMapAreaID() or 0
    local piso = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    local nombres = DF.DatosMapas and DF.DatosMapas.nombres
    local id = nombres and GetMapInfo and nombres[GetMapInfo() or '']
    if id then
        desfase = crudo - id
        return id, piso
    end
    return crudo - desfase, piso
end

-- Lleva el mapa a otro, por su número de las tablas de RetailUI
function Mapa.IrAMapa(id, piso)
    if not id then return end
    -- Mapas que el juego no trae: los dibuja el addon (MapaPropio.lua)
    if Mapa.AbrirPropio and Mapa.AbrirPropio(id, piso) then return end
    Mapa.IrAMapaJuego(id, piso)
end

-- Otro piso del mapa que se mira. En los mapas propios no vale SetDungeonMapLevel: el juego
-- volvería al mapa de la zona donde está el jugador
function Mapa.CambiarPiso(piso)
    if Mapa.propio then Mapa.IrAMapa(Mapa.propio.id, piso)
    elseif SetDungeonMapLevel then SetDungeonMapLevel(piso) end
end

-- Mapas que avisan al cambiar el mapa propio (además de WORLD_MAP_UPDATE del juego)
local oyentesMapa = {}
function Mapa.AlCambiarMapa(fn) oyentesMapa[#oyentesMapa + 1] = fn end
function Mapa.AvisarCambioMapa()
    for _, fn in ipairs(oyentesMapa) do fn() end
end

function Mapa.IrAMapaJuego(id, piso)
    if not id then return end
    -- Zonas y continentes se abren por su nombre, sin depender del número
    local datos = DF.DatosMapas
    local zona = datos and datos.zonas[id]
    local continente = ({ [13] = 1, [14] = 2, [466] = 3, [485] = 4 })[id]
    if continente then
        SetMapZoom(continente)
    elseif zona then
        local i = 0
        for k, nombre in ipairs({ GetMapZones(zona[1]) }) do
            if nombre == zona[2] then i = k end
        end
        if i > 0 then SetMapZoom(zona[1], i) else AbrirPorNumero(id) end
    else
        AbrirPorNumero(id)
    end
    if piso and piso > 0 and SetDungeonMapLevel then SetDungeonMapLevel(piso) end
end

-- Otros módulos del mapa se enteran de los cambios de ajustes
function Mapa.AlCambiar(fn)
    oyentes[#oyentes + 1] = fn
end

local eventos = CreateFrame('Frame')
eventos:RegisterEvent('PLAYER_LOGIN')
eventos:SetScript('OnEvent', function()
    local ok, err = pcall(Iniciar)
    if not ok and DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage('|cff1784d1Retail UI|r: |cffff5555no se pudo preparar el mapa:|r ' .. tostring(err))
    end
end)
