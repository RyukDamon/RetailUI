-- El modelo del personaje en la ventana de Personaje (Personaje.lua):
--  * arrastrar con el ratón lo gira; la rueda lo acerca o lo aleja;
--  * botón «Gestos»: el modelo baila, ríe, llora... (solo en la ventana, no en el juego).
-- Se puede quitar: el modelo se sigue viendo, solo que sin esto.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Personaje = DF.Personaje
if not Personaje then return end

local Modelo = {}
DF.PersonajeModelo = Modelo

-- Animaciones del juego (AnimationData): número de cada gesto
Modelo.GESTOS = {
    { 'Quieto', 0 }, { 'Bailar', 69 }, { 'Reír', 70 }, { 'Llorar', 77 }, { 'Saludar', 67 },
    { 'Animar', 68 }, { 'Reverencia', 66 }, { 'Aplaudir', 80 }, { 'Rugir', 74 }, { 'Gritar', 81 },
    { 'Músculos', 82 }, { 'Tímido', 83 }, { 'Señalar', 84 }, { 'Besar', 76 }, { 'Suplicar', 79 },
    { 'Pollo', 78 }, { 'Arrodillarse', 75 }, { 'Sentarse', 72 }, { 'Dormir', 71 }, { 'Grosero', 73 },
}
local ZOOM_MAX = 2.5
local zoom = 0
local desde -- posición del ratón al empezar a girar

local function M() return _G.CharacterModelFrame end

function Modelo.Gesto(numero)
    local m = M()
    if m and m.SetSequence then m:SetSequence(numero) end
    Modelo.actual = numero
end

function Modelo.Zoom(valor)
    zoom = math.max(0, math.min(ZOOM_MAX, valor))
    local m = M()
    if m and m.SetPosition then m:SetPosition(zoom, 0, 0) end
    return zoom
end

-- Girar arrastrando: se guarda en «rotation», el mismo campo que usan las flechas del juego
local enganchados = {}
local function Enganchar(m)
    if not m or enganchados[m] then return end
    enganchados[m] = true
    m:EnableMouse(true)
    m:EnableMouseWheel(true)
    m:SetScript('OnMouseDown', function(self, boton)
        if boton ~= 'LeftButton' then return end
        desde = GetCursorPosition()
    end)
    m:SetScript('OnMouseUp', function() desde = nil end)
    m:HookScript('OnUpdate', function(self)
        if not desde then return end
        local x = GetCursorPosition()
        self.rotation = (self.rotation or 0) + (x - desde) * 0.01
        desde = x
        self:SetFacing(self.rotation)
    end)
    m:SetScript('OnMouseWheel', function(_, d) Modelo.Zoom(zoom + d * 0.25) end)
end
Modelo.Enganchar = Enganchar

local function Items()
    local items = {}
    for _, g in ipairs(Modelo.GESTOS) do
        items[#items + 1] = { texto = g[1], marcado = (Modelo.actual or 0) == g[2],
            alClic = function() Modelo.Gesto(g[2]) end }
    end
    return items
end

Personaje.Enganchar({
    AlCrear = function(v)
        local c = v.centro
        local b = CreateFrame('Button', nil, c, 'UIPanelButtonTemplate')
        b:SetWidth(74); b:SetHeight(22)
        b:SetPoint('TOPRIGHT', -8, -12)
        b:SetText('Gestos')
        b:SetFrameLevel(c:GetFrameLevel() + 6)
        local menu = Personaje.CrearMenu(c, 150, 12)
        b:SetScript('OnClick', function(self) menu:Alternar(self, Items()) end)
        b:SetScript('OnEnter', function(self)
            GameTooltip:SetOwner(self, 'ANCHOR_TOP')
            GameTooltip:SetText('Gestos del modelo', 1, 1, 1)
            GameTooltip:AddLine('Solo en esta ventana: nadie más lo ve.', 0.7, 0.7, 0.7, true)
            GameTooltip:AddLine('Arrastra el modelo para girarlo; la rueda lo acerca.', 0.7, 0.7, 0.7, true)
            GameTooltip:Show()
        end)
        b:SetScript('OnLeave', function() GameTooltip:Hide() end)
        Modelo.boton, Modelo.menu = b, menu
        Enganchar(M())
    end,
    -- Cada vez que se abre: de frente, sin zoom y quieto
    AlMostrar = function()
        Modelo.Zoom(0)
        Modelo.actual = 0
    end,
    AlOcultar = function() if Modelo.menu then Modelo.menu:Hide() end end,
})
