-- Correo (bandeja de entrada, enviar y la carta abierta) con el aspecto de Retail: marco de metal con el
-- retrato, el pergamino de la bandeja, casillas con el color de la calidad y botones rojos.
-- Son las ventanas del juego vestidas: leer, responder, enviar, adjuntar, borrar y devolver siguen siendo
-- los suyos, con sus avisos (enviar dinero, pagar un contra reembolso, borrar algo con objetos).
-- El botón de abrir todos va aparte, en CorreoAbrir.lua.
-- Se puede quitar este archivo (y el de abrir todos): vuelve la ventana clásica.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas

local C = {}
DF.Correo = C

local PERGAMINO = 'Interface\\AddOns\\RetailUI\\Textures\\Correo\\Pergamino'
local MARMOL = 'Interface\\AddOns\\RetailUI\\Bandas\\Media\\FrameGeneral\\UI-Background-Marble'
local ANCHO, ALTO = 338, 424       -- como en Retail
local HUECO_CARTA = 46             -- separación entre el correo y la carta abierta
local RENGLONES = 7
local POR_FILA = 7                 -- adjuntos por fila

local espacio
local vestida = false
local retrato, retratoCarta, titulo, pergamino, marmol, dentro

function C.Ajustes()
    if not espacio and DF.db then
        espacio = DF.db:RegisterNamespace('Correo', { profile = { activado = true, abrirTodo = true } })
    end
    return espacio and espacio.profile
end

function C.Activo(campo)
    local a = C.Ajustes()
    return a and a.activado and (not campo or a[campo]) and true or false
end
function C.Vestida() return vestida end

-- ElvUI ya viste esta ventana (si no se le quitó en sus opciones): no se encima otro aspecto
local function VistePorElvUI()
    local E = _G.ElvUI and _G.ElvUI[1]
    local p = E and E.private and E.private.skins and E.private.skins.blizzard
    return p and p.enable and p.mail and true or false
end

-----------------------------------
-- Piezas

local function Mover(f, ...)
    f:ClearAllPoints()
    f:SetPoint(...)
end

local function Transparentes(...)
    for i = 1, select('#', ...) do
        local t = _G[(select(i, ...))]
        if t then t:SetAlpha(0) end
    end
end

-- El recuadro hundido de Retail, y el mármol de dentro
local function Recuadro(f, arriba, abajo)
    local m = f:CreateTexture(nil, 'BORDER')
    m:SetTexture(MARMOL)
    if m.SetHorizTile then m:SetHorizTile(true) end
    if m.SetVertTile then m:SetVertTile(true) end
    local d = CreateFrame('Frame', nil, f)
    d:SetFrameLevel(f:GetFrameLevel() + 1)
    d:SetPoint('TOPLEFT', 4, arriba)
    d:SetPoint('BOTTOMRIGHT', -6, abajo)
    m:SetAllPoints(d)
    H.Borde9(d, 'interior')
    return d, m
end

-- Marco de metal, título y X por encima de él
local function VestirMarco(f, cerrar, texto)
    f:SetWidth(ANCHO); f:SetHeight(ALTO)
    f:SetHitRectInsets(0, 0, 0, 0)
    local r = H.Material(f, true)
    local arriba = CreateFrame('Frame', nil, f)
    arriba:SetAllPoints()
    arriba:SetFrameLevel(f:GetFrameLevel() + 12)
    local t = arriba:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    t:SetPoint('TOPLEFT', 58, -6)
    t:SetPoint('TOPRIGHT', -24, -6) -- como en Retail; estos títulos son cortos y no llegan al candado
    t:SetHeight(12)
    t:SetText(texto)
    Mover(cerrar, 'TOPRIGHT', f, 'TOPRIGHT', 4, 4)
    cerrar:SetFrameLevel(f:GetFrameLevel() + 13)
    return r, t
end

function C.BotonRojo(b)
    if DF.Buscador and DF.Buscador.VestirRojo then DF.Buscador.VestirRojo(b) end
