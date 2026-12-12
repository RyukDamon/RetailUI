-- Personaje, con el diseño acordado (referencia 03 Personaje (C)\50 y la maqueta del 12-12):
--  * izquierda: el equipo en lista (los huecos del juego, más chicos, con el nombre de
--    la pieza, su nivel y los conjuntos en los que está); arriba, el conjunto activo
--    (PersonajeConjuntos.lua, se puede quitar);
--  * centro: el modelo con el GearScore y el nivel de objeto;
--  * derecha: las estadísticas por secciones de color.
-- Monedas, habilidades, reputación y títulos son pestañas aparte (PersonajeListas.lua).
-- Es la primera pestaña de la ventana de poderes (VentanaPoderes.lua); sin ella
-- funciona como ventana sola. La tecla del personaje (C) la abre.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas

local Personaje = {}
DF.Personaje = Personaje

local PREDETERMINADO = { profile = { activado = true, escala = 0.9 } }
local db
local ventana

-- Misma medida que el libro abierto (Hechizos.MedidaGrande)
local ANCHO_VENTANA, ALTO_VENTANA = 1152, 634
local ARRIBA = 56                     -- donde empiezan las columnas
local ANCHO_EQUIPO, ANCHO_CENTRO = 340, 440
local ALTO_FILA, LADO_HUECO = 26, 37  -- filas del equipo; los huecos del juego miden 37
local ESCALA_HUECO = 24 / LADO_HUECO  -- en la lista se ven de 24
local ARRIBA_FILAS = 64               -- debajo del título de la columna y del conjunto activo

local function Combate() return InCombatLockdown and InCombatLockdown() end
Personaje.Combate = Combate
local Aviso = H.Aviso
Personaje.Aviso = Aviso

