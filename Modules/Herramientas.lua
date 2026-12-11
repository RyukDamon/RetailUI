-- Piezas comunes de las ventanas del addon: el agarre para cambiar el tamaño
-- (esquina inferior derecha) y el menú para compartir en el chat
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local H = DF.Herramientas -- creada en Core.lua con las utilidades básicas

-- Agarre de la esquina: al arrastrarlo cambia el tamaño del marco.
-- alCambiar se llama mientras cambia; alSoltar al terminar (para guardar el tamaño)
function H.Agarre(f, minAncho, minAlto, alCambiar, alSoltar)
    f:SetResizable(true)
    if f.SetMinResize then f:SetMinResize(minAncho, minAlto) end
    if f.SetMaxResize then f:SetMaxResize(900, 1000) end
    local g = CreateFrame('Button', nil, f)
    g:SetWidth(16)
    g:SetHeight(16)
    g:SetPoint('BOTTOMRIGHT', -3, 3)
    g:SetFrameLevel((f:GetFrameLevel() or 1) + 10)
    g:SetNormalTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up')
    g:SetHighlightTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight')
    g:SetPushedTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down')
    g:SetScript('OnMouseDown', function() f:StartSizing('BOTTOMRIGHT') end)
    g:SetScript('OnMouseUp', function()
        f:StopMovingOrSizing()
        if alCambiar then alCambiar(f) end
        if alSoltar then alSoltar(f) end
    end)
    g:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_TOP')
        GameTooltip:SetText('Arrastra para cambiar el tamaño', 1, 1, 1)
        GameTooltip:Show()
    end)
    g:SetScript('OnLeave', function() GameTooltip:Hide() end)
    if alCambiar then f:SetScript('OnSizeChanged', function(self) alCambiar(self) end) end
    f.agarre = g
    return g
end

-- Canales donde se puede compartir (el de banda o grupo solo si estás en uno)
local CANALES = {
    { 'RAID', 'Banda', function() return GetNumRaidMembers() > 0 end },
    { 'PARTY', 'Grupo', function() return GetNumPartyMembers() > 0 or GetNumRaidMembers() > 0 end },
    { 'SAY', 'Decir', function() return true end },
    { 'GUILD', 'Hermandad', function() return IsInGuild and IsInGuild() end },
}

-- Quita los colores del texto (el chat no deja enviarlos), salvo los de los
-- enlaces de objetos, que sí son válidos
local function Limpiar(texto)
    texto = texto:gsub('|c(%x%x%x%x%x%x%x%x)(|H)', '\3%1%2'):gsub('|h|r', '|h\4')
    texto = texto:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '')
    return (texto:gsub('\3(%x%x%x%x%x%x%x%x)', '|c%1'):gsub('\4', '|r'))
end
H.Limpiar = Limpiar

function H.Enviar(lineas, canal)
    for i, l in ipairs(lineas) do
        if i > 12 then break end -- para no llenar el chat
        SendChatMessage(Limpiar(l), canal)
    end
end

