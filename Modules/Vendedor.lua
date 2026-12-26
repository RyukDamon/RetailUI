-- Ventana del vendedor (MerchantFrame) con el aspecto de Retail: marco de metal con el retrato, casillas
-- y placas oscuras, la franja de reparar y recomprar, y la rueda del ratón para pasar de página.
-- Es la ventana del juego vestida: comprar, comprar cantidad (Mayús+clic), recomprar, reparar y los
-- precios en monedas u objetos siguen siendo los suyos.
-- La venta de chatarra va aparte, en VendedorChatarra.lua.
-- Se puede quitar este archivo (y el de la chatarra): vuelve la ventana clásica.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas

local V = {}
DF.Vendedor = V

local ARTE = 'Interface\\AddOns\\RetailUI\\Textures\\Vendedor\\'
local MARMOL = 'Interface\\AddOns\\RetailUI\\Bandas\\Media\\FrameGeneral\\UI-Background-Marble'
local ANCHO, ALTO = 336, 444   -- como en Retail
local CASILLAS = 12            -- 10 por página, y 12 al recomprar
-- Trozos de Piezas.blp: izquierda, derecha, arriba, abajo
local PIEZA = {
    chatarra = { 0.001953, 0.142578, 0.250000, 0.531250 },
    reparar  = { 0.146484, 0.287109, 0.250000, 0.531250 },
    todo     = { 0.001953, 0.142578, 0.539062, 0.820312 },
    banco    = { 0.146484, 0.287109, 0.539062, 0.820312 },
    franja   = { 0.001953, 0.650391, 0.003906, 0.242188 },
}
-- Dónde va cada botón de la franja (borde izquierdo), según cuántos haya
local SITIOS = { { 152 }, { 60, 104 }, { 38, 82, 126 }, { 15, 60, 105, 150 } }

local PREDETERMINADO = { activado = true, aspecto = true, rueda = true, chatarra = true }
local espacio
local vestida = false
local retrato, franja, flecha

local function Espacio()
    -- marcas: lo que cada personaje marcó a mano (VendedorChatarra.lua)
    if not espacio and DF.db then
        espacio = DF.db:RegisterNamespace('Vendedor', { profile = PREDETERMINADO, char = { marcas = {} } })
    end
    return espacio
end

function V.Ajustes() local e = Espacio(); return e and e.profile end
function V.Marcas() local e = Espacio(); return e and e.char.marcas or {} end
function V.Activo(campo)
    local a = V.Ajustes()
    return a and a.activado and (not campo or a[campo]) and true or false
end
function V.Vestida() return vestida end

function V.Pieza(t, nombre)
    local p = PIEZA[nombre]
    t:SetTexture(ARTE .. 'Piezas')
    t:SetTexCoord(p[1], p[2], p[3], p[4])
end

-- ElvUI ya viste esta ventana (si no se le quitó en sus opciones): no se encima otro aspecto
local function VistePorElvUI()
    local E = _G.ElvUI and _G.ElvUI[1]
    local p = E and E.private and E.private.skins and E.private.skins.blizzard
    return p and p.enable and p.merchant and true or false
end

-----------------------------------
-- Rueda del ratón

function V.Pagina(sentido)
    if not V.Activo('rueda') or MerchantFrame.selectedTab ~= 1 then return end
    local b = sentido > 0 and MerchantPrevPageButton or MerchantNextPageButton
    local estado = b:IsEnabled()
    if not b:IsShown() or not estado or estado == 0 then return end
    if sentido > 0 then MerchantPrevPageButton_OnClick() else MerchantNextPageButton_OnClick() end
end

local function PonerRueda()
    if MerchantFrame:GetScript('OnMouseWheel') then return end -- ya la maneja otro addon
    MerchantFrame:EnableMouseWheel(true)
    MerchantFrame:SetScript('OnMouseWheel', function(_, sentido) V.Pagina(sentido) end)
end

-----------------------------------
-- Vestir la ventana (una vez)

-- Fuera el arte clásico: el de la ventana, la franja de abajo y el de recomprar
local function QuitarClasico(f)
    for _, r in ipairs({ f:GetRegions() }) do
        local ruta = r.GetTexture and r:GetTexture()
        if type(ruta) == 'string' and ruta:lower():find('merchantframe', 1, true) then r:SetTexture(nil) end
    end
    MerchantFramePortrait:Hide()
    MerchantRepairText:SetAlpha(0)
