-- Mapa del mundo en ventana (como el de ElvUI), con el arte de Blizzard:
--  * El mapa grande ya no tapa la pantalla de negro ni impide moverse
--    y se puede achicar; a su lado queda la lista de misiones de la zona.
--  * El mapa pequeño se puede arrastrar a donde quieras.
--  * Coordenadas del jugador y del cursor, y transparencia al caminar.
local DF = LibStub('AceAddon-3.0'):GetAddon('DragonflightUI')

local Mapa = {}
DF.Mapa = Mapa

local PREDETERMINADO = {
    activado = true,
    escala = 80,        -- tamaño del mapa grande (%)
    transparencia = false, -- volverse transparente al caminar (apagado por defecto)
    opacidad = 60,      -- opacidad al moverte (%)
    objetivos = true,   -- mostrar los objetivos y la lista de misiones
    coordenadas = true,
    texto = 100,        -- tamaño de los textos del mapa: lista, coordenadas y descripción (%)
}

local FUENTE = 'Fonts\\FRIZQT__.TTF'

local db
local nada = function() end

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
    WorldMapLevelDropDown:SetPoint('TOPLEFT', WorldMapDetailFrame, 'TOPLEFT', -14, 2)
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
    if Mapa.lista then Mapa.lista:Tamano(f) end
end
Mapa.AplicarTextos = AplicarTextos

-- Tamaño y comportamiento del mapa grande: centrado, sin fondo negro y dejando otras ventanas abiertas
local function Ajustar()
    if not db or not db.activado or not WorldMapFrame then return end
    if Mapa.desactivadoPor then return end
    VentanaCentral()
    ColocarAreas()
    if Grande() then
        WorldMapFrame:SetScale((db.escala or 80) / 100)
    else
        WorldMapFrame:SetScale(1)
    end
    if Mapa.coordenadas then Mapa.coordenadas:Colocar() end
    if Mapa.VistaMisiones then Mapa.VistaMisiones() end
end
Mapa.Ajustar = Ajustar

-----------------------------------
-- Coordenadas

