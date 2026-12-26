-- La mascota de combate (cazador, brujo y cualquiera con HasPetUI) dentro de Personaje: su pestaña,
-- junto a las demás, con el modelo 3D, nombre, nivel y familia, felicidad y experiencia del cazador,
-- atributos, daño y resistencias, y renombrar o abandonar donde el juego lo permite. Sustituye a la
-- pestaña de mascota de la ventana clásica. Los talentos van en TalentosMascota.lua.
-- Necesita Personaje.lua; se puede quitar y la mascota vuelve a la ventana del juego.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Personaje = DF.Personaje
if not Personaje then return end
local H = DF.Herramientas

local Mascota = {}
DF.PersonajeMascota = Mascota

local ARRIBA = 36
local ANCHO_ESTAD, ANCHO_ESTAD_CORTA = 360, 250
local ALTO_LINEA, ALTO_SECCION = 22, 24
-- Sitio de abajo para la experiencia y los botones: el modelo termina encima y no le tapan las patas
local PIE = 68
local ATRIBUTOS = { 'Fuerza', 'Agilidad', 'Aguante', 'Intelecto', 'Espíritu' }
local RECURSO = { [0] = 'Maná', [1] = 'Ira', [2] = 'Enfoque', [3] = 'Energía', [6] = 'Poder rúnico' }
-- Igual que en Personaje.lua: número de resistencia y su trozo de la imagen de iconos
local RESISTENCIAS = {
    { 2, 'Fuego', 0, 0.11328125 }, { 3, 'Naturaleza', 0.11328125, 0.2265625 },
    { 4, 'Escarcha', 0.33984375, 0.453125 }, { 5, 'Sombras', 0.453125, 0.56640625 },
    { 6, 'Arcano', 0.2265625, 0.33984375 },
}
local COLOR = { { 0.62, 0.45, 0.05 }, { 0.62, 0.28, 0.05 }, { 0.35, 0.3, 0.45 } }
-- Caras de la felicidad (UI-PetHappiness): feliz (3), contenta (2) y triste (1)
local CARA = { [1] = { 0.375, 0.5625 }, [2] = { 0.1875, 0.375 }, [3] = { 0, 0.1875 } }

local ventana
local peleando -- entre PLAYER_REGEN_DISABLED y ENABLED

local function Combate() return peleando or (InCombatLockdown and InCombatLockdown()) end

-- Hay mascota de combate, y si es de cazador
local function Hay()
    if not HasPetUI then return false, false end
    local si, cazador = HasPetUI()
    return si and true or false, cazador and true or false
end
Mascota.Hay = Hay

local function Num(v) return tostring(math.floor((v or 0) + 0.5)) end

-----------------------------------
-- Estadísticas: { título, { { etiqueta, valor, ayuda, resistencia } ... } }

