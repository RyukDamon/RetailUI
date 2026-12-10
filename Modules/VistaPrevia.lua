-- Vista previa en el modo edición: los marcos que en ese momento no se ven
-- (objetivo, foco, jefes, barra de lanzamiento, mascota, vehículo, armadura,
-- misiones, campo de batalla, beneficios y perjuicios) muestran una imagen de
-- cómo se verían, para poder colocarlos bien.
-- No se tocan los marcos reales (mostrar el objetivo sin unidad ensuciaría el
-- código protegido del juego): se dibuja una copia aparte que sigue al marco.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Previa = {}
DF.VistaPrevia = Previa

local activas = {}   -- clave -> contenedor
local PIEL = { 'Interface\\Icons\\Spell_Holy_WordFortitude', 'Interface\\Icons\\Spell_Holy_MagicalSentry',
    'Interface\\Icons\\Spell_Nature_Regeneration', 'Interface\\Icons\\Spell_Holy_GreaterBlessingofKings',
    'Interface\\Icons\\Spell_Holy_PrayerofSpirit', 'Interface\\Icons\\Spell_Nature_UnyeildingStamina',
    'Interface\\Icons\\Spell_Holy_PowerWordShield', 'Interface\\Icons\\Spell_Nature_Rejuvenation',
    'Interface\\Icons\\INV_Potion_97', 'Interface\\Icons\\Spell_Holy_DivineSpirit' }
local MALOS = { 'Interface\\Icons\\Spell_Shadow_ShadowWordPain', 'Interface\\Icons\\Spell_Shadow_CurseOfTounges',
    'Interface\\Icons\\Spell_Shadow_AbominationExplosion', 'Interface\\Icons\\Spell_Nature_Slow',
    'Interface\\Icons\\Spell_Frost_FrostShock', 'Interface\\Icons\\Ability_Creature_Poison_05' }
local MASCOTA = { 'Interface\\Icons\\Ability_Hunter_Pet_Wolf', 'Interface\\Icons\\Ability_Druid_Rake',
    'Interface\\Icons\\Ability_Physical_Taunt', 'Interface\\Icons\\Ability_Hunter_Pet_Bear',
    'Interface\\Icons\\Ability_GhoulFrenzy', 'Interface\\Icons\\Spell_Nature_Spiritwolf',
    'Interface\\Icons\\Ability_Hunter_Pet_Cat', 'Interface\\Icons\\Ability_Rogue_Sprint',
    'Interface\\Icons\\Ability_Hunter_Pet_Boar', 'Interface\\Icons\\Ability_Defend' }

-- Nombre que se ve en cada copia de un marco de unidad
local NOMBRES = { target = 'Objetivo', focus = 'Foco', tot = 'Su objetivo', tof = 'Su objetivo', boss = 'Jefe' }

local function Escala(f)
    if not f.GetEffectiveScale then f = f:GetParent() end
    return f:GetEffectiveScale()
end

-- ¿Se ve ya el elemento de verdad? (entonces no hace falta la copia)
local function SeVe(e)
    if e.clave == 'buffs' then return BuffButton1 and BuffButton1:IsVisible() end
    if e.clave == 'debuffs' then return DebuffButton1 and DebuffButton1:IsVisible() end
    if e.clave == 'pet' then return PetActionButton1 and PetActionButton1:IsVisible() and PetHasActionBar and PetHasActionBar() end
    if e.clave == 'quests' then return WatchFrame and WatchFrame:IsVisible() and (GetNumQuestWatches and GetNumQuestWatches() or 0) > 0 end
    if e.clave == 'bg' then return AlwaysUpFrame1 and AlwaysUpFrame1:IsVisible() end
    if e.clave == 'boss' then return Boss1TargetFrame and Boss1TargetFrame:IsVisible() end
    local f = _G[e.marco]
    return f and f:IsVisible()
end
Previa.SeVe = SeVe

