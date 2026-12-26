-- Banco de hermandad: el registro de objetos de cada pestaña, el registro de dinero y la información de la
-- pestaña, en los tres botones de arriba a la izquierda. Se puede quitar: queda la ventana con sus objetos.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local B = DF.BancoHermandad
if not B then return end

local H = DF.Herramientas
local LINEA = 14                       -- alto de un renglón
local MAX_LETRAS = 500                 -- las que admite el juego en la información
local DINERO = (MAX_GUILDBANK_TABS or 6) + 1 -- el registro de dinero se pide como una pestaña más

local function Panel(area)
    local f = CreateFrame('Frame', nil, area)
    f:SetAllPoints()
    H.Interior(f, true)
    f.titulo = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    f.titulo:SetPoint('TOPLEFT', 12, -10)
    return f
end

-----------------------------------
-- Registros

local function CrearRegistro(nombre)
    return function(area)
        local f = Panel(area)
        local m = CreateFrame('ScrollingMessageFrame', nombre, f)
        m:SetPoint('TOPLEFT', 12, -30)
        m:SetPoint('BOTTOMRIGHT', -32, 10)
        m:SetFontObject(ChatFontNormal)
        m:SetJustifyH('LEFT')
        m:SetInsertMode('TOP')
        m:SetMaxLines(128)
        m:SetFading(false)
        m:EnableMouse(true)
        m:SetScript('OnHyperlinkClick', function(_, enlace, texto, boton) SetItemRef(enlace, texto, boton) end)
        m:SetScript('OnHyperlinkEnter', function(self, enlace)
            GameTooltip:SetOwner(self, 'ANCHOR_CURSOR')
            GameTooltip:SetHyperlink(enlace)
            GameTooltip:Show()
        end)
        m:SetScript('OnHyperlinkLeave', function() GameTooltip:Hide() end)
        f.barra = B.CrearBarra(nombre .. 'Barra', f, function(valor) m:SetScrollOffset(valor) end)
        f.barra:SetPoint('TOPRIGHT', -8, -26)
        f.barra:SetPoint('BOTTOMRIGHT', -8, 24)
        f:EnableMouseWheel(true)
        f:SetScript('OnMouseWheel', function(_, d) f.barra:Mover(-d * 3) end)
        f.texto = m
        return f
    end
end

