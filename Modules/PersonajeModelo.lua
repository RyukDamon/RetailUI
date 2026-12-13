-- Modelos de personaje (el tuyo en Personaje.lua y el del inspeccionado en Inspeccion.lua):
-- arrastrar con el botón izquierdo lo gira, con el derecho lo mueve, y la rueda lo acerca o lo aleja.
-- Se puede quitar: los modelos se siguen viendo, solo que quietos.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Personaje = DF.Personaje
if not Personaje then return end

local Modelo = {}
DF.PersonajeModelo = Modelo

local ZOOM_MAX = 2.5
local MOVER_MAX = 1.5
local zoom = {}        -- acercamiento de cada modelo
local mov = {}         -- desplazamiento de cada modelo: { lado, alto }
local enganchados = {}
local girando, desde   -- modelo que se gira y posición del ratón
local moviendo, desdeX, desdeY -- modelo que se mueve y posición del ratón

local function Colocar(m)
    local d = mov[m] or { 0, 0 }
    if m.SetPosition then m:SetPosition(zoom[m] or 0, d[1], d[2]) end
end

function Modelo.Zoom(m, valor)
    if not m then return end
    zoom[m] = math.max(0, math.min(ZOOM_MAX, valor))
    Colocar(m)
    return zoom[m]
end

-- Mueve el modelo de lado y de alto (en las medidas del modelo)
function Modelo.Mover(m, lado, alto)
    if not m then return end
    local d = mov[m] or { 0, 0 }
    d[1] = math.max(-MOVER_MAX, math.min(MOVER_MAX, d[1] + lado))
    d[2] = math.max(-MOVER_MAX, math.min(MOVER_MAX, d[2] + alto))
    mov[m] = d
    Colocar(m)
    return d[1], d[2]
end

-- De frente y sin acercar
function Modelo.Reiniciar(m)
    if not m then return end
    mov[m] = { 0, 0 }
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
        if boton == 'LeftButton' then
            girando, desde = self, GetCursorPosition()
        elseif boton == 'RightButton' then
            moviendo = self
            desdeX, desdeY = GetCursorPosition()
        end
    end)
    m:SetScript('OnMouseUp', function() girando, desde, moviendo = nil, nil, nil end)
    m:HookScript('OnUpdate', function(self)
        if girando == self and desde then
            local x = GetCursorPosition()
            self.rotation = (tonumber(self.rotation) or 0) + (x - desde) * 0.01
            desde = x
            self:SetFacing(self.rotation)
        end
        if moviendo == self and desdeX then
            -- Lo que se mueve el ratón, a la medida del modelo (más despacio si está lejos)
            local x, y = GetCursorPosition()
            local escala = (self.GetEffectiveScale and self:GetEffectiveScale() or 1) * 220
            Modelo.Mover(self, (x - desdeX) / escala, (y - desdeY) / escala)
            desdeX, desdeY = x, y
        end
    end)
    m:SetScript('OnMouseWheel', function(self, d) Modelo.Zoom(self, (zoom[self] or 0) + d * 0.25) end)
end

Personaje.Enganchar({
    AlCrear = function() Modelo.Enganchar(_G.CharacterModelFrame) end,
    -- Cada vez que se abre: sin acercar ni mover
    AlMostrar = function() mov[_G.CharacterModelFrame or 1] = { 0, 0 }; Modelo.Zoom(_G.CharacterModelFrame, 0) end,
})
