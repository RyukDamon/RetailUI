-- Vista previa de monturas y mascotas de compañía, como en Retail: Ctrl+clic en su objeto (bolsa,
-- enlace del chat, vendedor, subastas, botín) enseña el modelo en el probador (Probador.lua), o en una
-- ventana pequeña si está apagado. El probador de
-- 3.3.5 solo sirve para equipo, así que con estos objetos no hacía nada.
-- Qué criatura enseña cada objeto está en Datos\ColeccionesObjetos.lua.
-- Se puede quitar este archivo (con esos datos): no lo usa nadie más.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas

local Previa = {}
DF.ColeccionesPrevia = Previa

local ANCHO, ALTO = 320, 400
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

-- El icono grande detrás del modelo (para que nunca quede vacía) y el modelo, en «caja»
local function Contenido(caja)
    f.sinModelo = CreateFrame('Frame', nil, caja)
    f.sinModelo:SetAllPoints()
    f.icono = f.sinModelo:CreateTexture(nil, 'ARTWORK')
    f.icono:SetWidth(96); f.icono:SetHeight(96)
    f.icono:SetPoint('CENTER', 0, 20)
    f.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    f.aviso = f.sinModelo:CreateFontString(nil, 'OVERLAY', 'GameFontDisable')
    f.aviso:SetPoint('TOP', f.icono, 'BOTTOM', 0, -14)
    f.aviso:SetWidth(ANCHO - 60)
    f.aviso:SetText('Tu cliente aún no conoce este modelo.')

    -- El modelo, con la misma pieza que la ventana de monturas (Colecciones.lua)
    f.visor = DF.Colecciones.Visor(caja, function(m)
        m:SetPoint('TOPLEFT', 6, -6)
        m:SetPoint('BOTTOMRIGHT', -6, 6)
        m:SetFrameLevel(f.sinModelo:GetFrameLevel() + 2)
    end)
    f.Centrar = function()
        f.visor:Olvidar()
        f.modelo = f.visor:Mostrar(f.criatura, f.tipo)
    end
end

-- El nombre y «Ya la tienes», por encima del modelo
local function Textos(padre)
    f.nombre = padre:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    f.tienes = padre:CreateFontString(nil, 'OVERLAY', 'GameFontGreen')
    f.tienes:SetText('Ya la tienes')
end

local function EnProbador() return DF.Probador and DF.Probador.Activo() end

-- Dentro del recuadro del probador (Probador.lua)
local function CrearDentro()
    f = CreateFrame('Frame', 'DFColeccionesPrevia', DF.Probador.Caja())
    f:SetAllPoints()
    Contenido(f)
    f.textos = CreateFrame('Frame', nil, f)
    f.textos:SetAllPoints()
    f.textos:SetFrameLevel(f:GetFrameLevel() + 10)
    Textos(f.textos)
    f.nombre:SetPoint('TOPLEFT', f, 'TOPLEFT', 58, 24) -- en la franja de arriba del recuadro
    f.nombre:SetPoint('TOPRIGHT', f, 'TOPRIGHT', -4, 24)
    f.tienes:SetPoint('BOTTOM', 0, 10)
end

-- Sin el probador (apagado o quitado): una ventanita propia
local function CrearSuelta()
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
    Contenido(f.caja)
    Textos(f)
    f.nombre:SetPoint('TOPLEFT', 66, -34)
    f.nombre:SetPoint('TOPRIGHT', -12, -34)
    f.tienes:SetPoint('BOTTOM', 0, 11)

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
end

local function Crear()
    if f then return f end
    if EnProbador() then CrearDentro() else CrearSuelta() end
    return f
end

Previa.Ventana = function() return f end

-- Abre la vista si el objeto es una montura o mascota; si no, no hace nada
function Previa.Abrir(enlace)
    local tipo, criatura, id = Previa.De(enlace)
    if not (tipo and DF.Colecciones) then return end
    Crear()
    local icono = GetItemIcon(id) or 'Interface\\Icons\\INV_Misc_QuestionMark'
    local nombre = GetItemInfo(id) or tostring(enlace):match('%[(.-)%]') or ''
    f.icono:SetTexture(icono)
    f.nombre:SetText(nombre)
    if LaTienes(tipo, criatura) then f.tienes:Show() else f.tienes:Hide() end
    if EnProbador() then
        DF.Probador.Criatura(f, icono)
    else
        if f.retrato then SetPortraitToTexture(f.retrato, icono) end
        f:Show()
    end

    f.criatura, f.tipo = criatura, tipo
    f.sinModelo:Show()
    f.aviso:Hide()
    f.modelo = f.visor:Mostrar(criatura, tipo)
    f.espera = 0
    f:SetScript('OnUpdate', Revisar)
    Revisar(f, 0)
    return true
end

-- Con lo que no es equipo, el probador del juego no hace nada: se añade detrás, sin cambiarlo
if hooksecurefunc and DressUpItemLink then
    hooksecurefunc('DressUpItemLink', Previa.Abrir)
end