-- Escribe los renglones, el último movimiento arriba, y ajusta la barra
local function Escribir(f, renglones, vacio)
    f.texto:Clear()
    for _, r in ipairs(renglones) do f.texto:AddMessage(r) end
    if #renglones == 0 then f.texto:AddMessage(vacio, 0.6, 0.6, 0.6) end
    f.texto:SetScrollOffset(0)
    f.barra:Rango(#renglones - math.floor((f.texto:GetHeight() or 0) / LINEA), 0)
end

local function Quien(nombre) return '|cffffd100' .. (nombre or UNKNOWN) .. '|r' end
local function Hace(...) return '|cff009999   ' .. string.format(GUILD_BANK_LOG_TIME, RecentTimeDate(...)) .. '|r' end

local objetos = {
    nombre = 'Registro de objetos', icono = 'Interface\\Icons\\INV_Misc_Note_01', porPestana = true,
    Crear = CrearRegistro('DFBancoHermandadRegistro'),
}
B.paginas.registro = objetos

function objetos.Pedir()
    local t = B.Actual()
    if t then QueryGuildBankLog(t) end
    objetos.Escribir()
end

function objetos.Escribir()
    local t, l = B.Actual(), {}
    objetos.marco.titulo:SetText('Registro de objetos' .. (t and ': ' .. B.Nombre(t) or ''))
    for i = 1, t and GetNumGuildBankTransactions(t) or 0 do
        local tipo, nombre, enlace, cantidad, de, a, ano, mes, dia, hora = GetGuildBankTransaction(t, i)
        local texto
        if enlace and (tipo == 'deposit' or tipo == 'withdraw') then
            texto = string.format(tipo == 'deposit' and GUILDBANK_DEPOSIT_FORMAT or GUILDBANK_WITHDRAW_FORMAT, Quien(nombre), enlace)
            if cantidad and cantidad > 1 then texto = texto .. string.format(GUILDBANK_LOG_QUANTITY, cantidad) end
        elseif enlace and tipo == 'move' then
            texto = string.format(GUILDBANK_MOVE_FORMAT, Quien(nombre), enlace, cantidad or 1, B.Nombre(de), B.Nombre(a))
        end
        if texto then l[#l + 1] = texto .. Hace(ano, mes, dia, hora) end
    end
    Escribir(objetos.marco, l, t and 'No hay movimientos.' or NO_VIEWABLE_GUILDBANK_LOGS)
end

local dinero = {
    nombre = 'Registro de dinero', icono = 'Interface\\Icons\\INV_Misc_Coin_01', porPestana = false,
    Crear = CrearRegistro('DFBancoHermandadDinero'),
}
B.paginas.dinero = dinero

function dinero.Pedir()
    QueryGuildBankLog(DINERO)
    dinero.Escribir()
end

function dinero.Escribir()
    local formatos = {
        deposit = GUILDBANK_DEPOSIT_MONEY_FORMAT, withdraw = GUILDBANK_WITHDRAW_MONEY_FORMAT,
        repair = GUILDBANK_REPAIR_MONEY_FORMAT, withdrawForTab = GUILDBANK_WITHDRAWFORTAB_MONEY_FORMAT,
        buyTab = GUILDBANK_BUYTAB_MONEY_FORMAT,
    }
    local l = {}
    dinero.marco.titulo:SetText('Registro de dinero')
    for i = 1, GetNumGuildBankMoneyTransactions() do
        local tipo, nombre, cantidad, ano, mes, dia, hora = GetGuildBankMoneyTransaction(i)
        if formatos[tipo] then
            l[#l + 1] = string.format(formatos[tipo], Quien(nombre), DF.Mochila.Piezas.Dinero(cantidad)) .. Hace(ano, mes, dia, hora)
        end
    end
    Escribir(dinero.marco, l, 'No hay movimientos.')
end

-----------------------------------
-- Información de la pestaña

local info = {
    nombre = 'Información de la pestaña', icono = 'Interface\\Icons\\INV_Misc_Book_09', porPestana = true,
}
B.paginas.info = info
local caja, guardar
local deQuien, original -- la pestaña del texto que se ve, y cómo llegó

local function Editable() return deQuien and CanEditGuildTabInfo(deQuien) and true or false end

local function BotonGuardar()
    if Editable() then guardar:Show() else guardar:Hide() end
    if original and caja:GetText() ~= original then guardar:Enable() else guardar:Disable() end
end

function info.Guardar()
    if not (Editable() and original) or caja:GetText() == original then return end
    original = caja:GetText()
    SetGuildBankText(deQuien, original)
    caja:ClearFocus()
    BotonGuardar()
end

-- Como en el juego: al cambiar de pestaña o cerrar se guarda lo escrito
info.AntesDeCambiar = info.Guardar

function info.Crear(area)
    local f = Panel(area)
    local z = CreateFrame('ScrollFrame', 'DFBancoHermandadInfo', f, 'UIPanelScrollFrameTemplate')
    z:SetPoint('TOPLEFT', 12, -30)
    z:SetPoint('BOTTOMRIGHT', -32, 38)
    caja = CreateFrame('EditBox', 'DFBancoHermandadInfoTexto', z)
    caja:SetMultiLine(true)
    caja:SetAutoFocus(false)
    caja:SetMaxLetters(MAX_LETRAS)
    caja:SetFontObject(GameFontHighlight)
    caja:SetWidth(480)
    caja:SetHeight(200)
    caja:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)
    caja:SetScript('OnEditFocusGained', function(self) if not Editable() then self:ClearFocus() end end)
    caja:SetScript('OnTextChanged', function(self)
        ScrollingEdit_OnTextChanged(self, z)
        BotonGuardar()
    end)
    caja:SetScript('OnCursorChanged', function(self, x, y, w, h) ScrollingEdit_OnCursorChanged(self, x, y - 10, w, h) end)
    caja:SetScript('OnUpdate', function(self, dt) ScrollingEdit_OnUpdate(self, dt, z) end)
    z:SetScrollChild(caja)
    z:EnableMouse(true)
    z:SetScript('OnMouseUp', function() if Editable() then caja:SetFocus() end end)
    z:SetScript('OnSizeChanged', function(self) caja:SetWidth(math.max(100, self:GetWidth())) end)
    H.FondoBarra(z)
    guardar = H.BotonTexto(f, SAVE_CHANGES, 140, info.Guardar)
    guardar:SetPoint('BOTTOMRIGHT', -10, 8)
    return f
end

function info.Pedir()
    local t = B.Actual()
    -- Hasta que llegue el texto de esta pestaña no se puede editar ni guardar
    deQuien, original = t, nil
    caja:ClearFocus()
    caja:SetText('')
    BotonGuardar()
    info.marco.titulo:SetText('Información' .. (t and ': ' .. B.Nombre(t) or ''))
    if t then QueryGuildBankText(t) end
end

local function LlegoTexto(t)
    if t ~= deQuien then return end
    -- Si estás escribiendo, no se pisa lo tuyo
    if original and caja:GetText() ~= original then return end
    original = GetGuildBankText(t) or ''
    caja:SetText(original)
    BotonGuardar()
end

-----------------------------------
-- Avisos del juego

local eventos = CreateFrame('Frame')
for _, e in ipairs({ 'GUILDBANKLOG_UPDATE', 'GUILDBANK_UPDATE_TEXT', 'GUILDBANK_TEXT_CHANGED' }) do eventos:RegisterEvent(e) end
eventos:SetScript('OnEvent', function(_, evento, a1)
    if evento == 'GUILDBANKLOG_UPDATE' then
        if B.EnModo('registro') then objetos.Escribir() elseif B.EnModo('dinero') then dinero.Escribir() end
    elseif B.EnModo('info') then
        local t = tonumber(a1)
        if evento == 'GUILDBANK_UPDATE_TEXT' then LlegoTexto(t) elseif t == deQuien then QueryGuildBankText(t) end
    end
end)
