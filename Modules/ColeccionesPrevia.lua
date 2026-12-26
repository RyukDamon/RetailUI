-- Vista previa de monturas y mascotas de compañía, como en Retail: Ctrl+clic en su objeto (bolsa,
-- enlace del chat, vendedor, subastas, botín) abre una ventana pequeña con el modelo. El probador de
-- 3.3.5 solo sirve para equipo, así que con estos objetos no hacía nada. En las bolsas y el banco
-- también con Mayús+clic derecho.
-- Qué criatura enseña cada objeto está en Datos\ColeccionesObjetos.lua.
-- Se puede quitar este archivo (con esos datos): no lo usa nadie más.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas

local Previa = {}
DF.ColeccionesPrevia = Previa

local ANCHO, ALTO = 320, 400
local GIRO = 0.4
local ESPERA = 1       -- segundos que se espera a que cargue el modelo antes de decir que no está

local f

-- Tipo y criatura de un enlace (o número) de objeto
function Previa.De(enlace)
    local datos = DF.ColeccionesObjetos
    if not (datos and enlace) then return end
    local id = tonumber(enlace) or tonumber(tostring(enlace):match('item:(%d+)'))
    if not id then return end
    for _, tipo in ipairs({ 'MOUNT', 'CRITTER' }) do
        local criatura = datos[tipo][id]
        if criatura then return tipo, criatura, id end
    end
end

local function LaTienes(tipo, criatura)
    for i = 1, GetNumCompanions(tipo) or 0 do
        if GetCompanionInfo(tipo, i) == criatura then return true end
    end
end

-- El cliente solo dibuja criaturas que ya conoce (no las pide al servidor): se sabe que cargó
-- cuando el modelo tiene archivo
local function Cargado()
    local ruta = f.modelo.GetModel and f.modelo:GetModel()
    return ruta ~= nil and ruta ~= ''
end

local function Revisar(self, pasado)
    if Cargado() then
        f.sinModelo:Hide()
        self:SetScript('OnUpdate', nil)
        return
    end
    self.espera = self.espera + (pasado or 0)
    if self.espera >= ESPERA then
        f.aviso:Show()
        self:SetScript('OnUpdate', nil)
    end
end

-- El marco de cada criatura, que se reutiliza. No se limpia uno para cargar otra (a la ventana del
-- juego no le hace falta y quizá sea lo que dejaba a los gnomos en blanco), así que con un solo marco
-- quedaría la ruta del modelo anterior y no se sabría si la nueva cargó
local function Modelo(criatura)
    local m = f.modelos[criatura]
    if not m then
        m = CreateFrame('DressUpModel', nil, f.caja)
        m:SetPoint('TOPLEFT', 6, -6)
        m:SetPoint('BOTTOMRIGHT', -6, 6)
        m:SetFrameLevel(f.sinModelo:GetFrameLevel() + 2)
        if DF.Colecciones then DF.Colecciones.Limites(m) end
        if DF.PersonajeModelo then DF.PersonajeModelo.Enganchar(m) end
        f.modelos[criatura] = m
    end
    if f.modelo and f.modelo ~= m then f.modelo:Hide() end
    f.modelo = m
    m.criatura = criatura
    m:Show()
    return m
end

local function Crear()
    if f then return f end
    f = CreateFrame('Frame', 'DFColeccionesPrevia', UIParent)
    f:SetWidth(ANCHO); f:SetHeight(ALTO)
    f:SetFrameStrata('FULLSCREEN_DIALOG') -- también sobre el mapa y las ventanas
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag('LeftButton')
    f:SetScript('OnDragStart', function(self) self:StartMoving() end)
    f:SetScript('OnDragStop', function(self) self:StopMovingOrSizing() end)
    f:SetPoint('CENTER', UIParent, 'CENTER', 180, 40)
    f.retrato = H.Material(f, true)
    tinsert(UISpecialFrames, 'DFColeccionesPrevia')

    f.caja = CreateFrame('Frame', nil, f)
    f.caja:SetPoint('TOPLEFT', 8, -62)
    f.caja:SetPoint('BOTTOMRIGHT', -8, 30)
    H.Interior(f.caja, true)

    -- Detrás del modelo: el icono grande, para que nunca quede vacía
    f.sinModelo = CreateFrame('Frame', nil, f.caja)
    f.sinModelo:SetAllPoints()
    f.icono = f.sinModelo:CreateTexture(nil, 'ARTWORK')
    f.icono:SetWidth(96); f.icono:SetHeight(96)
    f.icono:SetPoint('CENTER', 0, 20)
    f.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    f.aviso = f.sinModelo:CreateFontString(nil, 'OVERLAY', 'GameFontDisable')
    f.aviso:SetPoint('TOP', f.icono, 'BOTTOM', 0, -14)
    f.aviso:SetWidth(ANCHO - 60)
    f.aviso:SetText('Tu cliente aún no conoce este modelo.')

    f.modelos = {} -- uno por criatura (ver Modelo)

    f.nombre = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    f.nombre:SetPoint('TOPLEFT', 66, -34)
    f.nombre:SetPoint('TOPRIGHT', -12, -34)
    f.tienes = f:CreateFontString(nil, 'OVERLAY', 'GameFontGreen')
    f.tienes:SetPoint('BOTTOM', 0, 11)
    f.tienes:SetText('Ya la tienes')

    f.arriba = CreateFrame('Frame', nil, f)
    f.arriba:SetAllPoints()
    f.arriba:SetFrameLevel(f:GetFrameLevel() + 12)
    f.titulo = f.arriba:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    f.titulo:SetPoint('TOPLEFT', 58, -6)
    f.titulo:SetPoint('TOPRIGHT', -24, -6)
    f.titulo:SetText('Vista previa')
    f.cerrar = CreateFrame('Button', nil, f.arriba, 'UIPanelCloseButton')
    f.cerrar:SetPoint('TOPRIGHT', 4, 4)
    f.cerrar:SetScript('OnClick', function() f:Hide() end)
    f:Hide()
    return f
