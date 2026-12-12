-- Personaje, como en Retail pero todo a la vista en la ventana grande:
--  * a la izquierda el modelo con los huecos de equipo (los del juego, traídos aquí:
--    así siguen funcionando arrastrar, usar abalorios, engarzar y el nivel de objeto);
--  * en el medio las estadísticas;
--  * a la derecha reputación, monedas, títulos, conjuntos de equipo y habilidades.
-- Es la primera pestaña de la ventana de poderes (VentanaPoderes.lua); sin ella
-- funciona como ventana sola. La tecla del personaje (C) la abre.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas

local Personaje = {}
DF.Personaje = Personaje

local PREDETERMINADO = { profile = { activado = true, escala = 0.9, lado = 'conjuntos' } }
local db
local ventana

-- Misma medida que el libro abierto (Hechizos.MedidaGrande)
local ANCHO_VENTANA, ALTO_VENTANA = 1152, 634
local ARRIBA = 56                 -- donde empiezan las tres columnas
local ANCHO_EQUIPO = 500          -- modelo y huecos
local ANCHO_ESTAD = 262           -- estadísticas
local HUECO, PASO_HUECO = 37, 47  -- huecos de equipo
local ALTO_FILA = 22              -- filas de las listas de la derecha

local function Combate() return InCombatLockdown and InCombatLockdown() end
local Aviso = H.Aviso

-----------------------------------
-- Huecos de equipo y modelo del juego

local IZQUIERDA = { 'Head', 'Neck', 'Shoulder', 'Back', 'Chest', 'Shirt', 'Tabard', 'Wrist' }
local DERECHA = { 'Hands', 'Waist', 'Legs', 'Feet', 'Finger0', 'Finger1', 'Trinket0', 'Trinket1' }
local ABAJO = { 'MainHand', 'SecondaryHand', 'Ranged' }

-- Dónde estaban los marcos del juego, para devolverlos (ventana clásica)
local originales = {}
local tomados = false

local function Guardar(f)
    if not f or originales[f] then return end
    local puntos = {}
    for i = 1, (f.GetNumPoints and f:GetNumPoints() or 0) do puntos[i] = { f:GetPoint(i) } end
    originales[f] = { padre = f:GetParent(), puntos = puntos, nivel = f:GetFrameLevel() }
end

local function Llevar(f, padre, ...)
    if not f then return end
    Guardar(f)
    f:SetParent(padre)
    f:ClearAllPoints()
    f:SetPoint(...)
    f:SetFrameLevel(padre:GetFrameLevel() + 3)
    f:Show()
end