end

-- Brillo del color de la calidad, como en la mochila
local function PintarCalidad(b, calidad, apagado)
    local t = b.dfCalidad
    if not t then
        t = b:CreateTexture(nil, 'OVERLAY')
        t:SetTexture('Interface\\Buttons\\UI-ActionButton-Border')
        t:SetBlendMode('ADD')
        t:SetWidth(66); t:SetHeight(66)
        t:SetPoint('CENTER')
        b.dfCalidad = t
    end
    local c = calidad and calidad > 1 and H.ColorCalidad(calidad)
    if c then
        t:SetVertexColor(c.r, c.g, c.b)
        t:SetAlpha(apagado and 0.25 or 0.6)
        t:Show()
    else
        t:Hide()
    end
end

-- Fuera el riel clásico de la barra de desplazamiento, y detrás el nuestro
local function VestirDesplazar(s)
    for _, r in ipairs({ s:GetRegions() }) do
        local ruta = r.GetTexture and r:GetTexture()
        if type(ruta) == 'string' and ruta:lower():find('ui-character-scrollbar', 1, true) then r:SetAlpha(0) end
    end
    H.FondoBarra(s)
end

-- Las pestañas del juego con el dibujo de las nuestras (el de la guía de aventuras)
local function VestirPestana(p, i)
    local n = p:GetName()
    if i == 1 then
        Mover(p, 'TOPLEFT', MailFrame, 'BOTTOMLEFT', 14, 2)
    else
        Mover(p, 'TOPLEFT', MailFrameTab1, 'TOPRIGHT', -16, 0)
    end
    if not (DF.Guia and DF.Guia.PintarPestana) then return end
    for _, k in ipairs({ 'Left', 'Middle', 'Right' }) do Transparentes(n .. k, n .. k .. 'Disabled') end
    local luz = p:GetHighlightTexture()
    if luz then luz:SetTexture(nil) end
    p:SetFrameLevel(math.max(1, MailFrame:GetFrameLevel() - 1))
    local suyo = p:GetFontString()
    if suyo then suyo:SetAlpha(0) end
    p.texto = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    p.texto:SetText(p:GetText())
    p.i = p:CreateTexture(nil, 'BACKGROUND'); p.i:SetPoint('BOTTOMLEFT'); p.i:SetWidth(35)
    p.d = p:CreateTexture(nil, 'BACKGROUND'); p.d:SetPoint('BOTTOMRIGHT'); p.d:SetWidth(37)
    p.c = p:CreateTexture(nil, 'BACKGROUND')
    p.c:SetPoint('BOTTOMLEFT', p.i, 'BOTTOMRIGHT'); p.c:SetPoint('BOTTOMRIGHT', p.d, 'BOTTOMLEFT')
    -- El juego le cambia el ancho cada vez que sale
    local function Ancho() p:SetWidth(math.max(90, math.floor((p.texto:GetStringWidth() or 60) + 40))) end
    p:HookScript('OnShow', Ancho)
    Ancho()
end

-----------------------------------
-- Vestir las ventanas (una vez)

local function VestirBandeja()
    InboxFrame:SetWidth(ANCHO); InboxFrame:SetHeight(ALTO)
    InboxTitleText:SetAlpha(0)
    Mover(InboxTooMuchMail, 'TOP', InboxFrame, 'TOP', 0, -25)
    Mover(MailItem1, 'TOPLEFT', InboxFrame, 'TOPLEFT', 13, -70)
    Mover(InboxPrevPageButton, 'BOTTOMLEFT', InboxFrame, 'BOTTOMLEFT', 14, 10)
    Mover(InboxNextPageButton, 'BOTTOMRIGHT', InboxFrame, 'BOTTOMRIGHT', -14, 10)
end