local function CrearCoordenadas()
    local c = CreateFrame('Frame', 'DFMapaCoordenadas', WorldMapFrame)
    c:SetFrameLevel((WORLDMAP_POI_FRAMELEVEL or 100) + 100)
    c:SetFrameStrata(WorldMapDetailFrame:GetFrameStrata())
    c.jugador = c:CreateFontString(nil, 'OVERLAY', 'NumberFontNormal')
    c.jugador:SetTextColor(1, 0.82, 0)
    c.cursor = c:CreateFontString(nil, 'OVERLAY', 'NumberFontNormal')
    c.cursor:SetTextColor(1, 0.82, 0)

    function c:Colocar()
        self.jugador:ClearAllPoints()
        self.cursor:ClearAllPoints()
        -- Abajo a la izquierda, dentro del mapa; el cursor justo encima
        self.jugador:SetPoint('BOTTOMLEFT', WorldMapDetailFrame, 'BOTTOMLEFT', 6, 6)
        self.cursor:SetPoint('BOTTOMLEFT', self.jugador, 'TOPLEFT', 0, 3)
        if db and db.coordenadas then self:Show() else self:Hide() end
    end

    local espera = 0
    c:SetScript('OnUpdate', function(self, dt)
        espera = espera + dt
        if espera < 0.05 then return end
        espera = 0
        local x, y = GetPlayerMapPosition('player')
        if x and (x ~= 0 or y ~= 0) then
            self.jugador:SetFormattedText('Jugador: %.2f, %.2f', x * 100, y * 100)
        else
            self.jugador:SetText('Jugador: --')
        end
        if WorldMapDetailFrame:IsMouseOver() then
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
-- Lista de todas las misiones (como Retail), en el lugar de la lista del juego,
-- que solo mostraba las de la zona. Un clic lleva el mapa a la misión y muestra
-- su descripción y recompensas debajo del mapa

local FILA = 18

local function ListaActiva()
    return db and db.activado and db.objetivos and WatchFrame and WatchFrame.showObjectives
end

-- Detalle de una misión del registro en los recuadros de debajo del mapa
local function MostrarDetalle(indice)
    if not indice or not QuestInfo_Display then return end
    SelectQuestLogEntry(indice)
    WorldMapQuestDetailScrollFrame:Show()
    WorldMapQuestRewardScrollFrame:Show()
    QuestInfo_Display(QUEST_TEMPLATE_MAP1, WorldMapQuestDetailScrollChildFrame)
    if WorldMapQuestDetailScrollFrameScrollBar then WorldMapQuestDetailScrollFrameScrollBar:SetValue(0) end
    QuestInfo_Display(QUEST_TEMPLATE_MAP2, WorldMapQuestRewardScrollChildFrame)
end

local function Entradas()
    local lista, misiones = {}, 0
    for i = 1, GetNumQuestLogEntries() do
        local titulo, nivel, _, _, cabecera, plegada, completa, _, id = GetQuestLogTitle(i)
        if titulo then
            lista[#lista + 1] = { indice = i, titulo = titulo, nivel = nivel, cabecera = cabecera,
                plegada = plegada, completa = completa, id = id }
            if not cabecera then misiones = misiones + 1 end
        end
    end
    return lista, misiones
end

-- La lista ocupa el mismo lugar que la del juego (la columna oscura de la derecha,
-- de arriba abajo) y crece o se achica con el mapa
local ALTO_TITULO = 24
local function AltoLista()
    local h = WorldMapQuestScrollFrame and WorldMapQuestScrollFrame:GetHeight()
    if type(h) ~= 'number' or h < 100 then h = 670 end
    return h - ALTO_TITULO
end

local function CrearLista()
    local p = CreateFrame('Frame', 'DFMapaMisiones', WorldMapFrame)
    -- Sin fondo ni borde propio: se ve el fondo del mapa, como parte de él
    p:SetPoint('TOPLEFT', WorldMapQuestScrollFrame, 'TOPLEFT', 0, 0)
    p:SetPoint('BOTTOMRIGHT', WorldMapQuestScrollFrame, 'BOTTOMRIGHT', 0, 0)
    p:SetFrameLevel(WorldMapDetailFrame:GetFrameLevel() + 20)
    p:EnableMouse(true)
    p:EnableMouseWheel(true)

    p.titulo = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    p.titulo:SetPoint('TOPLEFT', 6, -5)
    -- Línea fina dorada bajo el título
    p.linea = p:CreateTexture(nil, 'ARTWORK')
    p.linea:SetTexture(1, 0.82, 0, 0.25)
    p.linea:SetHeight(1)
    p.linea:SetPoint('TOPLEFT', 2, -ALTO_TITULO + 3)
    p.linea:SetPoint('TOPRIGHT', -2, -ALTO_TITULO + 3)

    -- Mismo lugar que la lista del juego: su barra cae en el hueco de la derecha
    p.desplazar = CreateFrame('ScrollFrame', 'DFMapaMisionesDesplazar', p, 'FauxScrollFrameTemplate')
    p.desplazar:SetPoint('TOPLEFT', 0, -ALTO_TITULO)
    p.desplazar:SetPoint('BOTTOMRIGHT', 0, 0)
    p.filas = {}
    p.alto = FILA
    -- Filas de sobra para la letra más chica; con letra grande se usan menos
    local cuantas = math.floor(AltoLista() / 10)
    for i = 1, cuantas do
        local f = CreateFrame('Button', nil, p)
        f:SetHeight(FILA)
        f:SetPoint('TOPLEFT', 2, -ALTO_TITULO - (i - 1) * FILA)
        f:SetPoint('RIGHT', p, 'RIGHT', -2, 0)
        f.texto = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
        f.texto:SetPoint('LEFT', 4, 0)
        f.texto:SetPoint('RIGHT', -4, 0)
        f.texto:SetJustifyH('LEFT')
        f.marca = f:CreateTexture(nil, 'BACKGROUND')
        f.marca:SetAllPoints()
        f.marca:SetTexture('Interface\\QuestFrame\\UI-QuestLogTitleHighlight')
        f.marca:SetBlendMode('ADD')
        f.marca:Hide()
        f:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
        f:RegisterForClicks('LeftButtonUp')
        f:SetScript('OnClick', function(self) Mapa.ClicMision(self.entrada) end)
        p.filas[i] = f
    end

    -- Letra de 13 al 100 % (como el seguimiento de misiones en pantalla)
    function p:Tamano(factor)
        local tam = math.floor(13 * factor + 0.5)
        self.alto = tam + 6
        self.visibles = math.min(#self.filas, math.floor(AltoLista() / self.alto))
        self.titulo:SetFont(FUENTE, tam + 1)
        for i, f in ipairs(self.filas) do
            f.texto:SetFont(FUENTE, tam)
            f:SetHeight(self.alto)
            f:ClearAllPoints()
            f:SetPoint('TOPLEFT', 2, -ALTO_TITULO - (i - 1) * self.alto)
            f:SetPoint('RIGHT', self, 'RIGHT', -2, 0)
        end
        if self:IsShown() then self:Refrescar() end
    end

    function p:Refrescar()
        local lista, misiones = Entradas()
        self.visibles = math.min(#self.filas, math.floor(AltoLista() / self.alto))
        local visibles = self.visibles
        self.titulo:SetFormattedText('Misiones (%d/%d)', misiones, MAX_QUESTLOG_QUESTS or 25)
        FauxScrollFrame_Update(self.desplazar, #lista, visibles, self.alto)
        local desde = FauxScrollFrame_GetOffset(self.desplazar)
        for i, f in ipairs(self.filas) do
            local e = i <= visibles and lista[desde + i]
            f.entrada = e
            if e then
                if e.cabecera then
                    f.texto:SetText((e.plegada and '+ ' or '- ') .. e.titulo)
                    f.texto:SetTextColor(1, 0.82, 0)
                    f.marca:Hide()
                else
                    local texto = '   [' .. (e.nivel or '?') .. '] ' .. e.titulo
                    if e.completa == 1 then texto = texto .. ' |cff20ff20(Completa)|r' end
                    f.texto:SetText(texto)
                    local c = GetQuestDifficultyColor and GetQuestDifficultyColor(e.nivel or 0)
                    if c then f.texto:SetTextColor(c.r, c.g, c.b) else f.texto:SetTextColor(1, 1, 1) end
                    if Mapa.elegida and e.id == Mapa.elegida then f.marca:Show() else f.marca:Hide() end
                end
                f:Show()
            else
                f:Hide()
            end
        end
    end

    p.desplazar:SetScript('OnVerticalScroll', function(self, desplazamiento)
        FauxScrollFrame_OnVerticalScroll(self, desplazamiento, p.alto, function() p:Refrescar() end)
    end)
    p:SetScript('OnMouseWheel', function(_, delta)
        local barra = _G['DFMapaMisionesDesplazarScrollBar']
        if barra then barra:SetValue(barra:GetValue() - delta * p.alto * 3) end
    end)
    p:SetScript('OnShow', function(self) self:Refrescar() end)
    p:RegisterEvent('QUEST_LOG_UPDATE')
    p:SetScript('OnEvent', function(self) if self:IsVisible() then self:Refrescar() end end)
    p:Hide()
    return p
end

-- Clic en la lista: cabecera = plegar/desplegar; misión = ir a ella en el mapa
-- (Mayús + clic la agrega o quita del seguimiento)
function Mapa.ClicMision(e)
    if not e then return end
    if e.cabecera then
        if e.plegada then ExpandQuestHeader(e.indice) else CollapseQuestHeader(e.indice) end
        return
    end
    if IsShiftKeyDown() then
        if IsQuestWatched(e.indice) then RemoveQuestWatch(e.indice) else AddQuestWatch(e.indice) end
        WatchFrame_Update()
        return
    end
    Mapa.elegida = e.id
    if e.id and GetQuestWorldMapAreaID then WorldMap_OpenToQuest(e.id) end
    MostrarDetalle(e.indice)
    if Mapa.lista then Mapa.lista:Refrescar() end
end

-- Con la lista activa, el mapa grande queda siempre en la vista con misiones
-- (aunque la zona no tenga) y la lista del juego se cambia por la nuestra
local forzando = false
local function VistaMisiones()
    if not Mapa.lista then return end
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
        Mapa.lista:Show()
        Mapa.lista:Refrescar()
    else
        Mapa.lista:Hide()
    end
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
    db = DF.db:RegisterNamespace('Mapa', { profile = PREDETERMINADO }).profile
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

    Mapa.coordenadas = CrearCoordenadas()
    Mapa.lista = CrearLista()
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
end

local eventos = CreateFrame('Frame')
eventos:RegisterEvent('PLAYER_LOGIN')
eventos:SetScript('OnEvent', function()
    local ok, err = pcall(Iniciar)
    if not ok and DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage('|cff1784d1Retail UI|r: |cffff5555no se pudo preparar el mapa:|r ' .. tostring(err))
    end
end)