local function Tomar()
    if tomados or not ventana then return end
    tomados = true
    local e = ventana.equipo
    for i, s in ipairs(IZQUIERDA) do
        Llevar(_G['Character' .. s .. 'Slot'], e, 'TOPLEFT', e, 'TOPLEFT', 8, -(i - 1) * PASO_HUECO - 8)
    end
    for i, s in ipairs(DERECHA) do
        Llevar(_G['Character' .. s .. 'Slot'], e, 'TOPRIGHT', e, 'TOPRIGHT', -8, -(i - 1) * PASO_HUECO - 8)
    end
    local x0 = -(#ABAJO * (HUECO + 8)) / 2
    for i, s in ipairs(ABAJO) do
        Llevar(_G['Character' .. s .. 'Slot'], e, 'BOTTOMLEFT', e, 'BOTTOM', x0 + (i - 1) * (HUECO + 8), 44)
    end
    -- Munición (en WotLK), a la derecha de las armas; sin hueco de reliquia
    local municion = _G.CharacterAmmoSlot
    if municion then
        Llevar(municion, e, 'LEFT', _G.CharacterRangedSlot, 'RIGHT', 14, 0)
        if UnitHasRelicSlot and UnitHasRelicSlot('player') then municion:Hide() end
    end
    -- Modelo entre las dos columnas
    local modelo = _G.CharacterModelFrame
    if modelo then
        Llevar(modelo, e, 'TOPLEFT', e, 'TOPLEFT', HUECO + 22, -8)
        modelo:SetPoint('BOTTOMRIGHT', e, 'BOTTOMRIGHT', -(HUECO + 22), 92)
        modelo:SetFrameLevel(e:GetFrameLevel() + 2)
    end
    -- La lista para elegir equipo (Alt sobre un hueco) va con los huecos
    local lista = _G.PaperDollFrameItemFlyout
    if lista then
        Guardar(lista)
        lista:SetParent(e)
        lista:SetFrameLevel(e:GetFrameLevel() + 20)
    end
end
Personaje.Tomar = Tomar

-- Devuelve todo a la ventana del juego
local function Devolver()
    if not tomados then return end
    tomados = false
    for f, o in pairs(originales) do
        f:SetParent(o.padre)
        f:ClearAllPoints()
        for _, p in ipairs(o.puntos) do f:SetPoint(unpack(p)) end
        if o.nivel then f:SetFrameLevel(o.nivel) end
    end
end
Personaje.Devolver = Devolver

-----------------------------------
-- Estadísticas

local CUERPO = { WARRIOR = true, PALADIN = true, ROGUE = true, DEATHKNIGHT = true, SHAMAN = true, DRUID = true }
local DISTANCIA = { HUNTER = true }
local MAGIA = { PALADIN = true, PRIEST = true, SHAMAN = true, MAGE = true, WARLOCK = true, DRUID = true }
local ATRIBUTOS = { 'Fuerza', 'Agilidad', 'Aguante', 'Intelecto', 'Espíritu' }

local function Pct(v) return string.format('%.2f%%', v or 0) end
local function Bono(cr) return (GetCombatRatingBonus and cr) and GetCombatRatingBonus(cr) or 0 end

-- Lista de secciones: { titulo, { { etiqueta, valor, color }, ... } }
function Personaje.Estadisticas()
    local _, clase = UnitClass('player')
    local s = {}
    -- Nivel de objeto (y GearScore) con el cálculo de NivelObjeto.lua
    local N = DF.NivelObjeto
    if N and N.Calcular then
        local medio, gs = N.Calcular('player')
        local l = {}
        if gs and gs > 0 then l[1] = { 'GearScore', tostring(gs) } end
        s[#s + 1] = { 'Nivel de objeto', l, grande = medio and medio > 0 and string.format('%.1f', medio) or '-' }
    end
    local l = {}
    for i, nombre in ipairs(ATRIBUTOS) do
        local _, efectivo = UnitStat('player', i)
        l[#l + 1] = { nombre, tostring(efectivo or 0) }
    end
    local _, armadura = UnitArmor('player')
    l[#l + 1] = { 'Armadura', tostring(armadura or 0) }
    s[#s + 1] = { 'Atributos', l }
    if CUERPO[clase] then
        local base, mas, menos = UnitAttackPower('player')
        local pericia = GetExpertise and GetExpertise() or 0
        s[#s + 1] = { 'Cuerpo a cuerpo', {
            { 'Poder de ataque', tostring((base or 0) + (mas or 0) + (menos or 0)) },
            { 'Golpe crítico', Pct(GetCritChance and GetCritChance()) },
            { 'Golpe', Pct(Bono(CR_HIT_MELEE)) },
            { 'Celeridad', Pct(Bono(CR_HASTE_MELEE)) },
            { 'Pericia', tostring(pericia) },
            { 'Penetración de armadura', Pct(GetArmorPenetration and GetArmorPenetration()) },
        } }
    end
    if DISTANCIA[clase] then
        local base, mas, menos = UnitRangedAttackPower('player')
        s[#s + 1] = { 'A distancia', {
            { 'Poder de ataque', tostring((base or 0) + (mas or 0) + (menos or 0)) },
            { 'Golpe crítico', Pct(GetRangedCritChance and GetRangedCritChance()) },
            { 'Golpe', Pct(Bono(CR_HIT_RANGED)) },
            { 'Celeridad', Pct(Bono(CR_HASTE_RANGED)) },
            { 'Penetración de armadura', Pct(GetArmorPenetration and GetArmorPenetration()) },
        } }
    end
    if MAGIA[clase] then
        local poder, critico = 0, 0
        for escuela = 2, 7 do
            poder = math.max(poder, GetSpellBonusDamage and GetSpellBonusDamage(escuela) or 0)
            critico = math.max(critico, GetSpellCritChance and GetSpellCritChance(escuela) or 0)
        end
        local _, lanzando = 0, 0
        if GetManaRegen then _, lanzando = GetManaRegen() end
        s[#s + 1] = { 'Hechizos', {
            { 'Poder con hechizos', tostring(poder) },
            { 'Sanación', tostring(GetSpellBonusHealing and GetSpellBonusHealing() or 0) },
            { 'Golpe crítico', Pct(critico) },
            { 'Golpe', Pct(Bono(CR_HIT_SPELL)) },
            { 'Celeridad', Pct(Bono(CR_HASTE_SPELL)) },
            { 'Maná cada 5 s', tostring(math.floor((lanzando or 0) * 5 + 0.5)) },
        } }
    end
    local base, mod = 0, 0
    if UnitDefense then base, mod = UnitDefense('player') end
    s[#s + 1] = { 'Defensa', {
        { 'Defensa', tostring((base or 0) + (mod or 0)) },
        { 'Esquivar', Pct(GetDodgeChance and GetDodgeChance()) },
        { 'Parar', Pct(GetParryChance and GetParryChance()) },
        { 'Bloquear', Pct(GetBlockChance and GetBlockChance()) },
        { 'Temple', tostring(GetCombatRating and CR_CRIT_TAKEN_MELEE and GetCombatRating(CR_CRIT_TAKEN_MELEE) or 0) },
    } }
    return s
end

local cabeceras, lineas = {}, {}
local grande -- el número grande del nivel de objeto

local function Cabecera(p, i)
    local c = cabeceras[i]
    if c then return c end
    c = CreateFrame('Frame', nil, p)
    c:SetHeight(22)
    c.fondo = c:CreateTexture(nil, 'BACKGROUND')
    c.fondo:SetAllPoints()
    c.fondo:SetTexture(0, 0, 0, 0.55)
    c.raya = c:CreateTexture(nil, 'ARTWORK')
    c.raya:SetTexture(1, 0.82, 0, 0.35)
    c.raya:SetHeight(1)
    c.raya:SetPoint('BOTTOMLEFT'); c.raya:SetPoint('BOTTOMRIGHT')
    c.texto = c:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    c.texto:SetPoint('CENTER')
    cabeceras[i] = c
    return c
end

local function Linea(p, i)
    local l = lineas[i]
    if l then return l end
    l = {}
    l.etiqueta = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    l.etiqueta:SetJustifyH('LEFT')
    l.valor = p:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    l.valor:SetJustifyH('RIGHT')
    lineas[i] = l
    return l
end

function Personaje.DibujarEstadisticas()
    if not ventana or not ventana:IsShown() then return end
    local p = ventana.estad
    local y, nc, nl = -10, 0, 0
    for _, sec in ipairs(Personaje.Estadisticas()) do
        nc = nc + 1
        local c = Cabecera(p, nc)
        c:ClearAllPoints()
        c:SetPoint('TOPLEFT', 8, y); c:SetPoint('TOPRIGHT', -8, y)
        c.texto:SetText(sec[1])
        c:Show()
        y = y - 26
        -- El nivel de objeto en grande, como en Retail
        if sec.grande then
            if not grande then grande = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormalHuge') end
            local g = grande
            g:ClearAllPoints(); g:SetPoint('TOP', 0, y - 2)
            g:SetText(sec.grande)
            g:SetTextColor(0.64, 0.21, 0.93)
            g:Show()
            y = y - 32
        end
        for _, fila in ipairs(sec[2]) do
            nl = nl + 1
            local l = Linea(p, nl)
            l.etiqueta:ClearAllPoints(); l.etiqueta:SetPoint('TOPLEFT', 16, y)
            l.valor:ClearAllPoints(); l.valor:SetPoint('TOPRIGHT', -16, y)
            l.etiqueta:SetText(fila[1] .. ':')
            l.valor:SetText(fila[2])
            l.etiqueta:Show(); l.valor:Show()
            y = y - 15
        end
        y = y - 8
    end
    for i = nc + 1, #cabeceras do cabeceras[i]:Hide() end
    for i = nl + 1, #lineas do lineas[i].etiqueta:Hide(); lineas[i].valor:Hide() end
end

-----------------------------------
-- Listas de la derecha (reputación, monedas, títulos, conjuntos, habilidades)
-- Cada lista: Cuantos() y Fila(i) -> { texto, cabecera, plegada, hijo, icono, barra
-- = { valor, max, r, g, b, texto }, derecha, marcada }, Clic(i, boton) y Ayuda(i).

local LISTAS = {}
-- Orden de las pestañas de la derecha
local ORDEN_LISTAS = { 'conjuntos', 'monedas', 'habilidades', 'reputacion', 'titulos' }
local function Lista(clave, nombre, datos)
    datos.clave, datos.nombre = clave, nombre
    LISTAS[clave] = datos
end

-- Reputación
local function NombreNivel(n)
    local sexo = UnitSex and UnitSex('player') or 2
    return (GetText and GetText('FACTION_STANDING_LABEL' .. n, sexo)) or _G['FACTION_STANDING_LABEL' .. n] or ''
end
Lista('reputacion', 'Reputación', {
    Cuantos = function() return GetNumFactions and GetNumFactions() or 0 end,
    Fila = function(i)
        local nombre, _, nivel, minimo, maximo, valor, _, _, cabecera, plegada, tieneRep, seguida, hijo = GetFactionInfo(i)
        local f = { texto = nombre, cabecera = cabecera, plegada = plegada, hijo = hijo, marcada = seguida }
        if not cabecera or tieneRep then
            local c = FACTION_BAR_COLORS and FACTION_BAR_COLORS[nivel] or { r = 0.6, g = 0.6, b = 0.6 }
            f.barra = { (valor or 0) - (minimo or 0), math.max(1, (maximo or 1) - (minimo or 0)), c.r, c.g, c.b, NombreNivel(nivel) }
        end
        return f
    end,
    Clic = function(i)
        local _, _, _, _, _, _, _, _, cabecera, plegada, tieneRep, seguida = GetFactionInfo(i)
        if cabecera and not tieneRep then
            if plegada then ExpandFactionHeader(i) else CollapseFactionHeader(i) end
        elseif SetWatchedFactionIndex then
            SetWatchedFactionIndex(seguida and 0 or i)
        end
    end,
    Ayuda = function(i)
        local nombre, descripcion, nivel, minimo, maximo, valor, _, _, cabecera = GetFactionInfo(i)
        GameTooltip:SetText(nombre or '', 1, 1, 1)
        if descripcion and descripcion ~= '' then GameTooltip:AddLine(descripcion, nil, nil, nil, true) end
        if not cabecera or (valor and maximo) then
            GameTooltip:AddLine(NombreNivel(nivel) .. ': ' .. ((valor or 0) - (minimo or 0)) .. ' / ' .. ((maximo or 0) - (minimo or 0)), 1, 0.82, 0)
        end
        GameTooltip:AddLine('Clic: seguirla en la barra de experiencia', 0.6, 0.6, 0.6)
    end,
})

-- Monedas (con el oro arriba)
local ICONOS_EXTRA = {
    [1] = 'Interface\\PVPFrame\\PVP-ArenaPoints-Icon',
}
Lista('monedas', 'Monedas', {
    Cuantos = function() return (GetCurrencyListSize and GetCurrencyListSize() or 0) + 1 end,
    Fila = function(i)
        if i == 1 then
            return { texto = 'Oro', derecha = GetCoinTextureString and GetCoinTextureString(GetMoney()) or tostring(GetMoney()) }
        end
        local nombre, cabecera, abierta, _, seguida, cantidad, extra, icono = GetCurrencyListInfo(i - 1)
        if extra == 2 then icono = 'Interface\\PVPFrame\\PVP-Currency-' .. (UnitFactionGroup('player') or 'Alliance')
        elseif ICONOS_EXTRA[extra] then icono = ICONOS_EXTRA[extra] end
        return { texto = nombre, cabecera = cabecera, plegada = cabecera and not abierta, icono = not cabecera and icono or nil,
            derecha = not cabecera and tostring(cantidad or 0) or nil, marcada = seguida }
    end,
    Clic = function(i)
        if i == 1 then return end
        local _, cabecera, abierta, _, seguida = GetCurrencyListInfo(i - 1)
        if cabecera then
            if ExpandCurrencyList then ExpandCurrencyList(i - 1, abierta and 0 or 1) end
        elseif SetCurrencyBackpack then
            SetCurrencyBackpack(i - 1, seguida and 0 or 1)
        end
    end,
    Ayuda = function(i)
        if i == 1 then GameTooltip:SetText('Oro', 1, 1, 1) return end
        if GameTooltip.SetCurrencyToken then GameTooltip:SetCurrencyToken(i - 1) end
        GameTooltip:AddLine('Clic: mostrarla en la mochila (hasta 3)', 0.6, 0.6, 0.6)
    end,
})

-- Títulos: los conocidos, por orden alfabético; el primero es «Sin título»
local titulos = {}
local function LeerTitulos()
    titulos = { { id = -1, nombre = 'Sin título' } }
    local otros = {}
    for i = 1, (GetNumTitles and GetNumTitles() or 0) do
        if IsTitleKnown and IsTitleKnown(i) == 1 or IsTitleKnown and IsTitleKnown(i) == true then
            local n = GetTitleName(i)
            if n then
                n = n:gsub('^%s+', ''):gsub('%s+$', '')
                otros[#otros + 1] = { id = i, nombre = n }
            end
        end
    end
    table.sort(otros, function(a, b) return a.nombre < b.nombre end)
    for _, t in ipairs(otros) do titulos[#titulos + 1] = t end
end
Personaje.LeerTitulos = LeerTitulos
Lista('titulos', 'Títulos', {
    Cuantos = function() LeerTitulos(); return #titulos end,
    Fila = function(i)
        local t = titulos[i]
        local actual = GetCurrentTitle and GetCurrentTitle() or -1
        if actual == 0 then actual = -1 end
        return { texto = t.nombre, marcada = t.id == actual }
    end,
    Clic = function(i) if SetCurrentTitle then SetCurrentTitle(titulos[i].id) end end,
    Ayuda = function(i) GameTooltip:SetText(titulos[i].nombre, 1, 1, 1); GameTooltip:AddLine('Clic: usar este título', 0.6, 0.6, 0.6) end,
})

-- Conjuntos de equipo (los del gestor del juego)
Lista('conjuntos', 'Conjuntos', {
    Cuantos = function() return GetNumEquipmentSets and GetNumEquipmentSets() or 0 end,
    Fila = function(i)
        local nombre, icono = GetEquipmentSetInfo(i)
        return { texto = nombre, icono = icono, marcada = nombre == Personaje.elegido }
    end,
    -- Clic: elegirlo; doble clic: equiparlo
    Clic = function(i)
        local nombre = GetEquipmentSetInfo(i)
        local ahora = GetTime and GetTime() or 0
        if Personaje.elegido == nombre and Personaje.clicConjunto and ahora - Personaje.clicConjunto < 0.4 then
            Personaje.Equipar(nombre)
        end
        Personaje.elegido, Personaje.clicConjunto = nombre, ahora
    end,
    Ayuda = function(i)
        local nombre = GetEquipmentSetInfo(i)
        if GameTooltip.SetEquipmentSet then GameTooltip:SetEquipmentSet(nombre) else GameTooltip:SetText(nombre or '', 1, 1, 1) end
        GameTooltip:AddLine('Clic: elegirlo. Doble clic: equiparlo. «+»: ver sus piezas', 0.6, 0.6, 0.6)
    end,
    Ayudar = function(f)
        if not f.indice then return end
        GameTooltip:SetOwner(f, 'ANCHOR_RIGHT')
        LISTAS.conjuntos.Ayuda(f.indice)
        GameTooltip:Show()
    end,
    vacio = 'No tienes conjuntos de equipo. Con «Nuevo» guardas el equipo que llevas puesto.',
})

-- Habilidades (armas, defensa, idiomas...): en WotLK importan
Lista('habilidades', 'Habilidades', {
    Cuantos = function() return GetNumSkillLines and GetNumSkillLines() or 0 end,
    Fila = function(i)
        local nombre, cabecera, abierta, rango, temporal, modificador, maximo = GetSkillLineInfo(i)
        local f = { texto = nombre, cabecera = cabecera, plegada = cabecera and not abierta }
        if not cabecera and maximo and maximo > 1 then
            local total = (rango or 0) + (temporal or 0) + (modificador or 0)
            f.barra = { rango or 0, maximo, 0.25, 0.45, 0.85, total .. ' / ' .. maximo }
        end
        return f
    end,
    Clic = function(i)
        local _, cabecera, abierta = GetSkillLineInfo(i)
        if cabecera then
            if abierta then CollapseSkillHeader(i) else ExpandSkillHeader(i) end
        end
    end,
    Ayuda = function(i)
        local nombre, _, _, _, _, _, _, _, _, _, _, _, descripcion = GetSkillLineInfo(i)
        GameTooltip:SetText(nombre or '', 1, 1, 1)
        if descripcion and descripcion ~= '' then GameTooltip:AddLine(descripcion, nil, nil, nil, true) end
    end,
})

local filas = {}
local function CrearFila(p, i)
    local b = CreateFrame('Button', nil, p)
    b:SetHeight(ALTO_FILA)
    b:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    b.fondo = b:CreateTexture(nil, 'BACKGROUND')
    b.fondo:SetAllPoints()
    b.signo = b:CreateTexture(nil, 'ARTWORK')
    b.signo:SetWidth(14); b.signo:SetHeight(14)
    b.signo:SetPoint('LEFT', 4, 0)
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetWidth(16); b.icono:SetHeight(16)
    b.texto = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    b.texto:SetJustifyH('LEFT')
    b.derecha = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    b.derecha:SetPoint('RIGHT', -8, 0)
    b.derecha:SetJustifyH('RIGHT')
    b.barra = CreateFrame('StatusBar', nil, b)
    b.barra:SetWidth(110); b.barra:SetHeight(14)
    b.barra:SetPoint('RIGHT', -6, 0)
    b.barra:SetStatusBarTexture('Interface\\TargetingFrame\\UI-StatusBar')
    b.barra.fondo = b.barra:CreateTexture(nil, 'BACKGROUND')
    b.barra.fondo:SetAllPoints()
    b.barra.fondo:SetTexture(0, 0, 0, 0.6)
    b.barra.texto = b.barra:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    b.barra.texto:SetPoint('CENTER')
    b:SetScript('OnClick', function(self, boton)
        local l = LISTAS[db.lado]
        if l and l.Clic and self.indice then
            l.Clic(self.indice, boton)
            Personaje.DibujarLista()
        end
    end)
    b:SetScript('OnEnter', function(self)
        local l = LISTAS[db.lado]
        if not (l and l.Ayuda and self.indice) then return end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        l.Ayuda(self.indice)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    filas[i] = b
    return b
end

local function PonerFila(b, f)
    local x = 6
    if f.cabecera then
        b.signo:SetTexture(f.plegada and 'Interface\\Buttons\\UI-PlusButton-Up' or 'Interface\\Buttons\\UI-MinusButton-Up')
        b.signo:Show()
        b.fondo:SetTexture(0, 0, 0, 0.45)
        b.texto:SetFontObject(GameFontNormal)
        x = 22
    else
        b.signo:Hide()
        b.fondo:SetTexture(0, 0, 0, 0)
        b.texto:SetFontObject(GameFontHighlightSmall)
        x = f.hijo and 34 or 16
    end
    if f.icono then
        b.icono:SetTexture(f.icono)
        b.icono:ClearAllPoints(); b.icono:SetPoint('LEFT', x, 0)
        b.icono:Show()
        x = x + 20
    else
        b.icono:Hide()
    end
    b.texto:ClearAllPoints()
    b.texto:SetPoint('LEFT', x, 0)
    b.texto:SetText(f.texto or '')
    if f.marcada then b.texto:SetTextColor(1, 0.82, 0) elseif not f.cabecera then b.texto:SetTextColor(1, 1, 1) end
    if f.barra then
        local v = f.barra
        b.barra:SetMinMaxValues(0, v[2])
        b.barra:SetValue(math.min(v[1], v[2]))
        b.barra:SetStatusBarColor(v[3], v[4], v[5])
        b.barra.texto:SetText(v[6] or '')
        b.barra:Show()
        b.texto:SetPoint('RIGHT', b.barra, 'LEFT', -6, 0)
    else
        b.barra:Hide()
        b.texto:SetPoint('RIGHT', b.derecha, 'LEFT', -6, 0)
    end
    b.derecha:SetText(f.derecha or '')
end

function Personaje.DibujarLista()
    if not ventana or not ventana:IsShown() then return end
    local lado = ventana.lado
    local l = LISTAS[db.lado] or LISTAS.reputacion
    for _, t in ipairs(lado.pestanas) do t:Marcar(t.clave == l.clave) end
    -- Los conjuntos van como fichas grandes; las demás listas, en filas
    local enFichas = l.clave == 'conjuntos'
    local cuantos = l.Cuantos()
    local total = enFichas and 0 or cuantos
    local visibles = lado.visibles
    if not enFichas then FauxScrollFrame_Update(lado.desplazar, total, visibles, ALTO_FILA) end
    local desde = FauxScrollFrame_GetOffset(lado.desplazar) or 0
    for k = 1, visibles do
        local b = filas[k] or CrearFila(lado, k)
        b:ClearAllPoints()
        b:SetPoint('TOPLEFT', 8, -40 - (k - 1) * ALTO_FILA)
        b:SetPoint('RIGHT', lado, 'RIGHT', -32, 0)
        local i = desde + k
        if i <= total then
            b.indice = i
            PonerFila(b, l.Fila(i))
            b:Show()
        else
            b.indice = nil
            b:Hide()
        end
    end
    Personaje.DibujarFichas(enFichas)
    if cuantos == 0 and l.vacio then lado.vacio:SetText(l.vacio); lado.vacio:Show() else lado.vacio:Hide() end
    Personaje.BotonesConjuntos(enFichas)
end

function Personaje.Lado(clave)
    if not LISTAS[clave] then return end
    db.lado = clave
    if ventana then FauxScrollFrame_SetOffset(ventana.lado.desplazar, 0); ventana.lado.desplazar:SetVerticalScroll(0) end
    Personaje.DibujarLista()
end

-----------------------------------
-- Ventana

local function CrearPestanaLado(lado, clave, nombre, x, ancho)
    local t = CreateFrame('Button', nil, lado)
    t.clave = clave
    t:SetWidth(ancho); t:SetHeight(24)
    t:SetPoint('TOPLEFT', x, -8)
    t.fondo = t:CreateTexture(nil, 'BACKGROUND')
    t.fondo:SetAllPoints()
    t.raya = t:CreateTexture(nil, 'ARTWORK')
    t.raya:SetHeight(2)
    t.raya:SetPoint('BOTTOMLEFT'); t.raya:SetPoint('BOTTOMRIGHT')
    t.raya:SetTexture(1, 0.82, 0, 0.9)
    t:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    t.texto = t:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    t.texto:SetPoint('CENTER', 0, 1)
    t.texto:SetText(nombre)
    function t:Marcar(si)
        if si then
            self.fondo:SetTexture(0.25, 0.18, 0.05, 0.9); self.raya:Show(); self.texto:SetTextColor(1, 1, 1)
        else
            self.fondo:SetTexture(0, 0, 0, 0.5); self.raya:Hide(); self.texto:SetTextColor(1, 0.82, 0)
        end
    end
    t:SetScript('OnClick', function(self)
        if PlaySound then PlaySound('igCharacterInfoTab') end
        Personaje.Lado(self.clave)
    end)
    return t
end

local function CrearVentana()
    local v = CreateFrame('Frame', 'DFPersonaje', UIParent)
    ventana = v
    local ancho, alto = ANCHO_VENTANA, ALTO_VENTANA
    if DF.Hechizos and DF.Hechizos.MedidaGrande then ancho, alto = DF.Hechizos.MedidaGrande() end
    v:SetWidth(ancho)
    v:SetHeight(alto)
    v:SetScale(db.escala or 0.9)
    v:SetFrameStrata('HIGH')
    v:SetToplevel(true)
    v:SetClampedToScreen(true)
    v:EnableMouse(true)
    v:SetMovable(true)
    v:RegisterForDrag('LeftButton')
    v.retrato = H.Material(v, true) or false
    v:SetScript('OnDragStart', function(self) self:StartMoving() end)
    v:SetScript('OnDragStop', function(self) self:StopMovingOrSizing() end)
    tinsert(UISpecialFrames, 'DFPersonaje')

    -- El nombre va en un marco por encima del borde de metal (que tapa lo de la ventana)
    v.arriba = CreateFrame('Frame', nil, v)
    v.arriba:SetAllPoints()
    v.arriba:SetFrameLevel(v:GetFrameLevel() + 12)
    v.titulo = v.arriba:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    v.titulo:SetPoint('TOP', 0, -6)
    local cerrar = CreateFrame('Button', nil, v, 'UIPanelCloseButton')
    cerrar:SetPoint('TOPRIGHT', 2, 2)
    cerrar:SetFrameLevel(v:GetFrameLevel() + 10)

    -- Izquierda: modelo y huecos
    local e = CreateFrame('Frame', nil, v)
    e:SetPoint('TOPLEFT', 12, -ARRIBA)
    e:SetPoint('BOTTOMLEFT', 12, 12)
    e:SetWidth(ANCHO_EQUIPO)
    H.Interior(e, true)
    v.equipo = e
    v.nivel = v:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    v.nivel:SetPoint('BOTTOM', e, 'TOP', 0, 8)
    v.clasica = CreateFrame('Button', nil, e, 'UIPanelButtonTemplate')
    v.clasica:SetWidth(120); v.clasica:SetHeight(22)
    v.clasica:SetPoint('BOTTOMRIGHT', -8, 8)
    v.clasica:SetText('Ventana clásica')
    v.clasica:SetFrameLevel(e:GetFrameLevel() + 6)
    v.clasica:SetScript('OnClick', function() Personaje.Clasica('PaperDollFrame') end)

    -- Medio: estadísticas
    local st = CreateFrame('Frame', nil, v)
    st:SetPoint('TOPLEFT', e, 'TOPRIGHT', 8, 0)
    st:SetPoint('BOTTOMLEFT', e, 'BOTTOMRIGHT', 8, 0)
    st:SetWidth(ANCHO_ESTAD)
    H.Interior(st)
    v.estad = st

    -- Derecha: reputación, monedas, títulos, conjuntos, habilidades
    local lado = CreateFrame('Frame', nil, v)
    lado:SetPoint('TOPLEFT', st, 'TOPRIGHT', 8, 0)
    lado:SetPoint('BOTTOMRIGHT', -12, 12)
    H.Interior(lado)
    v.lado = lado
    lado.pestanas = {}
    local anchoLado = ancho - 12 - ANCHO_EQUIPO - 8 - ANCHO_ESTAD - 8 - 12
    local anchoPestana = math.floor((anchoLado - 16 - 4 * (#ORDEN_LISTAS - 1)) / #ORDEN_LISTAS)
    for i, clave in ipairs(ORDEN_LISTAS) do
        lado.pestanas[i] = CrearPestanaLado(lado, clave, LISTAS[clave].nombre, 8 + (i - 1) * (anchoPestana + 4), anchoPestana)
    end
    lado.desplazar = CreateFrame('ScrollFrame', 'DFPersonajeDesplazar', lado, 'FauxScrollFrameTemplate')
    lado.desplazar:SetPoint('TOPLEFT', 8, -40)
    lado.desplazar:SetPoint('BOTTOMRIGHT', -30, 40)
    lado.desplazar:SetScript('OnVerticalScroll', function(self, d)
        FauxScrollFrame_OnVerticalScroll(self, d, db.lado == 'conjuntos' and 46 or ALTO_FILA, Personaje.DibujarLista)
    end)
    lado.visibles = math.floor((alto - ARRIBA - 12 - 40 - 40) / ALTO_FILA)
    lado.altoUtil = alto - ARRIBA - 12 - 40 - 40
    lado.anchoUtil = anchoLado - 8 - 32
    lado.vacio = lado:CreateFontString(nil, 'OVERLAY', 'GameFontDisable')
    lado.vacio:SetPoint('TOPLEFT', 16, -56)
    lado.vacio:SetPoint('RIGHT', -16, 0)
    lado.vacio:SetJustifyH('LEFT')
    -- Conjuntos: el gestor del juego (guardar, cambiar icono, borrar) al lado de la ventana
    Personaje.CrearGestor(lado)

    v:SetPoint('CENTER', 0, 20)
    v:SetScript('OnShow', function()
        if PlaySound then PlaySound('igCharacterInfoOpen') end
        -- Si la ventana del juego estaba abierta se cierra antes de llevarse sus huecos
        if CharacterFrame and CharacterFrame:IsShown() and HideUIPanel then HideUIPanel(CharacterFrame) end
        Tomar()
        if CharacterModelFrame and CharacterModelFrame.SetUnit then CharacterModelFrame:SetUnit('player') end
        Personaje.Encabezado()
        Personaje.DibujarEstadisticas()
        Personaje.DibujarLista()
        if DF.NivelObjeto and DF.NivelObjeto.ActualizarPropio then DF.NivelObjeto.ActualizarPropio() end
    end)
    v:SetScript('OnHide', function()
        if PlaySound then PlaySound('igCharacterInfoClose') end
        if ventana.lado.editor then ventana.lado.editor:Hide() end
    end)
    -- Las estadísticas cambian a menudo: se redibujan como mucho cada 0,2 s
    local espera = 0
    v:SetScript('OnUpdate', function(self, t)
        if not self.sucio then return end
        espera = espera + (t or 0)
        if espera < 0.2 then return end
        espera = 0
        self.sucio = nil
        Personaje.DibujarEstadisticas()
    end)
    v:Hide()
end

function Personaje.Encabezado()
    if not ventana then return end
    ventana.titulo:SetText(UnitPVPName and UnitPVPName('player') or UnitName('player'))
    local clase, archivo = UnitClass('player')
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[archivo or '']
    local texto = 'Nivel ' .. UnitLevel('player') .. ' ' .. (clase or '') .. ' ' .. (UnitRace('player') or '')
    ventana.nivel:SetText(texto)
    if c then ventana.nivel:SetTextColor(c.r, c.g, c.b) end
    if ventana.retrato and SetPortraitTexture then SetPortraitTexture(ventana.retrato, 'player') end
end

-----------------------------------
-- Conjuntos como fichas a todo el ancho (como en Retail): icono grande, nombre,
-- cuántas piezas lleva puestas y una flecha que despliega las piezas del conjunto.

local ALTO_FICHA, LADO_PIEZA = 46, 28
local fichas = {}
Personaje.abiertos = {}

-- Piezas de un conjunto: { hueco, idObjeto, puesta }
function Personaje.Piezas(nombre)
    local r = {}
    local ids = GetEquipmentSetItemIDs and GetEquipmentSetItemIDs(nombre)
    if not ids then return r end
    for hueco = 1, 19 do
        local id = ids[hueco]
        if id and id > 1 then -- 0 vacío, 1 ignorado
            local puesto = GetInventoryItemID and GetInventoryItemID('player', hueco)
            r[#r + 1] = { hueco, id, puesto == id }
        end
    end
    return r
end

local function CrearPieza(f, i)
    local p = CreateFrame('Button', nil, f)
    p:SetWidth(LADO_PIEZA); p:SetHeight(LADO_PIEZA)
    p.tex = p:CreateTexture(nil, 'ARTWORK')
    p.tex:SetPoint('TOPLEFT', 2, -2); p.tex:SetPoint('BOTTOMRIGHT', -2, 2)
    p.marco = p:CreateTexture(nil, 'BACKGROUND')
    p.marco:SetAllPoints()
    p:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
    p:SetScript('OnEnter', function(self)
        if not self.id then return end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetHyperlink('item:' .. self.id)
        GameTooltip:AddLine(self.puesta and 'Lo llevas puesto' or 'No lo llevas puesto', self.puesta and 0.2 or 1, self.puesta and 1 or 0.5, 0.2)
        GameTooltip:Show()
    end)
    p:SetScript('OnLeave', function() GameTooltip:Hide() end)
    f.piezas[i] = p
    return p
end

local function CrearFicha(lado, k)
    local f = CreateFrame('Button', nil, lado)
    f:SetHeight(ALTO_FICHA)
    f:RegisterForClicks('LeftButtonUp')
    f.fondo = f:CreateTexture(nil, 'BACKGROUND')
    f.fondo:SetAllPoints()
    f.elegida = f:CreateTexture(nil, 'BORDER')
    f.elegida:SetAllPoints()
    f.elegida:SetTexture(1, 0.82, 0, 0.16)
    f.raya = f:CreateTexture(nil, 'ARTWORK')
    f.raya:SetHeight(1)
    f.raya:SetPoint('BOTTOMLEFT'); f.raya:SetPoint('BOTTOMRIGHT')
    f.raya:SetTexture(1, 0.82, 0, 0.25)
    f.brillo = f:CreateTexture(nil, 'HIGHLIGHT')
    f.brillo:SetPoint('TOPLEFT'); f.brillo:SetPoint('RIGHT')
    f.brillo:SetHeight(ALTO_FICHA)
    f.brillo:SetTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight')
    f.brillo:SetBlendMode('ADD')
    f.icono = f:CreateTexture(nil, 'ARTWORK')
    f.icono:SetWidth(38); f.icono:SetHeight(38)
    f.icono:SetPoint('TOPLEFT', 4, -4)
    f.nombre = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    f.nombre:SetPoint('TOPLEFT', f.icono, 'TOPRIGHT', 8, -2)
    f.nombre:SetJustifyH('LEFT')
    f.detalle = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    f.detalle:SetPoint('TOPLEFT', f.nombre, 'BOTTOMLEFT', 0, -3)
    f.detalle:SetJustifyH('LEFT')
    f.puesto = f:CreateTexture(nil, 'OVERLAY')
    f.puesto:SetWidth(22); f.puesto:SetHeight(22)
    f.puesto:SetPoint('TOPRIGHT', -30, -12)
    f.puesto:SetTexture('Interface\\Buttons\\UI-CheckBox-Check')
    f.flecha = CreateFrame('Button', nil, f)
    f.flecha:SetWidth(20); f.flecha:SetHeight(20)
    f.flecha:SetPoint('TOPRIGHT', -6, -13)
    f.flecha:SetScript('OnClick', function(self)
        local n = self:GetParent().conjunto
        Personaje.abiertos[n] = not Personaje.abiertos[n] or nil
        Personaje.DibujarLista()
    end)
    f.piezas = {}
    f:SetScript('OnClick', function(self)
        LISTAS.conjuntos.Clic(self.indice)
        Personaje.DibujarLista()
    end)
    f:SetScript('OnEnter', function(self) LISTAS.conjuntos.Ayudar(self) end)
    f:SetScript('OnLeave', function() GameTooltip:Hide() end)
    fichas[k] = f
    return f
end

function Personaje.DibujarFichas(ver)
    local lado = ventana.lado
    if not ver then
        for _, f in ipairs(fichas) do f:Hide() end
        return
    end
    local total = GetNumEquipmentSets and GetNumEquipmentSets() or 0
    local desde = FauxScrollFrame_GetOffset(lado.desplazar) or 0
    local ancho = lado.anchoUtil
    local porFila = math.max(1, math.floor((ancho - 12) / (LADO_PIEZA + 2)))
    local y, k, cabe = -40, 0, 0
    for i = desde + 1, total do
        local nombre, icono = GetEquipmentSetInfo(i)
        local piezas = Personaje.Piezas(nombre)
        local abierta = Personaje.abiertos[nombre]
        local filasPiezas = abierta and math.max(1, math.ceil(#piezas / porFila)) or 0
        local alto = ALTO_FICHA + (abierta and filasPiezas * (LADO_PIEZA + 2) + 6 or 0)
        if k > 0 and -y + alto > lado.altoUtil then break end
        k = k + 1
        local f = fichas[k] or CrearFicha(lado, k)
        f.indice, f.conjunto = i, nombre
        f:ClearAllPoints()
        f:SetPoint('TOPLEFT', 8, y)
        f:SetWidth(ancho)
        f:SetHeight(alto)
        f.icono:SetTexture(icono)
        f.nombre:SetText(nombre)
        local puestas = 0
        for _, p in ipairs(piezas) do if p[3] then puestas = puestas + 1 end end
        local completo = #piezas > 0 and puestas == #piezas
        f.detalle:SetText(#piezas .. ' objetos · puestos: ' .. puestas .. (completo and '' or (' · faltan: ' .. (#piezas - puestas))))
        if completo then f.puesto:Show() else f.puesto:Hide() end
        f.fondo:SetTexture(0, 0, 0, completo and 0.65 or 0.45)
        if nombre == Personaje.elegido then f.elegida:Show() else f.elegida:Hide() end
        local signo = abierta and 'Interface\\Buttons\\UI-MinusButton-Up' or 'Interface\\Buttons\\UI-PlusButton-Up'
        f.flecha:SetNormalTexture(signo)
        for j, p in ipairs(abierta and piezas or {}) do
            local b = f.piezas[j] or CrearPieza(f, j)
            local fila, col = math.floor((j - 1) / porFila), (j - 1) % porFila
            b:ClearAllPoints()
            b:SetPoint('TOPLEFT', 6 + col * (LADO_PIEZA + 2), -(ALTO_FICHA + fila * (LADO_PIEZA + 2)))
            b.id, b.puesta = p[2], p[3]
            b.tex:SetTexture(GetItemIcon and GetItemIcon(p[2]) or nil)
            b.tex:SetVertexColor(1, 1, 1)
            if p[3] then b.marco:SetTexture(0.2, 0.8, 0.2, 0.8) else b.marco:SetTexture(0.4, 0.4, 0.4, 0.8) end
            b:Show()
        end
        for j = (abierta and #piezas or 0) + 1, #f.piezas do f.piezas[j]:Hide() end
        f:Show()
        y = y - alto - 4
        cabe = cabe + 1
    end
    for j = k + 1, #fichas do fichas[j]:Hide() end
    FauxScrollFrame_Update(lado.desplazar, total, math.max(1, cabe), ALTO_FICHA)
end

-----------------------------------
-- Conjuntos de equipo, todo dentro de la ventana:
-- abajo Equipar, Guardar (el equipo puesto en el elegido), Eliminar y Nuevo;
-- «Nuevo» abre en la misma lista el nombre y los iconos.

local MAX_CONJUNTOS = 10
local POR_FILA, FILAS_ICONOS, LADO_ICONO = 7, 9, 34

function Personaje.Equipar(nombre)
    if not nombre then return end
    if Combate() then Aviso('en combate no se puede cambiar de equipo.') return end
    if EquipmentManager_EquipSet then EquipmentManager_EquipSet(nombre)
    elseif UseEquipmentSet then UseEquipmentSet(nombre) end
end

-- Iconos para un conjunto: lo que llevas puesto (índice negativo) y los de macros
function Personaje.Iconos()
    local t = {}
    for hueco = 1, 19 do
        local tex = GetInventoryItemTexture and GetInventoryItemTexture('player', hueco)
        if tex then t[#t + 1] = { tex, -hueco } end
    end
    for i = 1, (GetNumMacroIcons and GetNumMacroIcons() or 0) do
        t[#t + 1] = { GetMacroIconInfo(i), i }
    end
    return t
end

-- Índice del icono que ya usa un conjunto (para guardarlo sin cambiarle el icono)
local function IndiceDeIcono(tex)
    for _, ic in ipairs(Personaje.Iconos()) do
        if ic[1] and tex and ic[1]:lower() == tex:lower() then return ic[2] end
    end
    return 1
end

local function Grabar(nombre, indice)
    if SaveEquipmentSet then SaveEquipmentSet(nombre, indice) end
    Personaje.elegido = nombre
    Personaje.DibujarLista()
end
Personaje.Grabar = Grabar

StaticPopupDialogs['DF_PERSONAJE_BORRAR_CONJUNTO'] = {
    text = '¿Borrar el conjunto de equipo «%s»?',
    button1 = 'Borrar', button2 = 'Cancelar',
    OnAccept = function(self)
        if DeleteEquipmentSet then DeleteEquipmentSet(self.data) end
        Personaje.elegido = nil
        Personaje.DibujarLista()
    end,
    timeout = 0, whileDead = 1, hideOnEscape = 1,
}
StaticPopupDialogs['DF_PERSONAJE_GUARDAR_CONJUNTO'] = {
    text = '¿Guardar en «%s» el equipo que llevas puesto?',
    button1 = 'Guardar', button2 = 'Cancelar',
    OnAccept = function(self) Grabar(self.data.nombre, self.data.indice) end,
    timeout = 0, whileDead = 1, hideOnEscape = 1,
}

local function Confirmar(clave, nombre, datos)
    local d = StaticPopup_Show and StaticPopup_Show(clave, nombre)
    if d then d.data = datos end
    return d
end

-- Guarda el equipo puesto en un conjunto (pregunta si ya existe)
function Personaje.GuardarConjunto(nombre, indice)
    if not nombre or nombre == '' then return end
    local existe = GetEquipmentSetInfoByName and GetEquipmentSetInfoByName(nombre)
    if existe then
        Confirmar('DF_PERSONAJE_GUARDAR_CONJUNTO', nombre, { nombre = nombre, indice = indice or IndiceDeIcono(existe) })
        return
    end
    if (GetNumEquipmentSets and GetNumEquipmentSets() or 0) >= MAX_CONJUNTOS then
        Aviso('ya tienes ' .. MAX_CONJUNTOS .. ' conjuntos de equipo, el máximo.')
        return
    end
    Grabar(nombre, indice or 1)
    return true
end

local function Boton(p, texto, ancho, fn)
    local b = CreateFrame('Button', nil, p, 'UIPanelButtonTemplate')
    b:SetWidth(ancho); b:SetHeight(22)
    b:SetText(texto)
    b:SetScript('OnClick', fn)
    return b
end

function Personaje.CrearGestor(lado)
    local botones = {}
    lado.botonesConjuntos = botones
    botones.equipar = Boton(lado, 'Equipar', 80, function() Personaje.Equipar(Personaje.elegido) end)
    botones.guardar = Boton(lado, 'Guardar', 80, function()
        if Personaje.elegido then Personaje.GuardarConjunto(Personaje.elegido) end
    end)
    botones.eliminar = Boton(lado, 'Eliminar', 80, function()
        if Personaje.elegido then Confirmar('DF_PERSONAJE_BORRAR_CONJUNTO', Personaje.elegido, Personaje.elegido) end
    end)
    botones.nuevo = Boton(lado, 'Nuevo', 80, function() Personaje.Editor(true) end)
    botones.equipar:SetPoint('BOTTOMLEFT', 10, 10)
    botones.guardar:SetPoint('LEFT', botones.equipar, 'RIGHT', 4, 0)
    botones.eliminar:SetPoint('LEFT', botones.guardar, 'RIGHT', 4, 0)
    botones.nuevo:SetPoint('BOTTOMRIGHT', -10, 10)

    -- Editor de un conjunto nuevo: tapa la lista mientras está abierto
    local e = CreateFrame('Frame', nil, lado)
    lado.editor = e
    e:SetPoint('TOPLEFT', 8, -38)
    e:SetPoint('BOTTOMRIGHT', -8, 8)
    e:SetFrameLevel(lado:GetFrameLevel() + 8)
    e:EnableMouse(true)
    e.fondo = e:CreateTexture(nil, 'BACKGROUND')
    e.fondo:SetAllPoints()
    e.fondo:SetTexture(0.03, 0.03, 0.035, 0.97)
    e.etiqueta = e:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    e.etiqueta:SetPoint('TOPLEFT', 10, -10)
    e.etiqueta:SetText('Nombre del conjunto (se guarda el equipo que llevas puesto)')
    e.nombre = CreateFrame('EditBox', 'DFPersonajeNombreConjunto', e, 'InputBoxTemplate')
    e.nombre:SetWidth(220); e.nombre:SetHeight(20)
    e.nombre:SetPoint('TOPLEFT', 16, -30)
    e.nombre:SetAutoFocus(false)
    e.nombre:SetMaxLetters(16)
    e.nombre:SetScript('OnEscapePressed', function() Personaje.Editor(false) end)
    e.nombre:SetScript('OnEnterPressed', function() Personaje.AceptarEditor() end)
    e.iconoTexto = e:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    e.iconoTexto:SetPoint('TOPLEFT', 10, -62)
    e.iconoTexto:SetText('Icono')
    e.iconos = {}
    for i = 1, POR_FILA * FILAS_ICONOS do
        local b = CreateFrame('CheckButton', nil, e)
        b:SetWidth(LADO_ICONO); b:SetHeight(LADO_ICONO)
        local f, c = math.floor((i - 1) / POR_FILA), (i - 1) % POR_FILA
        b:SetPoint('TOPLEFT', 12 + c * (LADO_ICONO + 6), -82 - f * (LADO_ICONO + 6))
        b.tex = b:CreateTexture(nil, 'ARTWORK')
        b.tex:SetAllPoints()
        b:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
        b:SetCheckedTexture('Interface\\Buttons\\CheckButtonHilight', 'ADD')
        b:SetScript('OnClick', function(self)
            e.elegido = self.indice
            Personaje.DibujarIconos()
        end)
        e.iconos[i] = b
    end
    e.desplazar = CreateFrame('ScrollFrame', 'DFPersonajeIconos', e, 'FauxScrollFrameTemplate')
    e.desplazar:SetPoint('TOPLEFT', e.iconos[1], 'TOPLEFT', 0, 0)
    e.desplazar:SetPoint('BOTTOMRIGHT', e.iconos[#e.iconos], 'BOTTOMRIGHT', 0, 0)
    e.desplazar:SetScript('OnVerticalScroll', function(self, d)
        FauxScrollFrame_OnVerticalScroll(self, d, LADO_ICONO + 6, Personaje.DibujarIconos)
    end)
    -- Los iconos por encima del marco que desplaza, para que reciban los clics
    for _, b in ipairs(e.iconos) do b:SetFrameLevel(e.desplazar:GetFrameLevel() + 2) end
    e.aceptar = Boton(e, 'Aceptar', 90, function() Personaje.AceptarEditor() end)
    e.cancelar = Boton(e, 'Cancelar', 90, function() Personaje.Editor(false) end)
    e.cancelar:SetPoint('BOTTOMRIGHT', -2, 2)
    e.aceptar:SetPoint('RIGHT', e.cancelar, 'LEFT', -4, 0)
    e:Hide()
end

function Personaje.BotonesConjuntos(ver)
    local lado = ventana and ventana.lado
    if not lado or not lado.botonesConjuntos then return end
    local hay = Personaje.elegido and GetEquipmentSetInfoByName and GetEquipmentSetInfoByName(Personaje.elegido)
    if not hay then Personaje.elegido = nil end
    for clave, b in pairs(lado.botonesConjuntos) do
        if ver then b:Show() else b:Hide() end
        if clave ~= 'nuevo' then
            if hay then b:Enable() else b:Disable() end
        end
    end
    if not ver then lado.editor:Hide() end
end

function Personaje.DibujarIconos()
    local e = ventana.lado.editor
    local lista = e.lista or {}
    FauxScrollFrame_Update(e.desplazar, math.ceil(#lista / POR_FILA), FILAS_ICONOS, LADO_ICONO + 6)
    local desde = (FauxScrollFrame_GetOffset(e.desplazar) or 0) * POR_FILA
    for i, b in ipairs(e.iconos) do
        local ic = lista[desde + i]
        if ic then
            b.indice = ic[2]
            b.tex:SetTexture(ic[1])
            b:SetChecked(ic[2] == e.elegido)
            b:Show()
        else
            b.indice = nil
            b:Hide()
        end
    end
end

function Personaje.Editor(abrir)
    local e = ventana and ventana.lado.editor
    if not e then return end
    if not abrir then
        e.nombre:ClearFocus()
        e:Hide()
        return
    end
    e.lista = Personaje.Iconos()
    e.elegido = e.lista[1] and e.lista[1][2] or 1
    e.nombre:SetText('')
    e:Show()
    e.nombre:SetFocus()
    Personaje.DibujarIconos()
end

function Personaje.AceptarEditor()
    local e = ventana.lado.editor
    local nombre = (e.nombre:GetText() or ''):gsub('^%s+', ''):gsub('%s+$', '')
    if nombre == '' then Aviso('escribe un nombre para el conjunto.') return end
    Personaje.GuardarConjunto(nombre, e.elegido)
    Personaje.Editor(false)
end

-----------------------------------
-- Abrir y cerrar (reemplaza a la ventana del personaje del juego)

local original
local LADO_DE = { ReputationFrame = 'reputacion', TokenFrame = 'monedas', SkillFrame = 'habilidades' }

function Personaje.Alternar(pestana)
    if not db then return end
    if not ventana then CrearVentana() end
    pestana = pestana or 'PaperDollFrame'
    local lado = LADO_DE[pestana]
    if pestana ~= 'PaperDollFrame' and not lado then
        -- Mascota, JcJ...: la ventana del juego
        return Personaje.Clasica(pestana)
    end
    if lado then
        if ventana:IsShown() and db.lado == lado then ventana:Hide() return end
        Personaje.Lado(lado)
        if not ventana:IsShown() then ventana:Show() end
        return
    end
    if ventana:IsShown() then ventana:Hide() else ventana:Show() end
end

function Personaje.Clasica(pestana)
    if ventana and ventana:IsShown() then ventana:Hide() end
    Devolver()
    if original then original(pestana or 'PaperDollFrame') end
end

local function Reemplazar(si)
    if not original then original = ToggleCharacter end
    if si then
        ToggleCharacter = Personaje.Alternar
    else
        ToggleCharacter = original
        if ventana and ventana:IsShown() then ventana:Hide() end
        Devolver()
    end
    local boton = CharacterMicroButton
    if boton and boton.SetScript then
        boton:SetScript('OnClick', function() ToggleCharacter('PaperDollFrame') end)
    end
end

-- La ventana del juego, si se abre (ventana clásica), recupera sus huecos
local function EngancharClasica()
    if PaperDollFrame and PaperDollFrame.HookScript then
        PaperDollFrame:HookScript('OnShow', function() Devolver() end)
    end
end

-----------------------------------
-- Arranque

local function Iniciar()
    if db or not DF.db then return db end
    db = DF.db:RegisterNamespace('Personaje', PREDETERMINADO).profile
    return db
end

function Personaje.Ajustes() return Iniciar() end

function Personaje.Cambiar(campo, valor)
    if not Iniciar() then return end
    db[campo] = valor
    if campo == 'activado' then Reemplazar(valor) end
    if campo == 'escala' and ventana then ventana:SetScale(valor) end
end

SLASH_DFPERSONAJE1 = '/personaje'
SlashCmdList['DFPERSONAJE'] = function() if Iniciar() then Personaje.Alternar('PaperDollFrame') end end

local eventos = CreateFrame('Frame')
for _, e in ipairs({ 'PLAYER_LOGIN', 'UNIT_STATS', 'UNIT_RESISTANCES', 'UNIT_ATTACK_POWER', 'UNIT_RANGED_ATTACK_POWER',
    'UNIT_AURA', 'COMBAT_RATING_UPDATE', 'PLAYER_DAMAGE_DONE_MODS', 'PLAYER_EQUIPMENT_CHANGED', 'SKILL_LINES_CHANGED',
    'UPDATE_FACTION', 'CURRENCY_DISPLAY_UPDATE', 'PLAYER_MONEY', 'KNOWN_TITLES_UPDATE', 'EQUIPMENT_SETS_CHANGED',
    'PLAYER_LEVEL_UP', 'UNIT_NAME_UPDATE' }) do
    eventos:RegisterEvent(e)
end
eventos:SetScript('OnEvent', function(_, evento, unidad)
    if not Iniciar() then return end
    if evento == 'PLAYER_LOGIN' then
        if db.activado then Reemplazar(true) end
        EngancharClasica()
        return
    end
    if not ventana or not ventana:IsShown() then return end
    if unidad and type(unidad) == 'string' and evento:find('^UNIT_') and unidad ~= 'player' then return end
    if evento == 'UPDATE_FACTION' or evento == 'CURRENCY_DISPLAY_UPDATE' or evento == 'PLAYER_MONEY'
        or evento == 'KNOWN_TITLES_UPDATE' or evento == 'EQUIPMENT_SETS_CHANGED' or evento == 'SKILL_LINES_CHANGED' then
        Personaje.DibujarLista()
    end
    if evento == 'PLAYER_LEVEL_UP' or evento == 'UNIT_NAME_UPDATE' or evento == 'KNOWN_TITLES_UPDATE' then Personaje.Encabezado() end
    ventana.sucio = true
end)

-----------------------------------
-- Pestaña en la ventana de poderes (VentanaPoderes.lua), si está cargada

if DF.Poderes then
    DF.Poderes.Registrar({
        clave = 'personaje', texto = 'Personaje', orden = 1,
        Crear = function()
            if not Iniciar() or not db.activado then return end
            if not ventana then CrearVentana() end
            return ventana
        end,
    })
end