end

Previa.Ventana = function() return f end

-- Abre la vista si el objeto es una montura o mascota; si no, no hace nada
function Previa.Abrir(enlace)
    local tipo, criatura, id = Previa.De(enlace)
    if not tipo then return end
    Crear()
    local icono = GetItemIcon(id) or 'Interface\\Icons\\INV_Misc_QuestionMark'
    local nombre = GetItemInfo(id) or tostring(enlace):match('%[(.-)%]') or ''
    f.icono:SetTexture(icono)
    if f.retrato then SetPortraitToTexture(f.retrato, icono) end
    f.nombre:SetText(nombre)
    if LaTienes(tipo, criatura) then f.tienes:Show() else f.tienes:Hide() end
    f:Show()

    local m = Modelo(criatura)
    f.sinModelo:Show()
    f.aviso:Hide()
    m:SetCreature(criatura)
    local Col = DF.Colecciones
    if DF.PersonajeModelo then
        local acercar, alto = 0, 0
        if Col then acercar, alto = Col.Encuadre(criatura, tipo) end
        DF.PersonajeModelo.Reiniciar(m, acercar, alto)
    end
    m.rotation = GIRO
    m:SetFacing(GIRO)
    f.espera = 0
    f:SetScript('OnUpdate', Revisar)
    Revisar(f, 0)
    return true
end

-- Con lo que no es equipo, el probador del juego no hace nada: se añade detrás, sin cambiarlo
if hooksecurefunc and DressUpItemLink then
    hooksecurefunc('DressUpItemLink', Previa.Abrir)
end

-----------------------------------
-- Mayús+clic derecho en las bolsas y el banco (la mochila del addon usa los botones del juego).
-- Se añade detrás del clic modificado del juego, que no usa ni aprende el objeto; su acción con
-- esa combinación, engarzar gemas, no hace nada en una montura o mascota y sigue igual en lo demás
local function Combinacion(boton)
    return boton == 'RightButton' and IsShiftKeyDown() and not IsControlKeyDown()
end

if hooksecurefunc and ContainerFrameItemButton_OnModifiedClick then
    hooksecurefunc('ContainerFrameItemButton_OnModifiedClick', function(self, boton)
        if Combinacion(boton) then Previa.Abrir(GetContainerItemLink(self:GetParent():GetID(), self:GetID())) end
    end)
end
-- Las casillas del propio banco
if hooksecurefunc and BankFrameItemButtonGeneric_OnModifiedClick then
    hooksecurefunc('BankFrameItemButtonGeneric_OnModifiedClick', function(self, boton)
        if Combinacion(boton) and not self.isBag then
            Previa.Abrir(GetContainerItemLink(BANK_CONTAINER, self:GetID()))
        end
    end)
end

-- La línea en la ayuda emergente de esos objetos
local function Pista(tt, enlace)
    if not Previa.De(enlace) then return end
    tt:AddLine('Mayús+clic derecho: vista previa', 0.6, 0.6, 0.6)
    tt:Show()
end

if hooksecurefunc and GameTooltip and GameTooltip.SetBagItem then
    hooksecurefunc(GameTooltip, 'SetBagItem', function(tt, bolsa, ranura)
        Pista(tt, GetContainerItemLink(bolsa, ranura))
    end)
    -- Las casillas del banco se describen como huecos del personaje
    hooksecurefunc(GameTooltip, 'SetInventoryItem', function(tt, unidad, hueco)
        if not BankButtonIDToInvSlotID then return end
        local casilla = hueco - BankButtonIDToInvSlotID(1) + 1
        if unidad == 'player' and casilla >= 1 and casilla <= (NUM_BANKGENERIC_SLOTS or 28) then
            Pista(tt, GetInventoryItemLink(unidad, hueco))
        end
    end)
end
