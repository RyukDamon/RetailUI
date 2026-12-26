-- Modelos de personaje (el tuyo en Personaje.lua y el del inspeccionado en Inspeccion.lua):
-- arrastrar con el botón izquierdo lo gira, con el derecho lo mueve, y la rueda lo acerca o lo aleja.
-- Se puede quitar: los modelos se siguen viendo, solo que quietos.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Personaje = DF.Personaje
if not Personaje then return end

local Modelo = {}
DF.PersonajeModelo = Modelo

local ZOOM_MAX = 3.0
local MOVER_MAX = 2.0
local zoom = {}        -- acercamiento de cada modelo
local mov = {}         -- desplazamiento de cada modelo: { lado, alto }
local enganchados = {}
local girando, desde   -- modelo que se gira y posición del ratón
local moviendo, desdeX, desdeY -- modelo que se mueve y posición del ratón

-- Tamaño: el que pone el juego, igual para todas las razas y en todas las ventanas (antes había
-- acercamientos propios y al cargar se veían dos tamaños). Solo la rueda acerca o aleja, y al
-- cerrar o recargar el modelo vuelve al del juego.
-- Posición: para que pise el suelo del fondo (al fondo se le quitó la parte negra de abajo y su
-- suelo bajó) se baja el recuadro del modelo BAJAR_PX píxeles, con el mismo tamaño, y el fondo se
-- queda en su sitio. Bajarlo dentro del recuadro (SetPosition) no sirve: el juego lo encuadra al
-- cargarlo contando esa posición y la cámara lo sigue
local BAJAR = 0
local BAJAR_PX = 40
Modelo.BAJAR_PX = BAJAR_PX

-- Pone el modelo en su caja (margen 4), bajado; lo que sale por debajo no toma el ratón
function Modelo.Anclar(m, caja)
    m:ClearAllPoints()
    m:SetPoint('TOPLEFT', caja, 'TOPLEFT', 4, -4 - BAJAR_PX)
    m:SetPoint('BOTTOMRIGHT', caja, 'BOTTOMRIGHT', -4, 4 - BAJAR_PX)
    if m.SetHitRectInsets then m:SetHitRectInsets(0, 0, -BAJAR_PX, BAJAR_PX) end
    m.bajadoPx = BAJAR_PX
    local f = rawget(m, 'fondoRaza')
    if f then
        f:ClearAllPoints()
        f:SetPoint('TOPLEFT', m, 'TOPLEFT', 0, BAJAR_PX)
        f:SetPoint('BOTTOMRIGHT', m, 'BOTTOMRIGHT', 0, BAJAR_PX)
    end
end
local function Colocar(m)
    local d = mov[m] or { 0, 0 }
    if m.SetPosition then m:SetPosition(zoom[m] or 0, d[1], d[2] - BAJAR) end
end

function Modelo.Zoom(m, valor)
    if not m then return end
    zoom[m] = math.max(0, math.min(rawget(m, 'maxZoom') or ZOOM_MAX, valor))
    Colocar(m)
    return zoom[m]
end

-- Mueve el modelo de lado y de alto (en las medidas del modelo)
function Modelo.Mover(m, lado, alto)
    if not m then return end
    local d = mov[m] or { 0, 0 }
    local tope = rawget(m, 'maxMover') or MOVER_MAX
    d[1] = math.max(-tope, math.min(tope, d[1] + lado))
    d[2] = math.max(-tope, math.min(tope, d[2] + alto))
    mov[m] = d
    Colocar(m)
    return d[1], d[2]
end

-- Cuánto está acercado, movido de lado y de alto
function Modelo.Estado(m)
    local d = mov[m] or { 0, 0 }
    return zoom[m] or 0, d[1], d[2]
end

-- De frente y sin acercar (o acercado y subido lo que se diga)
function Modelo.Reiniciar(m, acercar, alto)
    if not m then return end
    mov[m] = { 0, alto or 0 }
    Modelo.Zoom(m, acercar or 0)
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
    m:SetScript('OnMouseUp', function(self)
        girando, desde, moviendo = nil, nil, nil
    end)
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
    m:SetScript('OnMouseWheel', function(self, d) Modelo.Zoom(self, (zoom[self] or 0) + d * 0.1) end)
    -- El juego vuelve a cargar el modelo (al abrir, al cambiar de equipo) y lo deja sin acercar:
    -- si pasa, se vuelve a poner como estaba
    -- Antes de cada carga (SetUnit) y al cerrarse: tamaño del juego y su posición de siempre
    local function Inicial(self)
        zoom[self], mov[self] = 0, { 0, 0 }
        Colocar(self)
    end
    if m.SetUnit then
        local original = m.SetUnit
        m.SetUnit = function(self, ...)
            Inicial(self)
            original(self, ...)
        end
    end
    m:HookScript('OnHide', Inicial)
    m:HookScript('OnShow', Colocar)
    -- Si el juego lo devuelve a su sitio por su cuenta, se vuelve a poner como estaba
    m:HookScript('OnUpdate', function(self)
        if not self.GetPosition then return end
        local x, _, z = self:GetPosition()
        local d = mov[self] or { 0, 0 }
        if (x and math.abs(x - (zoom[self] or 0)) > 0.001) or (z and math.abs(z - (d[2] - BAJAR)) > 0.001) then
            Colocar(self)
        end
    end)
