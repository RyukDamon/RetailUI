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
--  * «negro»: el marco de piedra y metal de Retail, con retrato redondo opcional
--    e interiores de mármol. Con texturas propias del addon: se ve igual en el
--    cliente limpio, sin parches.
--  * «dorado»: piedra dorada de la ventana de logros e interiores café u oscuros.

local LOGROS = 'Interface\\AchievementFrame\\UI-Achievement-AchievementBackground'
local PERGAMINO = 'Interface\\AchievementFrame\\UI-Achievement-Parchment-Horizontal'
local ROCA = 'Interface\\AddOns\\RetailUI\\Bandas\\Media\\FrameGeneral\\UI-Background-Rock'
local MARMOL = 'Interface\\AddOns\\RetailUI\\Bandas\\Media\\FrameGeneral\\UI-Background-Marble'
local MANCHAS_OSCURAS = 'Interface\\DialogFrame\\UI-DialogBox-Background-Dark'

local MARCO = {
    bgFile = 'Interface\\Buttons\\WHITE8X8', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
    tile = false, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 },
}
local PANEL = {
    bgFile = 'Interface\\Buttons\\WHITE8X8', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
    tile = false, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

-- El mármol mide 256 y hay paneles mayores. Repetido como textura (SetHorizTile), el cliente estira
-- su último píxel en rayas; como fondo de marco se repite bien hasta cubrirlo entero
local FONDO_MARMOL = { bgFile = MARMOL, tile = true, tileSize = 256, insets = { left = 0, right = 0, top = 0, bottom = 0 } }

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

-- ¿Está el parche del cliente con los marcos modernos? Solo para detalles que
-- no tienen reemplazo propio; los bordes de las ventanas ya no dependen de él
function H.HayParche()
    return type(NineSliceUtils) == 'table' and type(NineSliceUtils.ApplyLayoutByName) == 'function'
        and type(NineSliceUtils.GetLayout) == 'function' and NineSliceUtils.GetLayout('PortraitFrameTemplate') ~= nil
end

local function Mosaico(t)
    if t.SetHorizTile then t:SetHorizTile(true) end
    if t.SetVertTile then t:SetVertTile(true) end
end

-- Bordes de nueve piezas con texturas propias (las del borde de metal y los
-- recuadros interiores de Retail, tomadas de New Era UI): se ven igual en el
-- cliente limpio, sin parches
local MARCOS = 'Interface\\AddOns\\RetailUI\\Textures\\Marco\\'
local PIEZA = {
    -- archivo, izquierda, derecha, arriba, abajo
    retratoTL = { 'MetalEsquinas', 0.001953, 0.294922, 0.298828, 0.591797 },
    metalTL   = { 'MetalEsquinas', 0.001953, 0.294922, 0.001953, 0.294922 },
    metalTR   = { 'MetalEsquinas', 0.298828, 0.591797, 0.001953, 0.294922 },
    metalBL   = { 'MetalEsquinas', 0.298828, 0.423828, 0.298828, 0.423828 },
    metalBR   = { 'MetalEsquinas', 0.427734, 0.552734, 0.298828, 0.423828 },
    metalT    = { 'MetalBordesH', 0, 1, 0.003906, 0.589844 },
    metalB    = { 'MetalBordesH', 0, 0.5, 0.597656, 0.847656 },
    metalL    = { 'MetalBordesV', 0.001953, 0.294922, 0, 1 },
    metalR    = { 'MetalBordesV', 0.298828, 0.591797, 0, 1 },
    interiorTL = { 'Interior', 0.757812, 0.804688, 0.554688, 0.601562 },
    interiorTR = { 'Interior', 0.820312, 0.867188, 0.554688, 0.601562 },
    interiorBL = { 'Interior', 0.632812, 0.679688, 0.554688, 0.601562 },
    interiorBR = { 'Interior', 0.695312, 0.742188, 0.554688, 0.601562 },
    interiorT  = { 'InteriorH', 0, 1, 0.906250, 0.929688 },
    interiorB  = { 'InteriorH', 0, 1, 0.867188, 0.890625 },
    interiorL  = { 'InteriorV', 0.484375, 0.531250, 0, 1 },
    interiorR  = { 'InteriorV', 0.562500, 0.609375, 0, 1 },
}
-- Disposiciones: piezas de las esquinas, su tamaño, el grosor de los bordes y
-- dónde van las esquinas (como las plantillas de Retail)
local DISPOSICION = {
    retrato = { capa = 'OVERLAY', TL = 'retratoTL', TR = 'metalTR', BL = 'metalBL', BR = 'metalBR',
        T = 'metalT', B = 'metalB', L = 'metalL', R = 'metalR',
        arriba = 75, abajo = 32, lado = 75, xi = -13, xd = 4, ya = 16, yb = -3 },
    metal = { capa = 'OVERLAY', TL = 'metalTL', TR = 'metalTR', BL = 'metalBL', BR = 'metalBR',
        T = 'metalT', B = 'metalB', L = 'metalL', R = 'metalR',
        arriba = 75, abajo = 32, lado = 75, xi = -8, xd = 4, ya = 16, yb = -3 },
    interior = { capa = 'BORDER', TL = 'interiorTL', TR = 'interiorTR', BL = 'interiorBL', BR = 'interiorBR',
        T = 'interiorT', B = 'interiorB', L = 'interiorL', R = 'interiorR',
        esquina = 6, arriba = 3, abajo = 3, lado = 3, xi = 0, xd = 0, ya = 0, yb = 0 },
}
local NOMBRES = { PortraitFrameTemplate = 'retrato', ButtonFrameTemplateNoPortrait = 'metal', InsetFrameTemplate = 'interior' }

local function Pieza(f, capa, nombre)
    local p = PIEZA[nombre]
    local t = f:CreateTexture(nil, capa)
    t:SetTexture(MARCOS .. p[1])
    t:SetTexCoord(p[2], p[3], p[4], p[5])
    return t
end

-- Dibuja el borde en el propio marco f. tipo: 'retrato', 'metal' o 'interior'.
-- ventana: marco donde va la franja del título, detrás de su contenido (es opaca y tapaba
-- los títulos y los botones de la cabecera); el resto del borde queda en f, por encima
function H.Borde9(f, tipo, ventana)
    local d = DISPOSICION[tipo] or DISPOSICION.metal
    local capa = d.capa
    local techo, capaTecho = ventana or f, ventana and 'BORDER' or capa
    -- La esquina del retrato sí va por encima: es el aro que lo rodea
    local enTecho = d.TL ~= 'retratoTL'
    local tl = Pieza(enTecho and techo or f, enTecho and capaTecho or capa, d.TL)
    local tr = Pieza(techo, capaTecho, d.TR)
    local bl, br = Pieza(f, capa, d.BL), Pieza(f, capa, d.BR)
    local esqA = d.esquina or d.arriba
    local esqB = d.esquina or d.abajo
    tl:SetWidth(esqA); tl:SetHeight(esqA); tl:SetPoint('TOPLEFT', f, 'TOPLEFT', d.xi, d.ya)
    tr:SetWidth(esqA); tr:SetHeight(esqA); tr:SetPoint('TOPRIGHT', f, 'TOPRIGHT', d.xd, d.ya)
    bl:SetWidth(esqB); bl:SetHeight(esqB); bl:SetPoint('BOTTOMLEFT', f, 'BOTTOMLEFT', d.xi, d.yb)
    br:SetWidth(esqB); br:SetHeight(esqB); br:SetPoint('BOTTOMRIGHT', f, 'BOTTOMRIGHT', d.xd, d.yb)
    local t, b, l, r = Pieza(techo, capaTecho, d.T), Pieza(f, capa, d.B), Pieza(f, capa, d.L), Pieza(f, capa, d.R)
    t:SetHeight(d.arriba); t:SetPoint('TOPLEFT', tl, 'TOPRIGHT'); t:SetPoint('TOPRIGHT', tr, 'TOPLEFT')
    b:SetHeight(d.abajo); b:SetPoint('BOTTOMLEFT', bl, 'BOTTOMRIGHT'); b:SetPoint('BOTTOMRIGHT', br, 'BOTTOMLEFT')
    l:SetWidth(d.lado); l:SetPoint('TOPLEFT', tl, 'BOTTOMLEFT'); l:SetPoint('BOTTOMLEFT', bl, 'TOPLEFT')
    r:SetWidth(d.lado); r:SetPoint('TOPRIGHT', tr, 'BOTTOMRIGHT'); r:SetPoint('BOTTOMRIGHT', br, 'TOPRIGHT')
    return { tl, tr, bl, br, t, b, l, r }
end

-- ventana: como en H.Borde9. Devuelve el marco y las piezas de arriba (izquierda, derecha y centro)
local function Borde(f, disposicion, nivel, ventana)
    local b = CreateFrame('Frame', nil, f)
    b:SetAllPoints()
    b:SetFrameLevel((f:GetFrameLevel() or 1) + (nivel or 0))
    local p = H.Borde9(b, NOMBRES[disposicion] or disposicion, ventana)
    return b, p[1], p[2], p[5]
end

-- Ventana principal. Con conRetrato devuelve la textura del retrato redondo (o nil)
function H.Material(f, conRetrato)
    local m = materiales[f]
    if not m then m = {}; materiales[f] = m end
    for _, k in ipairs({ 'dorado', 'fondo', 'titulo', 'borde', 'techoI', 'techoD', 'techo', 'retrato' }) do
        if m[k] then m[k]:Hide() end
    end
    local piel = Piel()
    if piel ~= 'dorado' then
        f:SetBackdrop(nil)
        if not m.fondo then
            m.fondo = f:CreateTexture(nil, 'BACKGROUND')
            m.fondo:SetTexture(ROCA)
            Mosaico(m.fondo)
            -- Sin retrato, la línea de metal izquierda cae 5 puntos dentro del marco (con
            -- retrato, 1): el fondo empieza tapado por ella y no sobresale
            m.fondo:SetPoint('TOPLEFT', conRetrato and 2 or 6, -21)
            m.fondo:SetPoint('BOTTOMRIGHT', -2, 2)
            -- La franja oscura del título ya viene dibujada en el borde de metal.
            -- El borde de metal va por encima del contenido, como en las ventanas del juego
            m.borde, m.techoI, m.techoD, m.techo = Borde(f, conRetrato and 'PortraitFrameTemplate' or 'ButtonFrameTemplateNoPortrait', 8, f)
            if conRetrato then
                m.retrato = m.borde:CreateTexture(nil, 'ARTWORK')
                m.retrato:SetWidth(61)
                m.retrato:SetHeight(61)
                m.retrato:SetPoint('TOPLEFT', -6, 8)
            end
        end
        for _, k in ipairs({ 'fondo', 'titulo', 'borde', 'techoI', 'techoD', 'techo', 'retrato' }) do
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

-- Marco fino para ventanas pequeñas (botín, tiradas): fondo oscuro y el borde
-- delgado de los recuadros de Retail, detrás del contenido y sin franja de título,
-- así no tapa iconos ni textos. En la piel dorada, el borde dorado de siempre.
local finos = {}
function H.MaterialFino(f)
    local m = finos[f]
    if not m then m = {}; finos[f] = m end
    if Piel() ~= 'dorado' then
        f:SetBackdrop(nil)
        if not m.fondo then
            m.fondo = f:CreateTexture(nil, 'BACKGROUND')
            m.fondo:SetTexture(ROCA)
            Mosaico(m.fondo)
            m.fondo:SetVertexColor(0.55, 0.55, 0.55, 1)
            m.fondo:SetAllPoints()
            m.borde = H.Borde9(f, 'interior')
        end
        m.fondo:Show()
        for _, t in ipairs(m.borde) do t:Show() end
        return
    end
    if m.fondo then
        m.fondo:Hide()
        for _, t in ipairs(m.borde) do t:Hide() end
    end
    f:SetBackdrop(MARCO)
    f:SetBackdropColor(0.03, 0.03, 0.035, 1)
    f:SetBackdropBorderColor(0.75, 0.75, 0.75, 1)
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
    -- Negro: mármol con el borde hundido de Retail
    if Piel() ~= 'dorado' then
        f:SetBackdrop(not negros[f] and FONDO_MARMOL or nil)
        if negros[f] and not p.negro then
            p.negro = f:CreateTexture(nil, 'BACKGROUND')
            p.negro:SetTexture(0, 0, 0, 1)
            p.negro:SetAllPoints()
        end
        if not p.borde then p.borde = Borde(f, 'InsetFrameTemplate', 0) end
        if p.negro then p.negro:Show() end
        p.borde:Show()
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

-- Pergamino de piedra oscura (de DialogUI-WotLK, MIT) dentro de un panel: el mismo color
-- que las hojas del libro de hechizos. Se pone encima del fondo del panel.
local PIEDRA = 'Interface\\AddOns\\RetailUI\\Textures\\LibroPiedra\\Pergamino'
function H.Piedra(f)
    local t = f:CreateTexture(nil, 'BACKGROUND', nil, 2)
    t:SetTexture(PIEDRA)
    -- Sin el borde rasgado de la textura: solo la piedra de dentro
    t:SetTexCoord(0.03, 0.97, 0.03, 0.97)
    t:SetPoint('TOPLEFT', 4, -4)
    t:SetPoint('BOTTOMRIGHT', -4, 4)
    return t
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

-- La x de los buscadores (como en Retail): sale solo si hay algo escrito y, al pulsarla,
-- borra, quita el foco y vuelve el texto gris de ayuda. Llamar después de los SetScript del
-- cuadro. op (todo opcional):
--   pista: el texto gris que reaparece          izquierda: margen que ya tenía el texto
--   margen: separación del borde derecho        tapa: dibujo del final que la x sustituye
function H.Borrador(caja, op)
    op = op or {}
    local margen = op.margen or 3
    local x = CreateFrame('Button', nil, caja)
    x:SetWidth(14)
    x:SetHeight(14)
    x:SetPoint('RIGHT', -margen, 0)
    x:SetNormalTexture('Interface\\FriendsFrame\\ClearBroadcastIcon')
    x:SetHighlightTexture('Interface\\FriendsFrame\\ClearBroadcastIcon', 'ADD')
    local function Ver()
        local hay = (caja:GetText() or '') ~= ''
        if hay then x:Show() else x:Hide() end
        if op.tapa then
            if hay then op.tapa:Hide() else op.tapa:Show() end
        end
    end
    x:SetScript('OnClick', function()
        PlaySound('igMainMenuOptionCheckBoxOn')
        caja:SetText('')
        caja:ClearFocus()
        if op.pista then op.pista:Show() end
        Ver()
    end)
    caja:HookScript('OnTextChanged', Ver)
    -- Lo escrito no llega a meterse debajo de la x
    caja:SetTextInsets(op.izquierda or 0, margen + 15, 0, 0)
    caja.borrar = x
    Ver()
    return x
end
