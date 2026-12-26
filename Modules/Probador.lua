-- Probador como en Retail: viste la ventana del juego (DressUpFrame, con su DressUpModel) sin
-- sustituirla, así DressUpItemLink y los demás addons siguen usando las mismas. Modelo grande que se
-- gira arrastrando y se acerca con la rueda, cinco botones de vista, el fondo de tu clase y, a la
-- derecha, la lista de lo que lleva puesto el modelo: clic en una pieza para quitarla o reponerla.
-- Se apaga en /df (tras /reload queda la ventana del juego como era). Se puede quitar este archivo
-- con Textures\Probador: la vista previa de monturas usa entonces su propia ventanita.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas

local Probador = {}
DF.Probador = Probador

local ANCHO, ALTO = 350, 460
local ANCHO_LISTA, ALTO_FILA = 210, 22
local ZOOM, GIRO = 0.3, 0.3 -- lo que acerca y gira cada pulsación
local RUTA = 'Interface\\AddOns\\RetailUI\\Textures\\Probador\\'
local ARTE = { 1, 1, 478, 500 } -- parte con dibujo de los fondos de 512 x 512: x, y, ancho, alto
-- Clases con fondo propio; el caballero de la Muerte usa el de su raza
local CON_FONDO = { WARRIOR = true, PALADIN = true, HUNTER = true, ROGUE = true, PRIEST = true,
    SHAMAN = true, MAGE = true, WARLOCK = true, DRUID = true }

local HUECOS = { 'Head', 'Shoulder', 'Back', 'Chest', 'Shirt', 'Tabard', 'Wrist', 'Hands', 'Waist', 'Legs',
    'Feet', 'MainHand', 'SecondaryHand', 'Ranged' }
local DONDE = {
    INVTYPE_HEAD = 'Head', INVTYPE_SHOULDER = 'Shoulder', INVTYPE_CLOAK = 'Back', INVTYPE_CHEST = 'Chest',
    INVTYPE_ROBE = 'Chest', INVTYPE_BODY = 'Shirt', INVTYPE_TABARD = 'Tabard', INVTYPE_WRIST = 'Wrist',
    INVTYPE_HAND = 'Hands', INVTYPE_WAIST = 'Waist', INVTYPE_LEGS = 'Legs', INVTYPE_FEET = 'Feet',
    INVTYPE_WEAPON = 'MainHand', INVTYPE_2HWEAPON = 'MainHand', INVTYPE_WEAPONMAINHAND = 'MainHand',
    INVTYPE_WEAPONOFFHAND = 'SecondaryHand', INVTYPE_SHIELD = 'SecondaryHand',
    INVTYPE_HOLDABLE = 'SecondaryHand', INVTYPE_RANGED = 'Ranged', INVTYPE_RANGEDRIGHT = 'Ranged',
    INVTYPE_THROWN = 'Ranged',
}

-- El juego no dice qué lleva puesto el modelo ni deja quitar un solo hueco (3.3.5 solo tiene
-- TryOn, Undress y Dress): se lleva la cuenta mirando esas llamadas
local puestos, quitados, desnudo = {}, {}, false
local propio = false -- las llamadas de este archivo no se cuentan
local listo = false
local f, db

local function Ajustes()
    if db or not DF.db then return db end
    db = DF.db:RegisterNamespace('Probador', { profile = { activado = true, lista = true } }).profile
    return db
end

function Probador.Activo() return listo end
function Probador.Encendido() return Ajustes() and db.activado and true or false end

-- Se aplica al recargar: así apagado no queda nada cambiado en la ventana del juego
function Probador.Activar(valor)
    if not Ajustes() then return end
    db.activado = valor and true or false
    if db.activado ~= listo then H.Aviso('el cambio del probador se aplica al escribir /reload.') end
end

-----------------------------------
-- Lo puesto en el modelo

local function HuecoDe(enlace)
    local lugar = select(9, GetItemInfo(enlace))
    return lugar and DONDE[lugar], lugar
end

