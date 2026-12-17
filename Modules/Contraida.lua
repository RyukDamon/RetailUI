-- Ventanas contraídas: Personaje, Libro de hechizos, Talentos, Monedas, Habilidades y
-- Reputación se contraen y se expanden juntas. Aquí están ese estado (uno solo para todas),
-- la medida (una página del libro), el botón y el cambio de tamaño sin que la ventana se
-- mueva de su sitio. Cada ventana se apunta con Contraida.Enganchar y dice cómo se acomoda.
-- La ventana del inspeccionado va aparte, con su propio estado: en las funciones de aquí, cual =
-- 'inspeccion' (al empezar, contraída, para que quepa al lado de las tuyas).
-- Se puede quitar: las ventanas quedan en grande, y el libro se contrae por su cuenta.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Contraida = {}
DF.Contraida = Contraida

local ANCHO, ALTO = 584, 634 -- si no está el libro de hechizos

local PREDETERMINADO = { profile = {} } -- activa (las tuyas) e inspeccion: true contraídas, false expandidas
local db
local enganches = { activa = {}, inspeccion = {} }

local function Iniciar()
    if db or not DF.db then return db end
    db = DF.db:RegisterNamespace('Contraida', PREDETERMINADO).profile
    if db.activa == nil then -- la primera vez, como estaba el libro
        local H = DF.Hechizos
        local libro = H and H.Ajustes and H.Ajustes()
        db.activa = libro and libro.contraido or false
    end
    return db
end

function Contraida.Activa(cual)
    if not Iniciar() then return false end
    if cual == 'inspeccion' then return db.inspeccion ~= false end
    return db.activa
end

-- fn(): vuelve a acomodar la ventana; se llama al contraer o expandir cualquiera
function Contraida.Enganchar(fn, cual)
    local l = enganches[cual or 'activa']
    l[#l + 1] = fn
end

function Contraida.Poner(valor, cual)
    if not Iniciar() then return end
    cual = cual or 'activa'
    db[cual] = valor and true or false
    for _, fn in ipairs(enganches[cual]) do fn() end
end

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

-- Botón junto a la X
function Contraida.Boton(padre, cerrar, cual)
    local b = CreateFrame('Button', nil, padre)
    b:SetWidth(32); b:SetHeight(32)
    b:SetPoint('RIGHT', cerrar, 'LEFT', 8, 0)
    b:SetHighlightTexture('Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight', 'ADD')
    b:SetScript('OnClick', function()
        Contraida.Poner(not Contraida.Activa(cual), cual)
        if PlaySound then PlaySound('igMainMenuOptionCheckBoxOn') end
    end)
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_BOTTOM')
        local que = cual and 'la inspección' or 'las ventanas'
        GameTooltip:SetText((Contraida.Activa(cual) and 'Expandir ' or 'Contraer ') .. que, 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    function b:Pintar()
        local icono = 'Interface\\Buttons\\UI-Panel-' .. (Contraida.Activa(cual) and 'Bigger' or 'Smaller') .. 'Button'
        self:SetNormalTexture(icono .. '-Up')
        self:SetPushedTexture(icono .. '-Down')
    end
    b:Pintar()
    Contraida.Enganchar(function() b:Pintar() end, cual)
    return b
end
