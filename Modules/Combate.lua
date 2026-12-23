-- Panel de combate de RetailUI: todo lo importante junto a la barra de lanzamiento.
--   arriba:  tus daños en el tiempo sobre el objetivo
--   a la derecha: tus daños en el tiempo sobre el foco
--   encima de la barra: dos filas de poderes elegidos (rotación y, encima, los CD largos
--   y abalorios) y los efectos cortos activos
--   debajo:  los perjuicios que tienes tú
-- La idea de las barras viene del módulo Buff de Quartz; el código es propio.
-- Se puede quitar (junto con Datos\Poderes.lua) sin romper nada.
local addon = select(2, ...)
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Combate = {}
DF.Combate = Combate

local PREDETERMINADO = {
    activado = true, objetivo = true, foco = true, perjuicios = true, clic = true,
    poderes = true, efectos = true, soloCombate = true,
}
local db
local personaje      -- barra de poderes por especialización y efectos vistos
local ultimo = {}    -- cuándo saltó por última vez cada efecto (para su reutilización interna)

local ANCHO, ALTO_BARRA, PASO = 230, 18, 20
local ICONO, ICONO_EFECTO = 30, 26
local Y_LARGOS, Y_EFECTOS, Y_BARRAS = 34, 68, 98   -- filas de iconos y, encima, las barras del objetivo
local MAX_OBJETIVO, MAX_FOCO, MAX_PERJUICIOS = 6, 5, 4
local ANCHO_MAXIMO = 396             -- ancho máximo de una fila de iconos
local MAX_EFECTO = 30                -- un efecto "corto" dura como mucho esto (segundos)

-- Cuatro partes que se mueven por separado en el modo edición. "punto" y x, y: dónde nace
-- cada una respecto a la parte de arriba de la barra de lanzamiento
local PARTES = {
    poderes = { marco = 'DFCombatePoderes', clave = 'combate_poderes', ancho = ANCHO, alto = 96, punto = 'BOTTOM', x = 0, y = 4 },
    objetivo = { marco = 'DFCombateObjetivo', clave = 'combate_objetivo', ancho = ANCHO, alto = MAX_OBJETIVO * PASO,
        punto = 'BOTTOM', x = 0, y = 4 + Y_BARRAS },
    foco = { marco = 'DFCombateFoco', clave = 'combate_foco', ancho = 170, alto = MAX_FOCO * PASO,
        punto = 'BOTTOMLEFT', x = ANCHO / 2 + 14, y = -18 },
    perjuicios = { marco = 'DFCombatePerjuicios', clave = 'combate_perjuicios', ancho = ANCHO, alto = MAX_PERJUICIOS * PASO,
        punto = 'TOP', x = 0, y = -38 },
}
local BASE = 253   -- altura de la barra de lanzamiento si no está la del addon

local partes = {}
for nombre, p in pairs(PARTES) do
    local f = CreateFrame('Frame', p.marco, UIParent)
    f:SetWidth(p.ancho)
    f:SetHeight(p.alto)
    f:SetPoint(p.punto, UIParent, 'BOTTOM', p.x, BASE + p.y)
    partes[nombre] = f
end
Combate.partes = partes

local barras = { objetivo = {}, foco = {}, perjuicios = {} }
local iconos = { poderes = {}, largos = {}, efectos = {} }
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

local function Iniciar()
    if db or not DF.db then return db end
    local espacio = DF.db:RegisterNamespace('Combate', { profile = PREDETERMINADO, char = {} })
    db = espacio.profile
    -- La barra elegida y los efectos vistos son de cada personaje
    personaje = espacio.char or {}
    personaje.barra = personaje.barra or {}
    -- "vistos" guardaba también los beneficios que te ponían otros: se descarta
    personaje.vistos = nil
    personaje.propios = personaje.propios or {}
    return db
end

-----------------------------------
-- Barras

