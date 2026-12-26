-- Banco de hermandad en la ventana de Retail UI, con las casillas y el buscador de la mochila.
-- Dos vistas, en los botones de la derecha: una pestaña (14 x 7, como el juego) o todas las que puedes
-- ver juntas, con barra si no caben. Abajo, los permisos, el oro que puedes retirar y el total.
-- La ventana del juego no se carga mientras esta está activada; en /df se apaga y vuelve la clásica.
-- Los registros y la información van en BancoHermandadRegistro.lua, y cambiar el nombre y el icono de una
-- pestaña en BancoHermandadPestana.lua. Se puede quitar este archivo (y esos dos): vuelve la ventana clásica.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local B = { paginas = {} }
DF.BancoHermandad = B

local MAX_PESTANAS = MAX_GUILDBANK_TABS or 6
local RANURAS = 98
local COLUMNAS, FILAS = 14, 7          -- una pestaña, como en el juego
local ARRIBA, PIE, MARGEN = 56, 62, 10 -- los mismos que el banco
local ANCHO_BARRA = 20
local LADO, PASO_LADO = 32, 42         -- los botones de la derecha
local ESPERA = 0.3                     -- entre consultas de pestañas al servidor
local TODAS = 'Interface\\AddOns\\RetailUI\\Textures\\Bolsas\\Todas'
local AVISOS = { 'GUILDBANK_WITHDRAW', 'GUILDBANK_DEPOSIT', 'CONFIRM_BUY_GUILDBANK_TAB' }

local espacio, P, v
local modo = 'objetos'                 -- 'objetos' o la clave de una página
local casillas, lados = {}, {}
local desplazado = 0                   -- primera fila visible con todas las pestañas
local filtro = ''
local cola, consultadas = {}, {}       -- pestañas por pedir y ya pedidas desde que se abrió
local ligaduras = {}                   -- [enlace] = cómo se liga
local sucio, reintento, intentos, espera = false, 0, 0, 0
local reloj = CreateFrame('Frame')

function B.Ajustes()
    if not espacio and DF.db then
        espacio = DF.db:RegisterNamespace('BancoHermandad', { profile = {
            activado = true,
            todas = false,      -- la última vista usada
            columnasTodas = 28, -- columnas con todas las pestañas (menos si no caben)
        } })
    end
    return espacio and espacio.profile
end

function B.Activo()
    local a = B.Ajustes()
    return a and a.activado and true or false
end

-----------------------------------
-- Pestañas

local function Nombre(i)
    local n = GetGuildBankTabInfo(i)
    return n and n ~= '' and n or string.format(GUILDBANK_TAB_NUMBER or 'Pestaña %d', i)
end
B.Nombre = Nombre

local function Visible(i)
    return i <= GetNumGuildBankTabs() and select(3, GetGuildBankTabInfo(i)) and true or false
end