local function VestirEnviar()
    local f = SendMailFrame
    f:SetWidth(ANCHO); f:SetHeight(ALTO)
    SendMailTitleText:SetAlpha(0)
    Mover(SendMailHorizontalBarLeft, 'TOPLEFT', f, 'TOPLEFT', 2, -337)
    Mover(SendMailScrollFrame, 'TOPLEFT', f, 'TOPLEFT', 8, -83)
    VestirDesplazar(SendMailScrollFrame)
    -- Como Retail en español: 10 a la derecha, para que el retrato no tape «Para:», y el asunto más corto
    Mover(SendMailNameEditBox, 'TOPLEFT', f, 'TOPLEFT', 100, -32)
    SendMailSubjectEditBox:SetWidth(210)
    SendMailSubjectEditBoxMiddle:SetWidth(211)
    Mover(SendMailCostMoneyFrame, 'TOPRIGHT', f, 'TOPRIGHT', -4, -34)
    Mover(SendMailMoneyButton, 'BOTTOMLEFT', f, 'BOTTOMLEFT', 15, 37)
    Mover(SendMailSendMoneyButton, 'TOPLEFT', SendMailMoney, 'TOPRIGHT', 20, 12)
    Mover(SendMailMoneyFrame, 'BOTTOMRIGHT', f, 'BOTTOMLEFT', 175, 8)
    Mover(SendMailCancelButton, 'BOTTOMRIGHT', f, 'BOTTOMRIGHT', -7, 4)
    C.BotonRojo(SendMailCancelButton)
    C.BotonRojo(SendMailMailButton)
    -- El dinero que tienes, en su recuadro negro
    local d = CreateFrame('Frame', nil, f)
    d:SetFrameLevel(f:GetFrameLevel())
    d:SetPoint('BOTTOMLEFT', 4, 4)
    d:SetPoint('TOPRIGHT', f, 'BOTTOMLEFT', 170, 27)
    local negro = d:CreateTexture(nil, 'BACKGROUND')
    negro:SetTexture(0, 0, 0, 0.8)
    negro:SetAllPoints()
    H.Borde9(d, 'interior')
end

local function VestirCarta()
    local f = OpenMailFrame
    Transparentes('OpenMailFrameIcon', 'OpenMailFrameTopLeft', 'OpenMailFrameTopRight', 'OpenMailFrameBotLeft',
        'OpenMailFrameBotRight', 'OpenMailTitleText')
    retratoCarta = VestirMarco(f, OpenMailCloseButton, OPENMAIL)
    Recuadro(f, -80, 26)
    Mover(f, 'TOPLEFT', MailFrame, 'TOPRIGHT', HUECO_CARTA, 0)
    Mover(OpenMailSenderLabel, 'TOPRIGHT', f, 'TOPLEFT', 105, -33)
    Mover(OpenMailSubjectLabel, 'TOPRIGHT', f, 'TOPLEFT', 105, -55)
    OpenMailSubject:SetWidth(216); OpenMailSubject:SetHeight(22)
    Mover(OpenMailReportSpamButton, 'TOPRIGHT', f, 'TOPRIGHT', -12, -32)
    Mover(OpenMailScrollFrame, 'TOPLEFT', f, 'TOPLEFT', 8, -84)
    VestirDesplazar(OpenMailScrollFrame)
    Mover(OpenMailCancelButton, 'BOTTOMRIGHT', f, 'BOTTOMRIGHT', -6, 4)
    for _, b in ipairs({ OpenMailReportSpamButton, OpenMailCancelButton, OpenMailDeleteButton, OpenMailReplyButton }) do
        C.BotonRojo(b)
    end
end

local function Vestir()
    local f = MailFrame
    -- Fuera el arte clásico (el juego le cambia el dibujo al pasar de pestaña: solo se hace transparente)
    for _, r in ipairs({ f:GetRegions() }) do
        if r:GetObjectType() == 'Texture' then r:SetAlpha(0) end
    end
    retrato, titulo = VestirMarco(f, InboxCloseButton, INBOX)
    if retrato then SetPortraitToTexture(retrato, 'Interface\\MailFrame\\Mail-Icon') end
    dentro, marmol = Recuadro(f, -58, 4)
    pergamino = f:CreateTexture(nil, 'ARTWORK')
    pergamino:SetTexture(PERGAMINO)
    pergamino:SetWidth(512); pergamino:SetHeight(512)
    pergamino:SetPoint('TOPLEFT', 7, -62)
    VestirBandeja()
    VestirEnviar()
    VestirCarta()
    for i = 1, 2 do VestirPestana(_G['MailFrameTab' .. i], i) end
    vestida = true