end

-----------------------------------
-- Fondo detrás del modelo, como en Retail: el del probador de la raza (Interface\DressUpFrame,
-- ya viene en el juego), en cuatro piezas que juntas miden 320 x 384, recortado para llenar el
-- recuadro sin deformarse, y oscurecido según la raza (los mismos valores que Retail)
local OSCURO = { BLOODELF = 0.8, NIGHTELF = 0.6, SCOURGE = 0.3, TROLL = 0.6, ORC = 0.6 }
local MISMO = { GNOME = 'Dwarf', TROLL = 'Orc' } -- sin fondo propio en 3.3.5
local PIEZAS = { { 0, 0, 256, 256 }, { 256, 0, 64, 256 }, { 0, 256, 256, 128 }, { 256, 256, 64, 128 } }
-- Parte con dibujo: las piezas de abajo son negras por debajo de los 78 primeros píxeles, y el
-- borde izquierdo y el de arriba son oscuros (Retail recorta 44 a la izquierda y 10 arriba)
local ARTE = { 44, 10, 275, 334 } -- izquierda, arriba, derecha, abajo

local function Ajustar(f)
    local W, H = f:GetWidth() or 0, f:GetHeight() or 0
    if W <= 0 or H <= 0 then return end
    local aw, ah = ARTE[3] - ARTE[1], ARTE[4] - ARTE[2]
    local s = math.max(W / aw, H / ah)
    local vw, vh = W / s, H / s
    local L, T = ARTE[1] + (aw - vw) / 2, ARTE[2] + (ah - vh) / 2
    for i, p in ipairs(PIEZAS) do
        local t, x0, y0, w, h = f.piezas[i], p[1], p[2], p[3], p[4]
        local a, b = math.max(L, x0), math.min(L + vw, x0 + w)
        local c, d = math.max(T, y0), math.min(T + vh, y0 + h)
        if b <= a or d <= c then
            t:Hide()
        else
            t:SetTexCoord((a - x0) / w, (b - x0) / w, (c - y0) / h, (d - y0) / h)
            t:SetWidth((b - a) * s); t:SetHeight((d - c) * s)
            t:ClearAllPoints()
            t:SetPoint('TOPLEFT', f, 'TOPLEFT', (a - L) * s, -(c - T) * s)
            t:Show()
        end
    end
end

-- «ancla» y «margen», opcionales: el recuadro al que se sujeta en lugar de al modelo (el probador,
-- que lo oculta: el juego no recoloca lo anclado a un marco oculto cuando la ventana se mueve)
function Modelo.Fondo(m, unidad, ancla, margen)
    if not m then return end
    local f = rawget(m, 'fondoRaza')
    if not f then
        f = CreateFrame('Frame', nil, m:GetParent())
        local px = rawget(m, 'bajadoPx') or 0 -- el fondo, en la caja; el modelo, bajado
        if ancla then
            f:SetPoint('TOPLEFT', ancla, 'TOPLEFT', margen, -margen)
            f:SetPoint('BOTTOMRIGHT', ancla, 'BOTTOMRIGHT', -margen, margen)
        else
            f:SetPoint('TOPLEFT', m, 'TOPLEFT', 0, px)
            f:SetPoint('BOTTOMRIGHT', m, 'BOTTOMRIGHT', 0, px)
        end
        f.piezas = {}
        for i = 1, 4 do f.piezas[i] = f:CreateTexture(nil, 'BACKGROUND') end
        f.sombra = f:CreateTexture(nil, 'BORDER')
        f.sombra:SetAllPoints(f)
        f.sombra:SetTexture(0, 0, 0)
        f:SetScript('OnSizeChanged', Ajustar)
        m.fondoRaza = f
    end
    if f:GetParent() ~= m:GetParent() then f:SetParent(m:GetParent()) end
    f:SetFrameLevel(math.max(0, m:GetFrameLevel() - 1))
    local _, archivo = UnitRace(unidad or 'player')
    if not archivo then f:Hide() return end
    local raza = archivo:upper()
    local nombre = MISMO[raza] or archivo
    local ruta = 'Interface\\DressUpFrame\\DressUpBackground-' .. nombre
    for i = 1, 4 do f.piezas[i]:SetTexture(ruta .. i) end
    f.sombra:SetAlpha(0) -- sin capa oscura (antes: OSCURO[raza] or 0.7, como Retail)
    Ajustar(f)
    f:Show()
end

-- En grande, sin acercar ni mover cada vez que se abre; contraída, como lo dejaste
local function Empezar()
    local m = _G.CharacterModelFrame
    if not m then return end
    Modelo.Fondo(m, 'player')
    mov[m] = { 0, 0 }
    Modelo.Zoom(m, 0)
end

Personaje.Enganchar({
    AlCrear = function() Modelo.Enganchar(_G.CharacterModelFrame) end,
    AlMostrar = Empezar,
    AlVista = Empezar,
})
