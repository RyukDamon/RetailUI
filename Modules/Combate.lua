-- Panel de combate de RetailUI: todo lo importante junto a la barra de lanzamiento.
--   arriba:  tus daños en el tiempo sobre el objetivo
--   a la derecha: tus daños en el tiempo sobre el foco
--   encima de la barra: tus poderes y abalorios (reutilización) y los efectos cortos activos
--   debajo:  los perjuicios que tienes tú
-- La idea de las barras viene del módulo Buff de Quartz; el código es propio.
-- Se puede quitar (junto con Datos\Poderes.lua) sin romper nada.
local addon = select(2, ...)
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Combate = {}
DF.Combate = Combate

local PREDETERMINADO = {
    activado = true, objetivo = true, foco = true, perjuicios = true,
    poderes = true, efectos = true, soloCombate = true,
}
local db

local ANCHO, ALTO_BARRA, PASO = 230, 18, 20
local ICONO, ICONO_EFECTO = 30, 26
local Y_EFECTOS, Y_BARRAS = 34, 64   -- alturas fijas: nada salta al aparecer o irse algo
local MAX_OBJETIVO, MAX_FOCO, MAX_PERJUICIOS = 6, 5, 4
local MAX_EFECTO = 30                -- un efecto "corto" dura como mucho esto (segundos)

local panel = CreateFrame('Frame', 'DFCombate', UIParent)
panel:SetWidth(ANCHO)
panel:SetHeight(Y_BARRAS + MAX_OBJETIVO * PASO)
panel:SetPoint('BOTTOM', UIParent, 'BOTTOM', 0, 257)
Combate.panel = panel

local barras = { objetivo = {}, foco = {}, perjuicios = {} }
local iconos = { poderes = {}, efectos = {} }
Combate.barras, Combate.iconos = barras, iconos

local function Editando()
    local e = DF.EditMode
    return e and e.S and e.S.activo and true or false
end

local function Tiempo(s)
    if s >= 60 then return string.format('%dm', math.ceil(s / 60)) end
    if s >= 3 then return string.format('%d', math.ceil(s)) end
    return string.format('%.1f', s)
end

-----------------------------------
-- Barras

