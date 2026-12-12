-- Seguimiento de objetivos al estilo Retail: cabecera "Todos los objetivos" con
-- su barra, y una barra por sección ("Logros", "Misiones (11/25)") encima de
-- cada grupo. Los títulos de las misiones van en dorado claro.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Seguimiento = {}
DF.Seguimiento = Seguimiento

local PREDETERMINADO = { profile = { activado = true } }
local db
local ALTO_SECCION = 26
local IZQUIERDA = -30 -- deja sitio a los números de misión que van a la izquierda
local secciones = {}

-- Texturas de Retail (de RetailUI de Dmitriy, licencia MIT): 1024x512
local TEXTURA = 'Interface\\AddOns\\RetailUI\\Textures\\Seguimiento\\QuestTracker'
local function Recorte(x0, x1, y0, y1) return x0 / 1024, x1 / 1024, y0 / 512, y1 / 512 end
local CABECERA = { Recorte(19, 566, 252, 315) } -- barra con filigrana dorada
local SECCION = { Recorte(36, 566, 328, 378) }  -- barra sencilla de cada grupo
local MENOS = { Recorte(952, 986, 60, 94) }     -- botón rojo de plegar
local MAS = { Recorte(906, 940, 162, 196) }     -- botón rojo de desplegar

-- Barra con la textura de Retail (la de la cabecera o la de sección)
local function Barra(padre, recorte)
    local f = CreateFrame('Frame', nil, padre)
    f:SetHeight(22)
    f.fondo = f:CreateTexture(nil, 'BACKGROUND')
    f.fondo:SetPoint('TOPLEFT', 0, 4)
    f.fondo:SetPoint('BOTTOMRIGHT', 0, -4)
    f.fondo:SetTexture(TEXTURA)
    f.fondo:SetTexCoord(unpack(recorte))
    f.texto = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    f.texto:SetPoint('LEFT', 8, 0)
    f.texto:SetTextColor(1, 0.82, 0)
    return f
end

local function TextoMisiones()
    local n = 0
    for i = 1, GetNumQuestLogEntries() do
        local titulo, _, _, _, cabecera = GetQuestLogTitle(i)
        if titulo and not cabecera then n = n + 1 end
    end
    return string.format('Misiones (%d/%d)', n, MAX_QUESTLOG_QUESTS or 25)
end

-- Envuelve la función del juego que dibuja un grupo para dejarle encima su barra
local function Envolver(original, clave, texto)
    return function(lineas, desplazamiento, altoMax, ancho)
        local s = secciones[clave]
        if not s then
            s = Barra(lineas, SECCION)
            secciones[clave] = s
        end
        local usado, anchoMax, cuantos = original(lineas, desplazamiento - ALTO_SECCION, altoMax - ALTO_SECCION, ancho)
        if (usado or 0) > 0 then
            s:ClearAllPoints()
            s:SetPoint('TOPLEFT', lineas, 'TOPLEFT', IZQUIERDA, desplazamiento + 2)
            s:SetPoint('RIGHT', lineas, 'RIGHT', 4, 0)
            s.texto:SetText(texto())
            s:Show()
            return usado + ALTO_SECCION, anchoMax, cuantos
        end
        s:Hide()
        return usado, anchoMax, cuantos
    end
end

local cabecera
local function Cabecera()
    if not WatchFrameHeader then return end
    if not cabecera then
        cabecera = Barra(WatchFrame, CABECERA)
        cabecera:SetPoint('TOPLEFT', WatchFrame, 'TOPLEFT', IZQUIERDA, 4)
        cabecera:SetPoint('TOPRIGHT', WatchFrame, 'TOPRIGHT', 6, 4)
        cabecera:SetHeight(28)
        cabecera:SetFrameLevel(math.max(0, WatchFrame:GetFrameLevel() - 1))
        cabecera.texto:Hide()
    end
    -- Botón de plegar con el aspecto de Retail: menos si está abierto, más si plegado
    local b = WatchFrameCollapseExpandButton
    if b and b.GetNormalTexture then
        local recorte = WatchFrame.collapsed and MAS or MENOS
        for _, t in ipairs({ b:GetNormalTexture(), b:GetPushedTexture() }) do
            if t then t:SetTexture(TEXTURA); t:SetTexCoord(unpack(recorte)) end
        end
        local p = b:GetPushedTexture()
        if p then p:SetVertexColor(0.7, 0.7, 0.7) end
        if b:GetDisabledTexture() then b:GetDisabledTexture():SetTexture(nil) end
    end
    if WatchFrameHeader:IsShown() then
        -- Plegado: solo el texto; el fondo vuelve al desplegarlo
        if WatchFrame.collapsed then cabecera:Hide() else cabecera:Show() end
        WatchFrameTitle:SetText('Todos los objetivos')
        WatchFrameTitle:SetTextColor(1, 0.82, 0)
        WatchFrameHeader:SetWidth(WatchFrameTitle:GetWidth() + 4)
    else
        cabecera:Hide()
    end
end

-- Títulos de misión más claros, como en Retail
local function Titulos()
    for _, linea in ipairs({ WatchFrameLines:GetChildren() }) do
        -- Los títulos son las líneas con el dorado oscuro del juego
        if type(linea.text) == 'table' and linea.text.GetTextColor then
            local r, g = linea.text:GetTextColor()
            if r and math.abs(r - 0.75) < 0.02 and math.abs(g - 0.61) < 0.02 then linea.text:SetTextColor(1, 0.82, 0) end
        end
    end
end

local function Iniciar()
    if db or not DF.db then return db end
    db = DF.db:RegisterNamespace('Seguimiento', PREDETERMINADO).profile
    return db
end

function Seguimiento.Ajustes() return Iniciar() end
function Seguimiento.Cambiar(campo, valor)
    if not Iniciar() then return end
    db[campo] = valor
end

local listo = false
local function Preparar()
    if listo or not Iniciar() or not db.activado then return end
    if not (WatchFrame and WATCHFRAME_OBJECTIVEHANDLERS and WatchFrameLines) then return end
    listo = true
    for i, f in ipairs(WATCHFRAME_OBJECTIVEHANDLERS) do
        if f == WatchFrame_DisplayTrackedQuests then
            WATCHFRAME_OBJECTIVEHANDLERS[i] = Envolver(f, 'misiones', TextoMisiones)
        elseif f == WatchFrame_HandleDisplayTrackedAchievements then
            WATCHFRAME_OBJECTIVEHANDLERS[i] = Envolver(f, 'logros', function() return 'Logros' end)
        end
    end
    if WatchFrame_Collapse then hooksecurefunc('WatchFrame_Collapse', function() Cabecera() end) end
    if WatchFrame_Expand then hooksecurefunc('WatchFrame_Expand', function() Cabecera() end) end
    hooksecurefunc('WatchFrame_Update', function()
        Cabecera()
        Titulos()
    end)
    WatchFrame_Update()
end

local eventos = CreateFrame('Frame')
eventos:RegisterEvent('PLAYER_LOGIN')
eventos:SetScript('OnEvent', function()
    local ok, err = pcall(Preparar)
    if not ok then DEFAULT_CHAT_FRAME:AddMessage('|cff1784d1Retail UI|r: |cffff5555no se pudo preparar el seguimiento:|r ' .. tostring(err)) end
end)
