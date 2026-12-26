-- Herramienta de pruebas de los modelos de mascotas; se puede quitar sin romper nada.
-- /pruebamascota [criatura]: la misma criatura (por defecto un gnomo del Padre Invierno, 15698) en
-- seis recuadros cargados de formas distintas, para ver en el juego cuál la dibuja bien.
-- /encuadre: escribe en el chat la criatura de la ventana abierta y cómo está encuadrada, para
-- afinar Datos\ColeccionesEncuadre.lua con la rueda y el botón derecho.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas

local Prueba = {}
DF.ColeccionesPrueba = Prueba

local ANCHO_CAJA, ALTO_CAJA = 200, 230
local CRIATURA = 15698
local REPETIR = 0.5
-- Cada forma de cargarlo: tipo de marco, si se limpia antes, si se repite y si se coloca
local FORMAS = {
    { 'A) PlayerModel con ClearModel', 'PlayerModel', limpiar = true },
    { 'B) PlayerModel sin limpiar', 'PlayerModel' },
    { 'C) DressUpModel sin limpiar', 'DressUpModel' },
    { 'D) DressUpModel con ClearModel', 'DressUpModel', limpiar = true },
    { 'E) Como C, repitiendo a 0,5 s', 'DressUpModel', repetir = true },
    { 'F) Como C, sin colocar', 'DressUpModel', suelto = true },
}

local f

local function Cargar(m, forma, criatura)
    if forma.limpiar and m.ClearModel then m:ClearModel() end
    m:SetCreature(criatura)
    if not forma.suelto then
        m:SetPosition(0, 0, 0)
        m:SetFacing(0.4)
    end
end

local function Crear()
    if f then return f end
    f = CreateFrame('Frame', 'DFPruebaMascota', UIParent)
    f:SetWidth(3 * ANCHO_CAJA + 40); f:SetHeight(2 * ALTO_CAJA + 80)
    f:SetFrameStrata('FULLSCREEN_DIALOG')
    f:SetPoint('CENTER')
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag('LeftButton')
    f:SetScript('OnDragStart', function(self) self:StartMoving() end)
    f:SetScript('OnDragStop', function(self) self:StopMovingOrSizing() end)
    H.Material(f)
    tinsert(UISpecialFrames, 'DFPruebaMascota')
    f.titulo = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    f.titulo:SetPoint('TOP', 0, -6)
    f.cerrar = CreateFrame('Button', nil, f, 'UIPanelCloseButton')
    f.cerrar:SetPoint('TOPRIGHT', 4, 4)
    f.cerrar:SetFrameLevel(f:GetFrameLevel() + 12)
    f.cajas = {}
    for i, forma in ipairs(FORMAS) do
        local c = CreateFrame('Frame', nil, f)
        c:SetWidth(ANCHO_CAJA); c:SetHeight(ALTO_CAJA)
        c:SetPoint('TOPLEFT', 12 + ((i - 1) % 3) * (ANCHO_CAJA + 8), -32 - math.floor((i - 1) / 3) * (ALTO_CAJA + 8))
        H.Interior(c, true)
        c.rotulo = c:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
        c.rotulo:SetPoint('TOP', 0, -8)
        c.rotulo:SetText(forma[1])
        f.cajas[i] = c
    end
    f:Hide()
    return f
end

Prueba.Ventana = function() return f end

-- Los modelos se crean de nuevo en cada prueba, para que ninguno traiga algo de la anterior
function Prueba.Abrir(criatura)
    Crear()
    criatura = tonumber(criatura) or CRIATURA
    f.titulo:SetText('Prueba de modelo: criatura ' .. criatura)
    f:Show()
    for i, forma in ipairs(FORMAS) do
        local c = f.cajas[i]
        if c.modelo then c.modelo:Hide() end
        local m = CreateFrame(forma[2], nil, c)
        m:SetPoint('TOPLEFT', 6, -26)
        m:SetPoint('BOTTOMRIGHT', -6, 6)
        c.modelo = m
        Cargar(m, forma, criatura)
    end
    local pasado = 0
    f:SetScript('OnUpdate', function(self, t)
        pasado = pasado + (t or 0)
        if pasado < REPETIR then return end
        for i, forma in ipairs(FORMAS) do
            if forma.repetir then Cargar(self.cajas[i].modelo, forma, criatura) end
        end
        self:SetScript('OnUpdate', nil)
    end)
end

SLASH_DFPRUEBAMASCOTA1 = '/pruebamascota'
SlashCmdList['DFPRUEBAMASCOTA'] = function(texto) Prueba.Abrir(texto) end

-----------------------------------
-- /encuadre

local function Abierto(modulo)
    local v = modulo and modulo.Ventana()
    if v and v:IsShown() and v.modelo and v.modelo.criatura then return v.modelo end
end

function Prueba.Encuadre()
    -- La vista previa va por encima de la ventana: primero ella
    local m = Abierto(DF.ColeccionesPrevia) or Abierto(DF.Colecciones)
    if not (m and DF.PersonajeModelo and DF.PersonajeModelo.Estado) then
        H.Aviso('Abre una mascota en la ventana de monturas y mascotas y vuelve a escribir /encuadre.')
        return
    end
    local acercar, _, alto = DF.PersonajeModelo.Estado(m)
    H.Aviso(string.format('[%d] = { %.2f, %.2f },', m.criatura, acercar, alto))
end

SLASH_DFENCUADRE1 = '/encuadre'
SlashCmdList['DFENCUADRE'] = function() Prueba.Encuadre() end