local function CrearBarra(ancho)
    local b = CreateFrame('Frame', nil, panel)
    b:SetWidth(ancho)
    b:SetHeight(ALTO_BARRA)
    b:SetBackdrop({ bgFile = 'Interface\\Buttons\\WHITE8X8', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
        edgeSize = 8, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    b:SetBackdropColor(0, 0, 0, 0.7)
    b:SetBackdropBorderColor(0.5, 0.5, 0.5, 1)
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetWidth(ALTO_BARRA)
    b.icono:SetHeight(ALTO_BARRA)
    b.icono:SetPoint('LEFT', 0, 0)
    b.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.relleno = CreateFrame('StatusBar', nil, b)
    b.relleno:SetPoint('TOPLEFT', ALTO_BARRA + 1, -3)
    b.relleno:SetPoint('BOTTOMRIGHT', -3, 3)
    b.relleno:SetStatusBarTexture('Interface\\TargetingFrame\\UI-StatusBar')
    b.tiempo = b.relleno:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    b.tiempo:SetPoint('RIGHT', -2, 0)
    b.nombre = b.relleno:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    b.nombre:SetPoint('LEFT', 3, 0)
    b.nombre:SetPoint('RIGHT', b.tiempo, 'LEFT', -3, 0)
    b.nombre:SetJustifyH('LEFT')
    b:Hide()
    return b
end

local function Barra(grupo, i)
    local b = barras[grupo][i]
    if b then return b end
    local paso = (i - 1) * PASO
    if grupo == 'foco' then
        b = CrearBarra(170)
        b:SetPoint('BOTTOMLEFT', panel, 'BOTTOMRIGHT', 14, paso - 22)
    elseif grupo == 'perjuicios' then
        b = CrearBarra(ANCHO)
        b:SetPoint('TOP', panel, 'BOTTOM', 0, -42 - paso)
    else
        b = CrearBarra(ANCHO)
        b:SetPoint('BOTTOM', panel, 'BOTTOM', 0, Y_BARRAS + paso)
    end
    barras[grupo][i] = b
    return b
end

local function Pintar(b, ahora)
    local d = b.dato
    if d.duracion and d.duracion > 0 then
        local queda = math.max(d.fin - ahora, 0)
        b.relleno:SetValue(queda / d.duracion)
        b.tiempo:SetText(Tiempo(queda))
        -- En rojo cuando está por terminar: toca volver a ponerlo
        local r, g, bl = d.r, d.g, d.b
        if queda < 3 and b.grupo ~= 'perjuicios' then r, g, bl = 0.9, 0.1, 0.1 end
        b.relleno:SetStatusBarColor(r, g, bl)
    else
        b.relleno:SetValue(1)
        b.tiempo:SetText('')
        b.relleno:SetStatusBarColor(d.r, d.g, d.b)
    end
end

local function Color(tipo)
    local c = tipo and DebuffTypeColor and DebuffTypeColor[tipo]
    if c then return c.r, c.g, c.b end
    return 0.85, 0.45, 0.1
end

-- Lee los perjuicios de una unidad. Con filtro 'PLAYER' el juego recorre solo los
-- tuyos, así no se pierden aunque el jefe tenga decenas puestos por la banda.
local function Leer(unidad, filtro)
    local lista = {}
    if not UnitExists(unidad) then return lista end
    for i = 1, 80 do
        local nombre, _, textura, cargas, tipo, duracion, fin = UnitDebuff(unidad, i, filtro)
        if not nombre then break end
        duracion, fin = duracion or 0, fin or 0
        -- De los tuyos solo los que terminan; de los que tienes, todos salvo los muy largos
        local vale
        if filtro then vale = duracion > 0 else vale = duracion <= 600 end
        if vale then
            local r, g, b = Color(tipo)
            lista[#lista + 1] = { nombre = nombre, textura = textura, cargas = cargas or 0,
                duracion = duracion, fin = fin, r = r, g = g, b = b }
        end
    end
    -- El que antes termina, el primero (el más cercano a la barra de lanzamiento)
    table.sort(lista, function(x, y)
        local a = x.duracion > 0 and x.fin or math.huge
        local c = y.duracion > 0 and y.fin or math.huge
        if a == c then return x.nombre < y.nombre end
        return a < c
    end)
    return lista
end

local function Muestra(nombres)
    local lista, ahora = {}, GetTime()
    for i, n in ipairs(nombres) do
        lista[i] = { nombre = n, textura = 'Interface\\Icons\\INV_Misc_QuestionMark', cargas = 0,
            duracion = 20, fin = ahora + i * 4, r = 0.85, g = 0.45, b = 0.1 }
    end
    return lista
end

local function Llenar(grupo, lista, maximo)
    local ahora = GetTime()
    for i = 1, maximo do
        local d = lista[i]
        if d then
            local b = Barra(grupo, i)
            b.dato, b.grupo = d, grupo
            b.relleno:SetMinMaxValues(0, 1)
            b.icono:SetTexture(d.textura)
            b.nombre:SetText(d.cargas > 1 and (d.nombre .. ' (' .. d.cargas .. ')') or d.nombre)
            Pintar(b, ahora)
            b:Show()
        elseif barras[grupo][i] then
            barras[grupo][i]:Hide()
        end
    end
end

-----------------------------------
-- Iconos: poderes, abalorios y efectos cortos

local conocidos = {}

local function BuscarPoderes()
    conocidos = {}
    local _, clase = UnitClass('player')
    local vistos = {}
    for _, lista in ipairs({ addon.PODERES and addon.PODERES[clase] or {}, addon.PODERES_RAZA or {} }) do
        for _, id in ipairs(lista) do
            local nombre, _, textura = GetSpellInfo(id)
            -- Buscar por nombre solo da resultado si el personaje lo conoce
            if nombre and not vistos[nombre] and GetSpellInfo(nombre) then
                vistos[nombre] = true
                conocidos[#conocidos + 1] = { nombre = nombre, textura = select(3, GetSpellInfo(nombre)) or textura }
            end
        end
    end
end
Combate.BuscarPoderes = BuscarPoderes

local function CrearIcono(tam)
    local f = CreateFrame('Frame', nil, panel)
    f:SetWidth(tam)
    f:SetHeight(tam)
    f.textura = f:CreateTexture(nil, 'ARTWORK')
    f.textura:SetAllPoints()
    f.textura:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    f.giro = CreateFrame('Cooldown', nil, f, 'CooldownFrameTemplate')
    f.giro:SetAllPoints()
    -- El texto va en su propio marco para quedar por encima del giro
    local encima = CreateFrame('Frame', nil, f)
    encima:SetAllPoints()
    encima:SetFrameLevel(f:GetFrameLevel() + 3)
    f.borde = encima:CreateTexture(nil, 'OVERLAY')
    f.borde:SetTexture('Interface\\Buttons\\UI-Quickslot2')
    f.borde:SetPoint('TOPLEFT', -tam * 0.36, tam * 0.36)
    f.borde:SetPoint('BOTTOMRIGHT', tam * 0.36, -tam * 0.36)
    f.tiempo = encima:CreateFontString(nil, 'OVERLAY', 'NumberFontNormal')
    f.tiempo:SetPoint('CENTER', 0, 0)
    f.cargas = encima:CreateFontString(nil, 'OVERLAY', 'NumberFontNormalSmall')
    f.cargas:SetPoint('BOTTOMRIGHT', 0, 0)
    f:Hide()
    return f
end

local function Fila(grupo, lista, tam, y)
    local n = #lista
    -- Fila centrada sobre la barra
    local paso = tam + 3
    for i = 1, math.max(n, #iconos[grupo]) do
        local d = lista[i]
        if d then
            local f = iconos[grupo][i]
            if not f then f = CrearIcono(tam); iconos[grupo][i] = f end
            f.dato = d
            f:ClearAllPoints()
            f:SetPoint('BOTTOM', panel, 'BOTTOM', (i - (n + 1) / 2) * paso, y)
            f.textura:SetTexture(d.textura)
            f.cargas:SetText((d.cargas or 0) > 1 and d.cargas or '')
            f:Show()
        elseif iconos[grupo][i] then
            iconos[grupo][i]:Hide()
        end
    end
end

local function PintarIcono(f, ahora)
    local d = f.dato
    local inicio, duracion = d.inicio or 0, d.duracion or 0
    local queda = inicio + duracion - ahora
    local activo = duracion > 0 and queda > 0
    if f.inicio ~= inicio or f.duracion ~= duracion then
        f.inicio, f.duracion = inicio, duracion
        if CooldownFrame_SetTimer then CooldownFrame_SetTimer(f.giro, inicio, duracion, activo and 1 or 0) end
    end
    f.tiempo:SetText(activo and Tiempo(queda) or '')
    -- En reutilización se ve apagado; listo para usar, a todo color
    if f.textura.SetDesaturated then f.textura:SetDesaturated(activo and not d.efecto) end
end

local function Reutilizacion()
    local lista = {}
    for _, p in ipairs(conocidos) do
        local inicio, duracion = GetSpellCooldown(p.nombre)
        -- 1,5 s o menos es la reutilización global: no cuenta
        if not duracion or duracion <= 1.5 then inicio, duracion = 0, 0 end
        lista[#lista + 1] = { textura = p.textura, inicio = inicio, duracion = duracion }
    end
    -- Abalorios que se activan con clic
    for ranura = 13, 14 do
        local enlace = GetInventoryItemLink('player', ranura)
        if enlace and GetItemSpell(enlace) then
            local inicio, duracion = GetInventoryItemCooldown('player', ranura)
            if not duracion or duracion <= 1.5 then inicio, duracion = 0, 0 end
            lista[#lista + 1] = { textura = GetInventoryItemTexture('player', ranura), inicio = inicio, duracion = duracion }
        end
    end
    return lista
end

-- Efectos cortos tuyos: beneficios que se activan solos (abalorios, talentos) y los que usas
local function Efectos()
    local lista = {}
    for i = 1, 40 do
        local nombre, _, textura, cargas, _, duracion, fin, autor = UnitBuff('player', i)
        if not nombre then break end
        if duracion and duracion > 0 and duracion <= MAX_EFECTO and (not autor or autor == 'player') then
            lista[#lista + 1] = { textura = textura, cargas = cargas, inicio = fin - duracion, duracion = duracion, efecto = true }
        end
        if #lista >= 8 then break end
    end
    return lista
end

local function MostrarIconos()
    if not db.soloCombate or Editando() then return true end
    if UnitAffectingCombat('player') then return true end
    return UnitExists('target') and UnitCanAttack('player', 'target') and not UnitIsDead('target') and true or false
end

-----------------------------------
-- Actualizar

function Combate.Actualizar()
    if not db then return end
    -- Apagado solo se vacía: ocultar o mostrar el panel entero es cosa del modo edición
    if not db.activado then
        for _, grupo in pairs(barras) do for _, b in ipairs(grupo) do b:Hide() end end
        for _, grupo in pairs(iconos) do for _, f in ipairs(grupo) do f:Hide() end end
        return
    end
    local editando = Editando()

    local objetivo, foco, perjuicios = {}, {}, {}
    if editando then
        objetivo = Muestra({ 'Daño en el objetivo', 'Daño en el objetivo', 'Daño en el objetivo' })
        foco = Muestra({ 'Daño en el foco', 'Daño en el foco' })
        perjuicios = Muestra({ 'Perjuicio en ti', 'Perjuicio en ti' })
    else
        if db.objetivo then objetivo = Leer('target', 'PLAYER') end
        -- Si el foco es el mismo objetivo no se repite
        if db.foco and UnitExists('focus') and not UnitIsUnit('focus', 'target') then foco = Leer('focus', 'PLAYER') end
        if db.perjuicios then perjuicios = Leer('player') end
    end
    Llenar('objetivo', db.objetivo and objetivo or {}, MAX_OBJETIVO)
    Llenar('foco', db.foco and foco or {}, MAX_FOCO)
    Llenar('perjuicios', db.perjuicios and perjuicios or {}, MAX_PERJUICIOS)

    local ver = MostrarIconos()
    Fila('poderes', (ver and db.poderes) and Reutilizacion() or {}, ICONO, 0)
    Fila('efectos', (ver and db.efectos) and Efectos() or {}, ICONO_EFECTO, Y_EFECTOS)
    Combate.Refrescar()
end

-- Solo lo que cambia con el reloj
function Combate.Refrescar()
    local ahora = GetTime()
    for _, grupo in pairs(barras) do
        for _, b in ipairs(grupo) do
            if b:IsShown() then Pintar(b, ahora) end
        end
    end
    for _, grupo in pairs(iconos) do
        for _, f in ipairs(grupo) do
            if f:IsShown() then PintarIcono(f, ahora) end
        end
    end
end

-----------------------------------
-- Arranque

local function Iniciar()
    if db or not DF.db then return db end
    db = DF.db:RegisterNamespace('Combate', { profile = PREDETERMINADO }).profile
    return db
end

function Combate.Ajustes()
    return Iniciar()
end

function Combate.Cambiar(campo, valor)
    if not Iniciar() then return end
    db[campo] = valor
    Combate.Actualizar()
end

-- Mientras no se mueva en el modo edición, va pegado encima de la barra de lanzamiento
local function Pegar()
    local barra = _G.ImprovedUICastBar
    local marcos = DF.EditMode and DF.EditMode.profile and DF.EditMode.profile.marcos
    if not barra or (marcos and marcos.combate) then return end
    panel:ClearAllPoints()
    panel:SetPoint('BOTTOM', barra, 'TOP', 0, 4)
end

local sucio, espera, repaso = true, 0, 0
local motor = CreateFrame('Frame', 'DFCombateMotor')
Combate.motor = motor
for _, ev in ipairs({ 'PLAYER_ENTERING_WORLD', 'SPELLS_CHANGED', 'PLAYER_TARGET_CHANGED', 'PLAYER_FOCUS_CHANGED',
    'UNIT_AURA', 'SPELL_UPDATE_COOLDOWN', 'PLAYER_REGEN_DISABLED', 'PLAYER_REGEN_ENABLED' }) do
    motor:RegisterEvent(ev)
end
motor:SetScript('OnEvent', function(_, ev, unidad)
    if not Iniciar() then return end
    if ev == 'PLAYER_ENTERING_WORLD' then Pegar(); BuscarPoderes()
    elseif ev == 'SPELLS_CHANGED' then BuscarPoderes()
    elseif ev == 'UNIT_AURA' and unidad ~= 'player' and unidad ~= 'target' and unidad ~= 'focus' then return end
    sucio = true
end)
motor:SetScript('OnUpdate', function(_, dt)
    if not db or not db.activado then return end
    espera, repaso = espera + dt, repaso + dt
    if espera < 0.05 then return end
    espera = 0
    -- Además de los avisos del juego, se relee cada medio segundo por si alguno se pierde
    if sucio or repaso >= 0.5 then
        sucio, repaso = false, 0
        Combate.Actualizar()
    else
        Combate.Refrescar()
    end
end)
