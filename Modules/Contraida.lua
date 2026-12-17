-- Ventanas contraídas: lo común a Personaje y Talentos para verse con el ancho del libro de
-- hechizos contraído (una página). Aquí están la medida, el botón de contraer y expandir
-- (el mismo del libro) y el cambio de tamaño sin que la ventana se mueva de su sitio.
-- Cada ventana dice cómo se acomoda: PersonajeContraida.lua y TalentosContraida.lua.
-- Se puede quitar: las ventanas quedan siempre en su tamaño grande, sin el botón.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Contraida = {}
DF.Contraida = Contraida

local ANCHO, ALTO = 584, 634 -- si no está el libro de hechizos

function Contraida.Medida()
    local H = DF.Hechizos
    if H and H.MedidaCorta then return H.MedidaCorta() end
    return ANCHO, ALTO
end

-- Cambia el tamaño de la ventana dejando quieta su esquina de arriba a la izquierda
function Contraida.Medir(v, ancho, alto)
    local x, y = v:GetLeft(), v:GetTop()
    if x and y then
        v:ClearAllPoints()
        v:SetPoint('TOPLEFT', UIParent, 'BOTTOMLEFT', x, y)
    end
    v:SetWidth(ancho)
    v:SetHeight(alto)
    if DF.Poderes and DF.Poderes.AjustarPestanas then DF.Poderes.AjustarPestanas(v, ancho) end
end

-- Botón junto a la X. leer(): si está contraída; alPulsar(): contraerla o expandirla
function Contraida.Boton(padre, cerrar, leer, alPulsar)
    local b = CreateFrame('Button', nil, padre)
    b:SetWidth(32); b:SetHeight(32)
    b:SetPoint('RIGHT', cerrar, 'LEFT', 8, 0)
    b:SetHighlightTexture('Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight', 'ADD')
    b:SetScript('OnClick', function(self)
        alPulsar()
        self:Pintar()
        if PlaySound then PlaySound('igMainMenuOptionCheckBoxOn') end
    end)
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_BOTTOM')
        GameTooltip:SetText(leer() and 'Expandir la ventana' or 'Contraer la ventana', 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    function b:Pintar()
        local icono = 'Interface\\Buttons\\UI-Panel-' .. (leer() and 'Bigger' or 'Smaller') .. 'Button'
        self:SetNormalTexture(icono .. '-Up')
        self:SetPushedTexture(icono .. '-Down')
    end
    b:Pintar()
    return b
end