end

-----------------------------------
-- Después de que el juego pinta

-- Cambio de pestaña: título, pergamino y recuadro
function C.PintarPestanas()
    if not vestida then return end
    local bandeja = (MailFrame.selectedTab or 1) == 1
    titulo:SetText(bandeja and INBOX or SENDMAIL)
    if bandeja then pergamino:Show() else pergamino:Hide() end
    dentro:ClearAllPoints()
    dentro:SetPoint('TOPLEFT', 4, bandeja and -58 or -80)
    dentro:SetPoint('BOTTOMRIGHT', -6, bandeja and 4 or 26)
    for i = 1, 2 do
        local p = _G['MailFrameTab' .. i]
        if p.texto then DF.Guia.PintarPestana(p, (MailFrame.selectedTab or 1) == i) end
    end
end

-- La calidad del primer objeto de una carta
local function PrimeraCalidad(carta)
    for i = 1, ATTACHMENTS_MAX_RECEIVE do
        local nombre, _, _, calidad = GetInboxItem(carta, i)
        if nombre then return calidad end
    end
end

function C.PintarBandeja()
    if not vestida then return end
    for i = 1, RENGLONES do
        local b = _G['MailItem' .. i .. 'Button']
        if b:IsShown() and b.index then
            local _, _, _, _, _, _, _, cuantos, leida, _, _, _, gm = GetInboxHeaderInfo(b.index)
            PintarCalidad(b, cuantos and not gm and PrimeraCalidad(b.index) or nil, leida)
        end
    end
end

-- Los adjuntos y la hoja con las medidas de Retail (las cuentas son las suyas)
function C.PintarEnviar()
    if not vestida then return end
    local filas = SendMailFrame.maxRowsShown
    filas = filas and filas > 0 and filas or 1
    local lado = SendMailAttachment1:GetWidth() + 2
    local util = ANCHO - 14
    local hueco = math.floor((util - lado * POR_FILA) / (POR_FILA - 1))
    local sobra = math.floor((util - lado * POR_FILA - hueco * (POR_FILA - 1)) / 2)
    local alto = 12 + 5 * (filas - 1) + lado * filas
    local hoja = 249 - alto
    SendMailScrollFrame:SetHeight(hoja)
    SendMailScrollChildFrame:SetHeight(hoja)
    SendMailHorizontalBarLeft2:SetPoint('TOPLEFT', 'SendMailFrame', 'BOTTOMLEFT', 2, 96 + alto)
    for _, t in ipairs({ SendStationeryBackgroundLeft, SendStationeryBackgroundRight }) do
        t:SetHeight(hoja)
        t:SetTexCoord(0, 1, 0, hoja / 256)
    end
    for i = 1, ATTACHMENTS_MAX_SEND do
        local b = _G['SendMailAttachment' .. i]
        local columna, fila = (i - 1) % POR_FILA, math.floor((i - 1) / POR_FILA)
        b:SetPoint('TOPLEFT', 'SendMailFrame', 'BOTTOMLEFT', 14 + sobra + (lado + hueco - 2) * columna,
            88 + lado + (lado + 5) * (filas - 1 - fila))
        local nombre, _, _, calidad = GetSendMailItem(i)
        PintarCalidad(b, nombre and calidad or nil)
    end
end