-- Contenedor que sigue al marco real: misma escala y anclado a él
local function Contenedor(e, f)
    local c = CreateFrame('Frame', nil, UIParent)
    c:SetFrameStrata('DIALOG')
    c:SetAlpha(0.9)
    c.marco = f
    c:SetScale(Escala(f) / UIParent:GetEffectiveScale())
    c:SetPoint('TOPLEFT', f, 'TOPLEFT', 0, 0)
    c:SetWidth(math.max(1, f:GetWidth()))
    c:SetHeight(math.max(1, f:GetHeight()))
    -- Si el marco cambia de escala en el editor, la copia también
    c:SetScript('OnUpdate', function(self, dt)
        self.espera = (self.espera or 0) + dt
        if self.espera < 0.2 then return end
        self.espera = 0
        local s = Escala(self.marco) / UIParent:GetEffectiveScale()
        if math.abs((self:GetScale() or 1) - s) > 0.001 then self:SetScale(s) end
        -- Si aparece el de verdad (por ejemplo, eliges un objetivo), la copia se va
        if self.elemento and SeVe(self.elemento) then self:Hide() else self:Show() end
    end)
    return c
end

-- Posición de una pieza dentro del contenedor, en las unidades del contenedor
local function Lugar(c, base, pieza)
    local l, t = pieza:GetLeft(), pieza:GetTop()
    local bl, bt = base:GetLeft(), base:GetTop()
    if not l or not t or not bl or not bt then return end
    local k = Escala(pieza) / Escala(base)
    return (l * k - bl), (t * k - bt), pieza:GetWidth() * k, pieza:GetHeight() * k
end

-- Solo se copian las piezas que caen dentro de la caja del elemento en el editor:
-- así no salen barras de lanzamiento, anillos u otros marcos hijos fuera de lugar
local function Dentro(c, pieza)
    local caja = c.caja
    if not caja then return true end
    local l, b, w, h = DF.EditMode.Rect(pieza)
    if not l then return false end
    local x, y = l + w / 2, b + h / 2
    return x >= caja[1] - 4 and x <= caja[1] + caja[3] + 4 and y >= caja[2] - 4 and y <= caja[2] + caja[4] + 4
end

-- Marcos hijos que no se copian: tienen su propio elemento o no son parte del dibujo
local function Saltar(hijo)
    local n = hijo:GetName() or ''
    return n:find('ToT$') or n:find('SpellBar') or n:find('Buff') or n:find('Debuff')
        or n:find('ComboFrame') or n:find('Tooltip')
end

local function Copiar(c, base, f, e, profundidad)
    if profundidad > 6 then return end
    -- Barras: se dibujan llenas (vida verde, poder azul, lanzamiento dorado)
    if f.GetStatusBarTexture and f ~= base then
        local x, y, w, h = Lugar(c, base, f)
        local barra = f:GetStatusBarTexture()
        local ruta = barra and barra:GetTexture()
        if x and ruta and w > 1 and Dentro(c, f) then
            local t = c:CreateTexture(nil, 'ARTWORK')
            t:SetTexture(ruta)
            t:SetPoint('TOPLEFT', c, 'TOPLEFT', x, y)
            t:SetWidth(w)
            t:SetHeight(h)
            local nombre = (f:GetName() or ''):lower()
            if nombre:find('mana') or nombre:find('power') then
                t:SetVertexColor(0.1, 0.35, 1)
            elseif nombre:find('cast') or e.clave == 'castbar' then
                t:SetVertexColor(1, 0.7, 0)
            else
                t:SetVertexColor(0.1, 0.85, 0.1)
            end
        end
    end
    for _, r in ipairs({ f:GetRegions() }) do
        if r:IsShown() and Dentro(c, r) then
            local x, y, w, h = Lugar(c, base, r)
            if x and w > 0 and h > 0 then
                if r:IsObjectType('Texture') then
                    local ruta = r:GetTexture()
                    local nombre = r:GetName() or ''
                    local barra = f.GetStatusBarTexture and f:GetStatusBarTexture() == r
                    local brillo = r.GetBlendMode and r:GetBlendMode() == 'ADD'
                    if not barra and not brillo and (ruta or nombre:find('Portrait')) then
                        local t = c:CreateTexture(nil, r:GetDrawLayer() or 'ARTWORK')
                        if ruta then
                            t:SetTexture(ruta)
                            t:SetTexCoord(r:GetTexCoord())
                            t:SetVertexColor(r:GetVertexColor())
                            if r.GetBlendMode then t:SetBlendMode(r:GetBlendMode() or 'BLEND') end
                        elseif SetPortraitTexture then
                            -- El retrato del objetivo: se usa el tuyo
                            SetPortraitTexture(t, 'player')
                        end
                        t:SetPoint('TOPLEFT', c, 'TOPLEFT', x, y)
                        t:SetWidth(w)
                        t:SetHeight(h)
                        if e.clave == 'durability' then t:SetVertexColor(1, 0.82, 0) end
                    end
                elseif r:IsObjectType('FontString') then
                    local texto
                    local nombre = r:GetName() or ''
                    if nombre:find('Name$') then texto = NOMBRES[e.clave] end
                    if nombre:find('Level') then texto = '80' end
                    if e.clave == 'castbar' and nombre:find('Text$') then texto = 'Bola de Fuego' end
                    if texto and texto ~= '' then
                        local fs = c:CreateFontString(nil, 'OVERLAY')
                        local fuente, tam, banderas = r:GetFont()
                        fs:SetFont(fuente or STANDARD_TEXT_FONT, tam or 12, banderas or '')
                        fs:SetTextColor(r:GetTextColor())
                        fs:SetPoint('TOPLEFT', c, 'TOPLEFT', x, y)
                        fs:SetWidth(w)
                        fs:SetHeight(h)
                        fs:SetJustifyH(r:GetJustifyH() or 'CENTER')
                        fs:SetText(texto)
                    end
                end
            end
        end
    end
    for _, hijo in ipairs({ f:GetChildren() }) do
        if hijo:IsShown() and not Saltar(hijo) then Copiar(c, base, hijo, e, profundidad + 1) end
    end