-- Menú con los canales; Lineas() devuelve lo que se va a enviar
local menu
function H.MenuCompartir(ancla, Lineas)
    menu = menu or CreateFrame('Frame', 'DFMenuCompartir', UIParent, 'UIDropDownMenuTemplate')
    local opciones = { { text = 'Compartir en...', isTitle = true, notCheckable = true } }
    for _, c in ipairs(CANALES) do
        local disponible = c[3]()
        opciones[#opciones + 1] = {
            text = c[2], notCheckable = true, disabled = not disponible,
            func = function()
                local lineas = Lineas()
                if not lineas or #lineas == 0 then
                    DEFAULT_CHAT_FRAME:AddMessage('|cff1784d1Retail UI|r: no hay nada que compartir todavía.')
                    return
                end
                H.Enviar(lineas, c[1])
            end,
        }
    end
    opciones[#opciones + 1] = { text = 'Cancelar', notCheckable = true, func = function() end }
    EasyMenu(opciones, menu, ancla, 0, 0, 'MENU')
end

-- Fondo oscuro detrás de la barra de desplazamiento (si no, se ve "suelta")
function H.FondoBarra(desplazar)
    local barra = desplazar and desplazar:GetName() and _G[desplazar:GetName() .. 'ScrollBar']
    if not barra or barra.dfFondo then return end
    local t = barra:CreateTexture(nil, 'BACKGROUND')
    t:SetPoint('TOPLEFT', -1, 17)
    t:SetPoint('BOTTOMRIGHT', 1, -17)
    t:SetTexture(0, 0, 0, 0.35)
    barra.dfFondo = t
end

-----------------------------------
-- Aspecto de las ventanas (piel)
--  * «negro»: el marco de piedra y metal del parche del cliente (el de personaje,
--    amigos, libro...), con retrato redondo opcional e interiores de mármol.
--    Usa las texturas y los bordes del propio parche; sin el parche, un fondo
--    negro opaco con manchas.
--  * «dorado»: piedra dorada de la ventana de logros e interiores café u oscuros.

local LOGROS = 'Interface\\AchievementFrame\\UI-Achievement-AchievementBackground'
local PERGAMINO = 'Interface\\AchievementFrame\\UI-Achievement-Parchment-Horizontal'
local ROCA = 'Interface\\FrameGeneral\\UI-Background-Rock'
local MARMOL = 'Interface\\FrameGeneral\\UI-Background-Marble'
local MANCHAS_OSCURAS = 'Interface\\DialogFrame\\UI-DialogBox-Background-Dark'

local MARCO = {
    bgFile = 'Interface\\Buttons\\WHITE8X8', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
    tile = false, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 },
}
local PANEL = {
    bgFile = 'Interface\\Buttons\\WHITE8X8', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
    tile = false, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

local apariencia
-- Piezas agregadas a cada marco (tabla aparte: no se tocan los campos del marco)
local materiales, pergaminos = setmetatable({}, { __mode = 'k' }), setmetatable({}, { __mode = 'k' })
function H.Ajustes()
    if not apariencia and DF.db then
        apariencia = DF.db:RegisterNamespace('Apariencia', { profile = { piel = 'negro', interior = 'cafe' } }).profile
    end
    return apariencia
end

local function Piel() return (H.Ajustes() or {}).piel or 'negro' end

-- ¿Está el parche con los marcos modernos? (bordes de nueve piezas y sus texturas)
function H.HayParche()
    return type(NineSliceUtils) == 'table' and type(NineSliceUtils.ApplyLayoutByName) == 'function'
        and type(NineSliceUtils.GetLayout) == 'function' and NineSliceUtils.GetLayout('PortraitFrameTemplate') ~= nil
end

local function Mosaico(t)
    if t.SetHorizTile then t:SetHorizTile(true) end
    if t.SetVertTile then t:SetVertTile(true) end
end

local function Borde(f, disposicion, nivel)
    local b = CreateFrame('Frame', nil, f)
    b:SetAllPoints()
    b:SetFrameLevel((f:GetFrameLevel() or 1) + (nivel or 0))
    pcall(NineSliceUtils.ApplyLayoutByName, b, disposicion)
    return b
end

-- Ventana principal. Con conRetrato devuelve la textura del retrato redondo (o nil)
function H.Material(f, conRetrato)
    local m = materiales[f]
    if not m then m = {}; materiales[f] = m end
    for _, k in ipairs({ 'dorado', 'fondo', 'titulo', 'borde', 'retrato' }) do
        if m[k] then m[k]:Hide() end
    end
    local piel = Piel()
    if piel ~= 'dorado' and H.HayParche() then
        f:SetBackdrop(nil)
        if not m.fondo then
            m.fondo = f:CreateTexture(nil, 'BACKGROUND')
            m.fondo:SetTexture(ROCA)
            Mosaico(m.fondo)
            m.fondo:SetPoint('TOPLEFT', 2, -21)
            m.fondo:SetPoint('BOTTOMRIGHT', -2, 2)
            local ok, t = pcall(f.CreateTexture, f, nil, 'BACKGROUND', '_UI-Frame-TitleTileBg')
            if ok and t then
                t:ClearAllPoints()
                t:SetPoint('TOPLEFT', 2, -3)
                t:SetPoint('TOPRIGHT', -25, -3)
                m.titulo = t
            else
                m.fondo:SetPoint('TOPLEFT', 2, -2)
            end
            -- El borde de metal va por encima del contenido, como en las ventanas del juego
            m.borde = Borde(f, conRetrato and 'PortraitFrameTemplate' or 'ButtonFrameTemplateNoPortrait', 8)
            if conRetrato then
                m.retrato = m.borde:CreateTexture(nil, 'ARTWORK')
                m.retrato:SetWidth(61)
                m.retrato:SetHeight(61)
                m.retrato:SetPoint('TOPLEFT', -6, 8)
            end
        end
        for _, k in ipairs({ 'fondo', 'titulo', 'borde', 'retrato' }) do
            if m[k] then m[k]:Show() end
        end
        return m.retrato
    end
    -- Dorado, o negro sin el parche
    f:SetBackdrop(MARCO)
    f:SetBackdropColor(0.03, 0.03, 0.035, 1)
    f:SetBackdropBorderColor(0.75, 0.75, 0.75, 1)
    if not m.dorado then
        m.dorado = f:CreateTexture(nil, 'BACKGROUND')
        m.dorado:SetPoint('TOPLEFT', 4, -4)
        m.dorado:SetPoint('BOTTOMRIGHT', -4, 4)
    end
    m.dorado:SetTexture(piel == 'dorado' and LOGROS or MANCHAS_OSCURAS)
    m.dorado:SetVertexColor(1, 1, 1, 1)
    m.dorado:Show()
end

-- Quita el material (para las ventanas que tienen otro aspecto a elegir)
function H.SinMaterial(f)
    local m = materiales[f]
    if not m then return end
    for _, k in pairs(m) do if k.Hide then k:Hide() end end
end

-- Paneles interiores (listas, detalles, recuadros)
local paneles = {}
local negros = setmetatable({}, { __mode = 'k' }) -- paneles con fondo negro liso (profesiones)
local function PintarPanel(f)
    local p = pergaminos[f]
    if not p then
        p = {}
        pergaminos[f] = p
        paneles[#paneles + 1] = f
    end
    for _, k in pairs(p) do if k.Hide then k:Hide() end end
    -- Negro con el parche: mármol con el borde hundido del juego
    if Piel() ~= 'dorado' and H.HayParche() then
        f:SetBackdrop(nil)
        if not p.marmol then
            p.marmol = f:CreateTexture(nil, 'BACKGROUND')
            if negros[f] then
                p.marmol:SetTexture(0, 0, 0, 1)
            else
                p.marmol:SetTexture(MARMOL)
                Mosaico(p.marmol)
            end
            p.marmol:SetAllPoints()
            p.borde = Borde(f, 'InsetFrameTemplate', 0)
        end
        p.marmol:Show(); p.borde:Show()
        return
    end
    f:SetBackdrop(PANEL)
    f:SetBackdropBorderColor(0.55, 0.5, 0.45, 1)
    if not p.cafe then
        p.cafe = f:CreateTexture(nil, 'BACKGROUND')
        p.cafe:SetPoint('TOPLEFT', 3, -3)
        p.cafe:SetPoint('BOTTOMRIGHT', -3, 3)
        p.cafe:SetTexture(PERGAMINO)
    end
    -- Al crearse queda visible: solo se muestra con el interior café
    p.cafe:Hide()
    -- Café solo en la piel dorada; en la negra sin parche, oscuro
    if negros[f] then
        f:SetBackdropColor(0, 0, 0, 1)
    elseif Piel() == 'dorado' and (H.Ajustes() or {}).interior ~= 'oscuro' then
        f:SetBackdropColor(0.14, 0.09, 0.05, 1)
        p.cafe:SetVertexColor(0.5, 0.36, 0.22, 1)
        p.cafe:Show()
    else
        f:SetBackdropColor(0.02, 0.02, 0.025, 1)
    end
end

-- negro: fondo negro liso en vez de mármol o pergamino
function H.Interior(f, negro)
    if negro then negros[f] = true end
    PintarPanel(f)
end

function H.CambiarInterior(valor)
    local a = H.Ajustes()
    if not a then return end
    a.interior = valor
    for _, f in ipairs(paneles) do PintarPanel(f) end
end

-- Botón pequeño con icono y ayuda
function H.Boton(padre, icono, ayuda, alClic)
    local b = CreateFrame('Button', nil, padre)
    b:SetWidth(18)
    b:SetHeight(18)
    b:SetNormalTexture(icono)
    b:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
    b:SetScript('OnClick', alClic)
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_TOP')
        GameTooltip:SetText(ayuda, 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    return b
end

-- Botón de texto de las ventanas (los de abajo: Crear, Aprender, Compartir...).
-- ayuda: texto opcional al pasar el ratón
function H.BotonTexto(padre, texto, ancho, alClic, ayuda)
    local b = CreateFrame('Button', nil, padre, 'UIPanelButtonTemplate')
    b:SetWidth(ancho)
    b:SetHeight(22)
    b:SetText(texto)
    if alClic then b:SetScript('OnClick', alClic) end
    if ayuda then
        b:SetScript('OnEnter', function(self)
            GameTooltip:SetOwner(self, 'ANCHOR_TOP')
            GameTooltip:SetText(ayuda, 1, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    end
    return b
end