-- Lo que se ve de lo que llevas: si el hueco está transfigurado, el juego da el número de la
-- apariencia, distinto del que va en el enlace
local function Llevado(hueco)
    local i = GetInventorySlotInfo(hueco .. 'Slot')
    local enlace = GetInventoryItemLink('player', i)
    local numero = enlace and GetInventoryItemID and GetInventoryItemID('player', i)
    if numero and numero > 0 and numero ~= tonumber(enlace:match('item:(%d+)')) then return 'item:' .. numero end
    return enlace
end

-- El enlace que corresponde a un hueco: lo probado o, si no se desnudó, lo que llevas
local function Pieza(hueco)
    if puestos[hueco] then return puestos[hueco] end
    if desnudo then return nil end
    return Llevado(hueco)
end
Probador.Pieza = Pieza
function Probador.Quitada(hueco) return quitados[hueco] and true or false end

local function Cazador() return select(2, UnitClass('player')) == 'HUNTER' end

local REINTENTO, PACIENCIA = 0.5, 6
local escaner

-- ¿Falta alguna pieza por llegar al cliente? Se le pide al servidor
local function Faltan(piezas)
    local falta = false
    for _, enlace in pairs(piezas) do
        if not GetItemInfo(enlace) then
            falta = true
            escaner = escaner or CreateFrame('GameTooltip', 'DFProbadorEscaner', nil, 'GameTooltipTemplate')
            escaner:SetOwner(WorldFrame, 'ANCHOR_NONE')
            escaner:SetHyperlink(enlace:match('item:[%-?%d:]+') or enlace)
        end
    end
    return falta
end

local Repetir, PintarLista -- más abajo

-- Una apariencia o una pieza ajena pueden no estar aún en el cliente: se vuelve a intentar
local function Reintentar(piezas)
    if not Faltan(piezas) then return end
    local pasado, total = 0, 0
    f.pendiente:SetScript('OnUpdate', function(self, t)
        pasado, total = pasado + (t or 0), total + (t or 0)
        if pasado < REINTENTO then return end
        pasado = 0
        if not Faltan(piezas) or total >= PACIENCIA then self:SetScript('OnUpdate', nil) end
        Repetir(true)
        PintarLista()
    end)
end

