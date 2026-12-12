-- Botín moderno, al estilo Retail (con ElvUI de referencia):
--  * Ventana de despojo: lista de objetos con icono grande y nombre en el color
--    de su calidad, título con el nombre del enemigo. Se mueve arrastrándola.
--  * Barras de tirada: icono, nombre, barra de tiempo del color de la calidad y
--    botones de necesidad, codicia, desencantar y pasar con cuántos eligieron cada uno.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Despojo = {}
DF.Despojo = Despojo

local PREDETERMINADO = { profile = { ventana = true, tiradas = true, posicion = nil, posicionTiradas = nil } }
local db

local FONDO = {
    bgFile = 'Interface\\Tooltips\\UI-Tooltip-Background', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
    tile = true, tileSize = 16, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

-- Marco fino: el de metal trae una franja de título que tapaba iconos y nombres
local function Fondo(f)
    local H = DF.Herramientas
    if H.MaterialFino then H.MaterialFino(f) else H.Material(f) end
end

-- Guarda y pone la posición de un marco arrastrable
local function Arrastrable(f, campo)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag('LeftButton')
    f:SetScript('OnDragStart', function(self) self:StartMoving() end)
    f:SetScript('OnDragStop', function(self)
        self:StopMovingOrSizing()
        local punto, _, relativo, x, y = self:GetPoint(1)
        db[campo] = { punto, relativo, x, y }
    end)
end

local function Colocar(f, campo, punto, x, y)
    f:ClearAllPoints()
    local p = db[campo]
    if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else f:SetPoint(punto, UIParent, punto, x, y) end
end

-----------------------------------
-- Ventana de despojo

local ALTO_FILA = 40
local ventana
local elegido -- hueco elegido (para el maestro despojador)

local function CrearFila(i)
    local f = CreateFrame('Button', 'DFDespojoHueco' .. i, ventana)
    f:SetHeight(ALTO_FILA - 2)
    f:SetPoint('LEFT', 8, 0)
    f:SetPoint('RIGHT', -8, 0)
    f:SetID(i)
    f:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    f.fondo = f:CreateTexture(nil, 'BACKGROUND')
    f.fondo:SetAllPoints()
    f.fondo:SetTexture(1, 1, 1, 0.05)
    f:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    f.marco = f:CreateTexture(nil, 'BORDER')
    f.marco:SetWidth(ALTO_FILA - 4)
    f.marco:SetHeight(ALTO_FILA - 4)
    f.marco:SetPoint('LEFT', 1, 0)
    f.marco:SetTexture(0, 0, 0, 1)
    f.icono = f:CreateTexture(nil, 'ARTWORK')
    f.icono:SetPoint('TOPLEFT', f.marco, 'TOPLEFT', 2, -2)
    f.icono:SetPoint('BOTTOMRIGHT', f.marco, 'BOTTOMRIGHT', -2, 2)
    f.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    f.cantidad = f:CreateFontString(nil, 'OVERLAY', 'NumberFontNormal')
    f.cantidad:SetPoint('BOTTOMRIGHT', f.marco, 'BOTTOMRIGHT', -2, 2)
    f.nombre = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    f.nombre:SetPoint('LEFT', f.marco, 'RIGHT', 8, 0)
    f.nombre:SetPoint('RIGHT', -4, 0)
    f.nombre:SetJustifyH('LEFT')
    f:SetScript('OnEnter', function(self)
        if LootSlotIsItem(self:GetID()) then
            GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
            GameTooltip:SetLootItem(self:GetID())
            CursorUpdate(self)
        end
    end)
    f:SetScript('OnLeave', function() GameTooltip:Hide(); ResetCursor() end)
    f:SetScript('OnClick', function(self)
        if IsModifiedClick() then
            HandleModifiedItemClick(GetLootSlotLink(self:GetID()))
            return
        end
        StaticPopup_Hide('CONFIRM_LOOT_DISTRIBUTION')
        elegido = self
        -- Lo que usa el juego para el maestro despojador
        LootFrame.selectedSlot = self:GetID()
        LootFrame.selectedQuality = self.calidad
        LootFrame.selectedItemName = self.nombre:GetText()
        LootSlot(self:GetID())
    end)
    ventana.filas[i] = f
    return f
end

local function Ordenar()
    local n = 0
    for _, f in ipairs(ventana.filas) do
        if f:IsShown() then
            f:SetPoint('TOP', ventana, 'TOP', 0, -30 - n * ALTO_FILA)
            n = n + 1
        end
    end
    ventana:SetHeight(math.max(n, 1) * ALTO_FILA + 38)
end

local function CrearVentana()
    ventana = CreateFrame('Frame', 'DFDespojo', UIParent)
    ventana:SetWidth(240)
    ventana:SetHeight(80)
    ventana:SetFrameStrata('DIALOG')
    ventana:SetToplevel(true)
    ventana:EnableMouse(true)
    Fondo(ventana)
    Arrastrable(ventana, 'posicion')
    ventana.barra = ventana:CreateTexture(nil, 'ARTWORK')
    ventana.barra:SetTexture(0.22, 0.22, 0.24, 1)
    ventana.barra:SetPoint('TOPLEFT', 4, -4)
    ventana.barra:SetPoint('TOPRIGHT', -4, -4)
    ventana.barra:SetHeight(20)
    ventana.titulo = ventana:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    ventana.titulo:SetPoint('TOPLEFT', 10, -8)
    ventana.titulo:SetPoint('TOPRIGHT', -26, -8)
    ventana.titulo:SetJustifyH('LEFT')
    local cerrar = CreateFrame('Button', nil, ventana, 'UIPanelCloseButton')
    cerrar:SetWidth(24)
    cerrar:SetHeight(24)
    cerrar:SetPoint('TOPRIGHT', 0, 0)
    ventana.filas = {}
    ventana:SetScript('OnHide', function()
        StaticPopup_Hide('CONFIRM_LOOT_DISTRIBUTION')
        CloseLoot()
    end)
    tinsert(UISpecialFrames, 'DFDespojo')
    ventana:Hide()
end

-- Llena las filas con lo que hay en el cadáver. Devuelve cuántos huecos aún no tienen
-- datos: con objetos que el juego no tenía en su caché (lo normal al matar un jefe
-- nuevo), GetLootSlotInfo llega vacío hasta que el servidor manda la información.
local function Rellenar()
    local mejor, ancho, faltan = 0, ventana.titulo:GetStringWidth() + 40, 0
    for i = 1, GetNumLootItems() do
        local textura, nombre, cantidad, calidad = GetLootSlotInfo(i)
        if not textura then
            -- Sin datos todavía: se muestra con el enlace (si lo hay) y se reintenta
            faltan = faltan + 1
            local enlace = GetLootSlotLink and GetLootSlotLink(i)
            if enlace then
                local n, _, q, _, _, _, _, _, _, tex = GetItemInfo(enlace)
                textura = tex or 'Interface\\Icons\\INV_Misc_QuestionMark'
                nombre = n or enlace:match('%[(.-)%]') or 'Cargando...'
                calidad = calidad or q
            elseif not (LootSlotIsCoin and LootSlotIsCoin(i)) then
                textura, nombre = 'Interface\\Icons\\INV_Misc_QuestionMark', 'Cargando...'
            end
        end
        local f = ventana.filas[i]
        if textura then
            f = f or CrearFila(i)
            local c = ITEM_QUALITY_COLORS[calidad or 1] or ITEM_QUALITY_COLORS[1]
            if LootSlotIsCoin and LootSlotIsCoin(i) then nombre = (nombre or ''):gsub('\n', ', ') end
            f.calidad = calidad
            f.icono:SetTexture(textura)
            f.nombre:SetText(nombre)
            f.nombre:SetTextColor(c.r, c.g, c.b)
            f.marco:SetTexture(c.r, c.g, c.b, (calidad or 0) > 1 and 1 or 0.3)
            f.cantidad:SetText((cantidad or 0) > 1 and cantidad or '')
            mejor = math.max(mejor, calidad or 0)
            ancho = math.max(ancho, f.nombre:GetStringWidth() + ALTO_FILA + 36)
            f:Show()
        elseif f then
            f:Hide()
        end
    end
    ventana:SetWidth(math.max(200, math.min(380, ancho)))
    local c = ITEM_QUALITY_COLORS[mejor] or ITEM_QUALITY_COLORS[1]
    ventana:SetBackdropBorderColor(c.r, c.g, c.b, 0.9)
    Ordenar()
    -- Si el juego abrió el botín sin ningún hueco aún, también se reintenta
    if GetNumLootItems() == 0 then faltan = faltan + 1 end
    return faltan
end
Despojo.Rellenar = function() return Rellenar() end

local abierto -- el juego tiene el botín abierto (entre LOOT_OPENED y LOOT_CLOSED)

local function Mostrar()
    -- Bajo el ratón si así lo tiene el juego; si no, donde la dejaste
    if GetCVar('lootUnderMouse') == '1' then
        local x, y = GetCursorPosition()
        local s = ventana:GetEffectiveScale()
        ventana:ClearAllPoints()
        ventana:SetPoint('TOPLEFT', UIParent, 'BOTTOMLEFT', x / s - 40, y / s + 20)
    else
        Colocar(ventana, 'posicion', 'TOPLEFT', 260, -200)
    end
    ventana:Show()
end

-- Reintentos mientras falten datos (hasta 5 segundos). Si el juego abrió el botín sin
-- ningún objeto, la ventana no se muestra vacía: aparece cuando llegan; si no llegan,
-- se cierra el botín para poder volver a abrirlo.
local reintento = CreateFrame('Frame')
reintento:Hide()
reintento:SetScript('OnUpdate', function(self, dt)
    self.espera = self.espera - dt
    self.total = self.total - dt
    if self.espera > 0 then return end
    self.espera = 0.2
    if not ventana or not abierto then self:Hide() return end
    local faltan = Rellenar()
    if GetNumLootItems() > 0 and not ventana:IsShown() then Mostrar() end
    if faltan == 0 then self:Hide() return end
    if self.total <= 0 then
        self:Hide()
        if GetNumLootItems() == 0 then
            CloseLoot()
            DEFAULT_CHAT_FRAME:AddMessage('|cff1784d1Retail UI|r: el botín llegó vacío del servidor; vuelve a abrirlo.')
        end
    end
end)

function Despojo.Abrir(autoDespojo)
    if not ventana then CrearVentana() end
    for _, f in ipairs(ventana.filas) do f:Hide() end
    if IsFishingLoot() then
        ventana.titulo:SetText('Pesca')
    elseif UnitExists('target') and UnitIsDead('target') and not UnitIsFriend('player', 'target') then
        ventana.titulo:SetText(UnitName('target'))
    else
        ventana.titulo:SetText('Botín')
    end
    abierto = true
    local faltan = Rellenar()
    if GetNumLootItems() > 0 then
        Mostrar()
        if not ventana:IsShown() then CloseLoot(autoDespojo == 0) return end
    end
    if faltan > 0 then reintento.espera, reintento.total = 0.2, 5; reintento:Show() end
end

function Despojo.Quitado(hueco)
    local f = ventana and ventana.filas[hueco]
    if f and ventana:IsShown() then
        f:Hide()
        Ordenar()
    end
end

function Despojo.Cerrar()
    abierto = nil
    StaticPopup_Hide('LOOT_BIND')
    if ventana then ventana:Hide() end
end

-----------------------------------
-- Barras de tirada

local ANCHO_T, ALTO_T = 330, 50
local barras = {}
local ancla

local TIPOS = {
    [1] = { 'Necesidad', 'Interface\\Buttons\\UI-GroupLoot-Dice-Up', 'Interface\\Buttons\\UI-GroupLoot-Dice-Highlight', 'Interface\\Buttons\\UI-GroupLoot-Dice-Down' },
    [2] = { 'Codicia', 'Interface\\Buttons\\UI-GroupLoot-Coin-Up', 'Interface\\Buttons\\UI-GroupLoot-Coin-Highlight', 'Interface\\Buttons\\UI-GroupLoot-Coin-Down' },
    [3] = { 'Desencantar', 'Interface\\Buttons\\UI-GroupLoot-DE-Up', 'Interface\\Buttons\\UI-GroupLoot-DE-Highlight', 'Interface\\Buttons\\UI-GroupLoot-DE-Down' },
    [0] = { 'Pasar', 'Interface\\Buttons\\UI-GroupLoot-Pass-Up', nil, 'Interface\\Buttons\\UI-GroupLoot-Pass-Down' },
}
local ELECCION = { necesidad = 1, codicia = 2, desencantar = 3, paso = 0 }

local function BotonTirada(barra, tipo)
    local t = TIPOS[tipo]
    local b = CreateFrame('Button', nil, barra)
    b:SetWidth(28)
    b:SetHeight(28)
    b:SetNormalTexture(t[2])
    if t[3] then b:SetHighlightTexture(t[3]) end
    b:SetPushedTexture(t[4])
    b:SetMotionScriptsWhileDisabled(true)
    b.tipo, b.barra = tipo, barra
    b.cuenta = b:CreateFontString(nil, 'OVERLAY', 'NumberFontNormal')
    b.cuenta:SetPoint('BOTTOMRIGHT', 4, -2)
    b:SetScript('OnClick', function(self) RollOnLoot(self.barra.id, self.tipo) end)
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(t[1])
        if self.motivo then GameTooltip:AddLine(self.motivo, 1, 0.2, 0.2, true) end
        for nombre, eleccion in pairs(self.barra.elecciones) do
            if eleccion[1] == self.tipo then
                local c = eleccion[2] and RAID_CLASS_COLORS[eleccion[2]]
                if c then GameTooltip:AddLine(nombre, c.r, c.g, c.b) else GameTooltip:AddLine(nombre, 1, 1, 1) end
            end
        end
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    return b
end

local function Activar(b, si, motivo, valor)
    if si then
        b:Enable()
        b:SetAlpha(1)
        b.motivo = nil
        SetDesaturation(b:GetNormalTexture(), false)
    else
        b:Disable()
        b:SetAlpha(0.35)
        local texto = motivo and _G['LOOT_ROLL_INELIGIBLE_REASON' .. motivo]
        b.motivo = texto and valor and string.format(texto, valor) or texto
        SetDesaturation(b:GetNormalTexture(), true)
    end
end

local function CrearBarra(i)
    local f = CreateFrame('Frame', 'DFTirada' .. i, ancla)
    f:SetWidth(ANCHO_T)
    f:SetHeight(ALTO_T)
    f:SetFrameStrata('DIALOG')
    Fondo(f)
    f:SetPoint('TOP', i == 1 and ancla or barras[i - 1], i == 1 and 'TOP' or 'BOTTOM', 0, i == 1 and 0 or -4)
    -- Icono del objeto
    f.objeto = CreateFrame('Button', nil, f)
    f.objeto:SetWidth(ALTO_T - 10)
    f.objeto:SetHeight(ALTO_T - 10)
    f.objeto:SetPoint('LEFT', 5, 0)
    f.objeto.marco = f.objeto:CreateTexture(nil, 'BACKGROUND')
    f.objeto.marco:SetAllPoints()
    f.objeto.icono = f.objeto:CreateTexture(nil, 'ARTWORK')
    f.objeto.icono:SetPoint('TOPLEFT', 2, -2)
    f.objeto.icono:SetPoint('BOTTOMRIGHT', -2, 2)
    f.objeto.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    f.objeto.cantidad = f.objeto:CreateFontString(nil, 'OVERLAY', 'NumberFontNormal')
    f.objeto.cantidad:SetPoint('BOTTOMRIGHT', -2, 2)
    f.objeto:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_LEFT')
        GameTooltip:SetLootRollItem(f.id)
        CursorUpdate(self)
    end)
    f.objeto:SetScript('OnLeave', function() GameTooltip:Hide(); ResetCursor() end)
    f.objeto:SetScript('OnClick', function()
        if IsModifiedClick('CHATLINK') then ChatEdit_InsertLink(f.enlace)
        elseif IsModifiedClick('DRESSUP') then DressUpItemLink(f.enlace) end
    end)
    -- Botones a la derecha
    f.botones = {}
    local anterior
    for _, tipo in ipairs({ 0, 3, 2, 1 }) do
        local b = BotonTirada(f, tipo)
        b:SetPoint('RIGHT', anterior or f, anterior and 'LEFT' or 'RIGHT', anterior and -2 or -6, 0)
        anterior = b
        f.botones[tipo] = b
    end
    -- Nombre y tiempo
    f.nombre = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    f.nombre:SetPoint('TOPLEFT', f.objeto, 'TOPRIGHT', 8, -2)
    f.nombre:SetPoint('RIGHT', anterior, 'LEFT', -6, 0)
    f.nombre:SetJustifyH('LEFT')
    f.ligado = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    f.ligado:SetPoint('TOPLEFT', f.nombre, 'BOTTOMLEFT', 0, -1)
    f.tiempo = CreateFrame('StatusBar', nil, f)
    f.tiempo:SetStatusBarTexture('Interface\\TargetingFrame\\UI-StatusBar')
    f.tiempo:SetHeight(6)
    f.tiempo:SetPoint('BOTTOMLEFT', f.objeto, 'BOTTOMRIGHT', 8, 1)
    f.tiempo:SetPoint('RIGHT', anterior, 'LEFT', -6, 0)
    f.tiempo.fondo = f.tiempo:CreateTexture(nil, 'BACKGROUND')
    f.tiempo.fondo:SetAllPoints()
    f.tiempo.fondo:SetTexture(0, 0, 0, 0.6)
    f.tiempo:SetScript('OnUpdate', function(self)
        if not f.id then return end
        local resta = GetLootRollTimeLeft(f.id)
        if resta < 0 or resta > (f.total or 0) then resta = 0 end
        self:SetValue(resta)
    end)
    -- Se colocan desde el modo edición ("Tiradas de botín")
    f:EnableMouse(true)
    f.elecciones = {}
    f:Hide()
    barras[i] = f
    return f