local function CrearBarra(ancho, parte)
    local b = CreateFrame('Frame', nil, parte)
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
        b = CrearBarra(170, partes.foco)
        b:SetPoint('BOTTOM', partes.foco, 'BOTTOM', 0, paso)
    elseif grupo == 'perjuicios' then
        b = CrearBarra(ANCHO, partes.perjuicios)
        b:SetPoint('TOP', partes.perjuicios, 'TOP', 0, -paso)
    else
        b = CrearBarra(ANCHO, partes.objetivo)
        b:SetPoint('BOTTOM', partes.objetivo, 'BOTTOM', 0, paso)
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
        -- Solo los que terminan: los que no tienen tiempo (como los de la zona en ICC)
        -- no se muestran. De los que tienes puestos, tampoco los muy largos
        if duracion > 0 and (filtro or duracion <= 600) then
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

-----------------------------------
-- La tecla con la que lanzas cada cosa desde tus barras, y la ayuda al pasar el ratón

local teclas   -- nombre de hechizo u "item:id" -> tecla; nil cuando hay que volver a leer
local BARRAS_JUEGO = {
    { 'BonusActionButton', 'ACTIONBUTTON' }, { 'ActionButton', 'ACTIONBUTTON' },
    { 'MultiBarBottomLeftButton', 'MULTIACTIONBAR1BUTTON' }, { 'MultiBarBottomRightButton', 'MULTIACTIONBAR2BUTTON' },
    { 'MultiBarRightButton', 'MULTIACTIONBAR3BUTTON' }, { 'MultiBarLeftButton', 'MULTIACTIONBAR4BUTTON' },
}
local CORTAS = { { 'SHIFT%-', 'S' }, { 'CTRL%-', 'C' }, { 'ALT%-', 'A' }, { 'MOUSEWHEELUP', 'RA' },
    { 'MOUSEWHEELDOWN', 'RB' }, { 'BUTTON', 'M' }, { 'NUMPAD', 'N' }, { 'SPACE', 'Esp' } }

local function Abreviar(tecla)
    if not tecla then return end
    for _, c in ipairs(CORTAS) do tecla = tecla:gsub(c[1], c[2]) end
    return tecla
end

-- Qué hay en una casilla de las barras: nombres de hechizo u objetos ("item:id")
local function Contenido(casilla)
    local tipo, id, libro, numero = GetActionInfo(casilla)
    if tipo == 'spell' then
        local nombre = numero and GetSpellInfo(numero)
        -- Las casillas de mascota pueden venir con id 0 o sin mascota fuera: GetSpellName daría error
        if not nombre and GetSpellName and id and id > 0 then
            local bien, delLibro = pcall(GetSpellName, id, libro or 'spell')
            if bien then nombre = delLibro end
        end
        return nombre
    elseif tipo == 'item' then
        return 'item:' .. id
    elseif tipo == 'macro' then
        local hechizo = GetMacroSpell and GetMacroSpell(id)
        local _, enlace = GetMacroItem and GetMacroItem(id)
        local objeto = enlace and enlace:match('item:(%d+)')
        return hechizo, objeto and 'item:' .. objeto
    end
end

local function LeerTeclas()
    teclas = {}
    if not GetActionInfo or not GetBindingKey then return end
    -- Con forma, sigilo o forma de las Sombras, la barra extra tapa a la principal
    local extra = BonusActionBarFrame and BonusActionBarFrame:IsShown()
    for _, barra in ipairs(BARRAS_JUEGO) do
        local prefijo, accion = barra[1], barra[2]
        if not (prefijo == 'ActionButton' and extra) and not (prefijo == 'BonusActionButton' and not extra) then
            for i = 1, 12 do
                local boton = _G[prefijo .. i]
                local tecla = boton and Abreviar(GetBindingKey(accion .. i))
                if tecla then
                    local casilla = ActionButton_CalculateAction and ActionButton_CalculateAction(boton) or boton.action
                    if casilla then
                        local a, b = Contenido(casilla)
                        if a and not teclas[a] then teclas[a] = tecla end
                        if b and not teclas[b] then teclas[b] = tecla end
                    end
                end
            end
        end
    end
end