end

local function VestirCasilla(nombre, placa)
    local b = _G[nombre .. 'ItemButton']
    _G[nombre .. 'SlotTexture']:SetTexture(ARTE .. 'Ranura')
    _G[nombre .. 'ItemButtonNormalTexture']:SetTexture(ARTE .. 'Aro')
    if placa then
        _G[nombre .. 'NameFrame']:SetTexture(ARTE .. 'Etiqueta')
    else
        _G[nombre .. 'NameFrame']:SetAlpha(0)
    end
    -- Brillo del color de la calidad, como en la mochila
    local t = b:CreateTexture(nil, 'OVERLAY')
    t:SetTexture('Interface\\Buttons\\UI-ActionButton-Border')
    t:SetBlendMode('ADD')
    t:SetWidth(66); t:SetHeight(66)
    t:SetPoint('CENTER')
    t:SetAlpha(0.6)
    t:Hide()
    b.dfCalidad = t
end

-- Casilla de un botón de la franja: el hueco detrás y el icono de Retail
function V.VestirBoton(b, icono, pieza)
    local hueco = b:CreateTexture(nil, 'BACKGROUND')
    hueco:SetTexture(ARTE .. 'Ranura')
    hueco:SetWidth(64); hueco:SetHeight(64)
    hueco:SetPoint('TOPLEFT', -13, 14)
    V.Pieza(icono, pieza)
    icono:ClearAllPoints()
    icono:SetAllPoints(b)
end

local function IconoReparar()
    for _, r in ipairs({ MerchantRepairItemButton:GetRegions() }) do
        local ruta = r.GetTexture and r:GetTexture()
        if type(ruta) == 'string' and ruta:lower():find('repairicons', 1, true) then return r end
    end
end

local function VestirPagina(b, pre, x)
    b:ClearAllPoints()
    b:SetPoint('CENTER', MerchantFrame, 'BOTTOMLEFT', x, 96)
    for _, r in ipairs({ b:GetRegions() }) do
        local ruta = r.GetTexture and r:GetTexture()
        if type(ruta) == 'string' and ruta:lower():find('pagebutton', 1, true) then r:SetTexture(ARTE .. 'PaginaFondo') end
    end
    b:SetNormalTexture(ARTE .. pre .. 'Normal')
    b:SetPushedTexture(ARTE .. pre .. 'Pulsado')
    b:SetDisabledTexture(ARTE .. pre .. 'Apagado')
end

-- Las pestañas del juego con el dibujo de las nuestras (el de la guía de aventuras)
local function VestirPestana(p, i)
    local n = p:GetName()
    p:ClearAllPoints()
    if i == 1 then
        p:SetPoint('TOPLEFT', MerchantFrame, 'BOTTOMLEFT', 19, 2)
    else
        p:SetPoint('TOPLEFT', MerchantFrameTab1, 'TOPRIGHT', -16, 0)
    end
    if not (DF.Guia and DF.Guia.PintarPestana) then return end
    for _, k in ipairs({ 'Left', 'Middle', 'Right' }) do
        _G[n .. k]:SetTexture(nil)
        _G[n .. k .. 'Disabled']:SetTexture(nil)
    end
    local luz = p:GetHighlightTexture()
    if luz then luz:SetTexture(nil) end
    p:SetFrameLevel(math.max(1, MerchantFrame:GetFrameLevel() - 1))
    local suyo = p:GetFontString()
    if suyo then suyo:SetAlpha(0) end
    p.texto = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    p.texto:SetText(p:GetText())
    p.i = p:CreateTexture(nil, 'BACKGROUND'); p.i:SetPoint('BOTTOMLEFT'); p.i:SetWidth(35)
    p.d = p:CreateTexture(nil, 'BACKGROUND'); p.d:SetPoint('BOTTOMRIGHT'); p.d:SetWidth(37)
    p.c = p:CreateTexture(nil, 'BACKGROUND')
    p.c:SetPoint('BOTTOMLEFT', p.i, 'BOTTOMRIGHT'); p.c:SetPoint('BOTTOMRIGHT', p.d, 'BOTTOMLEFT')
    -- El juego le cambia el ancho cada vez que sale
    local function Ancho() p:SetWidth(100) end
    p:HookScript('OnShow', Ancho)
    Ancho()