-- Desnuda el modelo y vuelve a probarle todo menos lo quitado. Las armas, derecha y luego izquierda;
-- la de distancia, si se probó o si eres cazador y no probaste otra arma
function Repetir(reintento)
    local m, probadas = DressUpModel, {}
    propio = true
    m:Undress()
    for _, h in ipairs(HUECOS) do
        local enlace = Pieza(h)
        local vale = h ~= 'Ranged' or puestos.Ranged
            or (Cazador() and not (puestos.MainHand or puestos.SecondaryHand))
        if enlace and vale and not quitados[h] then
            m:TryOn(enlace)
            probadas[#probadas + 1] = enlace
        end
    end
    propio = false
    if not reintento then Reintentar(probadas) end
end

local function Olvidar(sinNada)
    puestos, quitados, desnudo = {}, {}, sinNada and true or false
    if f then f.pendiente:SetScript('OnUpdate', nil) end
end

local function AlProbar(enlace)
    if propio or not enlace then return end
    if type(enlace) == 'number' then enlace = 'item:' .. enlace end
    local hueco, lugar = HuecoDe(enlace)
    if not hueco then Probador.Equipo() return end
    puestos[hueco], quitados[hueco] = enlace, nil
    if hueco == 'MainHand' or hueco == 'SecondaryHand' then puestos.Ranged = nil end
    if lugar == 'INVTYPE_2HWEAPON' then
        puestos.SecondaryHand, quitados.SecondaryHand = nil, true
    elseif hueco == 'SecondaryHand' then
        local arma = Pieza('MainHand')
        if arma and select(2, HuecoDe(arma)) == 'INVTYPE_2HWEAPON' then quitados.MainHand = true end
    end
    Probador.Equipo() -- si se veía una montura, vuelve el personaje
end

-- Quitar o reponer una pieza
function Probador.Alternar(hueco)
    if not Pieza(hueco) then return end
    quitados[hueco] = not quitados[hueco] or nil
    Repetir()
    PintarLista()
end

-----------------------------------
-- La lista

local function Fila(i)
    local b = CreateFrame('Button', nil, f.lista)
    b:SetHeight(ALTO_FILA)
    b:SetPoint('TOPLEFT', 8, -8 - (i - 1) * ALTO_FILA)
    b:SetPoint('RIGHT', f.lista, 'RIGHT', -8, 0)
    b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetWidth(18); b.icono:SetHeight(18)
    b.icono:SetPoint('LEFT', 1, 0)
    b.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.nombre = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    b.nombre:SetPoint('LEFT', b.icono, 'RIGHT', 6, 0)
    b.nombre:SetPoint('RIGHT', b, 'RIGHT', -2, 0)
    b.nombre:SetHeight(12)
    b.nombre:SetJustifyH('LEFT')
    b:SetScript('OnClick', function(self)
        local enlace = Pieza(self.hueco)
        if not enlace then return end
        if IsModifiedClick and IsModifiedClick('CHATLINK') and ChatEdit_InsertLink then
            ChatEdit_InsertLink(enlace)
        elseif IsModifiedClick and IsModifiedClick('DRESSUP') and DressUpItemLink then
            DressUpItemLink(enlace)
        else
            Probador.Alternar(self.hueco)
        end
    end)
    b:SetScript('OnEnter', function(self)
        local enlace = Pieza(self.hueco)
        if not enlace then return end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetHyperlink(enlace)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    f.filas[i] = b
    return b
end

function PintarLista()
    if not (f and f.lista:IsShown()) then return end
    local n = 0
    for _, h in ipairs(HUECOS) do
        local enlace = Pieza(h)
        if enlace then
            n = n + 1
            local b = f.filas[n] or Fila(n)
            local nombre, _, calidad, _, _, _, _, _, _, icono = GetItemInfo(enlace)
            b.hueco = h
            b.icono:SetTexture(icono or 'Interface\\Icons\\INV_Misc_QuestionMark')
            b.nombre:SetText(nombre or tostring(enlace):match('%[(.-)%]') or 'Cargando...')
            local color = calidad and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[calidad]
            if quitados[h] then
                b.nombre:SetTextColor(0.5, 0.5, 0.5)
            elseif color then
                b.nombre:SetTextColor(color.r, color.g, color.b)
            else
                b.nombre:SetTextColor(1, 1, 1)
            end
            b.icono:SetDesaturated(quitados[h] and true or false)
            b:Show()
        end
    end
    for i = n + 1, #f.filas do f.filas[i]:Hide() end
    f.lista:SetHeight(16 + math.max(1, n) * ALTO_FILA)
    if n == 0 then f.vacia:Show() else f.vacia:Hide() end
end

local function MostrarLista()
    local si = db.lista
    if si then f.lista:Show() else f.lista:Hide() end
    -- Contando la lista, el orden de ventanas no le pone otra encima
    DressUpFrame:SetHitRectInsets(0, si and -(ANCHO_LISTA + 4) or 0, 0, 0)
    PintarLista()
    if DF.Orden then DF.Orden.Ordenar() end
end

-----------------------------------
-- Vista

function Probador.Modelo()
    if f and f.criatura then return f.criatura.modelo end
    return DressUpModel
end

local function Girar(cuanto)
    local m = Probador.Modelo()
    if not m then return end
    m.rotation = (tonumber(m.rotation) or 0) + cuanto
    m:SetFacing(m.rotation)
end

local function Acercar(cuanto)
    local m, P = Probador.Modelo(), DF.PersonajeModelo
    if m and P then P.Zoom(m, P.Estado(m) + cuanto) end
end

local function Centrar()
    if f.criatura then
        f.criatura.Centrar()
    elseif DF.PersonajeModelo then
        DF.PersonajeModelo.Reiniciar(DressUpModel)
    end
end

local VISTA = {
    { 'Interface\\Minimap\\UI-Minimap-ZoomInButton-Up', 'Acercar', function() Acercar(ZOOM) end },
    { 'Interface\\Minimap\\UI-Minimap-ZoomOutButton-Up', 'Alejar', function() Acercar(-ZOOM) end },
    { 'Interface\\Buttons\\UI-RotationLeft-Button-Up', 'Girar a la izquierda', function() Girar(GIRO) end },
    { 'Interface\\Buttons\\UI-RotationRight-Button-Up', 'Girar a la derecha', function() Girar(-GIRO) end },
    { 'Interface\\PaperDollInfoFrame\\UI-GearManager-Undo', 'Restablecer la vista', function() Centrar() end },
}

-----------------------------------
-- El fondo de la clase, recortado para llenar el recuadro sin deformarse

local function Fondo()
    local _, clase = UnitClass('player')
    if not CON_FONDO[clase or ''] then
        f.fondo:Hide()
        if DF.PersonajeModelo then DF.PersonajeModelo.Fondo(DressUpModel, 'player', f.caja, 4) end
        return
    end
    local ancho, alto = ANCHO - 14 - 8, ALTO - 96 - 8
    local x, y, w, h = ARTE[1], ARTE[2], ARTE[3], ARTE[4]
    local s = math.max(ancho / w, alto / h)
    local vw, vh = ancho / s, alto / s
    x, y = x + (w - vw) / 2, y + (h - vh) / 2
    f.fondo:SetTexture(RUTA .. clase:lower())
    f.fondo:SetTexCoord(x / 512, (x + vw) / 512, y / 512, (y + vh) / 512)
    f.fondo:Show()
end

-----------------------------------
-- Monturas y mascotas: en el mismo recuadro, en lugar del personaje (las pone ColeccionesPrevia.lua)

-- Quita lo de la criatura y deja las cosas del equipo, sin tocar el modelo
local function SinCriatura()
    if not (f and f.criatura) then return false end
    local marco = f.criatura
    f.criatura = nil
    marco:Hide()
    DressUpModel:Show()
    DressUpFrameResetButton:Show()
    f.botonLista:Show()
    return true
end

function Probador.Caja() return f and f.caja end

function Probador.Abrir()
    if not DressUpFrame:IsShown() then
        DressUpFrame:Show()
        DressUpModel:SetUnit('player')
    end
end

function Probador.Criatura(marco, icono)
    Probador.Abrir()
    f.criatura = marco
    DressUpModel:Hide()
    DressUpFrameResetButton:Hide()
    f.botonLista:Hide()
    f.lista:Hide()
    DressUpFrame:SetHitRectInsets(0, 0, 0, 0)
    marco:Show()
    if f.retrato then SetPortraitToTexture(f.retrato, icono) end
end

-- De vuelta al personaje, con lo que ya se le había probado
function Probador.Equipo()
    if not SinCriatura() then return end
    if f.retrato then SetPortraitTexture(f.retrato, 'player') end
    propio = true
    DressUpModel:SetUnit('player')
    propio = false
    if desnudo or next(puestos) or next(quitados) then Repetir() end
    MostrarLista()
end

-----------------------------------
-- Ponerle un equipo entero (el de la inspección)

-- «piezas»: { hueco = enlace }. El personaje queda solo con ellas; los huecos sin modelo no cuentan
function Probador.Poner(piezas)
    if not listo then return end
    Probador.Abrir()
    Probador.Equipo()
    Olvidar(true)
    local suyas = {}
    for _, h in ipairs(HUECOS) do suyas[h] = piezas[h] end
    for h, enlace in pairs(suyas) do puestos[h] = enlace end
    Repetir()
    PintarLista()
end

-----------------------------------
-- La ventana

local function AlAbrir()
    local d = DressUpFrame
    -- Con el mapa a pantalla completa, por delante de él
    d:SetFrameStrata(WorldMapFrame and WorldMapFrame:IsShown() and 'FULLSCREEN_DIALOG' or 'HIGH')
    if f.retrato then SetPortraitTexture(f.retrato, 'player') end
    Fondo()
    PintarLista()
end

local function Vestir()
    local d = DressUpFrame
    f = { filas = {} }
    Probador.partes = f

    -- El arte viejo, escondido (con los cuatro fondos de raza y las instrucciones)
    for _, r in ipairs({ d:GetRegions() }) do r:Hide() end
    -- Las flechas viejas, ocultas pero sin quitar: Model_OnUpdate las consulta por su nombre
    DressUpModelRotateLeftButton:Hide()
    DressUpModelRotateRightButton:Hide()

    d:SetWidth(ANCHO); d:SetHeight(ALTO)
    d:SetScale(1)
    d:SetToplevel(true)
    d:SetClampedToScreen(true)
    d:ClearAllPoints()
    d:SetPoint('CENTER', UIParent, 'CENTER', 0, 20)
    d:EnableMouse(true)
    d:SetMovable(true)
    d:RegisterForDrag('LeftButton')
    d:SetScript('OnDragStart', function(self) self:StartMoving() end)
    d:SetScript('OnDragStop', function(self) self:StopMovingOrSizing() end)
    f.retrato = H.Material(d, true)
    local nivel = d:GetFrameLevel()

    f.caja = CreateFrame('Frame', nil, d)
    f.caja:SetPoint('TOPLEFT', 8, -62)
    f.caja:SetPoint('BOTTOMRIGHT', -6, 34)
    f.caja:SetFrameLevel(nivel + 1)
    H.Interior(f.caja, true)
    f.fondo = f.caja:CreateTexture(nil, 'ARTWORK')
    f.fondo:SetPoint('TOPLEFT', 4, -4)
    f.fondo:SetPoint('BOTTOMRIGHT', -4, 4)

    local m = DressUpModel
    m:ClearAllPoints()
    m:SetPoint('TOPLEFT', f.caja, 'TOPLEFT', 4, -4)
    m:SetPoint('BOTTOMRIGHT', f.caja, 'BOTTOMRIGHT', -4, 4)
    m:SetFrameLevel(nivel + 3)
    if DF.PersonajeModelo then DF.PersonajeModelo.Enganchar(m) end

    -- Título, botones y X por encima del borde de metal
    f.arriba = CreateFrame('Frame', nil, d)
    f.arriba:SetAllPoints()
    f.arriba:SetFrameLevel(nivel + 12)
    f.titulo = f.arriba:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    f.titulo:SetPoint('TOPLEFT', 58, -6)
    f.titulo:SetPoint('TOPRIGHT', -24, -6)
    f.titulo:SetText('Probador')
    d.arriba, d.cerrar = f.arriba, DressUpFrameCloseButton
    DressUpFrameCloseButton:ClearAllPoints()
    DressUpFrameCloseButton:SetPoint('TOPRIGHT', d, 'TOPRIGHT', 4, 4)
    DressUpFrameCloseButton:SetFrameLevel(nivel + 14)

    DressUpFrameCancelButton:ClearAllPoints()
    DressUpFrameCancelButton:SetPoint('BOTTOMRIGHT', d, 'BOTTOMRIGHT', -8, 7)
    DressUpFrameCancelButton:SetText('Cerrar')
    DressUpFrameCancelButton:SetFrameLevel(nivel + 13)
    DressUpFrameResetButton:ClearAllPoints()
    DressUpFrameResetButton:SetPoint('RIGHT', DressUpFrameCancelButton, 'LEFT', -2, 0)
    DressUpFrameResetButton:SetWidth(96)
    DressUpFrameResetButton:SetText('Restablecer')
    DressUpFrameResetButton:SetFrameLevel(nivel + 13)

    f.vista = {}
    for i, v in ipairs(VISTA) do
        local b = H.Boton(f.arriba, v[1], v[2], v[3])
        b:SetWidth(24); b:SetHeight(24)
        b:SetPoint('TOP', f.caja, 'TOP', (i - 3) * 27, -8)
        f.vista[i] = b
    end

    f.botonLista = H.Boton(f.arriba, 'Interface\\Buttons\\UI-GuildButton-PublicNote-Up', 'Mostrar u ocultar las piezas', function()
        db.lista = not db.lista
        MostrarLista()
    end)
    f.botonLista:SetWidth(22); f.botonLista:SetHeight(22)
    f.botonLista:SetPoint('TOPRIGHT', d, 'TOPRIGHT', -12, -32)

    f.lista = CreateFrame('Frame', nil, d)
    f.lista:SetWidth(ANCHO_LISTA)
    f.lista:SetPoint('TOPLEFT', d, 'TOPRIGHT', 2, -24)
    f.lista:EnableMouse(true)
    f.lista:SetBackdrop({ bgFile = 'Interface\\Tooltips\\UI-Tooltip-Background',
        edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border', tile = true, tileSize = 16, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    f.lista:SetBackdropColor(0.03, 0.03, 0.035, 0.97)
    f.lista:SetBackdropBorderColor(0.75, 0.75, 0.75, 1)
    f.vacia = f.lista:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    f.vacia:SetPoint('CENTER')
    f.vacia:SetText('Sin piezas puestas')

    f.pendiente = CreateFrame('Frame', nil, d)

    hooksecurefunc(m, 'TryOn', function(_, enlace) AlProbar(enlace); PintarLista() end)
    hooksecurefunc(m, 'Dress', function() if not propio then Olvidar(); PintarLista() end end)
    hooksecurefunc(m, 'Undress', function() if not propio then Olvidar(true); PintarLista() end end)
    hooksecurefunc(m, 'SetUnit', function() if not propio then Olvidar(); PintarLista() end end)

    d:HookScript('OnShow', AlAbrir)
    -- Lo probado dura mientras la ventana siga abierta (ocultar la interfaz con Alt+Z no la cierra)
    d:HookScript('OnHide', function(self)
        if self:IsShown() then return end
        Olvidar()
        if SinCriatura() then MostrarLista() end
    end)
    d:RegisterEvent('UNIT_INVENTORY_CHANGED')
    d:SetScript('OnEvent', function(self, _, unidad) if unidad == 'player' and self:IsShown() then PintarLista() end end)

    -- Fuera de los paneles del juego, que cerraban las subastas o corrían otras ventanas: es una
    -- más de las nuestras, con su candado, y se cierra con Escape
    if UIPanelWindows then UIPanelWindows.DressUpFrame = nil end
    tinsert(UISpecialFrames, 'DressUpFrame')
    if DF.Orden and DF.Orden.Nuestra then DF.Orden.Nuestra('DressUpFrame', 'probador', 6) end
    MostrarLista()
end

-- La casa de subastas trae otro probador pegado a su ventana (Blizzard_AuctionUI cambia
-- DressUpItemLink para usarlo): con la subasta abierta, también se usa este
local subastasHecho = false
local function Subastas()
    if subastasHecho or not (listo and AuctionDressUpFrame and DressUpItemLink) then return end
    subastasHecho = true
    local anterior = DressUpItemLink
    DressUpItemLink = function(enlace)
        if not (enlace and AuctionFrame and AuctionFrame:IsShown()) then return anterior(enlace) end
        if IsDressableItem(enlace) then
            Probador.Abrir()
            DressUpModel:TryOn(enlace)
        elseif DF.ColeccionesPrevia then
            DF.ColeccionesPrevia.Abrir(enlace)
        end
    end
end

local function Iniciar()
    if listo or not (DressUpFrame and DressUpModel and Probador.Encendido()) then return end
    listo = true
    Vestir()
end
Probador.Iniciar = Iniciar

local arranque = CreateFrame('Frame')
arranque:RegisterEvent('PLAYER_LOGIN')
arranque:RegisterEvent('ADDON_LOADED')
arranque:SetScript('OnEvent', function(self, evento)
    if evento == 'PLAYER_LOGIN' then
        self:UnregisterEvent('PLAYER_LOGIN')
        Iniciar()
    end
    Subastas()
end)