-- Lo que identifica a una entrada en las barras
local function Buscada(e)
    if e.tipo == 'hechizo' then return e.nombre end
    local id = e.tipo == 'objeto' and e.id
    if e.tipo == 'ranura' then id = GetInventoryItemLink('player', e.ranura):match('item:(%d+)') end
    return id and 'item:' .. id
end

local function Tecla(e)
    if not e or e.tipo == 'efecto' then return end
    if e.tipo == 'ranura' and not GetInventoryItemLink('player', e.ranura) then return end
    if not teclas then LeerTeclas() end
    local que = Buscada(e)
    if not que then return end
    -- También vale una tecla puesta directamente al hechizo o al objeto, sin botón
    return teclas[que] or (GetBindingKey and Abreviar(GetBindingKey((e.tipo == 'hechizo' and 'SPELL ' or 'ITEM ') .. que)))
end
Combate.Tecla = Tecla

local function Ayuda(f)
    local e = f.dato and f.dato.entrada
    if not e or not GameTooltip then return end
    GameTooltip_SetDefaultAnchor(GameTooltip, f)
    local enlace = e.tipo == 'hechizo' and GetSpellLink and GetSpellLink(e.nombre)
    if e.tipo == 'ranura' then
        GameTooltip:SetInventoryItem('player', e.ranura)
    elseif e.tipo == 'objeto' then
        GameTooltip:SetHyperlink('item:' .. e.id)
    elseif enlace then
        GameTooltip:SetHyperlink(enlace)
    else
        GameTooltip:SetText(e.nombre or '')
    end
    local tecla = Tecla(e)
    if tecla then GameTooltip:AddLine('Tecla: ' .. tecla, 0.4, 1, 0.4) end
    GameTooltip:Show()
end

local function CrearIcono(tam)
    local f = CreateFrame('Frame', nil, partes.poderes)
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
    f.tiempo = encima:CreateFontString(nil, 'OVERLAY', 'NumberFontNormal')
    f.tiempo:SetPoint('CENTER', 0, 0)
    f.cargas = encima:CreateFontString(nil, 'OVERLAY', 'NumberFontNormalSmall')
    f.cargas:SetPoint('BOTTOMRIGHT', 0, 0)
    f.tecla = encima:CreateFontString(nil, 'OVERLAY', 'NumberFontNormalSmallGray')
    f.tecla:SetPoint('TOPRIGHT', 1, -1)
    f:SetScript('OnEnter', Ayuda)
    f:SetScript('OnLeave', function() if GameTooltip then GameTooltip:Hide() end end)
    f:Hide()
    return f
end

local function Medir(f, tam)
    if f.tam == tam then return end
    f.tam = tam
    f:SetWidth(tam)
    f:SetHeight(tam)
    f.borde:ClearAllPoints()
    f.borde:SetPoint('TOPLEFT', -tam * 0.36, tam * 0.36)
    f.borde:SetPoint('BOTTOMRIGHT', tam * 0.36, -tam * 0.36)
end

-- Fila centrada sobre la barra; con muchos poderes los iconos se achican para caber
local function Paso(n, tam)
    local paso = math.min(tam + 3, ANCHO_MAXIMO / math.max(n, 1))
    return paso, paso - 3
end