local function Visibles()
    local l = {}
    for i = 1, GetNumGuildBankTabs() do if Visible(i) then l[#l + 1] = i end end
    return l
end

-- La pestaña del juego: ahí va lo que se deposita con clic derecho. Si no se puede ver, la primera que sí
local function Actual()
    local t = GetCurrentGuildBankTab()
    if Visible(t) then return t end
    t = Visibles()[1]
    if t then SetCurrentGuildBankTab(t) end
    return t
end
B.Actual = Actual

local function Juntas() return B.Ajustes().todas and modo == 'objetos' end

local function Pedir(i)
    consultadas[i] = true
    for _, t in ipairs(cola) do if t == i then return end end
    cola[#cola + 1] = i
end

-- Pide lo que falta por conocer: todas las pestañas visibles, de una en una
local function PedirFaltan()
    local t = Actual()
    if t and not consultadas[t] then Pedir(t) end
    if not B.Ajustes().todas then return end
    for _, i in ipairs(Visibles()) do if not consultadas[i] then Pedir(i) end end
end

function B.Elegir(i)
    local pagina = B.paginas[modo]
    if pagina and pagina.AntesDeCambiar then pagina.AntesDeCambiar() end
    if i == 'todas' then
        B.Ajustes().todas, modo = true, 'objetos'
        desplazado = 0
    else
        B.Ajustes().todas = false
        SetCurrentGuildBankTab(i)
        Pedir(i) -- también trae las retiradas que quedan hoy
        if pagina and not pagina.porPestana then modo = 'objetos' end
    end
    PedirFaltan()
    B.Pintar()
    if B.paginas[modo] then B.paginas[modo].Pedir() end
end

-- Muestra una página en lugar de los objetos; la misma otra vez vuelve a los objetos
function B.Modo(clave)
    local antes = B.paginas[modo]
    if antes and antes.AntesDeCambiar then antes.AntesDeCambiar() end
    modo = modo ~= clave and B.paginas[clave] and clave or 'objetos'
    PlaySound('igCharacterInfoTab')
    B.Pintar()
    if B.paginas[modo] then B.paginas[modo].Pedir() end
end
function B.EnModo(clave) return v and v:IsShown() and modo == clave or false end

-- ¿Se puede pagar otra pestaña? La paga quien compra, con ayuda del oro del banco
local function Alcanza(costo) return GetMoney() >= costo or GetMoney() + GetGuildBankMoney() >= costo end

-- Solo abre el aviso del juego, que enseña el precio: se compra al decir que sí
function B.Comprar()
    local costo = GetGuildBankTabCost()
    if not costo or not IsGuildLeader() then return end
    if not Alcanza(costo) then
        DF.Herramientas.Aviso('no alcanza el oro para otra pestaña: cuesta ' .. P.Dinero(costo) .. '.')
        return
    end
    PlaySound('igMainMenuOption')
    StaticPopup_Show('CONFIRM_BUY_GUILDBANK_TAB')
end

-----------------------------------
-- Casillas

local function AlEntrar(self)
    if not self.pestana then return end
    GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
    GameTooltip:SetGuildBankItem(self.pestana, self:GetID())
    if Juntas() and self.enlace then
        GameTooltip:AddLine('Pestaña: ' .. Nombre(self.pestana), 0.6, 0.8, 1)
        GameTooltip:Show()
    end
end

-- Lo mismo que hace la casilla del juego, con la pestaña de cada una
local function AlPulsar(self, boton)
    local t, r = self.pestana, self:GetID()
    if HandleModifiedItemClick(GetGuildBankItemLink(t, r)) then return end
    if IsModifiedClick('SPLITSTACK') then
        local _, cantidad, bloqueado = GetGuildBankItemInfo(t, r)
        if cantidad and cantidad > 1 and not bloqueado then
            -- La casilla puede enseñar otra ranura cuando se acepte: se recuerda cuál era
            self.partir = { t, r }
            OpenStackSplitFrame(cantidad, self, 'BOTTOMLEFT', 'TOPLEFT')
        end
        return
    end
    local tipo, dinero = GetCursorInfo()
    if tipo == 'money' then
        DepositGuildBankMoney(dinero)
        ClearCursor()
    elseif tipo == 'guildbankmoney' then
        DropCursorMoney()
        ClearCursor()
    elseif boton == 'RightButton' then
        AutoStoreGuildBankItem(t, r)
    else
        PickupGuildBankItem(t, r)
    end
end

local function Coger(self) PickupGuildBankItem(self.pestana, self:GetID()) end

local function Casilla(n)
    local b = casillas[n]
    if b then return b end
    b = CreateFrame('Button', 'DFBancoHermandadCasilla' .. n, v, 'ItemButtonTemplate')
    P.Estilizar(b)
    b:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    b:RegisterForDrag('LeftButton')
    b.SplitStack = function(self, cuantos)
        if self.partir then SplitGuildBankItem(self.partir[1], self.partir[2], cuantos) end
    end
    b.UpdateTooltip = AlEntrar
    b:SetScript('OnClick', AlPulsar)
    b:SetScript('OnDragStart', Coger)
    b:SetScript('OnReceiveDrag', Coger)
    b:SetScript('OnEnter', AlEntrar)
    b:SetScript('OnLeave', function()
        GameTooltip:Hide()
        ResetCursor()
    end)
    b:SetScript('OnHide', function(self)
        if self.hasStackSplit == 1 then StackSplitFrame:Hide() end
    end)
    casillas[n] = b
    return b
end

local function PintarCasilla(b)
    local t, r = b.pestana, b:GetID()
    local textura, cantidad, bloqueado = GetGuildBankItemInfo(t, r)
    local enlace = textura and GetGuildBankItemLink(t, r)
    b.ligTipo = nil
    if enlace then
        if not GetItemInfo(enlace) then
            reintento = 0.5 -- aún no lo envió el servidor: su calidad y su nivel llegan luego
        elseif ligaduras[enlace] == nil then
            ligaduras[enlace] = DF.Mochila.Ligadura(nil, nil, enlace) or false
        end
        b.ligTipo = ligaduras[enlace] or nil
    end
    P.Pintar(b, textura, cantidad, bloqueado, enlace, b.ligTipo)
    if GameTooltip:GetOwner() == b then AlEntrar(b) end
    P.Filtrar(b, filtro)
end

-- Cuántas columnas y filas caben con todas juntas, dejando sitio a la mochila
local function Caben(paso)
    local m = DF.Mochila.ventana
    local ancho = UIParent:GetWidth() - 16 - LADO - 12 - MARGEN * 2 - ANCHO_BARRA
    if m and m:IsShown() then ancho = ancho - m:GetWidth() - 16 end
    local alto = UIParent:GetHeight() - 104 - ARRIBA - PIE - 100
    return math.max(COLUMNAS, math.min(B.Ajustes().columnasTodas or 28, math.floor(ancho / paso))),
        math.max(FILAS, math.floor(alto / paso))
end

local function Organizar()
    local a = DF.Mochila.Ajustes()
    local tam, paso = a.tamano, a.tamano + a.espacio
    local usadas, columnas, filas, barra = 0, COLUMNAS, FILAS, false
    local function Poner(pestana, ranura, col, fila)
        usadas = usadas + 1
        local b = Casilla(usadas)
        b.pestana = pestana
        b:SetID(ranura)
        b:SetWidth(tam)
        b:SetHeight(tam)
        b:ClearAllPoints()
        b:SetPoint('TOPLEFT', v, 'TOPLEFT', MARGEN + col * paso, -ARRIBA - fila * paso)
        b:Show()
        PintarCasilla(b)
    end
    local vis = Visibles()
    if modo == 'objetos' and #vis > 0 then
        if Juntas() then
            local caben
            columnas, caben = Caben(paso)
            local total = #vis * RANURAS
            local totalFilas = math.ceil(total / columnas)
            filas = math.min(totalFilas, caben)
            barra = totalFilas > filas
            desplazado = math.max(0, math.min(desplazado, totalFilas - filas))
            v.barra:Rango(totalFilas - filas, desplazado)
            for i = desplazado * columnas + 1, math.min(total, (desplazado + filas) * columnas) do
                local n = i - desplazado * columnas - 1
                Poner(vis[math.floor((i - 1) / RANURAS) + 1], (i - 1) % RANURAS + 1, n % columnas, math.floor(n / columnas))
            end
        else
            -- Como en el juego: las ranuras van de arriba abajo
            local t = Actual()
            for i = 1, RANURAS do Poner(t, i, math.floor((i - 1) / FILAS), (i - 1) % FILAS) end
        end
    end
    for i = usadas + 1, #casillas do
        casillas[i].pestana = nil
        casillas[i]:Hide()
    end
    v:SetWidth(MARGEN * 2 + columnas * paso - a.espacio + (barra and ANCHO_BARRA or 0))
    v:SetHeight(ARRIBA + filas * paso - a.espacio + PIE)
    if barra then v.barra:Show() else v.barra:Hide() end
    -- Sin objetos que enseñar, por qué
    local aviso = ''
    if modo == 'objetos' and #vis == 0 then
        aviso = GetNumGuildBankTabs() == 0 and NO_GUILDBANK_TABS or NO_VIEWABLE_GUILDBANK_TABS
    end
    v.aviso:SetText(aviso)
end

-----------------------------------
-- Botones de la derecha: todas, cada pestaña y comprar

local function AyudaLado(self)
    GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
    if self.que == 'todas' then
        GameTooltip:SetText('Todas las pestañas', 1, 1, 1)
        GameTooltip:AddLine('Junta los objetos de todas las pestañas que puedes ver.', nil, nil, nil, true)
    elseif self.que == 'comprar' then
        local costo = GetGuildBankTabCost()
        GameTooltip:SetText(BUY_GUILDBANK_TAB, 1, 1, 1)
        GameTooltip:AddLine(string.format(NUM_GUILDBANK_TABS_PURCHASED, GetNumGuildBankTabs(), MAX_PESTANAS))
        if costo then
            GameTooltip:AddLine((Alcanza(costo) and '' or '|cffff2020') .. 'Precio:|r ' .. P.Dinero(costo), 1, 1, 1)
        end
    else
        GameTooltip:SetText(Nombre(self.que), 1, 1, 1)
        if not Visible(self.que) then
            GameTooltip:AddLine('No tienes permiso para ver esta pestaña.', 1, 0.1, 0.1, true)
        elseif IsGuildLeader() and B.EditarPestana then
            GameTooltip:AddLine('Clic derecho: cambiar el nombre y el icono.', nil, nil, nil, true)
        end
    end
    GameTooltip:Show()
end

local function PulsarLado(self, boton)
    if self.que == 'comprar' then
        self:SetChecked(false)
        B.Comprar()
        return
    end
    if self.que ~= 'todas' and not Visible(self.que) then
        self:SetChecked(false)
        return
    end
    PlaySound('GuildBankOpenBag')
    B.Elegir(self.que)
    if boton == 'RightButton' and self.que ~= 'todas' and IsGuildLeader() and B.EditarPestana then
        B.EditarPestana(self.que)
    end
end

local function Lado(i)
    local b = lados[i]
    if b then return b end
    b = CreateFrame('CheckButton', 'DFBancoHermandadLado' .. i, v)
    b:SetWidth(LADO)
    b:SetHeight(LADO)
    b:SetPoint('TOPLEFT', v, 'TOPRIGHT', 0, -30 - (i - 1) * PASO_LADO)
    local fondo = b:CreateTexture(nil, 'BACKGROUND')
    fondo:SetTexture('Interface\\SpellBook\\SpellBook-SkillLineTab')
    fondo:SetWidth(64)
    fondo:SetHeight(64)
    fondo:SetPoint('TOPLEFT', -3, 11)
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetAllPoints()
    b:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
    local marca = b:CreateTexture(nil, 'OVERLAY')
    marca:SetTexture('Interface\\Buttons\\CheckButtonHilight')
    marca:SetBlendMode('ADD')
    marca:SetAllPoints()
    b:SetCheckedTexture(marca)
    b:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    b:SetScript('OnClick', PulsarLado)
    b:SetScript('OnEnter', AyudaLado)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    lados[i] = b
    return b
end

local function PintarLados()
    local n = 0
    local function Poner(que, icono, marcado, apagado)
        n = n + 1
        local b = Lado(n)
        b.que = que
        b.icono:SetTexture(icono)
        SetDesaturation(b.icono, apagado and 1 or nil)
        b:SetChecked(marcado and true or false)
        b:Show()
    end
    local num, actual, juntas = GetNumGuildBankTabs(), Actual(), Juntas()
    local pagina = B.paginas[modo]
    local ninguna = pagina and not pagina.porPestana -- el registro de dinero no es de una pestaña
    if #Visibles() > 1 then Poner('todas', TODAS, juntas) end
    for i = 1, num do
        local _, icono = GetGuildBankTabInfo(i)
        Poner(i, icono, i == actual and not juntas and not ninguna, not Visible(i))
    end
    if num < MAX_PESTANAS and IsGuildLeader() and GetGuildBankTabCost() then
        Poner('comprar', 'Interface\\GuildBankFrame\\UI-GuildBankFrame-NewTab')
    end
    for i = n + 1, #lados do lados[i]:Hide() end
end

-----------------------------------
-- Pie: permisos, oro que se puede retirar y total

local function Color(si, texto) return (si and '|cff20ff20' or '|cffff2020') .. texto .. '|r' end

local function PintarPie()
    local t = Actual()
    local linea = ''
    if Juntas() and t then
        linea = 'Todas las pestañas  |  El clic derecho deposita en: |cffffffff' .. Nombre(t) .. '|r'
    elseif t then
        local _, _, _, depositar, permitidas, quedan = GetGuildBankTabInfo(t)
        local retirar
        if permitidas == 0 then retirar = Color(false, 'No')
        elseif quedan and quedan > 0 then retirar = Color(true, string.format(STACKS, quedan) .. ' hoy')
        elseif quedan == 0 then retirar = Color(false, 'Nada más hoy')
        else retirar = Color(true, UNLIMITED) end
        linea = 'Objetos - Retirar: ' .. retirar .. '  |  Depositar: ' .. Color(depositar, depositar and 'Sí' or 'No')
    end
    v.permisos:SetText(linea)
    local limite, total = GetGuildBankWithdrawMoney(), GetGuildBankMoney()
    local puede = CanWithdrawGuildBankMoney()
    local oro
    if limite < 0 then oro = UNLIMITED else oro = P.Dinero(puede and math.min(limite, total) or 0) end
    v.oro:SetText('Oro - Puedes retirar: |cffffffff' .. oro .. '|r')
    v.total:SetText('Total: |cffffffff' .. P.Dinero(total) .. '|r')
    if puede then v.retirar:Enable() else v.retirar:Disable() end
end

-----------------------------------
-- Ventana

-- Barra de desplazamiento por pasos enteros. alMover(valor)
function B.CrearBarra(nombre, padre, alMover)
    local s = CreateFrame('Slider', nombre, padre, 'UIPanelScrollBarTemplate')
    local callada = false
    s:SetScript('OnValueChanged', function(_, valor)
        if not callada then alMover(math.floor(valor + 0.5)) end
    end)
    s:SetMinMaxValues(0, 0)
    s:SetValueStep(1)
    s:SetWidth(16)
    for _, d in ipairs({ { 'ScrollUpButton', -1 }, { 'ScrollDownButton', 1 } }) do
        local b = _G[nombre .. d[1]]
        if b then
            b:SetScript('OnClick', function()
                PlaySound('UChatScrollButton')
                s:Mover(d[2])
            end)
        end
    end
    function s:Rango(maximo, valor)
        callada = true
        self.maximo = math.max(0, maximo)
        self:SetMinMaxValues(0, self.maximo)
        self:SetValue(math.min(valor, self.maximo))
        callada = false
    end
    function s:Mover(pasos)
        self:SetValue(math.max(0, math.min(self.maximo or 0, self:GetValue() + pasos)))
    end
    return s
end

local function Aviso(clave, otro)
    PlaySound('igMainMenuOption')
    StaticPopup_Hide(otro)
    if StaticPopup_Visible(clave) then StaticPopup_Hide(clave) else StaticPopup_Show(clave) end
end

local function Colocar()
    v:ClearAllPoints()
    local p = B.Ajustes().posicion
    if p then v:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else v:SetPoint('TOPLEFT', UIParent, 'TOPLEFT', 16, -104) end
end

local function Crear()
    v = CreateFrame('Frame', 'DFBancoHermandad', UIParent)
    v:Hide()
    B.ventana = v
    v:SetFrameStrata('HIGH')
    v:SetToplevel(true)
    v:SetClampedToScreen(true)
    v:EnableMouse(true)
    v:EnableMouseWheel(true)
    v:SetMovable(true)
    v:RegisterForDrag('LeftButton')
    -- Los botones de la derecha cuentan como ventana: la siguiente no se les pone encima
    v:SetHitRectInsets(0, -LADO - 4, 0, 0)
    v:SetScript('OnDragStart', function(self) self:StartMoving() end)
    v:SetScript('OnDragStop', function(self)
        self:StopMovingOrSizing()
        local punto, _, relativo, x, y = self:GetPoint(1)
        B.Ajustes().posicion = { punto, relativo, x, y }
    end)
    v:SetScript('OnMouseWheel', function(_, d) if v.barra:IsShown() then v.barra:Mover(-d) end end)
    tinsert(UISpecialFrames, 'DFBancoHermandad')

    v.titulo = v:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    v.titulo:SetPoint('TOP', 0, -9)
    v.cerrar = CreateFrame('Button', nil, v, 'UIPanelCloseButton')
    v.cerrar:SetPoint('TOPRIGHT', 2, 2)
    v.AplicarFiltro = function(_, texto)
        filtro = texto
        for _, b in ipairs(casillas) do if b.pestana then P.Filtrar(b, filtro) end end
    end
    P.CrearBuscador(v, 'DFBancoHermandad', MARGEN)

    v.aviso = v:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    v.aviso:SetPoint('CENTER')
    v.aviso:SetWidth(360)

    -- Donde van los registros y la información
    v.area = CreateFrame('Frame', nil, v)
    v.area:SetPoint('TOPLEFT', MARGEN, -ARRIBA)
    v.area:SetPoint('BOTTOMRIGHT', -MARGEN, PIE)

    v.barra = B.CrearBarra('DFBancoHermandadBarra', v, function(valor)
        if valor == desplazado then return end
        desplazado = valor
        Organizar()
    end)
    v.barra:SetPoint('TOPRIGHT', -9, -ARRIBA - 16)
    v.barra:SetPoint('BOTTOMRIGHT', -9, PIE + 16)

    for i, campo in ipairs({ 'total', 'oro', 'permisos' }) do
        v[campo] = v:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
        v[campo]:SetPoint('BOTTOMLEFT', MARGEN + 2, 9 + (i - 1) * 16)
    end
    v.depositar = DF.Herramientas.BotonTexto(v, DEPOSIT, 86, function() Aviso('GUILDBANK_DEPOSIT', 'GUILDBANK_WITHDRAW') end)
    v.depositar:SetPoint('BOTTOMRIGHT', -MARGEN, 8)
    v.retirar = DF.Herramientas.BotonTexto(v, WITHDRAW, 86, function() Aviso('GUILDBANK_WITHDRAW', 'GUILDBANK_DEPOSIT') end)
    v.retirar:SetPoint('RIGHT', v.depositar, 'LEFT', -4, 0)

    -- Un botón arriba a la izquierda por cada página
    v.botones = {}
    for _, clave in ipairs({ 'registro', 'info', 'dinero' }) do
        local pagina = B.paginas[clave]
        if pagina then
            local b = P.BotonIcono(v, pagina.icono, pagina.nombre, function() B.Modo(clave) end)
            b:SetWidth(18)
            b:SetHeight(18)
            b:SetPoint('TOPLEFT', 10 + #v.botones * 22, -2)
            b.marca = b:CreateTexture(nil, 'OVERLAY')
            b.marca:SetTexture('Interface\\Buttons\\CheckButtonHilight')
            b.marca:SetBlendMode('ADD')
            b.marca:SetAllPoints()
            b.clave = clave
            v.botones[#v.botones + 1] = b
            pagina.marco = pagina.Crear(v.area)
            pagina.marco:Hide()
        end
    end

    -- Al abrir o cerrar la mochila cambia el sitio que queda
    local m = DF.Mochila.ventana
    if m then
        m:HookScript('OnShow', B.Actualizar)
        m:HookScript('OnHide', B.Actualizar)
    end
    v:SetScript('OnShow', function()
        PlaySound('GuildVaultOpen')
        Colocar()
        B.Pintar()
    end)
    v:SetScript('OnHide', function()
        local pagina = B.paginas[modo]
        if pagina and pagina.AntesDeCambiar then pagina.AntesDeCambiar() end
        if B.CerrarEditor then B.CerrarEditor() end
        for _, a in ipairs(AVISOS) do StaticPopup_Hide(a) end
        reloj:Hide()
        CloseGuildBankFrame()
        PlaySound('GuildVaultClose')
    end)
end

function B.Pintar()
    if not (v and v:IsShown()) then return end
    sucio = false
    P.AspectoVentana(v)
    local hermandad = GetGuildInfo('player')
    v.titulo:SetText(hermandad and 'Banco de hermandad de ' .. hermandad or GUILD_BANK)
    Organizar()
    PintarLados()
    PintarPie()
    for _, b in ipairs(v.botones) do
        if b.clave == modo then b.marca:Show() else b.marca:Hide() end
    end
    for clave, pagina in pairs(B.paginas) do
        if clave == modo then pagina.marco:Show() else pagina.marco:Hide() end
    end
end

-- Repintar en el próximo cuadro: los avisos del juego llegan en ráfaga
function B.Actualizar() if v and v:IsShown() then sucio = true end end

reloj:Hide()
reloj:SetScript('OnUpdate', function(_, dt)
    espera = espera - dt
    if espera <= 0 and cola[1] then
        espera = ESPERA
        QueryGuildBankTab(table.remove(cola, 1))
    end
    if reintento > 0 then
        reintento = reintento - dt
        if reintento <= 0 then
            intentos = intentos + 1
            if intentos <= 20 then sucio = true end
        end
    end
    if sucio then B.Pintar() end
end)

local function Abrir()
    if not v or v:IsShown() then return end
    modo, desplazado, espera, intentos, reintento = 'objetos', 0, 0, 0, 0
    cola, consultadas = {}, {}
    PedirFaltan()
    reloj:Show()
    -- La mochila primero: la vista de todas deja sitio para ella
    local m = DF.Mochila.ventana
    if m and DF.Mochila.Ajustes().activado then m:Show() end
    v:Show()
end

-----------------------------------
-- Encender, apagar y avisos del juego

local eventos = CreateFrame('Frame')
local PROPIOS = { 'GUILDBANKFRAME_OPENED', 'GUILDBANKFRAME_CLOSED', 'GUILDBANKBAGSLOTS_CHANGED',
    'GUILDBANK_ITEM_LOCK_CHANGED', 'GUILDBANK_UPDATE_TABS', 'GUILDBANK_UPDATE_MONEY',
    'GUILDBANK_UPDATE_WITHDRAWMONEY', 'GUILD_ROSTER_UPDATE', 'PLAYER_MONEY' }

-- La ventana clásica la abre UIParent: se le quitan los avisos o se le devuelven
local function Tomar(si)
    for _, e in ipairs(PROPIOS) do
        if si then eventos:RegisterEvent(e) else eventos:UnregisterEvent(e) end
    end
    for _, e in ipairs({ 'GUILDBANKFRAME_OPENED', 'GUILDBANKFRAME_CLOSED' }) do
        if si then UIParent:UnregisterEvent(e) else UIParent:RegisterEvent(e) end
    end
end

local function Iniciar()
    if v or not B.Activo() then return end
    -- Sin la mochila no hay casillas ni buscador: se queda la ventana clásica
    P = DF.Mochila and DF.Mochila.Piezas
    if not (P and DF.Mochila.Ajustes()) then return end
    Crear()
    Tomar(true)
end

function B.Cambiar(campo, valor)
    local a = B.Ajustes()
    if not a then return end
    a[campo] = valor
    if campo ~= 'activado' then B.Actualizar() return end
    if valor then
        if v then Tomar(true) else Iniciar() end
    elseif v then
        v:Hide()
        Tomar(false)
    end
end

eventos:RegisterEvent('PLAYER_LOGIN')
eventos:SetScript('OnEvent', function(_, evento, a1)
    if evento == 'PLAYER_LOGIN' then
        Iniciar()
    elseif evento == 'GUILDBANKFRAME_OPENED' then
        Abrir()
    elseif not (v and v:IsShown()) then
        return
    elseif evento == 'GUILDBANKFRAME_CLOSED' then
        v:Hide()
    else
        if evento == 'GUILDBANK_UPDATE_TABS' then
            PedirFaltan() -- las pestañas o los permisos pueden llegar después de abrir
        elseif evento == 'GUILD_ROSTER_UPDATE' and not a1 and #Visibles() == 0 then
            QueryGuildBankTab(GetCurrentGuildBankTab()) -- quizá cambió el rango
        end
        sucio = true
    end
end)