function Mascota.Estadisticas()
    local atributos = {}
    for i, nombre in ipairs(ATRIBUTOS) do
        local base, efectivo, mas, menos = UnitStat('pet', i)
        local bono = (mas or 0) + (menos or 0)
        atributos[#atributos + 1] = { nombre, Num(efectivo),
            ayuda = 'Base ' .. Num(base) .. ', bonificación ' .. (bono >= 0 and '+' or '') .. Num(bono) }
    end
    atributos[#atributos + 1] = { 'Salud', Num(UnitHealthMax and UnitHealthMax('pet')) }
    local tipo = UnitPowerType and UnitPowerType('pet') or 0
    atributos[#atributos + 1] = { RECURSO[tipo] or 'Poder', Num(UnitPowerMax and UnitPowerMax('pet')) }
    local _, armadura = UnitArmor('pet')
    atributos[#atributos + 1] = { 'Armadura', Num(armadura), ayuda = 'Reduce el daño físico que recibe.' }

    local ataque = {}
    local minimo, maximo = 0, 0
    if UnitDamage then minimo, maximo = UnitDamage('pet') end
    local velocidad = UnitAttackSpeed and UnitAttackSpeed('pet') or 0
    ataque[#ataque + 1] = { 'Daño', Num(minimo) .. ' - ' .. Num(maximo), ayuda = 'Daño de cada golpe.' }
    ataque[#ataque + 1] = { 'Velocidad de ataque', string.format('%.2f', velocidad or 0), ayuda = 'Segundos entre golpes.' }
    if velocidad and velocidad > 0 then
        ataque[#ataque + 1] = { 'Daño por segundo', string.format('%.1f', ((minimo or 0) + (maximo or 0)) / 2 / velocidad) }
    end
    local base, mas, menos = UnitAttackPower('pet')
    ataque[#ataque + 1] = { 'Poder de ataque', Num((base or 0) + (mas or 0) + (menos or 0)) }
    ataque[#ataque + 1] = { 'Daño con hechizos', Num(GetPetSpellBonusDamage and GetPetSpellBonusDamage()),
        ayuda = 'Lo que suma a los hechizos de la mascota.' }

    local resistencias = {}
    for _, res in ipairs(RESISTENCIAS) do
        local _, total = UnitResistance('pet', res[1])
        resistencias[#resistencias + 1] = { res[2], Num(total), resistencia = res,
            ayuda = 'Reduce el daño de ' .. string.lower(res[2]) .. ' que recibe.' }
    end
    return { { 'Atributos', atributos }, { 'Ataque', ataque }, { 'Resistencias', resistencias } }
end

-----------------------------------
-- Pintar

local function Cabecera(p, i)
    local c = p.cabeceras[i]
    if c then return c end
    c = CreateFrame('Frame', nil, p)
    c:SetHeight(ALTO_SECCION)
    c.fondo = c:CreateTexture(nil, 'BACKGROUND')
    c.fondo:SetAllPoints()
    c.fondo:SetTexture(1, 1, 1, 1)
    c.texto = c:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    c.texto:SetPoint('LEFT', 10, 0)
    p.cabeceras[i] = c
    return c
end

local function Linea(p, i)
    local l = p.lineas[i]
    if l then return l end
    l = CreateFrame('Frame', nil, p)
    l:SetHeight(ALTO_LINEA)
    l:EnableMouse(true)
    l.fondo = l:CreateTexture(nil, 'BACKGROUND')
    l.fondo:SetAllPoints()
    l.fondo:SetTexture(1, 1, 1, i % 2 == 0 and 0.05 or 0)
    l.icono = l:CreateTexture(nil, 'ARTWORK')
    l.icono:SetWidth(16); l.icono:SetHeight(16)
    l.icono:SetPoint('LEFT', 6, 0)
    l.etiqueta = l:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    l.etiqueta:SetPoint('LEFT', 28, 0)
    l.valor = l:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    l.valor:SetPoint('RIGHT', -8, 0)
    l:SetScript('OnEnter', function(self)
        if not (self.fila and self.fila.ayuda) then return end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(self.fila[1] .. ' ' .. self.fila[2], 1, 1, 1)
        GameTooltip:AddLine(self.fila.ayuda, 1, 0.82, 0, true)
        GameTooltip:Show()
    end)
    l:SetScript('OnLeave', function() GameTooltip:Hide() end)
    p.lineas[i] = l
    return l
end

local function PonerIcono(l, fila)
    local res = fila.resistencia
    if res then
        l.icono:SetTexture('Interface\\PaperDollInfoFrame\\UI-Character-ResistanceIcons')
        l.icono:SetTexCoord(0, 1, res[3], res[4])
    else
        l.icono:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        if Personaje.PonerIcono then Personaje.PonerIcono(l.icono, fila[1]) end
    end
end

local function DibujarEstadisticas(p, si)
    local nc, nl, y = 0, 0, -8
    for k, sec in ipairs(si and Mascota.Estadisticas() or {}) do
        nc = nc + 1
        local c = Cabecera(p, nc)
        local col = COLOR[k]
        if c.fondo.SetGradientAlpha then
            c.fondo:SetGradientAlpha('HORIZONTAL', col[1], col[2], col[3], 0.95, col[1], col[2], col[3], 0.2)
        else
            c.fondo:SetVertexColor(col[1], col[2], col[3], 0.8)
        end
        c.texto:SetText(string.upper(sec[1]))
        c:ClearAllPoints()
        c:SetPoint('TOPLEFT', p, 'TOPLEFT', 6, y); c:SetPoint('TOPRIGHT', p, 'TOPRIGHT', -6, y)
        c:Show()
        y = y - ALTO_SECCION
        for _, fila in ipairs(sec[2]) do
            nl = nl + 1
            local l = Linea(p, nl)
            l.fila = fila
            l.etiqueta:SetText(fila[1])
            l.valor:SetText(fila[2])
            PonerIcono(l, fila)
            l:ClearAllPoints()
            l:SetPoint('TOPLEFT', p, 'TOPLEFT', 6, y); l:SetPoint('TOPRIGHT', p, 'TOPRIGHT', -6, y)
            l:Show()
            y = y - ALTO_LINEA
        end
        y = y - 4
    end
    for i = nc + 1, #p.cabeceras do p.cabeceras[i]:Hide() end
    for i = nl + 1, #p.lineas do p.lineas[i]:Hide() end
end

-- El modelo solo se vuelve a cargar si cambia la mascota (así no se reinicia su animación)
local function PintarModelo(v, si)
    local m = v.modelo
    if not si then
        m.guid = nil
        m:Hide()
        return
    end
    m:Show()
    local guid = UnitGUID and UnitGUID('pet') or 'pet'
    if m.guid == guid then return end
    m.guid = guid
    if m.ClearModel then m:ClearModel() end
    m:SetUnit('pet')
    if DF.PersonajeModelo then DF.PersonajeModelo.Fondo(m, 'player') end
    -- El fondo, en todo el recuadro (también detrás de la barra y los botones)
    local fondo = rawget(m, 'fondoRaza')
    if fondo then
        fondo:ClearAllPoints()
        fondo:SetPoint('TOPLEFT', v.centro, 'TOPLEFT', 4, -4)
        fondo:SetPoint('BOTTOMRIGHT', v.centro, 'BOTTOMRIGHT', -4, 4)
    end
end

local function PintarFelicidad(v, si, cazador)
    local f = v.felicidad
    local animo, dano
    if si and cazador and GetPetHappiness then animo, dano = GetPetHappiness() end
    if not (animo and CARA[animo]) then f:Hide() return end
    f.animo, f.dano = animo, dano
    f.cara:SetTexCoord(CARA[animo][1], CARA[animo][2], 0, 0.359375)
    f:Show()
end

local function AyudaFelicidad(self)
    GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
    GameTooltip:SetText(_G['PET_HAPPINESS' .. (self.animo or 1)] or 'Felicidad', 1, 1, 1)
    if self.dano then GameTooltip:AddLine('Hace el ' .. self.dano .. '% de su daño.', 1, 0.82, 0, true) end
    local comidas = GetPetFoodTypes and { GetPetFoodTypes() }
    if comidas and #comidas > 0 then
        GameTooltip:AddLine('Come: ' .. table.concat(comidas, ', '), 1, 0.82, 0, true)
    end
    GameTooltip:Show()
end

local function PintarExperiencia(v, si)
    local actual, siguiente
    if si and GetPetExperience then actual, siguiente = GetPetExperience() end
    if not (siguiente and siguiente > 0) then v.experiencia:Hide() return end
    v.experiencia:SetMinMaxValues(0, siguiente)
    v.experiencia:SetValue(math.min(actual or 0, siguiente))
    v.experiencia.texto:SetText('Experiencia ' .. (actual or 0) .. ' / ' .. siguiente)
    v.experiencia:Show()
end

-- Como en el menú del retrato de la mascota: abandonar las de cazador, y renombrarlas si aún se puede
local function PintarBotones(v, si)
    local abandonar = si and PetCanBeAbandoned and PetCanBeAbandoned()
    local renombrar = abandonar and PetCanBeRenamed and PetCanBeRenamed()
    for _, b in ipairs({ { v.abandonar, abandonar }, { v.renombrar, renombrar } }) do
        if b[2] then
            b[1]:Show()
            if Combate() then b[1]:Disable() else b[1]:Enable() end
        else
            b[1]:Hide()
        end
    end
end

function Mascota.Actualizar()
    local v = ventana
    if not (v and v:IsShown()) then return end
    local si, cazador = Hay()
    v.titulo:SetText('Mascota')
    v.subtitulo:SetText('')
    if v.retrato and SetPortraitTexture then SetPortraitTexture(v.retrato, si and 'pet' or 'player') end
    if si then
        v.cabeza:Show()
        v.nombre:SetText(UnitName('pet') or '')
        local familia = (UnitCreatureFamily and UnitCreatureFamily('pet'))
            or (UnitCreatureType and UnitCreatureType('pet')) or ''
        v.nivel:SetText('Nivel ' .. (UnitLevel('pet') or '?') .. ' ' .. familia)
        v.vacio:Hide()
    else
        v.cabeza:Hide()
        v.vacio:Show()
    end
    PintarModelo(v, si)
    PintarFelicidad(v, si, cazador)
    PintarExperiencia(v, si)
    PintarBotones(v, si)
    DibujarEstadisticas(v.estad, si)
end

-----------------------------------
-- La ventana

-- Del tamaño de las demás pestañas; contraídas, más estrecha
local function Medir(v)
    local C = DF.Contraida
    local corta = C and C.Activa()
    local ancho, alto = Personaje.Medida()
    if corta then ancho, alto = C.Medida() end
    if C then C.Medir(v, ancho, alto) end
    v.estad:SetWidth(corta and ANCHO_ESTAD_CORTA or ANCHO_ESTAD)
end

local function Boton(padre, texto, alClic)
    local B = DF.Buscador
    if B and B.BotonRojo then return B.BotonRojo(padre, texto, 140, alClic) end
    return H.BotonTexto(padre, texto, 140, alClic)
end

local function Crear()
    if ventana then return ventana end
    local v = Personaje.CrearMarco('DFPersonajemascota', 'Mascota')
    ventana = v

    local st = CreateFrame('Frame', nil, v)
    st:SetPoint('TOPRIGHT', -12, -ARRIBA)
    st:SetPoint('BOTTOMRIGHT', -12, 12)
    st:SetWidth(ANCHO_ESTAD)
    H.Interior(st)
    st.cabeceras, st.lineas = {}, {}
    v.estad = st

    local c = CreateFrame('Frame', nil, v)
    c:SetPoint('TOPLEFT', 12, -ARRIBA)
    c:SetPoint('BOTTOMLEFT', 12, 12)
    c:SetPoint('RIGHT', st, 'LEFT', -8, 0)
    H.Interior(c, true)
    v.centro = c

    local m = CreateFrame('PlayerModel', 'DFPersonajemascotaModelo', c)
    m:SetPoint('TOPLEFT', 4, -4)
    m:SetPoint('BOTTOMRIGHT', -4, PIE)
    m:SetFrameLevel(c:GetFrameLevel() + 3)
    if DF.PersonajeModelo then DF.PersonajeModelo.Enganchar(m) end
    v.modelo = m

    -- Nombre, nivel y familia encima del modelo, como en Personaje
    v.cabeza = CreateFrame('Frame', nil, c)
    v.cabeza:SetWidth(240); v.cabeza:SetHeight(48)
    v.cabeza:SetPoint('TOP', 0, -8)
    v.cabeza:SetFrameLevel(c:GetFrameLevel() + 6)
    if Personaje.Burbuja then Personaje.Burbuja(v.cabeza) end
    v.nombre = v.cabeza:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    v.nombre:SetPoint('TOP', 0, -8)
    v.nivel = v.cabeza:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    v.nivel:SetPoint('TOP', v.nombre, 'BOTTOM', 0, -4)

    local f = CreateFrame('Frame', nil, c)
    f:SetWidth(48); f:SetHeight(45)
    f:SetPoint('BOTTOMLEFT', 16, 64) -- abajo a la izquierda, sobre la barra de experiencia
    f:SetFrameLevel(c:GetFrameLevel() + 6)
    f:EnableMouse(true)
    f.cara = f:CreateTexture(nil, 'ARTWORK')
    f.cara:SetAllPoints()
    f.cara:SetTexture('Interface\\PetPaperDollFrame\\UI-PetHappiness')
    f:SetScript('OnEnter', AyudaFelicidad)
    f:SetScript('OnLeave', function() GameTooltip:Hide() end)
    v.felicidad = f

    local x = CreateFrame('StatusBar', nil, c)
    x:SetHeight(16)
    x:SetPoint('BOTTOMLEFT', 16, 44)
    x:SetPoint('BOTTOMRIGHT', -16, 44)
    x:SetFrameLevel(c:GetFrameLevel() + 6)
    x:SetStatusBarTexture('Interface\\TargetingFrame\\UI-StatusBar')
    x:SetStatusBarColor(0.58, 0, 0.55)
    x.fondo = x:CreateTexture(nil, 'BACKGROUND')
    x.fondo:SetAllPoints()
    x.fondo:SetTexture(0, 0, 0, 0.6)
    x.texto = x:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    x.texto:SetPoint('CENTER')
    v.experiencia = x

    -- Los avisos de confirmación son los del juego
    v.renombrar = Boton(c, 'Renombrar', function() if not Combate() then StaticPopup_Show('RENAME_PET') end end)
    v.renombrar:SetPoint('BOTTOMRIGHT', c, 'BOTTOM', -4, 12)
    v.renombrar:SetFrameLevel(c:GetFrameLevel() + 6)
    v.abandonar = Boton(c, 'Abandonar', function() if not Combate() then StaticPopup_Show('ABANDON_PET') end end)
    v.abandonar:SetPoint('BOTTOMLEFT', c, 'BOTTOM', 4, 12)
    v.abandonar:SetFrameLevel(c:GetFrameLevel() + 6)

    v.vacio = c:CreateFontString(nil, 'OVERLAY', 'GameFontDisable')
    v.vacio:SetPoint('CENTER')
    v.vacio:SetText('No tienes ninguna mascota de combate fuera.')

    if DF.Contraida then v.contraer = DF.Contraida.Boton(v.arriba, v.cerrar) end
    Medir(v)
    v:SetScript('OnShow', function(self)
        if PlaySound then PlaySound('igCharacterInfoTab') end
        self.modelo.guid = nil -- el juego suelta el modelo al ocultarlo
        Mascota.Actualizar()
    end)
    return v
end

function Mascota.Ventana() return ventana end

function Mascota.Abrir()
    if not Personaje.Activo() then return end
    Crear():Show()
end

-- Mayús+P y compañía: sin mascota de combate, la ventana del juego (Colecciones.lua lo cambia por la suya)
function Mascota.Alternar()
    if not Personaje.Activo() then return end
    if ventana and ventana:IsShown() then ventana:Hide()
    elseif Hay() then Mascota.Abrir()
    else Personaje.Clasica('PetPaperDollFrame') end
end
Personaje.Teclas.PetPaperDollFrame = Mascota.Alternar

-- «Mascota» en el menú del retrato de la mascota: el juego pasa por ToggleCharacter, que cerraría la
-- ventana si ya estaba abierta
if hooksecurefunc and UnitPopup_OnClick then
    hooksecurefunc('UnitPopup_OnClick', function(self)
        if self and self.value == 'PET_PAPERDOLL' then Mascota.Abrir() end
    end)
end

if DF.Contraida then
    DF.Contraida.Enganchar(function()
        if ventana then Medir(ventana); Mascota.Actualizar() end
    end)
end

-- Escala y apagado, como Personaje
Personaje.Enganchar({
    AlEscalar = function(valor) if ventana then ventana:SetScale(valor) end end,
    AlApagar = function() if ventana then ventana:Hide() end end,
})

-----------------------------------
-- Pestaña en la ventana de poderes, después de Personaje y solo con mascota de combate

if DF.Poderes then
    DF.Poderes.Registrar({
        clave = 'mascota', texto = 'Mascota', orden = 1.5,
        Visible = function() return (Hay()) end,
        Crear = function()
            if not Personaje.Activo() then return end
            return Crear()
        end,
    })
end

local eventos = CreateFrame('Frame')
Mascota.eventos = eventos
for _, e in ipairs({ 'PLAYER_ENTERING_WORLD', 'PLAYER_REGEN_DISABLED', 'PLAYER_REGEN_ENABLED', 'UNIT_PET',
    'PET_UI_UPDATE', 'PET_BAR_UPDATE', 'UNIT_PET_EXPERIENCE', 'UNIT_HAPPINESS', 'PET_SPELL_POWER_UPDATE',
    'UNIT_NAME_UPDATE', 'UNIT_MODEL_CHANGED', 'UNIT_LEVEL', 'UNIT_STATS', 'UNIT_RESISTANCES', 'UNIT_DAMAGE',
    'UNIT_ATTACK_SPEED', 'UNIT_ATTACK_POWER', 'UNIT_MAXHEALTH', 'UNIT_MAXMANA', 'UNIT_MAXFOCUS',
    'UNIT_MAXENERGY', 'UNIT_AURA' }) do
    eventos:RegisterEvent(e)
end
eventos:SetScript('OnEvent', function(_, evento, unidad)
    if evento == 'PLAYER_REGEN_DISABLED' then peleando = true
    elseif evento == 'PLAYER_REGEN_ENABLED' then peleando = nil
    elseif evento == 'UNIT_PET' then
        if unidad ~= 'player' then return end
    elseif unidad and evento:find('^UNIT_') and evento ~= 'UNIT_PET_EXPERIENCE' and unidad ~= 'pet' then
        -- Casi todos son de otras unidades
        return
    end
    if evento == 'UNIT_PET' or evento == 'PET_UI_UPDATE' or evento == 'PET_BAR_UPDATE'
        or evento == 'PLAYER_ENTERING_WORLD' then
        if DF.Poderes and DF.Poderes.RefrescarPestanas then DF.Poderes.RefrescarPestanas() end
    end
    if evento == 'UNIT_MODEL_CHANGED' and ventana then ventana.modelo.guid = nil end
    Mascota.Actualizar()
end)