local function Fila(grupo, lista, tam, y)
    local n = #lista
    local paso
    paso, tam = Paso(n, tam)
    for i = 1, math.max(n, #iconos[grupo]) do
        local d = lista[i]
        if d then
            local f = iconos[grupo][i]
            if not f then f = CrearIcono(tam); iconos[grupo][i] = f end
            f.dato = d
            Medir(f, tam)
            f:ClearAllPoints()
            f:SetPoint('BOTTOM', partes.poderes, 'BOTTOM', (i - (n + 1) / 2) * paso, y)
            f.textura:SetTexture(d.textura)
            f.cargas:SetText((d.cargas or 0) > 1 and d.cargas or '')
            f.tecla:SetText(Tecla(d.entrada) or '')
            -- En el modo edición el ratón es para arrastrar el panel
            f:EnableMouse(not Editando())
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
    if f.textura.SetDesaturated then f.textura:SetDesaturated(d.apagado or d.puesto or (activo and not d.efecto)) end
    f:SetAlpha(d.apagado and 0.45 or 1)
end

-----------------------------------
-- La barra de poderes: cada entrada es
--   { tipo = 'hechizo', nombre }   un poder del libro
--   { tipo = 'ranura', ranura }    lo que lleves puesto ahí (abalorio, guantes con ingeniería...)
--   { tipo = 'objeto', id }        un objeto de las bolsas (poción, piedra de salud...)
--   { tipo = 'efecto', nombre, textura, icd }  un efecto que salta solo (pasivos, tier, encantamientos)
-- Con tiempo = true, un hechizo o un efecto ya puesto se ve en gris con lo que le queda
-- fila = 'cd' (arriba) o 'rot' (abajo); si no se dice, los hechizos abajo y lo demás arriba
-- Mientras no la cambies, se muestra la lista de tu clase y los abalorios de clic.

-----------------------------------
-- Abalorios, anillos y encantamientos que saltan solos (datos en Datos\Abalorios.lua):
-- el registro de combate avisa cuándo salta cada uno y desde ahí corre su reutilización

local saltos = {}   -- ranura -> { objeto, hechizo, inicio, interna }

local function ObjetoEn(ranura)
    local enlace = GetInventoryItemLink('player', ranura)
    if not enlace then return end
    local id, encantamiento = enlace:match('item:(%d+):?(%d*)')
    return tonumber(id), tonumber(encantamiento)
end

-- Los hechizos que puede disparar lo que llevas en esa ranura
local function ProcsDe(ranura)
    local objeto, encantamiento = ObjetoEn(ranura)
    local lista = {}
    if not objeto then return lista, objeto end
    for hechizo, objetos in pairs(addon.PROCS_OBJETO or {}) do
        for _, id in ipairs(objetos) do
            if id == objeto then lista[hechizo] = true end
        end
    end
    for hechizo, dato in pairs(addon.PROCS_ENCANTAMIENTO or {}) do
        if dato[1] == encantamiento then
            for i = 2, #dato do
                if dato[i] == ranura then lista[hechizo] = true end
            end
        end
    end
    return lista, objeto
end
Combate.ProcsDe = ProcsDe

function Combate.TieneProc(ranura)
    return next((ProcsDe(ranura))) ~= nil
end

local RANURAS_PROC = { 13, 14, 11, 12, 15, 16, 1, 2, 3, 5, 6, 7, 8, 9, 10, 17, 18 }
local NO_SALTA = { SPELL_AURA_REMOVED = true, SPELL_AURA_REMOVED_DOSE = true, SPELL_AURA_BROKEN = true,
    SPELL_AURA_BROKEN_SPELL = true, SPELL_CAST_FAILED = true, SPELL_DISPEL = true, SPELL_STOLEN = true }

local function Salto(evento, origen, destino, hechizo)
    local yo = UnitGUID('player')
    if not yo or NO_SALTA[evento] or evento:sub(1, 6) ~= 'SPELL_' then return end
    if origen ~= yo and not (destino == yo and (not origen or origen == destino)) then return end
    if not ((addon.PROCS_OBJETO or {})[hechizo] or (addon.PROCS_ENCANTAMIENTO or {})[hechizo]) then return end
    local ahora = GetTime()
    for _, ranura in ipairs(RANURAS_PROC) do
        local procs, objeto = ProcsDe(ranura)
        local s = saltos[ranura]
        -- Mientras no termine su reutilización, los golpes o pulsos del mismo efecto no la reinician
        if procs[hechizo] and not (s and s.objeto == objeto and ahora < s.inicio + s.interna) then
            saltos[ranura] = { objeto = objeto, hechizo = hechizo, inicio = ahora,
                interna = (addon.PROCS_INTERNA or {})[hechizo] or 45 }
            return true
        end
    end
end

-- Lo que hay que dibujar en una ranura que saltó sola: el efecto activo o su reutilización
local function DatoSalto(ranura, porNumero)
    local s = saltos[ranura]
    if not s or s.objeto ~= ObjetoEn(ranura) then return end
    local a = porNumero and porNumero[s.hechizo]
    if a and a.duracion > 0 then return { inicio = a.inicio, duracion = a.duracion, cargas = a.cargas, efecto = true } end
    if GetTime() < s.inicio + s.interna then return { inicio = s.inicio, duracion = s.interna } end
end

local function Especializacion()
    return GetActiveTalentGroup and GetActiveTalentGroup() or 1
end

function Combate.Clave(e)
    return e.tipo .. ':' .. tostring(e.nombre or e.ranura or e.id)
end

function Combate.PorDefecto()
    local lista = {}
    for _, p in ipairs(conocidos) do lista[#lista + 1] = { tipo = 'hechizo', nombre = p.nombre } end
    for ranura = 13, 14 do
        local enlace = GetInventoryItemLink('player', ranura)
        if enlace and (GetItemSpell(enlace) or Combate.TieneProc(ranura)) then
            lista[#lista + 1] = { tipo = 'ranura', ranura = ranura }
        end
    end
    return lista
end

function Combate.Lista()
    if not Iniciar() then return {} end
    return personaje.barra[Especializacion()] or Combate.PorDefecto()
end

-- La lista de esta especialización, ya guardada, para poder cambiarla
local function Propia()
    local n = Especializacion()
    personaje.barra[n] = personaje.barra[n] or Combate.PorDefecto()
    return personaje.barra[n]
end

function Combate.Agregar(entrada)
    if not Iniciar() then return end
    local lista = Propia()
    for _, e in ipairs(lista) do
        if Combate.Clave(e) == Combate.Clave(entrada) then return end
    end
    lista[#lista + 1] = entrada
    Combate.Actualizar()
    return true
end

function Combate.Quitar(i)
    if not Iniciar() then return end
    table.remove(Propia(), i)
    Combate.Actualizar()
end

function Combate.Mover(i, paso)
    if not Iniciar() then return end
    local lista = Propia()
    local j = i + paso
    if not lista[i] or not lista[j] then return end
    lista[i], lista[j] = lista[j], lista[i]
    Combate.Actualizar()
end

-- Lleva la entrada i al puesto j; las de en medio se corren una
function Combate.MoverA(i, j)
    if not Iniciar() then return end
    local lista = Propia()
    if i == j or not lista[i] or not lista[j] then return end
    table.insert(lista, j, table.remove(lista, i))
    Combate.Actualizar()
end

function Combate.Interna(i, segundos)
    if not Iniciar() then return end
    local e = Propia()[i]
    if e then e.icd = (segundos and segundos > 0) and segundos or nil end
    Combate.Actualizar()
end

function Combate.FilaDe(e)
    return e.fila or (e.tipo == 'hechizo' and 'rot' or 'cd')
end

function Combate.CambiarFila(i)
    if not Iniciar() then return end
    local e = Propia()[i]
    if e then e.fila = Combate.FilaDe(e) == 'cd' and 'rot' or 'cd' end
    Combate.Actualizar()
end

function Combate.ConTiempo(i, si)
    if not Iniciar() then return end
    local e = Propia()[i]
    if e then e.tiempo, e.falta = si and true or nil, nil end
    Combate.Actualizar()
end

function Combate.Restablecer()
    if not Iniciar() then return end
    personaje.barra[Especializacion()] = nil
    Combate.Actualizar()
end

function Combate.Conocidos() return conocidos end
function Combate.Vistos() Iniciar(); return personaje and personaje.propios or {} end

-- Tus beneficios actuales por nombre; de paso apunta los cortos para poder elegirlos luego
local function LeerEfectos()
    local activos, orden = {}, {}
    for i = 1, 40 do
        local nombre, _, textura, cargas, _, duracion, fin, autor, _, _, numero = UnitBuff('player', i)
        if not nombre then break end
        duracion, fin = duracion or 0, fin or 0
        local d = { nombre = nombre, textura = textura, cargas = cargas, duracion = duracion,
            inicio = duracion > 0 and fin - duracion or 0, autor = autor }
        d.numero = numero
        activos[nombre] = d
        if numero then activos[numero] = d end
        orden[#orden + 1] = d
        -- Solo se apuntan los tuyos: ni los de la banda ni los de otras clases
        if duracion > 0 and duracion <= 60 and autor == 'player' then
            personaje.propios[nombre] = textura
            ultimo[nombre] = d.inicio
        end
    end
    return activos, orden
end

-- Lo que se dibuja de una entrada; nil si ahora no toca (poder de otra rama, ranura vacía)
function Combate.Dato(e, activos)
    local d = { inicio = 0, duracion = 0 }
    if e.tipo == 'hechizo' then
        if not GetSpellInfo(e.nombre) then return end
        d.textura = select(3, GetSpellInfo(e.nombre))
        d.inicio, d.duracion = GetSpellCooldown(e.nombre)
    elseif e.tipo == 'ranura' then
        d.textura = GetInventoryItemTexture('player', e.ranura)
        if not d.textura then return end
        d.inicio, d.duracion = GetInventoryItemCooldown('player', e.ranura)
        -- Si no se activa con clic, puede que acabe de saltar solo
        if not d.duracion or d.duracion <= 1.5 then
            local s = DatoSalto(e.ranura, activos)
            if s then
                s.textura = d.textura
                return s
            end
        end
    elseif e.tipo == 'objeto' then
        d.textura = GetItemIcon(e.id)
        d.inicio, d.duracion = GetItemCooldown(e.id)
        d.cargas = GetItemCount(e.id, nil, true)
        d.apagado = d.cargas == 0
    else
        local a = activos and activos[e.nombre]
        d.textura = a and a.textura or (personaje and personaje.propios[e.nombre]) or e.textura
            or 'Interface\\Icons\\INV_Misc_QuestionMark'
        if a then
            d.inicio, d.duracion, d.cargas, d.efecto = a.inicio, a.duracion, a.cargas, true
        elseif e.icd and ultimo[e.nombre] and ultimo[e.nombre] + e.icd > GetTime() then
            d.inicio, d.duracion = ultimo[e.nombre], e.icd
        else
            d.apagado = true
        end
        return d
    end
    -- 1,5 s o menos es la reutilización global: no cuenta
    if not d.duracion or d.duracion <= 1.5 then d.inicio, d.duracion = 0, 0 end
    return d
end

-- Tus perjuicios puestos en el objetivo, por nombre (también los que no terminan)
local function EnObjetivo()
    local puestos = {}
    if not UnitExists('target') then return puestos end
    for i = 1, 80 do
        local nombre, _, _, cargas, _, duracion, fin = UnitDebuff('target', i, 'PLAYER')
        if not nombre then break end
        duracion = duracion or 0
        puestos[nombre] = { cargas = cargas, duracion = duracion, inicio = duracion > 0 and fin - duracion or 0 }
    end
    return puestos
end

local function Barra_Poderes(activos)
    local lista, largos = {}, {}
    local objetivo = EnObjetivo()
    for _, e in ipairs(Combate.Lista()) do
        local d = Combate.Dato(e, activos)
        -- "falta" es como se guardaba esta casilla al principio
        if d and (e.tiempo or e.falta) then
            local puesto = objetivo[e.nombre] or activos[e.nombre]
            if puesto then
                -- Ya está puesto (en tu objetivo o en ti): en gris, con lo que le queda
                d = { textura = d.textura, inicio = puesto.inicio, duracion = puesto.duracion,
                    cargas = puesto.cargas, puesto = true }
            else
                -- Falta: a todo color, para que se note
                d.apagado = nil
            end
        end
        if d then
            d.entrada = e
            local destino = Combate.FilaDe(e) == 'cd' and largos or lista
            destino[#destino + 1] = d
        end
    end
    return lista, largos
end

-- Efectos cortos tuyos que no estén ya en la barra
local function Efectos(orden)
    local puestos = {}
    for _, e in ipairs(Combate.Lista()) do
        if e.tipo == 'efecto' then puestos[e.nombre] = true end
        -- Lo que ya se ve en el icono de la pieza no se repite arriba
        if e.tipo == 'ranura' then
            for hechizo in pairs((ProcsDe(e.ranura))) do puestos[hechizo] = true end
        end
    end
    local lista = {}
    for _, a in ipairs(orden) do
        if a.duracion > 0 and a.duracion <= MAX_EFECTO and (not a.autor or a.autor == 'player') and not puestos[a.nombre] and not puestos[a.numero or 0] then
            lista[#lista + 1] = { textura = a.textura, cargas = a.cargas, inicio = a.inicio, duracion = a.duracion, efecto = true,
                entrada = { tipo = 'efecto', nombre = a.nombre } }
        end
        if #lista >= 8 then break end
    end
    return lista
end

-----------------------------------
-- Lanzar con un clic. El juego no deja tocar en combate los botones que lanzan cosas, así que
-- son botones invisibles aparte, puestos encima de cada icono y preparados fuera de combate.
-- No se anclan a nuestros marcos: eso los volvería protegidos y ya no se podrían mover.

local botones, firma = {}, nil

local function Orden(e)
    if e.tipo == 'hechizo' then return '/cast ' .. e.nombre end
    if e.tipo == 'ranura' then return '/use ' .. e.ranura end
    if e.tipo == 'objeto' then return '/use item:' .. e.id end
end

local function CrearBoton(i)
    local b = CreateFrame('Button', 'DFPoderBoton' .. i, UIParent, 'SecureActionButtonTemplate')
    b:SetFrameStrata('HIGH')
    b:RegisterForClicks('LeftButtonUp')
    b:SetScript('OnEnter', Ayuda)
    b:SetScript('OnLeave', function() if GameTooltip then GameTooltip:Hide() end end)
    b:Hide()
    return b
end

-- Dónde va cada botón: el mismo reparto que los iconos, aunque ahora no se vean
local function Sitios(activos)
    local sitios = {}
    local parte = partes.poderes
    local cx, abajo = parte:GetCenter(), parte:GetBottom()
    if not cx or not abajo then return sitios end
    local escala = parte:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local rotacion, largos = Barra_Poderes(activos)
    for _, fila in ipairs({ { rotacion, 0 }, { largos, Y_LARGOS } }) do
        local n = #fila[1]
        local paso, tam = Paso(n, ICONO)
        for i, d in ipairs(fila[1]) do
            local orden = Orden(d.entrada)
            if orden then
                sitios[#sitios + 1] = { entrada = d.entrada, orden = orden, tam = tam * escala,
                    x = (cx + (i - (n + 1) / 2) * paso) * escala, y = (abajo + fila[2]) * escala }
            end
        end
    end
    return sitios
end

local function Botones(activos)
    if not InCombatLockdown or InCombatLockdown() then return end
    local sitios = {}
    if db.activado and db.poderes and db.clic and not Editando() then sitios = Sitios(activos) end
    local partesFirma = { tostring(db.soloCombate) }
    for _, s in ipairs(sitios) do
        partesFirma[#partesFirma + 1] = ('%s@%.0f,%.0f,%.0f'):format(s.orden, s.x, s.y, s.tam)
    end
    local nueva = table.concat(partesFirma, ';')
    if nueva == firma then return end
    firma = nueva
    for i = 1, math.max(#sitios, #botones) do
        local s = sitios[i]
        local b = botones[i]
        if s then
            if not b then b = CrearBoton(i); botones[i] = b end
            b.dato = { entrada = s.entrada }
            b:SetAttribute('type', 'macro')
            b:SetAttribute('macrotext', s.orden)
            b:SetWidth(s.tam)
            b:SetHeight(s.tam)
            b:ClearAllPoints()
            b:SetPoint('BOTTOM', UIParent, 'BOTTOMLEFT', s.x, s.y)
            UnregisterStateDriver(b, 'visibility')
            if db.soloCombate then
                RegisterStateDriver(b, 'visibility', '[combat] show; hide')
            else
                b:Show()
            end
        elseif b then
            UnregisterStateDriver(b, 'visibility')
            b:Hide()
        end
    end
end
Combate.botones = botones

-----------------------------------
-- Actualizar

function Combate.Actualizar()
    if not db then return end
    local activos, orden = LeerEfectos()
    Botones(activos)
    -- Apagado o fuera de combate solo se vacía: ocultar o mostrar el panel es cosa del modo edición
    if not db.activado or (db.soloCombate and not UnitAffectingCombat('player') and not Editando()) then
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

    local rotacion, largos = {}, {}
    if db.poderes then rotacion, largos = Barra_Poderes(activos) end
    Fila('poderes', rotacion, ICONO, 0)
    Fila('largos', largos, ICONO, Y_LARGOS)
    Fila('efectos', db.efectos and Efectos(orden) or {}, ICONO_EFECTO, Y_EFECTOS)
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

function Combate.Ajustes()
    return Iniciar()
end

function Combate.Cambiar(campo, valor)
    if not Iniciar() then return end
    db[campo] = valor
    Combate.Actualizar()
end

-- Mientras no se muevan en el modo edición, van pegadas a la barra de lanzamiento
local function Pegar()
    local barra = _G.ImprovedUICastBar
    if not barra then return end
    local marcos = DF.EditMode and DF.EditMode.profile and DF.EditMode.profile.marcos
    for nombre, p in pairs(PARTES) do
        if not (marcos and marcos[p.clave]) then
            partes[nombre]:ClearAllPoints()
            partes[nombre]:SetPoint(p.punto, barra, 'TOP', p.x, p.y)
        end
    end
end

local sucio, espera, repaso = true, 0, 0
local motor = CreateFrame('Frame', 'DFCombateMotor')
Combate.motor = motor
for _, ev in ipairs({ 'PLAYER_ENTERING_WORLD', 'SPELLS_CHANGED', 'PLAYER_TARGET_CHANGED', 'PLAYER_FOCUS_CHANGED',
    'ACTIONBAR_SLOT_CHANGED', 'ACTIONBAR_PAGE_CHANGED', 'UPDATE_BONUS_ACTIONBAR', 'UPDATE_BINDINGS', 'UPDATE_MACROS',
    'UNIT_AURA', 'SPELL_UPDATE_COOLDOWN', 'COMBAT_LOG_EVENT_UNFILTERED', 'ACTIVE_TALENT_GROUP_CHANGED', 'PLAYER_REGEN_DISABLED', 'PLAYER_REGEN_ENABLED' }) do
    motor:RegisterEvent(ev)
end
motor:SetScript('OnEvent', function(_, ev, unidad, ...)
    if not Iniciar() then return end
    if ev == 'COMBAT_LOG_EVENT_UNFILTERED' then
        -- Aquí "unidad" es la hora; siguen: suceso, origen, nombre, marcas, destino, nombre, marcas, hechizo
        local evento, origen, _, _, destino, _, _, hechizo = ...
        if hechizo and Salto(evento, origen, destino, hechizo) then sucio = true end
        return
    end
    -- Han cambiado las barras o las teclas: se vuelven a leer al pintar
    if ev ~= 'UNIT_AURA' and ev ~= 'SPELL_UPDATE_COOLDOWN' then teclas = nil end
    if ev == 'PLAYER_ENTERING_WORLD' then Pegar(); BuscarPoderes()
    elseif ev == 'SPELLS_CHANGED' then BuscarPoderes()
    elseif ev == 'UNIT_AURA' and unidad ~= 'player' and unidad ~= 'target' and unidad ~= 'focus' then return end
    sucio = true
end)
motor:SetScript('OnUpdate', function(_, dt)
    -- Apagado el panel, falta una pasada para retirar los botones de clic
    if not db or (not db.activado and not sucio) then return end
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