end

-- Iconos en fila dentro de un rectángulo (auras, mascota)
local function Icono(c, ruta, x, y, tam, borde)
    local t = c:CreateTexture(nil, 'ARTWORK')
    t:SetTexture(ruta)
    t:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    t:SetPoint('TOPLEFT', c, 'TOPLEFT', x, y)
    t:SetWidth(tam)
    t:SetHeight(tam)
    if borde then
        local b = c:CreateTexture(nil, 'OVERLAY')
        b:SetTexture('Interface\\Buttons\\UI-Debuff-Overlays')
        b:SetTexCoord(0.296875, 0.5703125, 0, 0.515625)
        b:SetVertexColor(0.8, 0, 0)
        b:SetPoint('TOPLEFT', t, 'TOPLEFT', -1, 1)
        b:SetPoint('BOTTOMRIGHT', t, 'BOTTOMRIGHT', 1, -1)
    end
    return t
end

local function Texto(c, texto, x, y, plantilla, r, g, b)
    local fs = c:CreateFontString(nil, 'OVERLAY', plantilla or 'GameFontNormal')
    fs:SetPoint('TOPLEFT', c, 'TOPLEFT', x, y)
    fs:SetJustifyH('LEFT')
    fs:SetText(texto)
    if r then fs:SetTextColor(r, g, b) end
    return fs
end

-- Contenido de ejemplo de cada elemento
local CONTENIDO = {}