end

local function Vestir()
    local f = MerchantFrame
    f:SetWidth(ANCHO); f:SetHeight(ALTO)
    f:SetHitRectInsets(0, 0, 0, 0)
    QuitarClasico(f)
    retrato = H.Material(f, true)

    -- Fondo de los objetos, con su borde hundido
    local fondo = f:CreateTexture(nil, 'BORDER')
    fondo:SetTexture(MARMOL)
    if fondo.SetHorizTile then fondo:SetHorizTile(true) end
    if fondo.SetVertTile then fondo:SetVertTile(true) end
    fondo:SetPoint('TOPLEFT', 4, -60)
    fondo:SetPoint('BOTTOMRIGHT', -6, 26)
    local dentro = CreateFrame('Frame', nil, f)
    dentro:SetAllPoints(fondo)
    dentro:SetFrameLevel(f:GetFrameLevel())
    for _, t in ipairs(H.Borde9(dentro, 'interior')) do t:SetDrawLayer('ARTWORK') end
    franja = f:CreateTexture(nil, 'OVERLAY')
    V.Pieza(franja, 'franja')
    franja:SetWidth(334); franja:SetHeight(61)
    franja:SetPoint('BOTTOMLEFT', 1, 26)

    -- Recuadro del dinero
    local caja = f:CreateTexture(nil, 'BORDER')
    caja:SetTexture(0, 0, 0, 0.8)
    caja:SetPoint('TOPLEFT', f, 'BOTTOMRIGHT', -171, 26)
    caja:SetPoint('BOTTOMRIGHT', -6, 5)
    local bolsa = CreateFrame('Frame', nil, f)
    bolsa:SetAllPoints(caja)
    bolsa:SetFrameLevel(f:GetFrameLevel())
    for _, t in ipairs(H.Borde9(bolsa, 'interior')) do t:SetDrawLayer('ARTWORK') end

    -- Título y X, por encima del borde de metal
    local arriba = CreateFrame('Frame', nil, f)
    arriba:SetAllPoints()
    arriba:SetFrameLevel(f:GetFrameLevel() + 12)
    MerchantNameText:SetParent(arriba)
    MerchantNameText:ClearAllPoints()
    MerchantNameText:SetPoint('TOPLEFT', 58, -6)
    MerchantNameText:SetPoint('TOPRIGHT', -52, -6)
    MerchantNameText:SetHeight(12)
    MerchantFrameCloseButton:ClearAllPoints()
    MerchantFrameCloseButton:SetPoint('TOPRIGHT', 4, 4)
    MerchantFrameCloseButton:SetFrameLevel(f:GetFrameLevel() + 13)

    for i = 1, CASILLAS do VestirCasilla('MerchantItem' .. i, true) end
    MerchantItem1:ClearAllPoints()
    MerchantItem1:SetPoint('TOPLEFT', 11, -69)
    VestirCasilla('MerchantBuyBackItem', false)
    MerchantBuyBackItem:ClearAllPoints()
    MerchantBuyBackItem:SetPoint('BOTTOMLEFT', 204, 33)
    MerchantBuyBackItemName:SetWidth(76)
    flecha = MerchantBuyBackItemItemButton:CreateTexture(nil, 'ARTWORK')
    flecha:SetTexture(ARTE .. 'Deshacer')
    flecha:SetWidth(20); flecha:SetHeight(20)
    flecha:SetPoint('CENTER', 0, -1)

    V.VestirBoton(MerchantRepairAllButton, MerchantRepairAllIcon, 'todo')
    V.VestirBoton(MerchantGuildBankRepairButton, MerchantGuildBankRepairButtonIcon, 'banco')
    local uno = IconoReparar()
    if uno then V.VestirBoton(MerchantRepairItemButton, uno, 'reparar') end

    MerchantPageText:ClearAllPoints()
    MerchantPageText:SetPoint('BOTTOM', 0, 86)
    MerchantPageText:SetDrawLayer('OVERLAY')
    VestirPagina(MerchantPrevPageButton, 'Ant', 25)
    VestirPagina(MerchantNextPageButton, 'Sig', 310)
    MerchantMoneyFrame:ClearAllPoints()
    MerchantMoneyFrame:SetPoint('BOTTOMRIGHT', -4, 9)
    for i = 1, 2 do VestirPestana(_G['MerchantFrameTab' .. i], i) end
    vestida = true
