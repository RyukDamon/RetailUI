-- Modelos de personaje (el tuyo en Personaje.lua y el del inspeccionado en Inspeccion.lua):
-- arrastrar con el ratón lo gira y la rueda lo acerca o lo aleja.
-- Se puede quitar: los modelos se siguen viendo, solo que quietos.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Personaje = DF.Personaje
if not Personaje then return end

local Modelo = {}
DF.PersonajeModelo = Modelo

local ZOOM_MAX = 2.5
local zoom = {}        -- acercamiento de cada modelo
local enganchados = {}
local girando, desde   -- modelo que se arrastra y posición del ratón

function Modelo.Zoom(m, valor)
    if not m then return end
    zoom[m] = math.max(0, math.min(ZOOM_MAX, valor))
    if m.SetPosition then m:SetPosition(zoom[m], 0, 0) end
    return zoom[m]
end

-- De frente y sin acercar
function Modelo.Reiniciar(m)
    if not m then return end
    Modelo.Zoom(m, 0)
    m.rotation = 0
    if m.SetFacing then m:SetFacing(0) end
end

-- Girar arrastrando: se guarda en «rotation», el mismo campo que usan las flechas del juego
function Modelo.Enganchar(m)
    if not m or enganchados[m] then return end
    enganchados[m] = true
    m:EnableMouse(true)
    m:EnableMouseWheel(true)
    m:SetScript('OnMouseDown', function(self, boton)
        if boton ~= 'LeftButton' then return end
        girando, desde = self, GetCursorPosition()
    end)
    m:SetScript('OnMouseUp', function() girando, desde = nil, nil end)
    m:HookScript('OnUpdate', function(self)
        if girando ~= self or not desde then return end
        local x = GetCursorPosition()
        self.rotation = (tonumber(self.rotation) or 0) + (x - desde) * 0.01
        desde = x
        self:SetFacing(self.rotation)
    end)
    m:SetScript('OnMouseWheel', function(self, d) Modelo.Zoom(self, (zoom[self] or 0) + d * 0.25) end)
end

Personaje.Enganchar({
    AlCrear = function() Modelo.Enganchar(_G.CharacterModelFrame) end,
    -- Cada vez que se abre: sin acercar
    AlMostrar = function() Modelo.Zoom(_G.CharacterModelFrame, 0) end,
})