function CONTENIDO.buffs(c, e, f)
    local a = DF.EditMode.AjustesAuras and DF.EditMode.AjustesAuras('buffs') or {}
    local tam, esp, porFila = a.tamano or 30, a.espacio or 5, a.porFila or 10
    local derecha = a.derecha
    for i = 1, math.min(#PIEL, porFila) do
        local col = i - 1
        local x = derecha and col * (tam + esp) or (f:GetWidth() - tam - col * (tam + esp))
        Icono(c, PIEL[i], x, 0, tam)
    end
end

function CONTENIDO.debuffs(c, e, f)
    local a = DF.EditMode.AjustesAuras and DF.EditMode.AjustesAuras('debuffs') or {}
    local tam, esp, porFila = a.tamano or 30, a.espacio or 5, a.porFila or 8
    local derecha = a.derecha
    for i = 1, math.min(#MALOS, porFila) do
        local col = i - 1
        local x = derecha and col * (tam + esp) or (f:GetWidth() - tam - col * (tam + esp))
        Icono(c, MALOS[i], x, 0, tam, true)
    end
end

function CONTENIDO.pet(c, e, f)
    for i = 1, 10 do
        local b = _G['PetActionButton' .. i]
        if b then
            local x, y, w, h = Lugar(c, f, b)
            if x then Icono(c, MASCOTA[i], x, y, math.min(w, h)) end
        end
    end
end

function CONTENIDO.quests(c, e, f)
    local y = -2
    local misiones = {
        { 'La sangre es más espesa', '- 0/5 Pez furia sangradiente' },
        { '¡Sartharion debe morir!', '- 0/1 Sartharion' },
        { 'Lo sagrado y lo corrupto', '- 12/25 Saronita primordial' },
    }
    for _, m in ipairs(misiones) do
        Texto(c, m[1], 6, y, 'GameFontNormal')
        Texto(c, m[2], 14, y - 16, 'GameFontHighlightSmall')
        y = y - 40
    end
end

function CONTENIDO.bg(c, e, f)
    Icono(c, 'Interface\\WorldStateFrame\\AllianceIcon', 4, -2, 20)
    Texto(c, 'Bases: 2  Recursos: 1240/1600', 28, -5, 'GameFontNormalSmall', 1, 1, 1)
    Icono(c, 'Interface\\WorldStateFrame\\HordeIcon', 4, -22, 20)
    Texto(c, 'Bases: 3  Recursos: 1310/1600', 28, -25, 'GameFontNormalSmall', 1, 1, 1)
end

function CONTENIDO.vehicle(c, e, f)
    local tam = math.min(f:GetWidth(), f:GetHeight())
    Icono(c, 'Interface\\Icons\\Ability_Mount_Mammoth_Brown', (f:GetWidth() - tam) / 2, -(f:GetHeight() - tam) / 2, tam)
end

local function BotonSalir(c, e, f)
    local t = c:CreateTexture(nil, 'ARTWORK')
    t:SetTexture('Interface\\Vehicles\\UI-Vehicles-Button-Exit-Up')
    t:SetTexCoord(0.140625, 0.859375, 0.140625, 0.859375)
    t:SetAllPoints(c)
end
CONTENIDO.salirvehiculo = BotonSalir
CONTENIDO.abandonarvehiculo = BotonSalir

-- Los que se copian del marco real (aunque esté oculto, sus piezas tienen lugar)
local COPIA = { target = true, focus = true, tot = true, tof = true, boss = true, castbar = true, durability = true }

local function Crear(e)
    local f = _G[e.marco]
    if not f or not f.GetLeft or not f:GetLeft() then return end
    local c = Contenedor(e, f)
    c.elemento = e
    local E = DF.EditMode
    if e.region and E.Region and E.Rect then
        local l, b, w, h = E.Region(e)
        if l then c.caja = { l, b, w, h } end
    end
    if COPIA[e.clave] then
        local fuentes = { f }
        if e.clave == 'boss' then
            fuentes = {}
            for i = 1, 4 do if _G['Boss' .. i .. 'TargetFrame'] then fuentes[#fuentes + 1] = _G['Boss' .. i .. 'TargetFrame'] end end
        end
        for _, fuente in ipairs(fuentes) do
            -- Cada jefe se copia en su sitio, relativo al primero
            local base = f
            local sub = c
            if fuente ~= f then
                sub = CreateFrame('Frame', nil, c)
                local x, y = Lugar(c, f, fuente)
                if x then sub:SetPoint('TOPLEFT', c, 'TOPLEFT', x, y) end
                sub:SetWidth(math.max(1, fuente:GetWidth()))
                sub:SetHeight(math.max(1, fuente:GetHeight()))
                base = fuente
            end
            Copiar(sub, base, fuente, e, 0)
        end
    end
    if CONTENIDO[e.clave] then CONTENIDO[e.clave](c, e, f) end
    if SeVe(e) then c:Hide() end
    return c
end

local SOLO = { salirvehiculo = true, abandonarvehiculo = true }

-- Al abrir el editor: una copia para cada elemento que hoy no se ve
function Previa.Mostrar()
    Previa.Ocultar()
    local lista = DF.EditMode and DF.EditMode.ELEMENTOS
    if not lista then return end
    for _, e in ipairs(lista) do
        -- Solo el botón de abandonar vehículo: el resto se ve mejor sin copia
        if SOLO[e.clave] then
            local ok, c = pcall(Crear, e)
            if ok and c then activas[e.clave] = c end
        end
    end
end

-- Al cerrarlo, se quitan todas
function Previa.Ocultar()
    for clave, c in pairs(activas) do
        c:Hide()
        c:SetScript('OnUpdate', nil)
        activas[clave] = nil
    end
end

function Previa.Activas() return activas end

local function Enganchar()
    local E = DF.EditMode
    if not E or Previa.enganchado then return end
    Previa.enganchado = true
    hooksecurefunc(E, 'Abrir', function()
        if E.Activo and E.Activo() then Previa.Mostrar() end
    end)
    hooksecurefunc(E, 'Cerrar', function() Previa.Ocultar() end)
end
Enganchar()