end

-----------------------------------
-- Después de que el juego pinta

-- Color y calidad salen del propio enlace: no hace falta que el objeto esté en la caché
local function PintarCasilla(nombre, enlace)
    local b, texto = _G[nombre .. 'ItemButton'], _G[nombre .. 'Name']
    local r, g, a = tostring(enlace or ''):match('|cff(%x%x)(%x%x)(%x%x)')
    if r then
        r, g, a = tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(a, 16) / 255
    else
        r, g, a = 1, 1, 1
    end
    texto:SetTextColor(r, g, a)
    -- Sin brillo lo gris y lo blanco
    if enlace and not (r == g and g == a) then
        b.dfCalidad:SetVertexColor(r, g, a)
        b.dfCalidad:Show()
    else
        b.dfCalidad:Hide()
    end
end

-- Los botones de la franja, repartidos: reparar uno, todo, con el banco y la chatarra
function V.ColocarBotones()
    if not vestida or MerchantFrame.selectedTab ~= 1 then return end
    local lista = {}
    for _, b in ipairs({ MerchantRepairItemButton, MerchantRepairAllButton, MerchantGuildBankRepairButton }) do
        if b:IsShown() then lista[#lista + 1] = b end
    end
    local suyo = DF.Chatarra and DF.Chatarra.BotonVisible()
    if suyo then lista[#lista + 1] = suyo end
    for i, b in ipairs(lista) do
        if b.SetScale then b:SetScale(1) end
        b:SetWidth(36); b:SetHeight(36)
        b:ClearAllPoints()
        b:SetPoint('BOTTOMLEFT', MerchantFrame, 'BOTTOMLEFT', SITIOS[#lista][i], 33)
    end
end

function V.Repintar()
    if not vestida then return end
    local comprar = MerchantFrame.selectedTab == 1
    if retrato then
        if comprar then
            SetPortraitTexture(retrato, 'NPC')
        else
            retrato:SetTexture('Interface\\MerchantFrame\\UI-BuyBack-Icon')
        end
    end
    if comprar then franja:Show() else franja:Hide() end
    local primero = comprar and (MerchantFrame.page - 1) * MERCHANT_ITEMS_PER_PAGE or 0
    local total = comprar and GetMerchantNumItems() or GetNumBuybackItems()
    for i = 1, comprar and MERCHANT_ITEMS_PER_PAGE or CASILLAS do
        local n = primero + i
        local enlace
        if n <= total then
            if comprar then enlace = GetMerchantItemLink(n) else enlace = GetBuybackItemLink(n) end
        end
        PintarCasilla('MerchantItem' .. i, enlace)
    end
    -- Recomprar lo último: la flecha solo si no hay nada
    local vendidos = GetNumBuybackItems()
    PintarCasilla('MerchantBuyBackItem', vendidos > 0 and GetBuybackItemLink(vendidos) or nil)
    if vendidos > 0 then flecha:Hide() else flecha:Show() end
    for i = 1, 2 do
        local p = _G['MerchantFrameTab' .. i]
        if p.texto then DF.Guia.PintarPestana(p, MerchantFrame.selectedTab == i) end
    end
    V.ColocarBotones()
end

-----------------------------------
-- Opciones (/df)

function V.Cambiar(campo, valor)
    local a = V.Ajustes()
    if not a then return end
    a[campo] = valor and true or false
    if DF.Chatarra then DF.Chatarra.Actualizar() end
    -- La ventana se viste al entrar; la rueda y la chatarra cambian en el momento
    if campo == 'activado' or campo == 'aspecto' then StaticPopup_Show('RETAILUI_RECARGAR') end
end

local function Iniciar()
    if not (MerchantFrame and V.Activo()) then return end
    PonerRueda()
    if V.Activo('aspecto') and not VistePorElvUI() then
        Vestir()
        hooksecurefunc('MerchantFrame_Update', V.Repintar)
        hooksecurefunc('MerchantFrame_UpdateRepairButtons', V.ColocarBotones)
    end
    if DF.Chatarra then DF.Chatarra.Iniciar() end
end

local espera = CreateFrame('Frame')
espera:RegisterEvent('PLAYER_LOGIN')
espera:SetScript('OnEvent', function(self)
    self:UnregisterAllEvents()
    Iniciar()
end)
V.Espera = espera