end

local function Libre()
    for _, f in ipairs(barras) do
        if f.ocupada ~= true then return f end
    end
    return CrearBarra(#barras + 1)
end

function Despojo.Tirada(id, tiempo)
    local textura, nombre, cantidad, calidad, ligado, necesidad, codicia, desencantar, mN, mC, mD, habilidad = GetLootRollItemInfo(id)
    if not textura then return end
    local f = Libre()
    f.id, f.total, f.enlace, f.ocupada = id, tiempo, GetLootRollItemLink(id), true
    local c = ITEM_QUALITY_COLORS[calidad or 1] or ITEM_QUALITY_COLORS[1]
    f.objeto.icono:SetTexture(textura)
    f.objeto.marco:SetTexture(c.r, c.g, c.b, 1)
    f.objeto.cantidad:SetText((cantidad or 0) > 1 and cantidad or '')
    f.nombre:SetText(nombre)
    f.nombre:SetTextColor(c.r, c.g, c.b)
    f.ligado:SetText(ligado and '|cffff5050Se liga al recogerlo|r' or '|cff50ff50Se liga al equiparlo|r')
    f.tiempo:SetMinMaxValues(0, tiempo)
    f.tiempo:SetValue(tiempo)
    f.tiempo:SetStatusBarColor(1, 0.55, 0.1)
    f:SetBackdropBorderColor(c.r, c.g, c.b, 0.9)
    Activar(f.botones[1], necesidad, mN)
    Activar(f.botones[2], codicia, mC)
    Activar(f.botones[3], desencantar, mD, habilidad)
    Activar(f.botones[0], true)
    for _, b in pairs(f.botones) do b.cuenta:SetText('') end
    table.wipe(f.elecciones)
    f:Show()
    -- Se anota para recuperarla si se recarga la interfaz antes de que termine
    if db then
        db.abiertas = db.abiertas or {}
        db.abiertas[id] = time() + math.ceil((tiempo or 0) / 1000)
    end
end

-- Tras /reload el juego no vuelve a avisar de las tiradas abiertas: se buscan las
-- anotadas y las que empezaron mientras cargaba (los números de tirada van seguidos).
function Despojo.Recuperar()
    if not db then return end
    local abiertas = db.abiertas or {}
    db.abiertas = {}
    local ahora, mayor = time(), 0
    local revisar = {}
    for id, fin in pairs(abiertas) do
        id = tonumber(id)
        if id then
            if id > mayor then mayor = id end
            if fin > ahora then revisar[#revisar + 1] = id end
        end
    end
    if mayor > 0 then
        for id = mayor + 1, mayor + 20 do revisar[#revisar + 1] = id end
    end
    for _, id in ipairs(revisar) do
        local resta = GetLootRollTimeLeft(id)
        if GetLootRollItemInfo(id) and resta and resta > 0 then
            local ya = false
            for _, f in ipairs(barras) do if f.ocupada == true and f.id == id then ya = true end end
            if not ya then Despojo.Tirada(id, resta) end
        end
    end
end

function Despojo.Cancelar(id)
    if db and db.abiertas then db.abiertas[id] = nil end
    for _, f in ipairs(barras) do
        if f.id == id and f.ocupada == true then
            f.id, f.ocupada = nil, false
            f:Hide()
            StaticPopup_Hide('CONFIRM_LOOT_ROLL', id)
        end
    end
end

-- Cuenta quién eligió qué (usa el lector de mensajes del historial de botín)
function Despojo.Mensaje(texto)
    if not (DF.Botin and DF.Botin.Leer) then return end
    local accion, eleccion, d = DF.Botin.Leer(texto)
    if accion ~= 'eligio' or not d or not d.objeto then return end
    local tipo = ELECCION[eleccion]
    if not tipo then return end
    local id = d.objeto:match('|Hitem:(%d+)')
    for _, f in ipairs(barras) do
        if f.ocupada == true and f.enlace and f.enlace:match('|Hitem:(%d+)') == id and not f.elecciones[d.jugador] then
            local _, clase = UnitClass(d.jugador)
            f.elecciones[d.jugador] = { tipo, clase }
            local b = f.botones[tipo]
            b.cuenta:SetText((tonumber(b.cuenta:GetText()) or 0) + 1)
            break
        end
    end
end

-----------------------------------
-- Arranque

local function Iniciar()
    if db or not DF.db then return db end
    db = DF.db:RegisterNamespace('Despojo', PREDETERMINADO).profile
    return db
end

function Despojo.Ajustes() return Iniciar() end
function Despojo.Cambiar(campo, valor)
    if not Iniciar() then return end
    db[campo] = valor
end

local eventos = CreateFrame('Frame')
eventos:RegisterEvent('PLAYER_LOGIN')
eventos:SetScript('OnEvent', function(self, evento, a1, a2)
    if evento == 'PLAYER_LOGIN' then
        if not Iniciar() then return end
        if db.ventana then
            -- La ventana del juego deja de escuchar: la nuestra la reemplaza
            LootFrame:UnregisterAllEvents()
            for _, e in ipairs({ 'LOOT_OPENED', 'LOOT_SLOT_CLEARED', 'LOOT_CLOSED', 'OPEN_MASTER_LOOT_LIST', 'UPDATE_MASTER_LOOT_LIST' }) do
                self:RegisterEvent(e)
            end
        end
        if db.tiradas then
            ancla = CreateFrame('Frame', 'DFTiradasAncla', UIParent)
            ancla:SetWidth(ANCHO_T)
            ancla:SetHeight(ALTO_T)
            ancla:SetMovable(true)
            ancla:SetClampedToScreen(true)
            -- De inicio, en el centro de la pantalla; el lugar ahora lo guarda el modo edición
            db.posicionTiradas = nil
            Colocar(ancla, 'posicionTiradas', 'CENTER', 0, 0)
            UIParent:UnregisterEvent('START_LOOT_ROLL')
            UIParent:UnregisterEvent('CANCEL_LOOT_ROLL')
            for i = 1, NUM_GROUP_LOOT_FRAMES or 4 do
                local g = _G['GroupLootFrame' .. i]
                if g then g:UnregisterEvent('CANCEL_LOOT_ROLL') end
            end
            for _, e in ipairs({ 'START_LOOT_ROLL', 'CANCEL_LOOT_ROLL', 'CHAT_MSG_LOOT' }) do self:RegisterEvent(e) end
            -- Las tiradas que seguían abiertas al recargar vuelven a salir (un momento después)
            local espera = 1
            local reloj = CreateFrame('Frame')
            reloj:SetScript('OnUpdate', function(r, t)
                espera = espera - t
                if espera > 0 then return end
                r:SetScript('OnUpdate', nil)
                pcall(Despojo.Recuperar)
            end)
        end
    elseif evento == 'LOOT_OPENED' then
        Despojo.Abrir(a1)
    elseif evento == 'LOOT_SLOT_CLEARED' then
        Despojo.Quitado(a1)
    elseif evento == 'LOOT_CLOSED' then
        Despojo.Cerrar()
    elseif evento == 'OPEN_MASTER_LOOT_LIST' then
        ToggleDropDownMenu(1, nil, GroupLootDropDown, elegido, 0, 0)
    elseif evento == 'UPDATE_MASTER_LOOT_LIST' then
        UIDropDownMenu_Refresh(GroupLootDropDown)
    elseif evento == 'START_LOOT_ROLL' then
        Despojo.Tirada(a1, a2)
    elseif evento == 'CANCEL_LOOT_ROLL' then
        Despojo.Cancelar(a1)
    elseif evento == 'CHAT_MSG_LOOT' then
        Despojo.Mensaje(a1)
    end
end)