-----------------------------------
-- Enganches para los módulos que se pueden quitar (conjuntos, listas):
-- { AlCrear(v), AlMostrar(v), AlActualizar(v, evento) }
local enganches = {}
function Personaje.Enganchar(m) enganches[#enganches + 1] = m end
local function Avisar(metodo, ...)
    for _, m in ipairs(enganches) do
        if m[metodo] then m[metodo](...) end
    end
end

-- Teclas del juego que abren otra pestaña: Teclas['ReputationFrame'] = función
Personaje.Teclas = {}

function Personaje.Medida()
    if DF.Hechizos and DF.Hechizos.MedidaGrande then return DF.Hechizos.MedidaGrande() end
    return ANCHO_VENTANA, ALTO_VENTANA
end
Personaje.ARRIBA = ARRIBA

-- Nivel, clase y raza (con el color de la clase) para el subtítulo de cada ventana
function Personaje.Encabezado(v)
    if not v then return end
    local clase, archivo = UnitClass('player')
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[archivo or '']
    v.subtitulo:SetText('Nivel ' .. UnitLevel('player') .. ' ' .. (clase or '') .. ' - ' .. (UnitRace('player') or ''))
    if c then v.subtitulo:SetTextColor(c.r, c.g, c.b) end
    if v.retrato and SetPortraitTexture then SetPortraitTexture(v.retrato, 'player') end
end

-- Marco grande común a Personaje y a las pestañas de listas
function Personaje.CrearMarco(nombre, titulo)
    local v = CreateFrame('Frame', nombre, UIParent)
    local ancho, alto = Personaje.Medida()
    v:SetWidth(ancho)
    v:SetHeight(alto)
    v:SetScale(db and db.escala or 0.9)
    v:SetFrameStrata('HIGH')
    v:SetToplevel(true)
    v:SetClampedToScreen(true)
    v:EnableMouse(true)
    v:SetMovable(true)
    v:RegisterForDrag('LeftButton')
    v.retrato = H.Material(v, true) or false
    v:SetScript('OnDragStart', function(self) self:StartMoving() end)
    v:SetScript('OnDragStop', function(self) self:StopMovingOrSizing() end)
    tinsert(UISpecialFrames, nombre)
    -- Título y botón de cerrar por encima del borde de metal (que tapa lo de la ventana)
    v.arriba = CreateFrame('Frame', nil, v)
    v.arriba:SetAllPoints()
    v.arriba:SetFrameLevel(v:GetFrameLevel() + 12)
    v.titulo = v.arriba:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    v.titulo:SetPoint('TOP', 0, -6)
    v.titulo:SetText(titulo or '')
    v.subtitulo = v.arriba:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    v.subtitulo:SetPoint('TOP', 0, -32)
    local cerrar = CreateFrame('Button', nil, v.arriba, 'UIPanelCloseButton')
    cerrar:SetPoint('TOPRIGHT', 2, 2)
    v:SetPoint('CENTER', 0, 20)
    v:Hide()
    return v
end

-----------------------------------
-- Huecos de equipo y modelo del juego, traídos a la ventana

local HUECOS = { 'Head', 'Neck', 'Shoulder', 'Back', 'Chest', 'Shirt', 'Tabard', 'Wrist', 'Hands', 'Waist',
    'Legs', 'Feet', 'Finger0', 'Finger1', 'Trinket0', 'Trinket1', 'MainHand', 'SecondaryHand', 'Ranged' }
local NOMBRE_HUECO = {
    Head = 'Cabeza', Neck = 'Cuello', Shoulder = 'Hombros', Back = 'Espalda', Chest = 'Pecho', Shirt = 'Camisa',
    Tabard = 'Tabardo', Wrist = 'Muñecas', Hands = 'Manos', Waist = 'Cintura', Legs = 'Piernas', Feet = 'Pies',
    Finger0 = 'Anillo 1', Finger1 = 'Anillo 2', Trinket0 = 'Abalorio 1', Trinket1 = 'Abalorio 2',
    MainHand = 'Mano principal', SecondaryHand = 'Mano secundaria', Ranged = 'A distancia',
}
Personaje.HUECOS = HUECOS

-- Dónde estaban los marcos del juego, para devolverlos (ventana clásica)
local originales = {}
local tomados = false

local function Guardar(f)
    if not f or originales[f] then return end
    local puntos = {}
    for i = 1, (f.GetNumPoints and f:GetNumPoints() or 0) do puntos[i] = { f:GetPoint(i) } end
    originales[f] = { padre = f:GetParent(), puntos = puntos, nivel = f:GetFrameLevel(),
        escala = f.GetScale and f:GetScale() or 1 }
end
Personaje.GuardarMarco = Guardar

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
    for i, s in ipairs(HUECOS) do
        local b = _G['Character' .. s .. 'Slot']
        local fila = ventana.filas[i]
        if b then
            Llevar(b, fila, 'LEFT', fila, 'LEFT', 2 / ESCALA_HUECO, 0)
            b:SetScale(ESCALA_HUECO)
        end
    end
    local c = ventana.centro
    -- Munición (en WotLK), abajo a la izquierda del modelo; sin ella si hay reliquia
    local municion = _G.CharacterAmmoSlot
    if municion then
        Llevar(municion, c, 'BOTTOMLEFT', c, 'BOTTOMLEFT', 12, 10)
        if UnitHasRelicSlot and UnitHasRelicSlot('player') then municion:Hide() end
    end
    local modelo = _G.CharacterModelFrame
    if modelo then
        Llevar(modelo, c, 'TOPLEFT', c, 'TOPLEFT', 6, -70)
        modelo:SetPoint('BOTTOMRIGHT', c, 'BOTTOMRIGHT', -6, 42)
        modelo:SetFrameLevel(c:GetFrameLevel() + 2)
    end
    -- La lista para elegir pieza (Alt sobre un hueco) va con los huecos
    local lista = _G.PaperDollFrameItemFlyout
    if lista then
        Guardar(lista)
        lista:SetParent(ventana.equipo)
        lista:SetFrameLevel(ventana.equipo:GetFrameLevel() + 30)
    end
end
Personaje.Tomar = Tomar

local function Devolver()
    if not tomados then return end
    tomados = false
    for f, o in pairs(originales) do
        f:SetParent(o.padre)
        f:ClearAllPoints()
        for _, p in ipairs(o.puntos) do f:SetPoint(unpack(p)) end
        if o.nivel then f:SetFrameLevel(o.nivel) end
        if o.escala and f.SetScale then f:SetScale(o.escala) end
    end
end
Personaje.Devolver = Devolver

-----------------------------------
-- Lista del equipo

local function CrearFilaEquipo(p, i)
    local f = CreateFrame('Button', nil, p)
    f:SetHeight(ALTO_FILA)
    f:SetPoint('TOPLEFT', 6, -ARRIBA_FILAS - (i - 1) * ALTO_FILA)
    f:SetPoint('RIGHT', p, 'RIGHT', -6, 0)
    f:SetFrameLevel(p:GetFrameLevel() + 1)
    f:RegisterForClicks('LeftButtonUp')
    f.fondo = f:CreateTexture(nil, 'BACKGROUND')
    f.fondo:SetAllPoints()
    f.fondo:SetTexture(1, 1, 1, i % 2 == 0 and 0.05 or 0.02)
    f.brillo = f:CreateTexture(nil, 'HIGHLIGHT')
    f.brillo:SetAllPoints()
    f.brillo:SetTexture(1, 0.82, 0, 0.08)
    f.hueco = f:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    f.hueco:SetPoint('TOPLEFT', 32, -2)
    f.hueco:SetJustifyH('LEFT')
    f.objeto = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    f.objeto:SetPoint('TOPLEFT', 32, -13)
    f.objeto:SetPoint('RIGHT', -36, 0)
    f.objeto:SetJustifyH('LEFT')
    f.nivel = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    f.nivel:SetPoint('BOTTOMRIGHT', -4, 2)
    f.conjuntos = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    f.conjuntos:SetPoint('TOPRIGHT', -4, -2)
    f.conjuntos:SetJustifyH('RIGHT')
    f.conjuntos:SetTextColor(0.3, 0.9, 0.3)
    f:SetScript('OnEnter', function(self)
        if not self.id then return end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetInventoryItem('player', self.id)
        GameTooltip:Show()
    end)
    f:SetScript('OnLeave', function() GameTooltip:Hide() end)
    -- Mayúsculas + clic: el enlace de la pieza al chat
    f:SetScript('OnClick', function(self)
        local enlace = self.id and GetInventoryItemLink('player', self.id)
        if enlace and IsModifiedClick and IsModifiedClick('CHATLINK') and ChatEdit_InsertLink then ChatEdit_InsertLink(enlace) end
    end)
    return f
end

function Personaje.DibujarEquipo()
    if not ventana or not ventana:IsShown() then return end
    local reliquia = UnitHasRelicSlot and UnitHasRelicSlot('player')
    for i, s in ipairs(HUECOS) do
        local f = ventana.filas[i]
        local id = GetInventorySlotInfo(s .. 'Slot')
        f.id = id
        f.hueco:SetText((s == 'Ranged' and reliquia) and 'Reliquia' or NOMBRE_HUECO[s])
        local enlace = id and GetInventoryItemLink('player', id)
        if enlace then
            local nombre, _, calidad, nivel = GetItemInfo(enlace)
            nombre = nombre or enlace:match('%[(.-)%]') or ''
            f.objeto:SetText(nombre)
            local c = H.ColorCalidad and H.ColorCalidad(calidad) or (ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[calidad or 1])
            if c then f.objeto:SetTextColor(c.r, c.g, c.b) else f.objeto:SetTextColor(1, 1, 1) end
            f.nivel:SetText(nivel and nivel > 1 and nivel or '')
        else
            f.objeto:SetText('Vacío')
            f.objeto:SetTextColor(0.5, 0.5, 0.5)
            f.nivel:SetText('')
        end
        f.conjuntos:SetText(Personaje.EtiquetaConjuntos and Personaje.EtiquetaConjuntos(id) or '')
    end
    -- GearScore y nivel medio (con el cálculo de NivelObjeto.lua)
    local N = DF.NivelObjeto
    local c = ventana.centro
    if N and N.Calcular then
        local medio, gs = N.Calcular('player')
        c.nivel:SetText(medio and medio > 0 and string.format('%.1f', medio) or '-')
        c.gs:SetText(gs and gs > 0 and gs or '-')
    end
end

-----------------------------------
-- Estadísticas

local CUERPO = { WARRIOR = true, PALADIN = true, ROGUE = true, DEATHKNIGHT = true, SHAMAN = true, DRUID = true }
local DISTANCIA = { HUNTER = true }
local MAGIA = { PALADIN = true, PRIEST = true, SHAMAN = true, MAGE = true, WARLOCK = true, DRUID = true }
local ATRIBUTOS = { 'Fuerza', 'Agilidad', 'Aguante', 'Intelecto', 'Espíritu' }
-- Color de la franja de cada sección
local COLOR = {
    atributos = { 0.62, 0.45, 0.05 }, ofensivo = { 0.62, 0.28, 0.05 }, hechizos = { 0.45, 0.15, 0.6 },
    defensa = { 0.1, 0.32, 0.6 }, utilidad = { 0.35, 0.3, 0.45 },
}

-- Icono de cada estadística: varios nombres por si alguno no está en el cliente
local ICONOS = {
    ['Fuerza'] = { 'Spell_Holy_FistOfJustice', 'Ability_Warrior_StrengthOfArms' },
    ['Agilidad'] = { 'Ability_Rogue_Sprint' },
    ['Aguante'] = { 'Spell_Nature_StoneSkinTotem', 'INV_Stone_10', 'Spell_Holy_PowerWordShield' },
    ['Intelecto'] = { 'INV_Misc_Book_09', 'INV_Misc_Book_06' },
    ['Espíritu'] = { 'Spell_Holy_DivineSpirit', 'Spell_Holy_PrayerOfSpirit' },
    ['Armadura'] = { 'INV_Chest_Plate04', 'Spell_Holy_DevotionAura' },
    ['Poder de ataque'] = { 'Ability_Warrior_BattleShout', 'Ability_MeleeDamage', 'Ability_Warrior_StrengthOfArms' },
    ['Golpe crítico'] = { 'Ability_CriticalStrike' },
    ['Índice de golpe'] = { 'Ability_Marksmanship' },
    ['Celeridad'] = { 'Spell_Nature_Bloodlust' },
    ['Pericia'] = { 'Ability_Warrior_WeaponMastery', 'INV_Sword_04', 'Ability_CriticalStrike' },
    ['Penetración de armadura'] = { 'Ability_Warrior_Sunder', 'Ability_CriticalStrike' },
    ['Poder con hechizos'] = { 'Spell_Fire_FlameBolt', 'Spell_Holy_MagicalSentry' },
    ['Sanación'] = { 'Spell_Holy_FlashHeal' },
    ['Maná cada 5 s'] = { 'Spell_Magic_ManaGain', 'INV_Potion_76', 'Spell_Holy_MagicalSentry' },
    ['Defensa'] = { 'Ability_Defend' },
    ['Esquivar'] = { 'Ability_Rogue_Feint', 'Spell_Nature_Invisibilty', 'Ability_Rogue_Sprint' },
    ['Parar'] = { 'Ability_Parry', 'INV_Sword_04' },
    ['Bloquear'] = { 'INV_Shield_06', 'Ability_Defend' },
    ['Temple'] = { 'INV_Jewelry_TrinketPVP_01' },
    ['Durabilidad del equipo'] = { 'Trade_BlackSmithing' },
}
-- Resistencias con los iconos de la ventana clásica: { escuela, nombre, arriba, abajo }
local RESISTENCIAS = {
    { 2, 'Fuego', 0, 0.11328125 }, { 3, 'Naturaleza', 0.11328125, 0.2265625 },
    { 4, 'Escarcha', 0.33984375, 0.453125 }, { 5, 'Sombras', 0.453125, 0.56640625 },
    { 6, 'Arcano', 0.2265625, 0.33984375 },
}
local elegidos = {} -- el nombre que sí cargó, por estadística

-- Pone el primer icono de la lista que el cliente tenga (SetTexture da nil si no está)
local function PonerIcono(tex, etiqueta)
    if elegidos[etiqueta] then tex:SetTexture(elegidos[etiqueta]) return true end
    for _, n in ipairs(ICONOS[etiqueta] or {}) do
        local ruta = 'Interface\\Icons\\' .. n
        if tex:SetTexture(ruta) then elegidos[etiqueta] = ruta return true end
    end
    -- Si el cliente no dice si cargó (ninguno dio respuesta), se usa el primero
    local lista = ICONOS[etiqueta]
    if lista and lista[1] then tex:SetTexture('Interface\\Icons\\' .. lista[1]) return true end
    tex:SetTexture(nil)
    return false
end
Personaje.PonerIcono = PonerIcono

local function Pct(v) return string.format('%.2f%%', v or 0) end
local function Bono(cr) return (GetCombatRatingBonus and cr) and GetCombatRatingBonus(cr) or 0 end
local function Indice(cr) return (GetCombatRating and cr) and GetCombatRating(cr) or 0 end

-- Durabilidad más baja del equipo puesto
local function Durabilidad()
    local minimo
    for hueco = 1, 19 do
        local actual, maximo = 0, 0
        if GetInventoryItemDurability then actual, maximo = GetInventoryItemDurability(hueco) end
        if actual and maximo and maximo > 0 then
            local p = actual / maximo * 100
            if not minimo or p < minimo then minimo = p end
        end
    end
    return minimo and string.format('%d%%', minimo) or '-'
end

-- Secciones: { titulo, color, { { etiqueta, valor }, ... } }
function Personaje.Estadisticas()
    local _, clase = UnitClass('player')
    local s = {}
    local l = {}
    for i, nombre in ipairs(ATRIBUTOS) do
        local _, efectivo = UnitStat('player', i)
        l[#l + 1] = { nombre, tostring(efectivo or 0) }
    end
    local _, armadura = UnitArmor('player')
    l[#l + 1] = { 'Armadura', tostring(armadura or 0) }
    s[#s + 1] = { 'Atributos', COLOR.atributos, l }
    if CUERPO[clase] then
        local base, mas, menos = UnitAttackPower('player')
        local pericia, pctPericia = 0, 0
        if GetExpertise then pericia = GetExpertise() or 0 end
        if GetExpertisePercent then pctPericia = GetExpertisePercent() or 0 end
        s[#s + 1] = { 'Cuerpo a cuerpo', COLOR.ofensivo, {
            { 'Poder de ataque', tostring((base or 0) + (mas or 0) + (menos or 0)) },
            { 'Golpe crítico', Pct(GetCritChance and GetCritChance()) },
            { 'Índice de golpe', Pct(Bono(CR_HIT_MELEE)) .. ' (' .. Indice(CR_HIT_MELEE) .. ')' },
            { 'Celeridad', Pct(Bono(CR_HASTE_MELEE)) },
            { 'Pericia', pericia .. ' (' .. Pct(pctPericia) .. ')' },
            { 'Penetración de armadura', Pct(GetArmorPenetration and GetArmorPenetration()) },
        } }
    end
    if DISTANCIA[clase] then
        local base, mas, menos = UnitRangedAttackPower('player')
        s[#s + 1] = { 'A distancia', COLOR.ofensivo, {
            { 'Poder de ataque', tostring((base or 0) + (mas or 0) + (menos or 0)) },
            { 'Golpe crítico', Pct(GetRangedCritChance and GetRangedCritChance()) },
            { 'Índice de golpe', Pct(Bono(CR_HIT_RANGED)) .. ' (' .. Indice(CR_HIT_RANGED) .. ')' },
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
        s[#s + 1] = { 'Hechizos', COLOR.hechizos, {
            { 'Poder con hechizos', tostring(poder) },
            { 'Sanación', tostring(GetSpellBonusHealing and GetSpellBonusHealing() or 0) },
            { 'Golpe crítico', Pct(critico) },
            { 'Índice de golpe', Pct(Bono(CR_HIT_SPELL)) .. ' (' .. Indice(CR_HIT_SPELL) .. ')' },
            { 'Celeridad', Pct(Bono(CR_HASTE_SPELL)) },
            { 'Maná cada 5 s', tostring(math.floor((lanzando or 0) * 5 + 0.5)) },
        } }
    end
    local base, mod = 0, 0
    if UnitDefense then base, mod = UnitDefense('player') end
    s[#s + 1] = { 'Defensa', COLOR.defensa, {
        { 'Defensa', tostring((base or 0) + (mod or 0)) },
        { 'Esquivar', Pct(GetDodgeChance and GetDodgeChance()) },
        { 'Parar', Pct(GetParryChance and GetParryChance()) },
        { 'Bloquear', Pct(GetBlockChance and GetBlockChance()) },
        { 'Temple', tostring(Indice(CR_CRIT_TAKEN_MELEE)) },
    } }
    -- Resistencias: una fila con los cinco iconos de la ventana clásica
    local r = {}
    for i, res in ipairs(RESISTENCIAS) do
        local _, total = 0, 0
        if UnitResistance then _, total = UnitResistance('player', res[1]) end
        r[i] = total or 0
    end
    s[#s + 1] = { 'Utilidad', COLOR.utilidad, {
        { 'Resistencias', resistencias = r },
        { 'Durabilidad del equipo', Durabilidad() },
    } }
    return s
end

local cabeceras, lineas = {}, {}

local function Cabecera(p, i)
    local c = cabeceras[i]
    if c then return c end
    c = CreateFrame('Frame', nil, p)
    c:SetHeight(20)
    c.fondo = c:CreateTexture(nil, 'BACKGROUND')
    c.fondo:SetAllPoints()
    c.fondo:SetTexture(1, 1, 1, 1)
    c.texto = c:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    c.texto:SetPoint('LEFT', 8, 0)
    cabeceras[i] = c
    return c
end

local function Linea(p, i)
    local l = lineas[i]
    if l then return l end
    l = {}
    l.icono = p:CreateTexture(nil, 'ARTWORK')
    l.icono:SetWidth(13); l.icono:SetHeight(13)
    l.icono:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    -- Fila de resistencias: cinco iconos con su número
    l.res = {}
    for i, res in ipairs(RESISTENCIAS) do
        local t = p:CreateTexture(nil, 'ARTWORK')
        t:SetWidth(16); t:SetHeight(16)
        t:SetTexture('Interface\\PaperDollInfoFrame\\UI-Character-ResistanceIcons')
        t:SetTexCoord(0, 1, res[3], res[4])
        local n = p:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
        n:SetPoint('LEFT', t, 'RIGHT', 2, 0)
        l.res[i] = { icono = t, numero = n }
    end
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
    local y, nc, nl = -32, 0, 0
    for _, sec in ipairs(Personaje.Estadisticas()) do
        nc = nc + 1
        local c = Cabecera(p, nc)
        c:ClearAllPoints()
        c:SetPoint('TOPLEFT', 6, y); c:SetPoint('TOPRIGHT', -6, y)
        local col = sec[2]
        if c.fondo.SetGradientAlpha then
            c.fondo:SetGradientAlpha('HORIZONTAL', col[1], col[2], col[3], 0.95, col[1], col[2], col[3], 0.15)
        else
            c.fondo:SetVertexColor(col[1], col[2], col[3], 0.8)
        end
        c.texto:SetText(string.upper(sec[1]))
        c:Show()
        y = y - 24
        for _, fila in ipairs(sec[3]) do
            nl = nl + 1
            local l = Linea(p, nl)
            l.icono:ClearAllPoints(); l.icono:SetPoint('TOPLEFT', 12, y + 1)
            l.etiqueta:ClearAllPoints(); l.etiqueta:SetPoint('TOPLEFT', 30, y)
            l.valor:ClearAllPoints(); l.valor:SetPoint('TOPRIGHT', -14, y)
            l.etiqueta:SetText(fila[1] .. ':')
            l.etiqueta:Show()
            if fila.resistencias then
                -- Los cinco iconos a la derecha de «Resistencias:»
                l.icono:Hide()
                l.etiqueta:SetPoint('TOPLEFT', 12, y)
                l.valor:Hide()
                for i, r in ipairs(l.res) do
                    r.icono:ClearAllPoints()
                    r.icono:SetPoint('TOPLEFT', 92 + (i - 1) * 44, y + 2)
                    r.numero:SetText(fila.resistencias[i])
                    r.icono:Show(); r.numero:Show()
                end
                y = y - 18
            else
                if PonerIcono(l.icono, fila[1]) then l.icono:Show() else l.icono:Hide() end
                for _, r in ipairs(l.res) do r.icono:Hide(); r.numero:Hide() end
                l.valor:SetText(fila[2])
                l.valor:Show()
                y = y - 15
            end
        end
        y = y - 8
    end
    for i = nc + 1, #cabeceras do cabeceras[i]:Hide() end
    for i = nl + 1, #lineas do
        local l = lineas[i]
        l.etiqueta:Hide(); l.valor:Hide(); l.icono:Hide()
        for _, r in ipairs(l.res) do r.icono:Hide(); r.numero:Hide() end
    end
end

-----------------------------------
-- Ventana

local function Titulo(p, texto)
    local t = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    t:SetPoint('TOP', 0, -8)
    t:SetText(texto)
    local raya = p:CreateTexture(nil, 'ARTWORK')
    raya:SetHeight(1)
    raya:SetPoint('TOPLEFT', 8, -24); raya:SetPoint('TOPRIGHT', -8, -24)
    raya:SetTexture(1, 0.82, 0, 0.35)
    return t
end

local function CrearVentana()
    local v = Personaje.CrearMarco('DFPersonaje', '')
    ventana = v

    -- Izquierda: equipo (y conjuntos, si está su módulo)
    local e = CreateFrame('Frame', nil, v)
    e:SetPoint('TOPLEFT', 12, -ARRIBA)
    e:SetPoint('BOTTOMLEFT', 12, 12)
    e:SetWidth(ANCHO_EQUIPO)
    H.Interior(e)
    v.equipo = e
    e.titulo = Titulo(e, 'EQUIPO')
    v.filas = {}
    for i = 1, #HUECOS do v.filas[i] = CrearFilaEquipo(e, i) end

    -- Centro: modelo, GearScore y nivel de objeto
    local c = CreateFrame('Frame', nil, v)
    c:SetPoint('TOPLEFT', e, 'TOPRIGHT', 8, 0)
    c:SetPoint('BOTTOMLEFT', e, 'BOTTOMRIGHT', 8, 0)
    c:SetWidth(ANCHO_CENTRO)
    H.Interior(c, true)
    v.centro = c
    c.etiquetaGS = c:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    c.etiquetaGS:SetPoint('TOP', -100, -12)
    c.etiquetaGS:SetText('GearScore:')
    c.gs = c:CreateFontString(nil, 'OVERLAY', 'GameFontNormalHuge')
    c.gs:SetPoint('TOP', c.etiquetaGS, 'BOTTOM', 0, -4)
    c.gs:SetTextColor(1, 0.82, 0)
    c.etiquetaNivel = c:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    c.etiquetaNivel:SetPoint('TOP', 100, -12)
    c.etiquetaNivel:SetText('Nivel de objeto:')
    c.nivel = c:CreateFontString(nil, 'OVERLAY', 'GameFontNormalHuge')
    c.nivel:SetPoint('TOP', c.etiquetaNivel, 'BOTTOM', 0, -4)
    c.nivel:SetTextColor(0.64, 0.21, 0.93)
    v.clasica = CreateFrame('Button', nil, c, 'UIPanelButtonTemplate')
    v.clasica:SetWidth(120); v.clasica:SetHeight(22)
    v.clasica:SetPoint('BOTTOM', 0, 10)
    v.clasica:SetText('Ventana clásica')
    v.clasica:SetFrameLevel(c:GetFrameLevel() + 6)
    v.clasica:SetScript('OnClick', function() Personaje.Clasica('PaperDollFrame') end)

    -- Derecha: estadísticas
    local st = CreateFrame('Frame', nil, v)
    st:SetPoint('TOPLEFT', c, 'TOPRIGHT', 8, 0)
    st:SetPoint('BOTTOMRIGHT', -12, 12)
    H.Interior(st)
    v.estad = st
    st.titulo = Titulo(st, 'ESTADÍSTICAS')

    v:SetScript('OnShow', function(self)
        if PlaySound then PlaySound('igCharacterInfoOpen') end
        -- Si la ventana del juego estaba abierta se cierra antes de llevarse sus huecos
        if CharacterFrame and CharacterFrame:IsShown() and HideUIPanel then HideUIPanel(CharacterFrame) end
        Tomar()
        if CharacterModelFrame and CharacterModelFrame.SetUnit then CharacterModelFrame:SetUnit('player') end
        self.titulo:SetText(UnitPVPName and UnitPVPName('player') or UnitName('player'))
        Personaje.Encabezado(self)
        Personaje.DibujarEquipo()
        Personaje.DibujarEstadisticas()
        Avisar('AlMostrar', self)
        if DF.NivelObjeto and DF.NivelObjeto.ActualizarPropio then DF.NivelObjeto.ActualizarPropio() end
    end)
    v:SetScript('OnHide', function(self)
        if PlaySound then PlaySound('igCharacterInfoClose') end
        Avisar('AlOcultar', self)
    end)
    -- Las estadísticas cambian a menudo: se redibujan como mucho cada 0,2 s
    local espera = 0
    v:SetScript('OnUpdate', function(self, t)
        if not self.sucio then return end
        espera = espera + (t or 0)
        if espera < 0.2 then return end
        espera = 0
        self.sucio = nil
        Personaje.DibujarEquipo()
        Personaje.DibujarEstadisticas()
    end)
    Avisar('AlCrear', v)
end

function Personaje.Ventana() return ventana end

-----------------------------------
-- Abrir y cerrar (reemplaza a la ventana del personaje del juego)

local original

function Personaje.Alternar(pestana)
    if not db then return end
    pestana = pestana or 'PaperDollFrame'
    if pestana ~= 'PaperDollFrame' then
        local tecla = Personaje.Teclas[pestana]
        if tecla then return tecla() end
        -- Mascota, JcJ...: la ventana del juego
        return Personaje.Clasica(pestana)
    end
    if not ventana then CrearVentana() end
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
        Avisar('AlApagar')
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
function Personaje.Activo() return Iniciar() and db.activado end

function Personaje.Cambiar(campo, valor)
    if not Iniciar() then return end
    db[campo] = valor
    if campo == 'activado' then Reemplazar(valor) end
    if campo == 'escala' then
        if ventana then ventana:SetScale(valor) end
        Avisar('AlEscalar', valor)
    end
end

SLASH_DFPERSONAJE1 = '/personaje'
SlashCmdList['DFPERSONAJE'] = function() if Iniciar() then Personaje.Alternar('PaperDollFrame') end end

local eventos = CreateFrame('Frame')
for _, e in ipairs({ 'PLAYER_LOGIN', 'UNIT_STATS', 'UNIT_RESISTANCES', 'UNIT_ATTACK_POWER', 'UNIT_RANGED_ATTACK_POWER',
    'UNIT_AURA', 'COMBAT_RATING_UPDATE', 'PLAYER_DAMAGE_DONE_MODS', 'PLAYER_EQUIPMENT_CHANGED', 'UNIT_INVENTORY_CHANGED',
    'UPDATE_INVENTORY_DURABILITY', 'EQUIPMENT_SETS_CHANGED', 'PLAYER_LEVEL_UP', 'UNIT_NAME_UPDATE', 'KNOWN_TITLES_UPDATE' }) do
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
    if evento == 'PLAYER_LEVEL_UP' or evento == 'UNIT_NAME_UPDATE' or evento == 'KNOWN_TITLES_UPDATE' then
        ventana.titulo:SetText(UnitPVPName and UnitPVPName('player') or UnitName('player'))
        Personaje.Encabezado(ventana)
    end
    Avisar('AlActualizar', ventana, evento)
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