function C.PintarCarta()
    local id = InboxFrame.openMailID
    if not vestida or not id or id == 0 then return end
    local f = OpenMailFrame
    local _, sello = GetInboxHeaderInfo(id)
    if retratoCarta and sello then SetPortraitToTexture(retratoCarta, sello) end
    OpenMailSender:SetWidth(OpenMailReportSpamButton:IsShown() and 100 or 216)

    local posiciones = f.activeAttachmentRowPositions or {}
    local filas = #posiciones
    local lado = OpenMailAttachmentButton1:GetWidth() + 2
    local util = ANCHO - 14 - 47
    local hueco = math.floor((util - lado * POR_FILA) / (POR_FILA - 1))
    local sobra = math.floor((util - lado * POR_FILA - hueco * (POR_FILA - 1)) / 2)
    local x0, y0 = 14 + sobra, 31
    local texto = OpenMailAttachmentText
    local alto = 9 + texto:GetHeight() + lado * filas + 3 * (filas - 1)
    local hoja = 305 - alto
    if hoja > 256 then hoja = 256; alto = 305 - hoja end
    OpenMailScrollFrame:SetHeight(hoja)
    OpenMailScrollChildFrame:SetHeight(hoja)
    OpenMailHorizontalBarLeft:SetPoint('TOPLEFT', 'OpenMailFrame', 'BOTTOMLEFT', 2, 39 + alto)
    for _, t in ipairs({ OpenStationeryBackgroundLeft, OpenStationeryBackgroundRight }) do
        t:SetHeight(hoja)
        t:SetTexCoord(0, 1, 0, hoja / 256)
    end
    if (f.itemButtonCount or 0) > 0 then
        texto:SetPoint('TOPLEFT', 'OpenMailFrame', 'BOTTOMLEFT', x0,
            y0 + lado * filas + 3 * (filas - 1) + 3 + texto:GetHeight())
    else
        texto:SetPoint('TOPLEFT', 'OpenMailFrame', 'BOTTOMLEFT', 14 + (util - texto:GetWidth()) / 2,
            y0 + (alto + texto:GetHeight()) / 2)
    end
    -- Cada fila va centrada: el juego dice en qué columna empieza y en cuál acaba
    local fila = 1
    local columna = filas > 0 and posiciones[1].cursorxstart
    for _, b in ipairs(filas > 0 and f.activeAttachmentButtons or {}) do
        b:SetPoint('TOPLEFT', 'OpenMailFrame', 'BOTTOMLEFT', x0 + (lado + hueco + 6) * columna,
            y0 + lado + (lado + 3) * (filas - fila))
        if b ~= OpenMailLetterButton and b ~= OpenMailMoneyButton then
            local nombre, _, _, calidad = GetInboxItem(id, b:GetID())
            PintarCalidad(b, nombre and calidad or nil)
        end
        columna = columna + 1
        if columna > posiciones[fila].cursorxend then
            fila = fila + 1
            if fila > filas then break end
            columna = posiciones[fila].cursorxstart
        end
    end
end

-----------------------------------
-- Opciones (/df)

function C.Cambiar(campo, valor)
    local a = C.Ajustes()
    if not a then return end
    a[campo] = valor and true or false
    if DF.CorreoAbrir then DF.CorreoAbrir.Actualizar() end
    -- La ventana se viste al entrar; el botón de abrir todos cambia en el momento
    if campo == 'activado' then StaticPopup_Show('RETAILUI_RECARGAR') end
end

local espera = CreateFrame('Frame')
C.Espera = espera
espera:RegisterEvent('PLAYER_LOGIN')
espera:SetScript('OnEvent', function(self)
    self:UnregisterAllEvents()
    if not (MailFrame and C.Activo()) then return end
    if not VistePorElvUI() then
        Vestir()
        hooksecurefunc('MailFrameTab_OnClick', C.PintarPestanas)
        hooksecurefunc('InboxFrame_Update', C.PintarBandeja)
        hooksecurefunc('SendMailFrame_Update', C.PintarEnviar)
        hooksecurefunc('OpenMail_Update', C.PintarCarta)
        C.PintarPestanas()
    end
    if DF.CorreoAbrir then DF.CorreoAbrir.Actualizar() end
end)
