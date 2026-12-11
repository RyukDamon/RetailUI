-- Modo edición de RetailUI (por Ryuk)
-- Pantalla aparte, como la de ElvUI: se arrastran los elementos sobre una grilla
-- que sirve de regla, se cambia su tamaño y se pegan a la grilla o a otros marcos.
-- Las posiciones se guardan en el perfil de RetailUI (espacio "EditMode").

local addon = select(2, ...)
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local UF = DF:GetModule('Unitframe', true)

local Editor = {}
DF.EditMode = Editor

local ESCALA_MIN, ESCALA_MAX = 0.5, 2
local DISTANCIA_IMAN = 8
local TAMANOS_GRILLA = { 8, 16, 24, 32, 48, 64 }

local function Lista(prefijo, n)
    local t = {}
    for i = 1, n do t[i] = prefijo .. i end
    return t
end

local function Visible(nombre)
    return function() return _G[nombre] and _G[nombre]:IsShown() end
end

local MICRO = { 'CharacterMicroButton', 'SpellbookMicroButton', 'TalentMicroButton', 'AchievementMicroButton',
    'QuestLogMicroButton', 'SocialsMicroButton', 'LFDMicroButton', 'CollectionsMicroButton', 'PVPMicroButton',
    'MainMenuMicroButton', 'HelpMicroButton' }
local BOLSAS = { 'MainMenuBarBackpackButton', 'CharacterBag0Slot', 'CharacterBag1Slot', 'CharacterBag2Slot', 'CharacterBag3Slot' }

-- marco:   el que se mueve
-- region:  lo que se ve en pantalla (por defecto, el propio marco)
-- escala:  los que cambian de tamaño (por defecto, el propio marco)
-- padre:   elemento al que se puede pegar
-- mostrarSi: solo se edita si devuelve true (por ejemplo, barras desactivadas)
-- libre:   el juego permite moverlo en combate
-- grupo:   qué función de RetailUI lo devuelve a su sitio original
-- padre:   a quién sigue de fábrica (mientras no se mueva por separado)
local ELEMENTOS = {
    -- Jugador y objetivo: el cuadro es el dibujo del marco, no su área invisible
    { clave = 'player', nombre = 'Jugador', marco = 'PlayerFrame', grupo = 'unidades', region = { 'RetailUIPlayerFrameBackground' } },
    -- Objetivo y foco: retrato, barras y franja del nombre (el dibujo tiene mucho borde transparente)
    -- (margen: el aro del retrato sobresale un poco del retrato)
    { clave = 'target', nombre = 'Objetivo', marco = 'TargetFrame', grupo = 'unidades', margen = { 2, 3, 3, 3 },
        region = { 'TargetFramePortrait', 'TargetFrameHealthBar', 'TargetFrameManaBar', 'TargetFrameNameBackground' } },
    { clave = 'focus', nombre = 'Foco', marco = 'FocusFrame', grupo = 'unidades', margen = { 2, 3, 3, 3 },
        region = { 'FocusFramePortrait', 'FocusFrameHealthBar', 'FocusFrameManaBar', 'FocusFrameNameBackground' } },
    -- Sus barras se salen del marco: se mide retrato y barras
    { clave = 'tot', nombre = 'Objetivo del objetivo', marco = 'TargetFrameToT', padre = 'target', grupo = 'tot', margen = { 3, 2, 3, 3 },
        region = { 'TargetFrameToTPortrait', 'TargetFrameToTHealthBar', 'TargetFrameToTManaBar' } },
    { clave = 'tof', nombre = 'Objetivo del foco', marco = 'FocusFrameToT', padre = 'focus', grupo = 'tof', margen = { 3, 2, 3, 3 },
        region = { 'FocusFrameToTPortrait', 'FocusFrameToTHealthBar', 'FocusFrameToTManaBar' } },
    { clave = 'boss', nombre = 'Jefes', marco = 'Boss1TargetFrame',
        region = { 'Boss1TargetFrame', 'Boss2TargetFrame', 'Boss3TargetFrame', 'Boss4TargetFrame' } },
    { clave = 'arena', nombre = 'Arena', marco = 'ArenaEnemyFrames', region = Lista('ArenaEnemyFrame', 5) },
    -- Minimapa: el círculo con su borde y la barra de la zona
    { clave = 'minimap', nombre = 'Minimapa', marco = 'MinimapCluster', libre = true,
        region = { 'Minimap', function() return Minimap and Minimap.Circle end, function() return Minimap and Minimap.BorderTop end } },
    -- Marcos de grupo y banda: se cambia el tamaño de su ventana, no la escala
    { clave = 'grupo', nombre = 'Marco de grupo', marco = 'DFMarcoGrupo', grupos = 'grupo' },
    { clave = 'banda', nombre = 'Marco de banda', marco = 'DFMarcoBanda', grupos = 'banda' },

    { clave = 'mainbar', nombre = 'Barra principal', marco = 'pUiMainBar', region = Lista('ActionButton', 12), botones = true },
    { clave = 'bar2', nombre = 'Barra inferior izquierda', marco = 'MultiBarBottomLeftButton1', botones = true, barra = 1, padre = 'mainbar',
        region = Lista('MultiBarBottomLeftButton', 12), escala = { 'MultiBarBottomLeft' } },
    { clave = 'bar3', nombre = 'Barra inferior derecha', marco = 'MultiBarBottomRight', botones = true, barra = 2, padre = 'bar2',
        region = Lista('MultiBarBottomRightButton', 12) },
    { clave = 'bar4', nombre = 'Barra lateral derecha', marco = 'MultiBarRight', botones = true, barra = 3, vertical = true,
        region = Lista('MultiBarRightButton', 12) },
    { clave = 'bar5', nombre = 'Barra lateral izquierda', marco = 'MultiBarLeft', botones = true, barra = 4, vertical = true, padre = 'bar4',
        region = Lista('MultiBarLeftButton', 12) },
    { clave = 'pet', nombre = 'Barra de mascota', marco = 'pUiPetBarHolder',
        region = Lista('PetActionButton', 10), escala = { 'pUiPetBar' }, soloRaton = true },
    { clave = 'stance', nombre = 'Barra de posturas', marco = 'pUiStanceHolder', region = Lista('ShapeshiftButton', 10), soloRaton = true,
        -- Las clases sin posturas (brujo, cazador...) no tienen esta barra
        mostrarSi = function() return not GetNumShapeshiftForms or GetNumShapeshiftForms() > 0 end },
    { clave = 'micro', nombre = 'Micromenú', marco = 'pUiMicroMenu', region = MICRO, soloRaton = true },
    { clave = 'bags', nombre = 'Bolsas', marco = 'MainMenuBarBackpackButton', region = BOLSAS, escala = BOLSAS, padre = 'micro',
        soloRaton = true },
    { clave = 'castbar', nombre = 'Barra de lanzamiento', marco = 'ImprovedUICastBar' },

    -- margen: lo que dibuja fuera de su marco (las barras del seguimiento Retail salen 30 a la izquierda)
    { clave = 'quests', nombre = 'Misiones', marco = 'WatchFrame', libre = true, mantenerTamano = true, margen = { 30, 4, 2, 0 } },
    { clave = 'vehicle', nombre = 'Asientos del vehículo', marco = 'VehicleSeatIndicator', libre = true },
    { clave = 'durability', nombre = 'Armadura dañada', marco = 'DurabilityFrame', libre = true },
    { clave = 'salirvehiculo', nombre = 'Bajar del vehículo', marco = 'VehicleMenuBarLeaveButton', libre = true },
    { clave = 'abandonarvehiculo', nombre = 'Abandonar vehículo', marco = 'pUiVehicleLeaveButton', padre = 'stance',
        escala = { 'pUiVehicleLeaveButton', 'vehicleExit' }, seguidores = { 'vehicleExit' } },
    { clave = 'bg', nombre = 'Campo de batalla', marco = 'WorldStateAlwaysUpFrame', libre = true, minimo = { 200, 40 },
        region = { 'WorldStateAlwaysUpFrame', 'AlwaysUpFrame1', 'AlwaysUpFrame2', 'AlwaysUpFrame3' } },
    -- Tiradas de botín (necesidad, codicia, pasar): las barras salen hacia abajo desde aquí
    { clave = 'tiradas', nombre = 'Tiradas de botín', marco = 'DFTiradasAncla', libre = true },

    { clave = 'buffs', nombre = 'Beneficios', marco = 'DFBeneficios', libre = true, auras = 'buffs', padre = 'minimap' },
    { clave = 'debuffs', nombre = 'Perjuicios', marco = 'DFPerjuicios', padre = 'buffs', libre = true, auras = 'debuffs' },

    { clave = 'xp', nombre = 'Barra de experiencia', marco = 'MainMenuExpBar', libre = true, estado = 'xp' },
    { clave = 'rep', nombre = 'Barra de reputación', marco = 'ReputationWatchBar', libre = true, estado = 'rep',
        seguidores = { 'ReputationWatchBarOverlayFrame' }, cubrir = true },

    -- Chat: la ventana, su pestaña y los botones de la izquierda
    { clave = 'chat', nombre = 'Chat', marco = 'ChatFrame1', libre = true, chat = 1,
        region = { 'ChatFrame1', 'ChatFrame1Tab', 'ChatFrame1ButtonFrame', 'ChatFrameMenuButton', 'FriendsMicroButton' } },
}
-- Con las barras de Retail apagadas quedan las del juego: los cuadros apuntan a sus
-- marcos. Cuando el juego los recoloca, el gancho de SetPoint los devuelve a su sitio.
do
    local DEL_JUEGO = {
        mainbar = { marco = 'MainMenuBar' },
        pet = { marco = 'PetActionBarFrame', escala = { 'PetActionBarFrame' } },
        stance = { marco = 'ShapeshiftBarFrame', escala = { 'ShapeshiftBarFrame' } },
        micro = { marco = 'CharacterMicroButton', escala = MICRO },
    }
    if RetailUI_Apagada and RetailUI_Apagada('Barras') then
        for _, e in ipairs(ELEMENTOS) do
            local otro = DEL_JUEGO[e.clave]
            if otro then
                e.marco = otro.marco
                if otro.escala then e.escala = otro.escala end
            end
        end
    end
end
-- Las demás ventanas de chat solo se editan si no están acopladas a la principal
Editor.ELEMENTOS = ELEMENTOS
for i = 2, NUM_CHAT_WINDOWS or 10 do
    ELEMENTOS[#ELEMENTOS + 1] = {
        clave = 'chat' .. i, nombre = 'Chat ' .. i, marco = 'ChatFrame' .. i, libre = true, chat = i,
        region = { 'ChatFrame' .. i, 'ChatFrame' .. i .. 'Tab', 'ChatFrame' .. i .. 'ButtonFrame' },
        mostrarSi = function()
            local f = _G['ChatFrame' .. i]
            return f and f:IsShown() and not f.isDocked
        end,
    }
end

local PorClave = {}
for _, e in ipairs(ELEMENTOS) do
    e.region = e.region or { e.marco }
    e.escala = e.escala or { e.marco }
    PorClave[e.clave] = e
end

local db                 -- perfil: marcos, grilla, iman, verGrilla
local originales = {}    -- posición y tamaño de cada elemento antes de aplicarle el guardado
local pendientes = {}    -- elementos que esperan al fin del combate
local copia              -- posiciones al entrar al modo edición, para Cancelar
local activo = false
local aplicando = false  -- evita que los ganchos reaccionen a los movimientos del propio editor

local function Copiar(t)
    local nueva = {}
    for k, v in pairs(t) do nueva[k] = type(v) == 'table' and Copiar(v) or v end
    return nueva
end

-- Ajustes iniciales de beneficios y perjuicios
local AURAS_PRED = {
    buffs = { porFila = 10, filas = 3, tamano = 30, espacio = 5, derecha = false, arriba = false },
    debuffs = { porFila = 8, filas = 2, tamano = 30, espacio = 5, derecha = false, arriba = false },
}

-- Tipos de letra que se pueden elegir para el chat y las misiones
local FUENTES = {
    { nombre = 'Predeterminada' },
    { nombre = 'Friz Quadrata', ruta = 'Fonts\\FRIZQT__.TTF' },
    { nombre = 'Arial Narrow', ruta = 'Fonts\\ARIALN.TTF' },
    { nombre = 'Skurri', ruta = 'Fonts\\skurri.ttf' },
    { nombre = 'Morpheus', ruta = 'Fonts\\MORPHEUS.ttf' },
    { nombre = 'Expressway', ruta = 'Interface\\AddOns\\RetailUI\\assets\\expressway.ttf' },
}

local function RutaFuente(nombre)
    for _, f in ipairs(FUENTES) do
        if f.nombre == nombre then return f.ruta end
    end
end

-- Cambia el tipo de letra de un texto sin tocar su tamaño; recuerda el original
local function PonerFuente(r, ruta)
    local actual, tam, banderas = r:GetFont()
    if not tam then return end
    if ruta then
        r.dfFuenteOriginal = r.dfFuenteOriginal or actual
        if actual ~= ruta then r:SetFont(ruta, tam, banderas) end
    elseif r.dfFuenteOriginal then
        r:SetFont(r.dfFuenteOriginal, tam, banderas)
        r.dfFuenteOriginal = nil
    end
end

-- Diseño predeterminado (el de Ryuk). Se usa la primera vez que se abre el addon
-- en una cuenta, y al restablecer. Si cambias estos valores, sube la versión
-- para que también llegue a los perfiles que ya existen.
local VERSION_PREDETERMINADO = 2
local PREDETERMINADO = {
    marcos = {
        minimap = { punto = 'TOPRIGHT', x = -90, y = -71, escala = 1.3 },
        quests = { punto = 'RIGHT', x = -90, y = -52, escala = 1.11 },
        boss = { punto = 'RIGHT', x = -355, y = -40, escala = 0.75 },
        vehicle = { punto = 'RIGHT', x = -361, y = 163, escala = 1 },
        durability = { punto = 'CENTER', x = 0, y = -93, escala = 2 },
        bg = { punto = 'TOP', x = -304, y = -274, escala = 1 },
        -- Siempre encima de la última barra que haya sobre la principal (ver Editor.TechoBarras)
        stance = { sobreBarras = true, dx = 0, dy = 8, escala = 1 },
        -- La mascota va a la derecha de las posturas, separada por un cuadro de la grilla
        pet = { sobreBarras = true, trasPostura = true, dx = 0, dy = 8, escala = 1 },
    },
    misiones = { ancho = 249, alto = 501 },
    -- Con las barras de Retail apagadas, cada barra va en su lugar del juego, sobre el
    -- fondo (lo mismo que deja «Restablecer todo»): no hay posiciones propias
    juego = {},
    -- Las barras guardan su lugar aparte en cada modo (Retail o del juego)
    clavesBarras = { 'mainbar', 'bar2', 'bar3', 'bar4', 'bar5', 'pet', 'stance', 'micro', 'bags', 'xp', 'rep',
        'salirvehiculo', 'abandonarvehiculo' },
}
if RetailUI_Apagada and RetailUI_Apagada('Barras') then
    for clave, conf in pairs(PREDETERMINADO.juego) do PREDETERMINADO.marcos[clave] = conf end
end

local function Aviso(texto)
    DEFAULT_CHAT_FRAME:AddMessage('|cff1784d1Retail UI:|r ' .. texto)
end

local function Iniciar()
    if db then return true end
    if not DF.db then return false end
    local espacio = DF.db:RegisterNamespace('EditMode', {
        profile = { marcos = {}, misiones = {}, grilla = 32, iman = true, verGrilla = true, sinEncimar = true, barras = {}, chats = {}, estado = {},
            auras = { buffs = Copiar(AURAS_PRED.buffs), debuffs = Copiar(AURAS_PRED.debuffs), colapsado = false } }
    })
    db = espacio.profile
    db.chats = db.chats or {}
    db.estado = db.estado or {}
    -- Los elementos que el jugador nunca movió toman el diseño predeterminado
    -- Versión 2: la barra inferior derecha vuelve a ir pegada a la izquierda
    local b3 = db.marcos.bar3
    if (db.versionPredeterminado or 0) < 2 and b3 and b3.punto == 'BOTTOM' and b3.x == 0 and b3.y == 103 then
        db.marcos.bar3 = nil
    end
    if (db.versionPredeterminado or 0) < VERSION_PREDETERMINADO then
        for clave, conf in pairs(PREDETERMINADO.marcos) do
            if db.marcos[clave] == nil then db.marcos[clave] = Copiar(conf) end
        end
        if not db.misiones.ancho then db.misiones = Copiar(PREDETERMINADO.misiones) end
        db.versionPredeterminado = VERSION_PREDETERMINADO
    end
    -- Al pasar de barras de Retail a las del juego (o al revés) se guarda el lugar de
    -- las barras del modo que se deja y se trae el del otro (o su lugar de fábrica)
    local modo = (RetailUI_Apagada and RetailUI_Apagada('Barras')) and 'juego' or 'retail'
    if db.modoBarras and db.modoBarras ~= modo then
        db.marcosModo = db.marcosModo or {}
        local dejar = {}
        for _, clave in ipairs(PREDETERMINADO.clavesBarras) do dejar[clave] = db.marcos[clave] end
        db.marcosModo[db.modoBarras] = dejar
        local traer = db.marcosModo[modo]
        for _, clave in ipairs(PREDETERMINADO.clavesBarras) do
            local conf = traer and traer[clave]
            if (not traer or ((clave == 'stance' or clave == 'pet') and not conf)) and PREDETERMINADO.marcos[clave] then
                conf = Copiar(PREDETERMINADO.marcos[clave])
            end
            db.marcos[clave] = conf
        end
        db.marcosModo[modo] = nil
    end
    db.modoBarras = modo
    -- Una sola vez: posturas y mascota pasan a seguir a las barras de abajo
    -- (la versión anterior guardaba true en vez de un número)
    if (tonumber(db.sobreBarras) or 0) < 2 then
        db.sobreBarras = 2
        for _, clave in ipairs({ 'stance', 'pet' }) do
            local escala = db.marcos[clave] and db.marcos[clave].escala
            db.marcos[clave] = Copiar(PREDETERMINADO.marcos[clave])
            if escala then db.marcos[clave].escala = escala end
            for _, guardado in pairs(db.marcosModo or {}) do guardado[clave] = nil end
        end
    end
    return true
end

-- Para la vista previa: cómo se acomodan los iconos de beneficios y perjuicios
function Editor.AjustesAuras(tipo) return db and db.auras and db.auras[tipo] end
function Editor.Activo() return activo end

local function Redondear(n, decimales)
    local m = 10 ^ (decimales or 0)
    return math.floor(n * m + 0.5) / m
end

-- Métodos originales del marco. Algunos marcos tienen SetPoint anulado
-- (como la mochila) o con un gancho nuestro; así se saltan los dos.
local function Real(f, metodo, ...)
    return getmetatable(f).__index[metodo](f, ...)
end

-----------------------------------
-- Geometría: todo se mide en unidades de UIParent, sin importar la escala del marco

local function Factor(f)
    -- Las texturas no tienen escala propia: usan la de su marco
    if not f.GetEffectiveScale then f = f:GetParent() end
    return f:GetEffectiveScale() / UIParent:GetEffectiveScale()
end

local function Rect(f)
    local l, b = f:GetLeft(), f:GetBottom()
    if not l then return end
    local s = Factor(f)
    return l * s, b * s, f:GetWidth() * s, f:GetHeight() * s
end

local function Marco(e)
    return _G[e.marco]
end

-- Una pieza dentro de un marco oculto (el dibujo del objetivo cuando no hay objetivo)
-- no tiene posición: se calcula desde su anclaje, o con lo que midió la última vez.
local FRACCION = {
    TOPLEFT = { 0, 1 }, TOP = { 0.5, 1 }, TOPRIGHT = { 1, 1 }, LEFT = { 0, 0.5 }, CENTER = { 0.5, 0.5 },
    RIGHT = { 1, 0.5 }, BOTTOMLEFT = { 0, 0 }, BOTTOM = { 0.5, 0 }, BOTTOMRIGHT = { 1, 0 },
}
local huellas = {}
local RectPieza
function RectPieza(f, marco, profundidad)
    local l, b, w, h = Rect(f)
    local nombre = f.GetName and f:GetName()
    local ml, mb, mw, mh
    if marco then ml, mb, mw, mh = Rect(marco) end
    local k = marco and Factor(marco) or 1
    if l and w > 0 and h > 0 then
        -- Se anota dónde está respecto a su marco, para cuando no se pueda medir
        if nombre and ml then
            huellas[nombre] = { (l - ml) / k, (b - mb) / k, w / k, h / k }
            if db then db.huellas = db.huellas or {}; db.huellas[nombre] = huellas[nombre] end
        end
        return l, b, w, h
    end
    -- Desde su anclaje (si tiene uno solo y se conoce su tamaño)
    local s = Factor(f)
    local fw, fh = f:GetWidth() or 0, f:GetHeight() or 0
    local guardada = nombre and (huellas[nombre] or (db and db.huellas and db.huellas[nombre]))
    if (fw <= 0 or fh <= 0) and guardada then fw, fh = guardada[3] * k / s, guardada[4] * k / s end
    if f.GetNumPoints and f:GetNumPoints() == 1 and fw > 0 and fh > 0 then
        local punto, rel, puntoRel, x, y = f:GetPoint(1)
        rel = rel or f:GetParent()
        local rl, rb, rw, rh
        if rel and rel ~= f and (profundidad or 0) < 4 then rl, rb, rw, rh = RectPieza(rel, marco, (profundidad or 0) + 1) end
        local a, c = FRACCION[punto], FRACCION[puntoRel or punto]
        if rl and a and c then
            local px = rl + c[1] * rw + (x or 0) * s
            local py = rb + c[2] * rh + (y or 0) * s
            return px - a[1] * fw * s, py - a[2] * fh * s, fw * s, fh * s
        end
    end
    if guardada and ml then
        return ml + guardada[1] * k, mb + guardada[2] * k, guardada[3] * k, guardada[4] * k
    end
end

local function Disponible(e)
    if e.chat and e.chat > 1 then
        local pestana = _G['ChatFrame' .. e.chat .. 'Tab']
        local texto = pestana and pestana:GetText()
        if texto and texto ~= '' then e.nombre = 'Chat: ' .. texto end
    end
    return Marco(e) and (not e.mostrarSi or e.mostrarSi())
end

-- Rectángulo que ocupa el elemento: la unión de sus partes visibles
-- (si no hay ninguna visible, de todas, para poder colocarlo igual)
local function RectRegion(e)
    local partes, visibles = {}, false
    for _, nombre in ipairs(e.region) do
        -- Una parte puede ser el nombre de un marco o una función que lo devuelve
        local f
        if type(nombre) == 'function' then f = nombre() else f = _G[nombre] end
        if f then
            partes[#partes + 1] = f
            if f:IsShown() then visibles = true end
        end
    end
    -- Si todavía no existe ninguna parte, se mide el marco entero
    local entero = false -- se midió el marco entero: el margen (pensado para las piezas) no va
    if not partes[1] and Marco(e) then partes[1], visibles, entero = Marco(e), true, true end
    local l, b, r, t
    -- Si ninguna parte se pudo medir, el marco entero (para que el cuadro aparezca igual)
    local function Sumar(fl, fb, fw, fh)
        l, b = math.min(l or fl, fl), math.min(b or fb, fb)
        r, t = math.max(r or fl + fw, fl + fw), math.max(t or fb + fh, fb + fh)
    end
    for _, f in ipairs(partes) do
        -- El chat se oculta al apagarse con el ratón: se mide entero aunque no se vea
        if f:IsShown() or not visibles or e.chat then
            local fl, fb, fw, fh = RectPieza(f, Marco(e))
            if fl then Sumar(fl, fb, fw, fh) end
        end
    end
    if not l and Marco(e) then
        local fl, fb, fw, fh = Rect(Marco(e))
        if not fl then fl, fb, fw, fh = RectPieza(Marco(e)) end
        if fl then Sumar(fl, fb, fw, fh) end
        entero = true
    end
    if l and e.margen and not entero then
        -- izquierda, derecha, arriba, abajo, en unidades del marco
        local k = Factor(Marco(e))
        l, r = l - e.margen[1] * k, r + e.margen[2] * k
        t, b = t + e.margen[3] * k, b - e.margen[4] * k
    end
    if l then return l, b, r - l, t - b end
end
Editor.Region = RectRegion
Editor.Rect = Rect

-- Mueve el elemento para que su región quede con la esquina inferior izquierda en (l, b)
-- Marcos que van siempre encima del elemento (por ejemplo, el otro botón de abandonar vehículo)
local function Seguidores(e)
    local f = Marco(e)
    if not e.seguidores or not f or InCombatLockdown() then return end
    aplicando = true
    for _, nombre in ipairs(e.seguidores) do
        local o = _G[nombre]
        if o then
            Real(o, 'ClearAllPoints')
            if e.cubrir then
                Real(o, 'SetAllPoints', f)
            else
                Real(o, 'SetPoint', 'CENTER', f, 'CENTER', 0, 0)
            end
        end
    end
    aplicando = false
end

local function Colocar(e, l, b)
    local f = Marco(e)
    local ancho, alto = f:GetWidth(), f:GetHeight()
    if f:GetNumPoints() > 1 and not e.mantenerTamano then
        -- El juego o RetailUI le sumaron un anclaje sin quitar el anterior y el
        -- marco quedó estirado: se deja uno solo antes de medirlo
        local punto = { f:GetPoint(1) }
        aplicando = true
        Real(f, 'ClearAllPoints')
        Real(f, 'SetPoint', unpack(punto))
        aplicando = false
    end
    local rl, rb, rw, rh = RectRegion(e)
    -- Oculto (por ejemplo, sin objetivo) no tiene posición: se calcula por su anclaje
    local fl, fb = Rect(f)
    if not fl then fl, fb = RectPieza(f) end
    if not rl or not fl then return end
    -- Nada se sale de la pantalla: el cuadro queda entero dentro
    local W, H = UIParent:GetWidth(), UIParent:GetHeight()
    if W and H and W > 0 and H > 0 then
        l = math.max(0, math.min(l, W - rw))
        b = math.max(0, math.min(b, H - rh))
    end
    local s = Factor(f)
    local nx, ny = (fl + l - rl) / s, (fb + b - rb) / s
    -- Si la medida falló (piezas ocultas con datos viejos), no se manda fuera de la pantalla
    if math.abs(nx) > 20000 or math.abs(ny) > 20000 or nx ~= nx or ny ~= ny then
        nx, ny = l / s, b / s
    end
    aplicando = true
    Real(f, 'ClearAllPoints')
    Real(f, 'SetPoint', 'BOTTOMLEFT', UIParent, 'BOTTOMLEFT', nx, ny)
    -- El de misiones toma su alto de dos anclajes: se le deja el alto que tenía
    if e.mantenerTamano then
        if ancho > 0 then Real(f, 'SetWidth', ancho) end
        if alto > 0 then Real(f, 'SetHeight', alto) end
    end
    aplicando = false
    Seguidores(e)
end

-- Se ancla a la esquina o borde de pantalla más cercano, para que la posición
-- se mantenga bien si cambia la resolución o la escala de la interfaz.
local function Anclaje(l, b, w, h)
    local W, H = UIParent:GetWidth(), UIParent:GetHeight()
    local cx, cy = l + w / 2, b + h / 2
    local horizontal, x, vertical, y
    if cx < W / 3 then
        horizontal, x = 'LEFT', l
    elseif cx > W * 2 / 3 then
        horizontal, x = 'RIGHT', l + w - W
    else
        horizontal, x = '', cx - W / 2
    end
    if cy < H / 3 then
        vertical, y = 'BOTTOM', b
    elseif cy > H * 2 / 3 then
        vertical, y = 'TOP', b + h - H
    else
        vertical, y = '', cy - H / 2
    end
    local punto = vertical .. horizontal
    return punto == '' and 'CENTER' or punto, Redondear(x), Redondear(y)
end

-- Lo contrario: de un anclaje guardado a la esquina inferior izquierda
local function DesdeAnclaje(punto, x, y, w, h)
    local W, H = UIParent:GetWidth(), UIParent:GetHeight()
    local l, b
    if punto:find('LEFT') then l = x elseif punto:find('RIGHT') then l = x + W - w else l = x + W / 2 - w / 2 end
    if punto:find('BOTTOM') then b = y elseif punto:find('TOP') then b = y + H - h else b = y + H / 2 - h / 2 end
    return l, b
end

-----------------------------------
-- Pegado: un elemento que se suelta tocando a otro queda pegado a él y lo
-- acompaña cuando se mueve. Algunos ya vienen pegados de fábrica (padre).

-- A quién sigue el elemento (nil: a nadie)
local function PadreDe(e)
    local conf = db and db.marcos[e.clave]
    if conf then
        if conf.pegadoA then return conf.pegadoA end
        if conf.pegado then return e.padre end -- formato anterior
        return nil
    end
    return e.padre -- nunca se movió: sigue a su marco de fábrica
end

local function EstaPegado(e)
    return PadreDe(e) ~= nil
end

-- ¿o va pegado (directa o indirectamente) a e?
local function EsDescendiente(o, e)
    local clave, pasos = PadreDe(o), 0
    while clave and pasos < 30 do
        if clave == e.clave then return true end
        local p = PorClave[clave]
        if not p then return false end
        clave, pasos = PadreDe(p), pasos + 1
    end
    return false
end

local function Encima(a, b)
    return a[1] < b[1] + b[3] - 0.5 and b[1] < a[1] + a[3] - 0.5
        and a[2] < b[2] + b[4] - 0.5 and b[2] < a[2] + a[4] - 0.5
end

-- Busca el elemento al que toca por un costado (sin quedar encima de él)
local function BuscarPadre(e)
    local l, b, w, h = RectRegion(e)
    if not l then return end
    local r, m = { l, b, w, h }, DISTANCIA_IMAN
    local mejor, puntos
    for _, o in ipairs(ELEMENTOS) do
        if o ~= e and Disponible(o) and not EsDescendiente(o, e) then
            local ol, ob, ow, oh = RectRegion(o)
            if ol then
                local cerca = l <= ol + ow + m and ol <= l + w + m and b <= ob + oh + m and ob <= b + h + m
                -- El de fábrica (como el objetivo para su objetivo) vale aunque quede encima
                if cerca and (o.clave == e.padre or not Encima(r, { ol, ob, ow, oh })) then
                    -- Cuánto borde comparten: si solo se tocan las esquinas, no se pegan
                    local comun = math.max(math.min(l + w, ol + ow) - math.max(l, ol),
                        math.min(b + h, ob + oh) - math.max(b, ob))
                    if o.clave == e.padre then comun = comun + 100000 end
                    if comun > 0 and (not puntos or comun > puntos) then mejor, puntos = o, comun end
                end
            end
        end
    end
    return mejor
end

-----------------------------------
-- Aplicar, guardar y restaurar

local function Bloqueado(e)
    return InCombatLockdown() and not e.libre
end

local function CapturarOriginal(e)
    if originales[e.clave] then return end
    local f = Marco(e)
    local puntos, escalas = {}, {}
    for i = 1, f:GetNumPoints() do puntos[i] = { f:GetPoint(i) } end
    for i, nombre in ipairs(e.escala) do
        escalas[i] = _G[nombre] and _G[nombre]:GetScale()
    end
    originales[e.clave] = { puntos = puntos, escalas = escalas }
end

local function PonerEscala(e, escala)
    aplicando = true
    for _, nombre in ipairs(e.escala) do
        if _G[nombre] then Real(_G[nombre], 'SetScale', escala) end
    end
    aplicando = false
    if e.auras then Editor.OrdenarAuras() end
end

local function EscalaActual(e)
    local f = _G[e.escala[1]]
    return f and f:GetScale() or 1
end

-- Misiones: un espacio fijo (ancho y alto) y el tamaño de la letra con la escala
local anchoOriginal, lineaOriginal
local FuenteMisiones -- se define más abajo
local ajustandoMisiones = false

local function AjustarMisiones()
    local m = db and db.misiones
    local f = WatchFrame
    if not f or not m or not m.ancho or ajustandoMisiones then return end
    ajustandoMisiones = true
    if not anchoOriginal then anchoOriginal, lineaOriginal = WATCHFRAME_EXPANDEDWIDTH, WATCHFRAME_MAXLINEWIDTH end
    local k = Factor(f)
    local ancho, alto = m.ancho / k, m.alto / k
    -- El juego usa estos valores al ordenar las líneas de las misiones
    WATCHFRAME_EXPANDEDWIDTH = ancho
    WATCHFRAME_MAXLINEWIDTH = ancho - 12
    local function Medidas()
        aplicando = true
        -- Plegado o no, el marco guarda su ancho: la flecha no se mueve
        Real(f, 'SetWidth', ancho)
        Real(f, 'SetHeight', alto)
        aplicando = false
    end
    Medidas()
    if WatchFrame_Update then WatchFrame_Update() end
    Medidas() -- por si el juego las cambió al ordenar las líneas
    ajustandoMisiones = false
    FuenteMisiones()
end

local function RestaurarMisiones()
    if anchoOriginal then
        WATCHFRAME_EXPANDEDWIDTH, WATCHFRAME_MAXLINEWIDTH = anchoOriginal, lineaOriginal
        if WatchFrame then WatchFrame:SetWidth(anchoOriginal) end
        if WatchFrame_Update then WatchFrame_Update() end
    end
end

-- Letra de las misiones: se recorren todos los textos del marco
local function FuenteEn(f, ruta)
    for _, r in ipairs({ f:GetRegions() }) do
        if r.GetObjectType and r:GetObjectType() == 'FontString' then PonerFuente(r, ruta) end
    end
    for _, h in ipairs({ f:GetChildren() }) do FuenteEn(h, ruta) end
end

local poniendoFuente = false
function FuenteMisiones()
    if poniendoFuente or not db or not WatchFrame then return end
    poniendoFuente = true
    FuenteEn(WatchFrame, RutaFuente(db.misiones.fuente))
    poniendoFuente = false
end

-- Chat: tamaño de la ventana, tamaño y tipo de letra.
-- La ventana principal arrastra a las pestañas acopladas a ella.
local CHAT_PRED = { ancho = 460, alto = 207 }

local function MarcosDeChat(e)
    local marcos = { _G[e.marco] }
    if e.chat == 1 then
        for i = 2, NUM_CHAT_WINDOWS or 10 do
            local o = _G['ChatFrame' .. i]
            if o and o.isDocked then marcos[#marcos + 1] = o end
        end
    end
    return marcos
end

local function AplicarChat(e)
    local f = _G[e.marco]
    local c = db and db.chats[e.clave]
    if not f or not c then return end
    aplicando = true
    if c.ancho then Real(f, 'SetWidth', c.ancho) end
    if c.alto then Real(f, 'SetHeight', c.alto) end
    aplicando = false
    local ruta = RutaFuente(c.fuente)
    for _, m in ipairs(MarcosDeChat(e)) do
        if c.letra then
            local actual, tam, banderas = m:GetFont()
            if tam ~= c.letra then
                m:SetFont(actual, c.letra, banderas)
                if SetChatWindowSize then SetChatWindowSize(m:GetID(), c.letra) end
            end
        end
        PonerFuente(m, ruta)
    end
end

-- Para que el juego guarde lo mismo y no vuelva a ponerla en otro sitio
local function GuardarChatEnJuego(f)
    if FCF_SavePositionAndDimensions and f:GetLeft() then pcall(FCF_SavePositionAndDimensions, f) end
end

local function RestaurarChat(e)
    local c = db.chats[e.clave]
    db.chats[e.clave] = nil
    local f = _G[e.marco]
    if not f then return end
    if e.chat == 1 then
        aplicando = true
        Real(f, 'SetWidth', CHAT_PRED.ancho)
        Real(f, 'SetHeight', CHAT_PRED.alto)
        aplicando = false
    end
    for _, m in ipairs(MarcosDeChat(e)) do
        if c and c.letra then
            local actual, _, banderas = m:GetFont()
            m:SetFont(actual, 14, banderas)
            if SetChatWindowSize then SetChatWindowSize(m:GetID(), 14) end
        end
        PonerFuente(m, nil)
    end
end

local function PartesEstado(e)
    if e.estado == 'xp' then
        return { MainMenuExpBar }, MainMenuBarExpText
    end
    return { ReputationWatchBar, ReputationWatchStatusBar }, ReputationWatchStatusBarText
end

-- Barras del juego: el arte de Blizzard (marcas y bordes) son 4 texturas de ancho fijo;
-- se reparten el largo elegido para que no quede un resto más largo que la barra
Editor.ARTE_ESTADO = {
    xp = { 'MainMenuXPBarTexture' },
    rep = { 'ReputationWatchBarTexture', 'ReputationXPBarTexture' },
}
function Editor.ArteEstado(e, ancho)
    if not (RetailUI_Apagada and RetailUI_Apagada('Barras')) then return end
    for _, base in ipairs(Editor.ARTE_ESTADO[e.estado] or {}) do
        for i = 0, 3 do
            local t = _G[base .. i]
            if t then
                t.dfBase = t.dfBase or t:GetWidth()
                t:SetWidth(ancho and ancho / 4 or t.dfBase)
            end
        end
    end
end

local function AplicarEstado(e)
    local c = db and db.estado[e.clave]
    if not c then return end
    local barras, texto = PartesEstado(e)
    aplicando = true
    for _, b in ipairs(barras) do
        if b then
            b.dfBase = b.dfBase or { b:GetWidth(), b:GetHeight() }
            local ancho, alto = c.ancho or b.dfBase[1], c.alto or b.dfBase[2]
            Real(b, 'SetWidth', ancho)
            Real(b, 'SetHeight', alto)
            -- El marco dibujado por RetailUI crece en la misma proporción
            local arte = b.status
            if arte and b.dfBase[1] > 0 and b.dfBase[2] > 0 then
                arte.dfBase = arte.dfBase or { arte:GetWidth(), arte:GetHeight() }
                arte:SetWidth(arte.dfBase[1] * ancho / b.dfBase[1])
                arte:SetHeight(arte.dfBase[2] * alto / b.dfBase[2])
            end
        end
    end
    if e.estado == 'xp' and ExhaustionLevelFillBar and c.alto then ExhaustionLevelFillBar:SetHeight(c.alto) end
    Editor.ArteEstado(e, c.ancho)
    aplicando = false
    if texto then
        local fuente, tam, banderas = texto:GetFont()
        texto.dfLetraBase = texto.dfLetraBase or tam
        if c.letra and fuente and tam ~= c.letra then texto:SetFont(fuente, c.letra, banderas) end
        if c.texto == 'siempre' then texto:Show() end
    end
end

local function RestaurarEstado(e)
    local c = db.estado[e.clave]
    db.estado[e.clave] = nil
    local barras, texto = PartesEstado(e)
    aplicando = true
    for _, b in ipairs(barras) do
        if b and b.dfBase then
            Real(b, 'SetWidth', b.dfBase[1])
            Real(b, 'SetHeight', b.dfBase[2])
            local arte = b.status
            if arte and arte.dfBase then
                arte:SetWidth(arte.dfBase[1])
                arte:SetHeight(arte.dfBase[2])
            end
        end
    end
    Editor.ArteEstado(e, nil)
    aplicando = false
    if texto then
        local fuente, _, banderas = texto:GetFont()
        if texto.dfLetraBase and fuente then texto:SetFont(fuente, texto.dfLetraBase, banderas) end
        if c and c.texto == 'siempre' then texto:Hide() end
    end
end

local Aplicar

-- Borde izquierdo y ancho de la barra principal, y la altura donde termina la última
-- barra visible encima de ella (la principal sola, o la inferior izquierda/derecha)
function Editor.TechoBarras()
    local principal = PorClave.mainbar
    if not principal or not Marco(principal) then return end
    local ml, mb, mw, mh = RectRegion(principal)
    if not ml then return end
    local techo = mb + mh
    -- Lo que esté apilado justo encima de la principal: las barras de abajo (se mira la
    -- barra entera del juego, que es la que se oculta desde las opciones), y también la
    -- experiencia y la reputación si van pegadas encima
    local pila = {}
    for clave, nombre in pairs({ bar2 = 'MultiBarBottomLeft', bar3 = 'MultiBarBottomRight',
        xp = 'MainMenuExpBar', rep = 'ReputationWatchBar' }) do
        local e, f = PorClave[clave], _G[nombre]
        if e and Marco(e) and f and f:IsShown() then
            local l, b, w, h = RectRegion(e)
            if l and l < ml + mw and l + w > ml then pila[#pila + 1] = { b, b + h } end
        end
    end
    local cambio = true
    while cambio do
        cambio = false
        for _, p in ipairs(pila) do
            if p[1] <= techo + 12 and p[2] > techo then techo, cambio = p[2], true end
        end
    end
    return ml, techo, mw
end

-- Borde derecho de lo que ocupa el lugar de las posturas: con las barras del juego,
-- la de tótems o la de control van ahí mismo y pueden ser más anchas
function Editor.FinPostura(sl, sw)
    -- Siempre primero las posturas y a su derecha la mascota (sin posturas, su lugar
    -- queda reservado igual)
    local fin = sl + sw
    if RetailUI_Apagada and RetailUI_Apagada('Barras') then
        for _, nombre in ipairs({ 'MultiCastActionBarFrame', 'PossessBarFrame' }) do
            local f = _G[nombre]
            if f and f:IsShown() then
                fin = math.max(fin, sl + f:GetWidth() * f:GetEffectiveScale() / UIParent:GetEffectiveScale())
            end
        end
    end
    return fin
end

-- ¿Se ve alguna parte del elemento?
function Editor.SeVeRegion(e)
    local hay = false
    for _, nombre in ipairs(e.region or {}) do
        local f = type(nombre) == 'function' and nombre() or _G[nombre]
        if f then hay = true end
        if f and f.IsVisible and f:IsVisible() then return true end
    end
    -- Sin piezas propias se mide el marco entero
    local m = not hay and Marco(e)
    return m and m.IsVisible and m:IsVisible() or false
end

function Editor.Separacion()
    return (db and tonumber(db.grilla)) or 32
end

-- Pone la esquina inferior izquierda del marco en (x, y), en medidas de pantalla
function Editor.PonerMarco(f, x, y)
    if math.abs(x) > 20000 or math.abs(y) > 20000 or x ~= x or y ~= y then return end
    local k = Factor(f)
    aplicando = true
    Real(f, 'ClearAllPoints')
    Real(f, 'SetPoint', 'BOTTOMLEFT', UIParent, 'BOTTOMLEFT', x / k, y / k)
    aplicando = false
end

-- Esquina del marco (no de sus botones)
function Editor.RectMarco(e)
    local f = Marco(e)
    if not f then return end
    local l, b, w, h = Rect(f)
    if not l then l, b, w, h = RectPieza(f) end
    return l, b, w, h
end

-- Dónde termina la barra de posturas (a la derecha). Sin posturas a la vista, su
-- lugar queda reservado con el largo que tendría.
function Editor.FinDePosturas()
    local e = PorClave.stance
    if not e or not Marco(e) then return end
    if Editor.SeVeRegion(e) then
        local l, _, w = RectRegion(e)
        if l then return Editor.FinPostura(l, w) end
    end
    local l = Editor.RectMarco(e)
    if not l then return end
    local _, _, w = RectRegion(e)
    w = math.min(math.max(w or 0, 0), 500)
    return Editor.FinPostura(l, w)
end

function Editor.SobreBarras(e, conf)
    local ml, techo, mw = Editor.TechoBarras()
    if not ml then return end
    local x = ml + (conf.dx or 0)
    if conf.trasPostura and PorClave.stance and Marco(PorClave.stance) then
        local fin = Editor.FinDePosturas()
        if fin then x = fin + Editor.Separacion() + (conf.dx or 0) end
    elseif conf.centro then
        local _, _, w = RectRegion(e)
        x = ml + mw / 2 - (w or 0) / 2 + (conf.dx or 0)
    end
    return x, techo + (conf.dy or 0)
end

-- Vuelve a colocar los elementos pegados a e (y los pegados a esos)
local function AplicarHijos(e)
    if not db then return end
    for _, o in ipairs(ELEMENTOS) do
        if o ~= e then
            local conf = db.marcos[o.clave]
            if conf and conf.pegadoA == e.clave then
                Aplicar(o)
            elseif not conf and o.padre == e.clave then
                AplicarHijos(o) -- lo sigue solo, pero puede tener pegados propios
            end
        end
    end
end

function Aplicar(e)
    local f, conf = Marco(e), db and db.marcos[e.clave]
    if not f or not conf then return end
    if Bloqueado(e) then
        pendientes[e.clave] = true
        return
    end
    CapturarOriginal(e)
    PonerEscala(e, conf.escala)
    if e.clave == 'quests' then AjustarMisiones() end
    if e.chat then AplicarChat(e) end
    if e.estado then AplicarEstado(e) end
    if conf.sobreBarras then
        -- Se coloca el marco mismo, sin medir los botones: ocultos (sin mascota, sin
        -- posturas) dan medidas viejas y la barra terminaba fuera de la pantalla
        local x, y = Editor.SobreBarras(e, conf)
        if x then Editor.PonerMarco(f, x, y) end
    elseif conf.pegadoA then
        local p = PorClave[conf.pegadoA]
        local pl, pb
        if p and Marco(p) then pl, pb = RectRegion(p) end
        if pl then Colocar(e, pl + conf.dx, pb + conf.dy) end
    elseif conf.pegado then
        local padre = Marco(PorClave[e.padre])
        aplicando = true
        Real(f, 'ClearAllPoints')
        Real(f, 'SetPoint', 'BOTTOMLEFT', padre, 'BOTTOMLEFT', conf.dx, conf.dy)
        aplicando = false
    else
        local _, _, w, h = RectRegion(e)
        if w then Colocar(e, DesdeAnclaje(conf.punto, conf.x, conf.y, w, h)) end
    end
    if e.chat then GuardarChatEnJuego(f) end
    AplicarHijos(e)
    -- La mascota va detrás de las posturas: si estas se mueven, ella también
    local m = db.marcos.pet
    if e.clave == 'stance' and m and m.trasPostura and PorClave.pet then Aplicar(PorClave.pet) end
end

local AplicarTodo
function Editor.Recolocar()
    -- Tras cambiar la escala de la interfaz: todo vuelve a su esquina o borde guardado
    if db and AplicarTodo and not InCombatLockdown() then AplicarTodo(); Editor.OrdenarAuras() end
end

function AplicarTodo()
    for _, e in ipairs(ELEMENTOS) do
        if e.chat and not (db and db.marcos[e.clave]) then AplicarChat(e) end
        if e.estado and not (db and db.marcos[e.clave]) then AplicarEstado(e) end
        Aplicar(e)
        if e.botones then Editor.OrdenarBotones(e) end
    end
    if Editor.SinEncimar then Editor.SinEncimar() end
end

-- arrastrado: se acaba de soltar, así que se busca a quién quedó tocando.
-- Si no (cambio de tamaño, ajustes), se mantiene pegado o libre como estaba.
local function Guardar(e, arrastrado)
    local l, b, w, h = RectRegion(e)
    if not l then return end
    local escala = Redondear(EscalaActual(e), 2)
    local anterior = db.marcos[e.clave]
    -- Posturas y mascota soltadas justo encima de las barras: siguen a las barras
    if (e.clave == 'stance' or e.clave == 'pet') and Editor.TechoBarras then
        local ml, techo, mw = Editor.TechoBarras()
        if ml and b >= techo - 6 and b <= techo + 60 and l < ml + mw and l + w > ml then
            local tras = e.clave == 'pet'
            -- Se guarda la esquina del marco, que es lo que se coloca después
            local fl, fb = Editor.RectMarco(e)
            fl, fb = fl or l, fb or b
            local dx = fl - ml
            if tras then dx = fl - ((Editor.FinDePosturas() or ml) + Editor.Separacion()) end
            db.marcos[e.clave] = { sobreBarras = true, trasPostura = tras or nil, dx = Redondear(dx), dy = Redondear(fb - techo), escala = escala }
            AplicarTodo()
            return
        end
    end
    local padre
    if arrastrado or not anterior then
        padre = BuscarPadre(e)
    elseif anterior.pegadoA then
        padre = PorClave[anterior.pegadoA]
    elseif anterior.pegado then
        padre = PorClave[e.padre]
    end
    local pl, pb
    if padre then pl, pb = RectRegion(padre) end
    if pl then
        db.marcos[e.clave] = { pegadoA = padre.clave, dx = Redondear(l - pl), dy = Redondear(b - pb), escala = escala }
    else
        local punto, x, y = Anclaje(l, b, w, h)
        db.marcos[e.clave] = { punto = punto, x = x, y = y, escala = escala }
    end
    -- Mover o escalar un elemento puede afectar a los que dependen de él
    AplicarTodo()
end

-- Lo deja libre donde está
local function Despegar(e)
    local l, b, w, h = RectRegion(e)
    if not l then return end
    local punto, x, y = Anclaje(l, b, w, h)
    db.marcos[e.clave] = { punto = punto, x = x, y = y, escala = Redondear(EscalaActual(e), 2) }
    AplicarTodo()
end

local function RestaurarOriginal(e)
    local f, o = Marco(e), originales[e.clave]
    if not f or Bloqueado(e) then return end
    if o then
        aplicando = true
        for i, nombre in ipairs(e.escala) do
            if _G[nombre] and o.escalas[i] then Real(_G[nombre], 'SetScale', o.escalas[i]) end
        end
        Real(f, 'ClearAllPoints')
        for _, p in ipairs(o.puntos) do Real(f, 'SetPoint', unpack(p)) end
        aplicando = false
        Seguidores(e)
        if e.auras then Editor.OrdenarAuras() end
    end
    -- RetailUI vuelve a poner los suyos en su sitio
    if UF and DF:GetModuleEnabled('Unitframe') then
        if e.grupo == 'unidades' then UF.ApplySettings() end
        if e.grupo == 'tot' then UF.ChangeToT() end
        if e.grupo == 'tof' then UF.ChangeFocusToT() end
    end
end

-- RetailUI y el juego vuelven a colocar varios de estos marcos (al entrar
-- al mundo, al aparecer la barra de experiencia, al actualizar las misiones...).
-- Cada vez que pasa, el elemento vuelve a donde lo dejó el jugador.
local enganchados = {}

-- Volver a colocar todo un momento después (un solo pedido aunque lleguen varios)
local Reaplicar
do
    local reaplicar = CreateFrame('Frame')
    reaplicar:Hide()
    reaplicar:SetScript('OnUpdate', function(self, dt)
        self.falta = (self.falta or 0) - dt
        if self.falta > 0 then return end
        self:Hide()
        if db and not InCombatLockdown() and not aplicando then
            AplicarTodo()
            -- Una sola vez (o tras restablecer todo): lo que estaba pegado queda libre
            if db.todoLibre ~= 1 and not activo then
                Editor.Liberar()
                db.todoLibre = 1
            end
        end
    end)
    function Reaplicar(segundos)
        local falta = segundos or 0.05
        if not reaplicar:IsShown() or (reaplicar.falta or 0) < falta then reaplicar.falta = falta end
        reaplicar:Show()
    end
end
Editor.Reaplicar = Reaplicar

-- Los marcos de unidad de RetailUI rehacen su dibujo (retrato, barras) al entrar al
-- mundo y al cambiar de objetivo o foco: el cuadro se mide con ese dibujo, así que
-- cuando cambia, todo se vuelve a colocar (si no, cada /reload quedaba corrido)
Editor.DIBUJO_UNIDADES = { 'ChangePlayerframe', 'ChangeTargetFrame', 'ChangeToT', 'ChangeFocusFrame',
    'ChangeFocusToT', 'ReApplyTargetFrame', 'ReApplyToT', 'ReApplyFocusFrame', 'ApplySettings' }

local function Enganchar()
    if UF and not enganchados.unidades then
        enganchados.unidades = true
        for _, nombre in ipairs(Editor.DIBUJO_UNIDADES) do
            if type(UF[nombre]) == 'function' then hooksecurefunc(UF, nombre, function() Reaplicar() end) end
        end
    end
    for _, e in ipairs(ELEMENTOS) do
        local vigilar = { { e.marco, 'SetPoint' }, { e.marco, 'SetScale' } }
        for _, n in ipairs(e.escala) do vigilar[#vigilar + 1] = { n, 'SetScale' } end
        for _, v in ipairs(vigilar) do
            local f, id = _G[v[1]], v[1] .. v[2]
            if f and not enganchados[id] then
                enganchados[id] = true
                hooksecurefunc(f, v[2], function()
                    if aplicando or not db then return end
                    if db.marcos[e.clave] then Aplicar(e) else AplicarHijos(e) end
                end)
            end
        end
    end
    -- Si RetailUI recoloca a un seguidor, vuelve encima de su elemento
    for _, e in ipairs(ELEMENTOS) do
        for _, nombre in ipairs(e.seguidores or {}) do
            local o = _G[nombre]
            if o and not enganchados[nombre .. 'SetPoint'] then
                enganchados[nombre .. 'SetPoint'] = true
                hooksecurefunc(o, 'SetPoint', function()
                    if not aplicando and db and db.marcos[e.clave] then Seguidores(e) end
                end)
            end
        end
    end
    -- El juego y RetailUI vuelven a dar tamaño a las ventanas de chat
    for _, e in ipairs(ELEMENTOS) do
        local f = e.chat and _G[e.marco]
        if f then
            for _, metodo in ipairs({ 'SetWidth', 'SetHeight', 'SetSize' }) do
                local id = e.marco .. metodo
                if f[metodo] and not enganchados[id] then
                    enganchados[id] = true
                    hooksecurefunc(f, metodo, function()
                        if not aplicando and db and db.chats[e.clave] then AplicarChat(e) end
                    end)
                end
            end
        end
    end
    for _, e in ipairs(ELEMENTOS) do
        if e.estado then
            local barras, texto = PartesEstado(e)
            for _, b in ipairs(barras) do
                for _, metodo in ipairs({ 'SetWidth', 'SetHeight', 'SetSize' }) do
                    local id = (b and b:GetName() or '?') .. metodo
                    if b and b[metodo] and not enganchados[id] then
                        enganchados[id] = true
                        hooksecurefunc(b, metodo, function()
                            if not aplicando and db and db.estado[e.clave] then AplicarEstado(e) end
                        end)
                    end
                end
            end
            if texto and not enganchados[e.clave .. 'texto'] then
                enganchados[e.clave .. 'texto'] = true
                hooksecurefunc(texto, 'Hide', function(t)
                    local c = db and db.estado[e.clave]
                    if c and c.texto == 'siempre' then t:Show() end
                end)
            end
        end
    end
    -- Las líneas nuevas de misiones toman el tipo de letra elegido
    if WatchFrame_Update and not enganchados.WatchFrame_Update then
        enganchados.WatchFrame_Update = true
        hooksecurefunc('WatchFrame_Update', function()
            if db and db.misiones.fuente then FuenteMisiones() end
        end)
    end
    -- Al plegar las misiones el juego achica el marco y la flecha se va a otro
    -- lado: se le deja el ancho de siempre (solo se ocultan las líneas)
    if WatchFrame_Collapse and not enganchados.WatchFrame_Collapse then
        enganchados.WatchFrame_Collapse = true
        hooksecurefunc('WatchFrame_Collapse', function(self)
            self = self or WatchFrame
            self:SetWidth(WATCHFRAME_EXPANDEDWIDTH)
        end)
    end
    -- El juego vuelve a dar alto y ancho al marco de misiones
    for _, metodo in ipairs({ 'SetWidth', 'SetHeight' }) do
        if WatchFrame and not enganchados['WatchFrame' .. metodo] then
            enganchados['WatchFrame' .. metodo] = true
            hooksecurefunc(WatchFrame, metodo, function()
                if not aplicando then AjustarMisiones() end
            end)
        end
    end
end

-----------------------------------
-- Beneficios y perjuicios
-- Cada grupo tiene un contenedor que se mueve en el modo edición; los iconos
-- se ordenan dentro según los ajustes (iconos por fila, filas, tamaño...).

local TAM_BASE = 30   -- tamaño original de los iconos del juego
local TEXTO_TIEMPO = 14 -- espacio para el tiempo que se ve debajo de cada icono

local contenedores = {
    buffs = CreateFrame('Frame', 'DFBeneficios', UIParent),
    debuffs = CreateFrame('Frame', 'DFPerjuicios', UIParent),
}
DFBeneficios:SetPoint('TOPRIGHT', Minimap, 'TOPLEFT', -60, 24)
DFPerjuicios:SetPoint('TOPRIGHT', DFBeneficios, 'BOTTOMRIGHT', 0, -6)

local function AjustesAuras(tipo)
    return db and db.auras[tipo] or AURAS_PRED[tipo]
end

local function AjustarContenedor(tipo)
    local a, f = AjustesAuras(tipo), contenedores[tipo]
    f:SetWidth(a.porFila * a.tamano + (a.porFila - 1) * a.espacio)
    f:SetHeight(a.filas * a.tamano + (a.filas - 1) * (a.espacio + TEXTO_TIEMPO) + TEXTO_TIEMPO)
end

-- Pone el icono número i (desde 0) en su casilla del contenedor
-- Con el fondo de la barra del juego oculto: la experiencia y la reputación toman el
-- ancho de los botones de la barra principal y se apilan justo encima (después se
-- pueden mover y cambiar como siempre)
function Editor.EstadoSobreBarra()
    local barra = PorClave.mainbar
    if not db or not barra or not Marco(barra) then return end
    local l, b, w, h = RectRegion(barra)
    if not l then return end
    local y = b + h + 3
    for _, clave in ipairs({ 'xp', 'rep' }) do
        local e = PorClave[clave]
        if e and Marco(e) then
            db.estado[clave] = db.estado[clave] or {}
            db.estado[clave].ancho = Redondear(w)
            AplicarEstado(e)
            Colocar(e, l, y)
            Guardar(e)
            local _, _, _, alto = RectRegion(e)
            -- En el nivel máximo la experiencia se oculta para siempre: la reputación
            -- ocupa su mismo lugar, justo encima de los botones
            local maximo = (UnitLevel and UnitLevel('player') or 0) >= (MAX_PLAYER_LEVEL or 80)
            if clave == 'xp' and Marco(e):IsShown() and not maximo then y = y + (alto or 0) + 3 end
        end
    end
end

local function ColocarAura(boton, tipo, i)
    local a, f = AjustesAuras(tipo), contenedores[tipo]
    local escala = a.tamano / TAM_BASE
    boton:SetScale(escala * f:GetEffectiveScale() / boton:GetParent():GetEffectiveScale())
    local x = (i % a.porFila) * (a.tamano + a.espacio) / escala
    local y = math.floor(i / a.porFila) * (a.tamano + a.espacio + TEXTO_TIEMPO) / escala
    local vertical = a.arriba and 'BOTTOM' or 'TOP'
    local horizontal = a.derecha and 'LEFT' or 'RIGHT'
    boton:ClearAllPoints()
    boton:SetPoint(vertical .. horizontal, f, vertical .. horizontal,
        a.derecha and x or -x, a.arriba and (y + TEXTO_TIEMPO / escala) or -y)
end

-- Con la flecha plegada quedan solo los beneficios cortos (como en Retail):
-- se ocultan los permanentes y los de más de un minuto
local CORTO = 60
local function Largo(b)
    if not UnitBuff then return false end
    local _, _, _, _, _, duracion, fin = UnitBuff('player', b:GetID())
    return not duracion or duracion == 0 or not fin or (fin - GetTime()) > CORTO
end

local function Plegado()
    return CollapseAndExpandButton and CollapseAndExpandButton.collapse
end

local function OrdenarBeneficios()
    local a = AjustesAuras('buffs')
    local plegado = Plegado()
    local maximo, i = a.porFila * a.filas, 0
    -- Primero el icono de los consolidados, luego los encantamientos de arma y luego el resto
    if ConsolidatedBuffs and ConsolidatedBuffs:IsShown() then
        ColocarAura(ConsolidatedBuffs, 'buffs', i)
        i = i + 1
    end
    if TemporaryEnchantFrame and TemporaryEnchantFrame:IsShown() then
        for n = 1, 3 do
            local b = _G['TempEnchant' .. n]
            if b and b:IsShown() then
                ColocarAura(b, 'buffs', i)
                i = i + 1
            end
        end
    end
    for n = 1, BUFF_ACTUAL_DISPLAY or 0 do
        local b = _G['BuffButton' .. n]
        -- Los consolidados van dentro de su propio recuadro: el juego los coloca
        if b and not b.consolidated and b:GetParent() ~= ConsolidatedBuffsContainer then
            if plegado and Largo(b) then
                b:Hide()
            elseif i < maximo then
                if plegado then b:Show() end
                ColocarAura(b, 'buffs', i)
            else
                b:Hide()
            end
            i = i + 1
        end
    end
    -- La flecha para ocultar los beneficios va al costado del primer icono
    local flecha = CollapseAndExpandButton
    if flecha then
        local f = contenedores.buffs
        local k = f:GetEffectiveScale() / flecha:GetEffectiveScale()
        local alto = (a.arriba and -(f:GetHeight() - a.tamano / 2) or -(a.tamano / 2)) * k
        flecha:ClearAllPoints()
        if a.derecha then
            flecha:SetPoint('RIGHT', f, 'TOPLEFT', -3 * k, alto)
        else
            flecha:SetPoint('LEFT', f, 'TOPRIGHT', 3 * k, alto)
        end
    end
end

local function OrdenarPerjuicio(nombre, indice)
    if nombre ~= 'DebuffButton' then return end
    local b = _G[nombre .. indice]
    if not b then return end
    -- Van en su propio contenedor: así la flecha que oculta los beneficios ya no los oculta
    if b:GetParent() ~= contenedores.debuffs then b:SetParent(contenedores.debuffs) end
    local a = AjustesAuras('debuffs')
    if indice > a.porFila * a.filas then
        b:Hide()
    else
        ColocarAura(b, 'debuffs', indice - 1)
    end
end

function Editor.OrdenarAuras()
    AjustarContenedor('buffs')
    AjustarContenedor('debuffs')
    OrdenarBeneficios()
    for n = 1, DEBUFF_MAX_DISPLAY or 16 do
        if _G['DebuffButton' .. n] then OrdenarPerjuicio('DebuffButton', n) end
    end
end

-- Al cambiar un ajuste se vuelven a mostrar los iconos que quedaron fuera
local function ActualizarAuras()
    Editor.OrdenarAuras()
    for _, e in ipairs(ELEMENTOS) do
        if e.auras then Aplicar(e) end
    end
    if BuffFrame_Update then BuffFrame_Update() end
end

hooksecurefunc('BuffFrame_UpdateAllBuffAnchors', OrdenarBeneficios)
hooksecurefunc('DebuffButton_UpdateAnchors', OrdenarPerjuicio)
if ConsolidatedBuffs then
    ConsolidatedBuffs:HookScript('OnShow', OrdenarBeneficios)
    ConsolidatedBuffs:HookScript('OnHide', OrdenarBeneficios)
end
AjustarContenedor('buffs')
AjustarContenedor('debuffs')

-- La flecha recuerda si dejaste los beneficios ocultos
local flechaLista = false
local function PrepararFlecha()
    local flecha = CollapseAndExpandButton
    if not flecha or flechaLista or not db then return end
    flechaLista = true
    -- Por encima de todo, para que el clic llegue siempre a la flecha
    flecha:SetFrameStrata('HIGH')
    flecha:SetFrameLevel(50)
    flecha:SetHitRectInsets(-4, -4, -4, -4)
    flecha:Enable()

    -- La flecha original ocultaba todo el marco de beneficios. Ahora el plegado
    -- es solo nuestro: el marco nunca se oculta, y plegada deja solo los cortos.
    -- Para el dibujo se invierte la flecha (izquierda / derecha)
    local texturas = { flecha:GetNormalTexture(), flecha:GetPushedTexture(), flecha:GetHighlightTexture() }
    local coords = {}
    for i, t in ipairs(texturas) do coords[i] = t and { t:GetTexCoord() } end
    local function Dibujar()
        for i, t in ipairs(texturas) do
            local c = coords[i]
            if t and c and #c == 8 then
                if flecha.collapse then
                    t:SetTexCoord(c[5], c[6], c[7], c[8], c[1], c[2], c[3], c[4])
                else
                    t:SetTexCoord(unpack(c))
                end
            end
        end
    end

    local function Aplicar()
        local plegado = flecha.collapse
        BuffFrame:Show()
        for _, f in ipairs({ TemporaryEnchantFrame, ConsolidatedBuffs }) do
            if f then
                -- Al desplegar, cada uno vuelve como estaba (los consolidados solo si había)
                if plegado then
                    if f:IsShown() then f.dfVisible = true; f:Hide() end
                elseif f.dfVisible then
                    f.dfVisible = nil
                    f:Show()
                end
            end
        end
        Dibujar()
        -- El juego vuelve a mostrar todos los iconos y después se ordenan
        if BuffFrame_Update then BuffFrame_Update() end
        OrdenarBeneficios()
    end
    Editor.AplicarFlecha = Aplicar

    for _, f in ipairs({ TemporaryEnchantFrame, ConsolidatedBuffs }) do
        if f then f:HookScript('OnShow', function(self) if flecha.collapse then self.dfVisible = true; self:Hide() end end) end
    end
    -- Nada puede dejar oculto el marco de beneficios ni la flecha
    BuffFrame:HookScript('OnHide', function(self) self:Show() end)
    hooksecurefunc(flecha, 'Hide', function(self)
        if (BUFF_ACTUAL_DISPLAY or 0) > 0 or (BuffFrame.numEnchants or 0) > 0 then self:Show() end
    end)
    flecha:SetScript('OnClick', function(self)
        self.collapse = not self.collapse
        db.auras.colapsado = self.collapse and true or false
        Aplicar()
    end)
    -- Cada segundo, por si un beneficio largo bajó del minuto
    local reloj, espera = CreateFrame('Frame', 'DFRelojBeneficios'), 0
    reloj:SetScript('OnUpdate', function(_, dt)
        espera = espera + dt
        if espera < 1 then return end
        espera = 0
        if flecha.collapse then OrdenarBeneficios() end
    end)
    flecha.collapse = db.auras.colapsado and true or false
    Aplicar()
end

-----------------------------------
-- Barras de acción: botones por fila, separación, mostrar al pasar el mouse,
-- activar las barras extra y el estilo de las gárgolas

local botonesOriginales = {}

-- orientacion: 'h' (filas) o 'v' (columnas); lineas: cuántas filas o columnas
local function AjustesBarra(e)
    local b = db and db.barras[e.clave]
    return {
        orientacion = b and b.orientacion or (e.vertical and 'v' or 'h'),
        lineas = b and b.lineas or 1,
        espacio = b and b.espacio or (e.vertical and 6 or 7),
        raton = b and b.raton or false,
    }, b
end

local function RestaurarBotones(e)
    if Bloqueado(e) then return end
    aplicando = true
    for _, nombre in ipairs(e.region) do
        local puntos, b = botonesOriginales[nombre], _G[nombre]
        if puntos and b then
            Real(b, 'ClearAllPoints')
            for _, p in ipairs(puntos) do Real(b, 'SetPoint', unpack(p)) end
            botonesOriginales[nombre] = nil
        end
    end
    aplicando = false
end

function Editor.OrdenarBotones(e)
    local a, propio = AjustesBarra(e)
    if not propio or (not propio.orientacion and not propio.lineas and not propio.espacio) then return end
    if Bloqueado(e) then
        pendientes[e.clave] = true
        return
    end
    local primero = _G[e.region[1]]
    if not primero then return end
    local ancho, alto = primero:GetWidth(), primero:GetHeight()
    local total = #e.region
    local lineas = math.max(1, math.min(total, a.lineas))
    local porLinea = math.ceil(total / lineas)
    aplicando = true
    for i = 2, total do
        local b = _G[e.region[i]]
        if b then
            if not botonesOriginales[e.region[i]] then
                local puntos = {}
                for n = 1, b:GetNumPoints() do puntos[n] = { b:GetPoint(n) } end
                botonesOriginales[e.region[i]] = puntos
            end
            local pos = i - 1
            Real(b, 'ClearAllPoints')
            if a.orientacion == 'v' then
                -- En columnas: de arriba hacia abajo y las columnas hacia la derecha
                local fila, columna = pos % porLinea, math.floor(pos / porLinea)
                Real(b, 'SetPoint', 'TOPLEFT', primero, 'TOPLEFT',
                    columna * (ancho + a.espacio), -fila * (alto + a.espacio))
            else
                -- En filas: las barras de abajo suman filas hacia arriba; las laterales, hacia abajo
                local columna, fila = pos % porLinea, math.floor(pos / porLinea)
                local lado = e.vertical and 'TOP' or 'BOTTOM'
                local y = fila * (alto + a.espacio)
                Real(b, 'SetPoint', lado .. 'LEFT', primero, lado .. 'LEFT',
                    columna * (ancho + a.espacio), e.vertical and -y or y)
            end
        end
    end
    aplicando = false
end

-- Barras extra del juego (las mismas casillas de Interfaz > Barras de acción)
local function BarraActiva(n)
    return _G['SHOW_MULTI_ACTIONBAR_' .. n] and true or false
end

local function ActualizarBarrasBlizzard()
    if InterfaceOptions_UpdateMultiActionBars then
        InterfaceOptions_UpdateMultiActionBars()
    else
        SetActionBarToggles(BarraActiva(1), BarraActiva(2), BarraActiva(3), BarraActiva(4), ALWAYS_SHOW_MULTIBARS and true or false)
        MultiActionBar_Update()
    end
end

local function ActivarBarra(n, activa)
    _G['SHOW_MULTI_ACTIONBAR_' .. n] = activa and '1' or nil
    -- La lateral izquierda solo existe si está la derecha
    if n == 4 and activa then SHOW_MULTI_ACTIONBAR_3 = '1' end
    if n == 3 and not activa then SHOW_MULTI_ACTIONBAR_4 = nil end
    ActualizarBarrasBlizzard()
end

local function EstadoBarrasBlizzard()
    return { BarraActiva(1), BarraActiva(2), BarraActiva(3), BarraActiva(4), ALWAYS_SHOW_MULTIBARS and true or false }
end

local function PonerBarrasBlizzard(estado)
    for n = 1, 4 do _G['SHOW_MULTI_ACTIONBAR_' .. n] = estado[n] and '1' or nil end
    ALWAYS_SHOW_MULTIBARS = estado[5] and '1' or nil
    ActualizarBarrasBlizzard()
end

-- Gárgolas a los lados de la barra principal (igual que el ajuste de RetailUI)
local GARGOLAS = { 'new', 'old', 'flying', 'none' }
local NOMBRE_GARGOLAS = { new = 'Nuevas', old = 'Clásicas', flying = 'Voladoras', none = 'Ocultas' }

local function EstiloGargolas()
    return db and db.gargolas or (addon and addon.config and addon.config.style.gryphons) or 'new'
end

-- Barra principal del juego (barras de Retail apagadas): 'none' oculta su fondo (piedra
-- y bordes) para poder mover las barras cada una por su lado. Las gárgolas se quedan,
-- pegadas a los lados de los botones de la barra principal.
-- Se usa la transparencia: el juego vuelve a mostrar algunas piezas, pero no les toca el alfa.
function Editor.FondoJuego(oculto)
    local piezas = { 'BonusActionBarTexture0', 'BonusActionBarTexture1' }
    for i = 0, 3 do
        piezas[#piezas + 1] = 'MainMenuBarTexture' .. i
        piezas[#piezas + 1] = 'MainMenuXPBarTexture' .. i
        piezas[#piezas + 1] = 'MainMenuMaxLevelBar' .. i
    end
    for _, nombre in ipairs(piezas) do
        local t = _G[nombre]
        if t and t.SetAlpha then t:SetAlpha(oculto and 0 or 1) end
    end
    local izq, der = MainMenuBarLeftEndCap, MainMenuBarRightEndCap
    local arte, primero, ultimo = MainMenuBarArtFrame, ActionButton1, ActionButton12
    if not (izq and der) then return end
    izq:SetAlpha(1)
    der:SetAlpha(1)
    izq:ClearAllPoints()
    der:ClearAllPoints()
    if oculto and primero and ultimo then
        -- Junto al primer y al último botón (como quedan sobre el fondo del juego)
        izq:SetPoint('BOTTOM', primero, 'BOTTOMLEFT', -40, -4)
        der:SetPoint('BOTTOM', ultimo, 'BOTTOMRIGHT', 40, -4)
    elseif arte then
        -- Su lugar de siempre en la barra del juego
        izq:SetPoint('BOTTOM', arte, 'BOTTOMLEFT', -32, 0)
        der:SetPoint('BOTTOM', arte, 'BOTTOMRIGHT', 32, 0)
    end
end

local function PonerGargolas()
    local izq, der = MainMenuBarLeftEndCap, MainMenuBarRightEndCap
    if RetailUI_Apagada and RetailUI_Apagada('Barras') then Editor.FondoJuego(EstiloGargolas() == 'none') return end
    if not izq or not izq.set_atlas then return end
    local estilo = EstiloGargolas()
    local function Poner(xI, xD, y, atlasI, atlasD)
        izq:ClearAllPoints()
        izq:SetPoint('BOTTOMLEFT', izq:GetParent(), 'BOTTOMLEFT', xI, y)
        der:ClearAllPoints()
        der:SetPoint('BOTTOMRIGHT', der:GetParent(), 'BOTTOMRIGHT', xD, y)
        izq:set_atlas(atlasI, true)
        der:set_atlas(atlasD, true)
        izq:Show()
        der:Show()
    end
    if estilo == 'old' then
        Poner(-85, 84, -22, 'ui-hud-actionbar-gryphon-left', 'ui-hud-actionbar-gryphon-right')
    elseif estilo == 'flying' then
        Poner(-80, 80, -21, 'ui-hud-actionbar-gryphon-flying-left', 'ui-hud-actionbar-gryphon-flying-right')
    elseif estilo == 'none' then
        izq:Hide()
        der:Hide()
    elseif UnitFactionGroup('player') == 'Alliance' then
        Poner(-95, 95, -23, 'ui-hud-actionbar-gryphon-thick-left', 'ui-hud-actionbar-gryphon-thick-right')
    else
        Poner(-95, 95, -23, 'ui-hud-actionbar-wyvern-thick-left', 'ui-hud-actionbar-wyvern-thick-right')
    end
end

-----------------------------------
-- Evitar que los elementos queden uno encima de otro

-- Si el elemento quedó encima de otro, lo corre al lugar libre más cercano
-- (no cuenta los que van pegados entre sí, como el objetivo y su objetivo).
-- Con Mayús apretada al soltar, se deja encima a propósito.
-- "Sin encimar" vale solo para las barras (de acción, posturas y mascota): entre ellas
-- no se tapan. Todo lo demás se puede poner encima de lo que sea.
function Editor.EsBarra(e)
    return e.botones or e.clave == 'pet' or e.clave == 'stance'
end

local function Separar(e)
    if not Editor.EsBarra(e) then return end
    local l, b, w, h = RectRegion(e)
    if not l then return end
    local otros = {}
    for _, o in ipairs(ELEMENTOS) do
        if o ~= e and Editor.EsBarra(o) and o.padre ~= e.clave and e.padre ~= o.clave and Disponible(o)
            and not EsDescendiente(o, e) and not EsDescendiente(e, o) then
            local ol, ob, ow, oh = RectRegion(o)
            if ol then otros[#otros + 1] = { ol, ob, ow, oh } end
        end
    end
    local function Libre(x, y)
        local r = { x, y, w, h }
        for _, o in ipairs(otros) do
            if Encima(r, o) then return false end
        end
        return true
    end
    if Libre(l, b) then return end
    local W, H = UIParent:GetWidth(), UIParent:GetHeight()
    local xs, ys = { l }, { b }
    for _, o in ipairs(otros) do
        xs[#xs + 1], xs[#xs + 2] = o[1] - w, o[1] + o[3]
        ys[#ys + 1], ys[#ys + 2] = o[2] - h, o[2] + o[4]
    end
    local mejor, mx, my
    for _, x in ipairs(xs) do
        if x >= 0 and x + w <= W then
            for _, y in ipairs(ys) do
                if y >= 0 and y + h <= H then
                    local d = (x - l) ^ 2 + (y - b) ^ 2
                    if (not mejor or d < mejor) and Libre(x, y) then mejor, mx, my = d, x, y end
                end
            end
        end
    end
    if mejor then Colocar(e, Redondear(mx), Redondear(my)) end
end

-----------------------------------
-- Pantalla de edición

local fondo, guias, barra, controlador
local info, textoGrilla, casillaIman, casillaGrilla
local coordenadas, cajaX, cajaY, cajaTam, cajaGrilla
local panelMisiones, copiaMisiones, panelGeneral, panelChat, copiaChats
local panelEstado, copiaEstado, panelUnidad, copiaTextos
local panelGrupos, copiaGrupos
local panelAuras, copiaAuras, panelBarras, copiaBarras, copiaBlizzard, copiaGargolas, casillaEncimar
local seleccionado, arrastre, redimension
local lineas, etiquetas = {}, {}

local function Cursor()
    local x, y = GetCursorPosition()
    local s = UIParent:GetEffectiveScale()
    return x / s, y / s
end

-- Tamaño de un píxel real de la pantalla, para dibujar líneas nítidas
local function Pixel()
    local resolucion = GetCVar and GetCVar('gxResolution')
    local alto = resolucion and tonumber(resolucion:match('%d+x(%d+)'))
    if not alto or alto == 0 then return 1 end
    return 768 / alto / UIParent:GetEffectiveScale()
end

local function Borde(f, grosor)
    local bordes = {}
    for i, lado in ipairs({ 'TOP', 'BOTTOM', 'LEFT', 'RIGHT' }) do
        local t = f:CreateTexture(nil, 'BORDER')
        if lado == 'TOP' or lado == 'BOTTOM' then
            t:SetPoint(lado .. 'LEFT', f, lado .. 'LEFT')
            t:SetPoint(lado .. 'RIGHT', f, lado .. 'RIGHT')
            t:SetHeight(grosor)
        else
            t:SetPoint('TOP' .. lado, f, 'TOP' .. lado)
            t:SetPoint('BOTTOM' .. lado, f, 'BOTTOM' .. lado)
            t:SetWidth(grosor)
        end
        bordes[i] = t
    end
    function f:ColorBorde(r, g, b, a)
        for _, t in ipairs(bordes) do t:SetTexture(r, g, b, a) end
    end
end

local function DibujarGrilla()
    for _, t in ipairs(lineas) do t:Hide() end
    for _, t in ipairs(etiquetas) do t:Hide() end
    if not db.verGrilla then return end

    local W, H, g = UIParent:GetWidth(), UIParent:GetHeight(), db.grilla
    local p = Pixel()
    local usadasL, usadasE = 0, 0

    -- Cada línea cae justo sobre un píxel y mide un píxel: así todas se ven iguales
    local function AlPixel(v) return Redondear(v / p) * p end

    local function Linea(i)
        usadasL = usadasL + 1
        local t = lineas[usadasL] or fondo:CreateTexture(nil, 'ARTWORK')
        lineas[usadasL] = t
        t:ClearAllPoints()
        if i == 0 then
            t:SetTexture(1, 0.2, 0.2, 0.8)       -- centro de la pantalla
        elseif i % 4 == 0 then
            t:SetTexture(1, 1, 1, 0.3)
        else
            t:SetTexture(1, 1, 1, 0.13)
        end
        t:Show()
        return t
    end

    -- La regla marca la distancia al centro, cada dos celdas
    local function Etiqueta(i)
        if i % 2 ~= 0 then return end
        usadasE = usadasE + 1
        local t = etiquetas[usadasE] or fondo:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
        etiquetas[usadasE] = t
        t:ClearAllPoints()
        t:SetText(i * g)
        t:Show()
        return t
    end

    local n = math.ceil(W / 2 / g)
    for i = -n, n do
        local x = AlPixel(W / 2 + i * g)
        if x >= 0 and x <= W then
            local t = Linea(i)
            t:SetPoint('TOPLEFT', fondo, 'TOPLEFT', x, 0)
            t:SetPoint('BOTTOMRIGHT', fondo, 'BOTTOMLEFT', x + p, 0)
            local e = Etiqueta(i)
            if e then e:SetPoint('BOTTOM', fondo, 'BOTTOMLEFT', x, 4) end
        end
    end
    n = math.ceil(H / 2 / g)
    for i = -n, n do
        local y = AlPixel(H / 2 + i * g)
        if y >= 0 and y <= H then
            local t = Linea(i)
            t:SetPoint('BOTTOMLEFT', fondo, 'BOTTOMLEFT', 0, y)
            t:SetPoint('TOPRIGHT', fondo, 'BOTTOMRIGHT', 0, y + p)
            local e = Etiqueta(i)
            if e then e:SetPoint('LEFT', fondo, 'BOTTOMLEFT', 4, y) end
        end
    end
end

local function MostrarGuias(x, y)
    local p = Pixel()
    if x then
        guias.v:ClearAllPoints()
        guias.v:SetPoint('TOPLEFT', UIParent, 'TOPLEFT', x, 0)
        guias.v:SetPoint('BOTTOMRIGHT', UIParent, 'BOTTOMLEFT', x + p, 0)
        guias.v:Show()
    else
        guias.v:Hide()
    end
    if y then
        guias.h:ClearAllPoints()
        guias.h:SetPoint('BOTTOMLEFT', UIParent, 'BOTTOMLEFT', 0, y)
        guias.h:SetPoint('TOPRIGHT', UIParent, 'BOTTOMRIGHT', 0, y + p)
        guias.h:Show()
    else
        guias.h:Hide()
    end
end

local function PintarMover(e)
    local m = e.mover
    if not m then return end
    -- Naranja: pegado a su marco. Azul: libre.
    if EstaPegado(e) then
        m.fondo:SetTexture(1, 0.5, 0, m.encima and 0.45 or 0.3)
    else
        m.fondo:SetTexture(0.1, 0.45, 0.9, m.encima and 0.45 or 0.3)
    end
    if e == seleccionado then
        m:ColorBorde(1, 0.82, 0, 1)
    elseif EstaPegado(e) then
        m:ColorBorde(1, 0.6, 0.1, 0.9)
    else
        m:ColorBorde(0.3, 0.65, 1, 0.9)
    end
end

local function ActualizarTextos()
    for _, e in ipairs(ELEMENTOS) do
        if e.mover then
            local apagada = e.barra and not BarraActiva(e.barra)
            if e.grupos and DF.Grupos and DF.Grupos.Ajustes(e.grupos) then
                apagada = not DF.Grupos.Ajustes(e.grupos).activado
            end
            local medida = Redondear(EscalaActual(e) * 100) .. '%'
            if e.grupos then
                local f = Marco(e)
                medida = Redondear(f:GetWidth()) .. ' x ' .. Redondear(f:GetHeight())
            end
            e.mover.nombre:SetText(e.nombre .. '  |cffffffff' .. medida .. '|r'
                .. (apagada and '  |cff999999(desactivada)|r' or ''))
            e.mover:SetAlpha(apagada and 0.5 or 1)
            e.mover.cartel:SetWidth(e.mover.nombre:GetStringWidth() + 8)
            e.mover.grande:SetText(e.nombre)
            e.mover.porc:SetText(medida .. (apagada and ' (desactivada)' or ''))
            e.mover.lugar = nil
            PintarMover(e)
        end
    end
    for _, p in ipairs({ panelAuras, panelBarras, panelMisiones, panelChat, panelEstado, panelUnidad, panelGeneral, panelGrupos }) do
        if p and p:IsShown() and p.RefrescarAcciones then p:RefrescarAcciones() end
    end
    if not seleccionado then
        info:SetText('Haz clic en un elemento para seleccionarlo.')
        coordenadas:Hide()
        return
    end
    local l, b, w, h = RectRegion(seleccionado)
    if not l then
        coordenadas:Hide()
        return
    end
    -- Igual que la regla: distancia del centro del elemento al centro de la pantalla
    local x = Redondear(l + w / 2 - UIParent:GetWidth() / 2)
    local y = Redondear(b + h / 2 - UIParent:GetHeight() / 2)
    local estado = ''
    local padre = PadreDe(seleccionado)
    if padre and PorClave[padre] then
        estado = '   |cffff9900pegado a ' .. PorClave[padre].nombre .. '|r'
    else
        estado = '   |cff66aafflibre|r'
    end
    info:SetText(string.format('|cffffd100%s|r%s', seleccionado.nombre, estado))
    cajaX:Poner(x)
    cajaY:Poner(y)
    cajaTam:Poner(Redondear(EscalaActual(seleccionado) * 100))
    coordenadas:Show()
end

local function Cruzan(l1, b1, w1, h1, r)
    return l1 < r[1] + r[3] and r[1] < l1 + w1 and b1 < r[2] + r[4] and r[2] < b1 + h1
end

-- Dónde va el nombre: grande en el centro si cabe; si no, chico arriba a la
-- izquierda; y si ni así cabe, fuera del recuadro: arriba, o abajo si arriba
-- hay otro elemento
local function UbicarNombre(e, visibles)
    local m = e.mover
    local l, b, w, h = m.rect[1], m.rect[2], m.rect[3], m.rect[4]
    local anchoGrande = m.grande:GetStringWidth() + m.porc:GetStringWidth() + 5
    local anchoChico = m.nombre:GetStringWidth() + 8
    local lugar
    if w >= anchoGrande + 20 and h >= 26 then
        lugar = 'centro'
    elseif w >= anchoChico + 4 and h >= 20 then
        lugar = 'dentro'
    else
        local arriba = b + h + 17 <= UIParent:GetHeight()
        if arriba then
            for _, o in ipairs(visibles) do
                if o ~= m and Cruzan(l, b + h + 1, anchoChico, 15, o.rect) then
                    arriba = false
                    break
                end
            end
        end
        lugar = arriba and 'arriba' or 'abajo'
    end
    if m.lugar == lugar then return end
    m.lugar = lugar
    local c = m.cartel
    c:ClearAllPoints()
    if lugar == 'centro' then
        c:Hide()
        m.grande:ClearAllPoints()
        m.grande:SetPoint('CENTER', m, 'CENTER', -(m.porc:GetStringWidth() + 5) / 2, 0)
        m.grande:Show()
        m.porc:Show()
        return
    end
    m.grande:Hide()
    m.porc:Hide()
    c:Show()
    if lugar == 'dentro' then
        c:SetPoint('TOPLEFT', m, 'TOPLEFT', 2, -2)
    elseif lugar == 'arriba' then
        c:SetPoint('BOTTOMLEFT', m, 'TOPLEFT', 0, 1)
    else
        c:SetPoint('TOPLEFT', m, 'BOTTOMLEFT', 0, -1)
    end
end

-- Los recuadros siguen a los elementos mientras el editor está abierto
local function Sincronizar()
    local visibles = {}
    for _, e in ipairs(ELEMENTOS) do
        local m = e.mover
        if m then
            local l, b, w, h
            if Disponible(e) then l, b, w, h = RectRegion(e) end
            if l then
                w = math.max(w, e.minimo and e.minimo[1] or 24)
                h = math.max(h, e.minimo and e.minimo[2] or 24)
                m:ClearAllPoints()
                m:SetPoint('BOTTOMLEFT', UIParent, 'BOTTOMLEFT', l, b)
                m:SetWidth(w)
                m:SetHeight(h)
                m:Show()
                m.rect = { l, b, w, h }
                visibles[#visibles + 1] = m
            else
                m:Hide()
                m.rect = nil
            end
        end
    end
    for _, e in ipairs(ELEMENTOS) do
        if e.mover and e.mover.rect then UbicarNombre(e, visibles) end
    end
end

-- Marcos de unidad a los que se les elige el texto de vida y poder
local function EsUnidad(e)
    return e.grupo == 'unidades' or e.clave == 'tot' or e.clave == 'tof'
end

local function Seleccionar(e)
    seleccionado = e
    -- Solo el seleccionado muestra su cruz para moverlo
    for _, o in ipairs(ELEMENTOS) do
        local c = o.mover and o.mover.cruz
        if c then if o == e then c:Show() else c:Hide() end end
    end
    -- Con algo seleccionado, las flechas lo mueven de a 1 píxel
    controlador:EnableKeyboard(e ~= nil)
    if e and e.auras then panelAuras:Cargar(e) else panelAuras:Hide() end
    if e and e.botones then panelBarras:Cargar(e) else panelBarras:Hide() end
    if e and e.clave == 'quests' then panelMisiones:Cargar(e) else panelMisiones:Hide() end
    if e and e.chat then panelChat:Cargar(e) else panelChat:Hide() end
    if e and e.estado then panelEstado:Cargar(e) else panelEstado:Hide() end
    if e and EsUnidad(e) then panelUnidad:Cargar(e) else panelUnidad:Hide() end
    if e and e.grupos then panelGrupos:Cargar(e) else panelGrupos:Hide() end
    if e and not e.auras and not e.botones and not e.chat and not e.estado and not EsUnidad(e)
        and not e.grupos and e.clave ~= 'quests' then panelGeneral:Cargar(e) else panelGeneral:Hide() end
    ActualizarTextos()
end

-- Líneas a las que se puede pegar: primero los bordes de pantalla y de otros
-- elementos; la grilla solo si no hay ninguno cerca
local function Candidatos(excluir)
    local W, H = UIParent:GetWidth(), UIParent:GetHeight()
    local xs, ys = { 0, W / 2, W }, { 0, H / 2, H }
    local gx, gy = {}, {}
    if db.verGrilla then
        local g = db.grilla
        for i = -math.ceil(W / 2 / g), math.ceil(W / 2 / g) do gx[#gx + 1] = W / 2 + i * g end
        for i = -math.ceil(H / 2 / g), math.ceil(H / 2 / g) do gy[#gy + 1] = H / 2 + i * g end
    end
    for _, e in ipairs(ELEMENTOS) do
        -- Los que van pegados al que se arrastra se mueven con él: no sirven de guía
        if e ~= excluir and Disponible(e) and not EsDescendiente(e, excluir) then
            local l, b, w, h = RectRegion(e)
            if l then
                xs[#xs + 1], xs[#xs + 2], xs[#xs + 3] = l, l + w / 2, l + w
                ys[#ys + 1], ys[#ys + 2], ys[#ys + 3] = b, b + h / 2, b + h
            end
        end
    end
    return { xs, gx }, { ys, gy }
end

-- Si un borde o el centro del elemento queda cerca de una línea, lo pega a ella
local function Iman(pos, tam, grupos)
    for _, candidatos in ipairs(grupos) do
        local mejor, linea
        for _, c in ipairs(candidatos) do
            for _, borde in ipairs({ 0, tam / 2, tam }) do
                local d = c - (pos + borde)
                if math.abs(d) <= DISTANCIA_IMAN and (not mejor or math.abs(d) < math.abs(mejor)) then
                    mejor, linea = d, c
                end
            end
        end
        if mejor then return pos + mejor, linea end
    end
    return pos
end

-- inicio: al arrastrar la esquina, el cuadro como estaba al empezar. Se coloca
-- siempre desde ahí y se guarda al soltar: así no se va corriendo mientras crece
-- (antes se medía y se guardaba, redondeado, en cada paso).
local function CambiarEscala(e, nueva, fijarEsquina, inicio)
    if e.grupos then return end -- su tamaño es el de la ventana (esquina y panel)
    local l, b, w, h = RectRegion(e)
    if not l then return end
    if inicio then l, b, w, h = inicio.l, inicio.b, inicio.w, inicio.h end
    nueva = Redondear(math.max(ESCALA_MIN, math.min(ESCALA_MAX, nueva)), 2)
    PonerEscala(e, nueva)
    local _, _, nw, nh = RectRegion(e)
    if fijarEsquina then
        Colocar(e, l, b + h - nh)                          -- queda fija la esquina superior izquierda
    else
        Colocar(e, l + (w - nw) / 2, b + (h - nh) / 2)     -- queda fijo el centro
    end
    if inicio then
        AplicarHijos(e)
        ActualizarTextos()
        return
    end
    Guardar(e)
    ActualizarTextos()
    if panelBarras and panelBarras:IsShown() and panelBarras.elemento == e then panelBarras:Cargar(e) end
end

local function Mover(e, dx, dy)
    local l, b = RectRegion(e)
    if not l then return end
    Colocar(e, Redondear(l + dx), Redondear(b + dy))
    Guardar(e, true)
    ActualizarTextos()
end

local function AlActualizar()
    if arrastre then
        local cx, cy = Cursor()
        local l = arrastre.l + cx - arrastre.cx
        local b = arrastre.b + cy - arrastre.cy
        local gx, gy
        if db.iman and not IsShiftKeyDown() then
            l, gx = Iman(l, arrastre.w, arrastre.xs)
            b, gy = Iman(b, arrastre.h, arrastre.ys)
        end
        MostrarGuias(gx, gy)
        Colocar(arrastre.e, Redondear(l), Redondear(b))
        AplicarHijos(arrastre.e) -- los pegados lo acompañan mientras se arrastra
        ActualizarTextos()
    elseif redimension and redimension.e.grupos then
        local cx, cy = Cursor()
        local e = redimension.e
        DF.Grupos.Medir(e.grupos, redimension.w + cx - redimension.cx, redimension.h - (cy - redimension.cy))
        -- Queda fija la esquina superior izquierda
        Colocar(e, redimension.l, redimension.b + redimension.h - Marco(e):GetHeight())
        if panelGrupos:IsShown() and panelGrupos.elemento == e then panelGrupos:Cargar(e) end
        ActualizarTextos()
    elseif redimension then
        local cx = Cursor()
        local ancho = math.max(10, redimension.w + cx - redimension.cx)
        CambiarEscala(redimension.e, redimension.escala * ancho / redimension.w, true, redimension)
    end
    Sincronizar()
end

local function TerminarArrastre()
    if arrastre then
        local cx, cy = Cursor()
        if math.abs(cx - arrastre.cx) < 1 and math.abs(cy - arrastre.cy) < 1 then
            -- Solo un clic para seleccionarlo: queda donde estaba
            arrastre = nil
            MostrarGuias()
            redimension = nil
            return
        end
        if db.sinEncimar and not IsShiftKeyDown() then Separar(arrastre.e) end
        Guardar(arrastre.e, true)
        arrastre = nil
        MostrarGuias()
        ActualizarTextos()
    end
    if redimension then Guardar(redimension.e) end
    redimension = nil
end

-- Dónde está cada uno de los demás elementos antes de restablecer uno
local function FotoDeLosDemas(e)
    local foto = {}
    for _, o in ipairs(ELEMENTOS) do
        if o ~= e and Marco(o) and Disponible(o) and not Bloqueado(o) then
            local l, b, w, h = RectRegion(o)
            if l then foto[o] = { l, b, w, h, Redondear(EscalaActual(o), 2) } end
        end
    end
    return foto
end

-- Los que se movieron sin que se tocaran vuelven a donde estaban (quedan libres ahí)
local function DevolverLosDemas(foto)
    local movidos = false
    for o, r in pairs(foto) do
        local l, b = RectRegion(o)
        if l and (math.abs(l - r[1]) > 1 or math.abs(b - r[2]) > 1) then
            local punto, x, y = Anclaje(r[1], r[2], r[3], r[4])
            db.marcos[o.clave] = { punto = punto, x = x, y = y, escala = r[5] }
            movidos = true
        end
    end
    if movidos then AplicarTodo() end
end

local function RestablecerUno(e)
    -- Vuelve al diseño predeterminado; si no tiene uno, a como lo deja RetailUI.
    -- Solo se mueve este: los demás se quedan donde estaban.
    local foto = FotoDeLosDemas(e)
    local pred = PREDETERMINADO.marcos[e.clave]
    db.marcos[e.clave] = pred and Copiar(pred) or nil
    if e.clave == 'quests' then
        db.misiones = Copiar(PREDETERMINADO.misiones)
        FuenteMisiones()
    end
    if e.chat then RestaurarChat(e) end
    if e.estado then RestaurarEstado(e) end
    if EsUnidad(e) and DF.Textos then
        DF.Textos.Poner(e.clave, 'vida', DF.Textos.DEFECTO)
        DF.Textos.Poner(e.clave, 'poder', DF.Textos.DEFECTO)
    end
    if e.botones then
        db.barras[e.clave] = nil
        RestaurarBotones(e)
    end
    if e.soloRaton then db.barras[e.clave] = nil end
    if e.grupos and DF.Grupos then DF.Grupos.Restablecer(e.grupos) end
    if e.auras then
        for k, v in pairs(AURAS_PRED[e.auras]) do db.auras[e.auras][k] = v end
        ActualizarAuras()
    end
    RestaurarOriginal(e)
    if pred then Editor.ConvertirUno(e) end
    AplicarTodo()
    DevolverLosDemas(foto)
    ActualizarTextos()
end

-- Fondo de la barra del juego visible otra vez: lo que va sobre el fondo (barras 2 y 3,
-- micromenú, bolsas, experiencia y reputación) vuelve a su lugar del juego y a su
-- tamaño normal. Después se puede mover igual que siempre.
function Editor.VolverAlFondo()
    if not db then return end
    for _, clave in ipairs({ 'bar2', 'bar3', 'micro', 'bags', 'xp', 'rep' }) do
        local e = PorClave[clave]
        if e and not Bloqueado(e) then
            db.marcos[clave] = nil
            if e.botones then db.barras[clave] = nil end
            if Marco(e) then
                if e.estado then RestaurarEstado(e) end
                if e.botones then RestaurarBotones(e) end
                RestaurarOriginal(e)
            end
        end
    end
    AplicarTodo()
    Editor.PosturaYMascota()
    ActualizarTextos()
end

-- Barras del juego: posturas encima de la barra inferior izquierda y mascota centrada,
-- las dos un poco separadas de las barras de abajo
function Editor.PosturaYMascota()
    for _, clave in ipairs({ 'stance', 'pet' }) do
        local e = PorClave[clave]
        if e and not Bloqueado(e) then db.marcos[clave] = Copiar(PREDETERMINADO.marcos[clave]) end
    end
    AplicarTodo()
end

-- Las posturas, la de poderes (tótems del chamán o control de un enemigo) y la de
-- mascota nunca quedan una encima de otra. Con las barras del juego, la de poderes va
-- en el lugar de las posturas; si la mascota toca a alguna, sube justo por encima.
function Editor.SeVe(nombre)
    local f = _G[nombre]
    return f and f:IsShown()
end

-- Al mostrar u ocultar las barras de abajo, posturas y mascota suben o bajan con ellas
function Editor.SeguirBarras()
    -- Con el editor abierto no se toca nada: lo que el jugador arrastra no vuelve atrás
    if not db or InCombatLockdown() or activo then return end
    for _, clave in ipairs({ 'stance', 'pet' }) do
        local e, conf = PorClave[clave], db.marcos[clave]
        if e and conf and conf.sobreBarras then Aplicar(e) end
    end
    Editor.SinEncimar()
end

function Editor.SinEncimar()
    if not db or InCombatLockdown() then return end
    local postura, mascota = PorClave.stance, PorClave.pet
    if not postura or not mascota or not Marco(postura) or not Marco(mascota) then return end
    -- Una sola vez: también cuando el juego acomoda sus barras o aparece o se oculta alguna
    if not Editor.sinEncimarEnganchado then
        Editor.sinEncimarEnganchado = true
        if UIParent_ManageFramePositions then hooksecurefunc('UIParent_ManageFramePositions', Editor.SeguirBarras) end
        -- Al aprender o perder una postura (forma de las Sombras, presencias...) la barra
        -- cambia de largo y la mascota se corre para seguir a su derecha
        if ShapeshiftBar_Update then hooksecurefunc('ShapeshiftBar_Update', Editor.SeguirBarras) end
        for _, nombre in ipairs({ 'PetActionBarFrame', 'ShapeshiftBarFrame', 'MultiCastActionBarFrame', 'PossessBarFrame',
            'MultiBarBottomLeft', 'MultiBarBottomRight' }) do
            local f = _G[nombre]
            if f and f.HookScript then
                f:HookScript('OnShow', Editor.SeguirBarras)
                f:HookScript('OnHide', Editor.SeguirBarras)
            end
        end
    end
    local juego = RetailUI_Apagada and RetailUI_Apagada('Barras')
    -- Solo se miden botones que se ven; si no, la esquina del marco
    local sl, sb, sw, sh
    local veoPostura = Editor.SeVeRegion(postura)
    if veoPostura then sl, sb, sw, sh = RectRegion(postura) else sl, sb = Editor.RectMarco(postura) end
    local ocupado = {}
    local formas = not GetNumShapeshiftForms or GetNumShapeshiftForms() > 0
    if sl and veoPostura and formas and (not juego or Editor.SeVe('ShapeshiftBarFrame')) then
        ocupado[#ocupado + 1] = { sl, sb, sw, sh }
    end
    if juego then
        for _, nombre in ipairs({ 'MultiCastActionBarFrame', 'PossessBarFrame' }) do
            local f = _G[nombre]
            if f and sl then
                local k = UIParent:GetEffectiveScale() / f:GetEffectiveScale()
                aplicando = true
                Real(f, 'ClearAllPoints')
                Real(f, 'SetPoint', 'BOTTOMLEFT', UIParent, 'BOTTOMLEFT', sl * k, sb * k)
                aplicando = false
                if f:IsShown() then
                    local e = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
                    ocupado[#ocupado + 1] = { sl, sb, f:GetWidth() * e, f:GetHeight() * e }
                end
            end
        end
    end
    if _G.PetActionBarFrame and not PetActionBarFrame:IsShown() then return end
    if not Editor.SeVeRegion(mascota) then return end
    local pl, pb, pw, ph = RectRegion(mascota)
    if not pl then return end
    local subir
    for _, o in ipairs(ocupado) do
        local l, b, w, h = o[1], o[2], o[3], o[4]
        if pl < l + w and l < pl + pw and pb < b + h and b < pb + ph then
            subir = math.max(subir or 0, b + h + 6)
        end
    end
    if subir then
        local fl, fb = Editor.RectMarco(mascota)
        if fl then Editor.PonerMarco(Marco(mascota), fl, fb + subir - pb) end
    end
end

local function CrearMover(e)
    local m = CreateFrame('Button', nil, UIParent)
    m:SetFrameStrata('FULLSCREEN_DIALOG')
    m:EnableMouse(true)
    m:EnableMouseWheel(true)
    m.fondo = m:CreateTexture(nil, 'BACKGROUND')
    m.fondo:SetAllPoints()
    Borde(m, 2)

    -- Nombre arriba a la izquierda, sobre una franja oscura para que se lea
    m.cartel = CreateFrame('Frame', nil, m)
    m.cartel:SetPoint('TOPLEFT', 2, -2)
    m.cartel:SetHeight(14)
    local franja = m.cartel:CreateTexture(nil, 'BACKGROUND')
    franja:SetAllPoints()
    franja:SetTexture(0, 0, 0, 0.7)
    m.nombre = m.cartel:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    m.nombre:SetPoint('LEFT', 4, 0)
    m.cartel:SetFrameLevel((m:GetFrameLevel() or 1) + 10)

    -- Nombre grande y amarillo en el centro, para los recuadros donde cabe (como en Retail)
    m.grande = m:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    m.grande:SetFont(STANDARD_TEXT_FONT or 'Fonts\\FRIZQT__.TTF', 17, 'OUTLINE')
    m.grande:SetTextColor(1, 0.82, 0)
    m.porc = m:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    m.porc:SetPoint('LEFT', m.grande, 'RIGHT', 5, -1)

    m:SetScript('OnEnter', function() m.encima = true; PintarMover(e) end)
    m:SetScript('OnLeave', function() m.encima = false; PintarMover(e) end)
    m:SetScript('OnMouseDown', function(_, boton)
        if boton == 'RightButton' then
            RestablecerUno(e)
            return
        end
        -- El clic solo lo selecciona: para moverlo se arrastra la cruz del centro
        -- (así nada se mueve por accidente)
        Seleccionar(e)
    end)
    m:SetScript('OnMouseUp', TerminarArrastre)
    m:SetScript('OnMouseWheel', function(_, delta)
        -- La rueda cambia el tamaño solo del que está seleccionado
        if seleccionado ~= e then Seleccionar(e) return end
        local paso = IsShiftKeyDown() and 0.01 or 0.05
        CambiarEscala(e, EscalaActual(e) + delta * paso)
    end)

    -- Esquina para cambiar el tamaño arrastrando
    local esquina = CreateFrame('Button', nil, m)
    esquina:SetWidth(14)
    esquina:SetHeight(14)
    esquina:SetPoint('BOTTOMRIGHT', -1, 1)
    esquina:SetNormalTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up')
    esquina:SetHighlightTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight')
    esquina:SetScript('OnMouseDown', function()
        if seleccionado ~= e then Seleccionar(e) return end
        local l, b, w, h = RectRegion(e)
        if not l then return end
        local cx, cy = Cursor()
        redimension = { e = e, cx = cx, cy = cy, l = l, b = b, w = w, h = h, escala = EscalaActual(e) }
    end)
    esquina:SetScript('OnMouseUp', TerminarArrastre)

    -- Cruz para mover: aparece en el centro del seleccionado
    local cruz = CreateFrame('Button', nil, m)
    cruz:SetWidth(26)
    cruz:SetHeight(26)
    cruz:SetPoint('CENTER')
    cruz:SetFrameLevel((m:GetFrameLevel() or 1) + 12)
    -- El cliente 3.3.5 no trae esta textura: va incluida en el addon
    cruz:SetNormalTexture('Interface\\AddOns\\RetailUI\\Textures\\UI-Cursor-Move')
    cruz:SetHighlightTexture('Interface\\AddOns\\RetailUI\\Textures\\UI-Cursor-Move', 'ADD')
    cruz:Hide()
    -- Encima de la cruz el puntero cambia a la cruz de mover
    cruz:SetScript('OnEnter', function(self)
        self.puntero = pcall(SetCursor, 'Interface\\AddOns\\RetailUI\\Textures\\UI-Cursor-Move')
    end)
    local function Devolver(self)
        if self.puntero then self.puntero = nil; pcall(ResetCursor) end
    end
    cruz:SetScript('OnLeave', Devolver)
    cruz:SetScript('OnHide', Devolver)
    cruz:SetScript('OnMouseDown', function(_, boton)
        if boton ~= 'LeftButton' then return end
        local l, b, w, h = RectRegion(e)
        if not l then return end
        local cx, cy = Cursor()
        local xs, ys = Candidatos(e)
        arrastre = { e = e, cx = cx, cy = cy, l = l, b = b, w = w, h = h, xs = xs, ys = ys }
    end)
    cruz:SetScript('OnMouseUp', TerminarArrastre)
    m.cruz = cruz

    e.mover = m
end

local function Boton(padre, texto, ancho, alClic)
    local b = CreateFrame('Button', nil, padre, 'UIPanelButtonTemplate')
    b:SetWidth(ancho)
    b:SetHeight(22)
    b:SetText(texto)
    b:SetScript('OnClick', alClic)
    return b
end

local function Casilla(nombre, padre, texto, alCambiar)
    local c = CreateFrame('CheckButton', nombre, padre, 'UICheckButtonTemplate')
    c:SetWidth(24)
    c:SetHeight(24)
    _G[nombre .. 'Text']:SetText(texto)
    c:SetScript('OnClick', function(self) alCambiar(self:GetChecked() and true or false) end)
    return c
end

local function CambiarGrilla(direccion)
    local actual = 1
    for i, g in ipairs(TAMANOS_GRILLA) do
        if g <= db.grilla then actual = i end
    end
    if TAMANOS_GRILLA[actual] < db.grilla and direccion < 0 then actual = actual + 1 end
    local nuevo = math.max(1, math.min(#TAMANOS_GRILLA, actual + direccion))
    db.grilla = TAMANOS_GRILLA[nuevo]
    cajaGrilla:Poner(db.grilla)
    DibujarGrilla()
end

StaticPopupDialogs['DFUI_EDITMODE_RESET'] = {
    text = '¿Volver todos los elementos al diseño predeterminado?\n(Puedes deshacerlo con Cancelar antes de salir.)',
    button1 = 'Sí',
    button2 = 'No',
    OnAccept = function() Editor:RestablecerTodo() end,
    OnShow = function(self)
        self.dfEstrata = self:GetFrameStrata()
        self:ClearAllPoints()
        self:SetPoint('CENTER', UIParent, 'CENTER', 0, 0)
        self:SetFrameStrata('FULLSCREEN_DIALOG')
    end,
    OnHide = function(self)
        if self.dfEstrata then self:SetFrameStrata(self.dfEstrata) end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

local FONDO_DIALOGO = {
    bgFile = 'Interface\\DialogFrame\\UI-DialogBox-Background',
    edgeFile = 'Interface\\DialogFrame\\UI-DialogBox-Border',
    tile = true, tileSize = 32, edgeSize = 24,
    insets = { left = 6, right = 6, top = 6, bottom = 6 },
}

-- Cajita para escribir un número con el teclado: Intro lo aplica, Esc lo deja como estaba
local function CajaNumero(padre, ancho, alAceptar)
    local c = CreateFrame('EditBox', nil, padre, 'InputBoxTemplate')
    c:SetWidth(ancho)
    c:SetHeight(18)
    c:SetAutoFocus(false)
    c:SetJustifyH('CENTER')
    c:SetMaxLetters(7)
    c:SetFontObject(GameFontHighlightSmall)
    c:SetScript('OnEditFocusGained', function(self)
        self.escribiendo = true
        self:HighlightText()
    end)
    c:SetScript('OnEditFocusLost', function(self)
        self.escribiendo = false
        self:HighlightText(0, 0)
        if self.valor then self:SetText(self.valor) end
    end)
    c:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)
    c:SetScript('OnEnterPressed', function(self)
        local texto = (self:GetText() or ''):gsub(',', '.'):gsub('[%%%s]', '')
        local n = tonumber(texto)
        self:ClearFocus()
        if n then alAceptar(n) end
    end)
    function c:Poner(v)
        self.valor = tostring(v)
        if not self.escribiendo then self:SetText(self.valor) end
    end
    return c
end
DF.CajaNumero = CajaNumero

local function Deslizador(nombre, padre, texto, minimo, maximo, campo)
    local s = CreateFrame('Slider', nombre, padre, 'OptionsSliderTemplate')
    s:SetWidth(140)
    s:SetMinMaxValues(minimo, maximo)
    s:SetValueStep(1)
    _G[nombre .. 'Low']:SetText(minimo)
    _G[nombre .. 'High']:SetText(maximo)
    s.texto = texto
    -- El título queda a la izquierda y el valor en una cajita que se puede escribir
    local titulo = _G[nombre .. 'Text']
    titulo:ClearAllPoints()
    titulo:SetPoint('BOTTOM', s, 'TOP', -26, 3)
    s.caja = CajaNumero(s, 48, function(n)
        s:SetValue(n)
        s:Mostrar(Redondear(s:GetValue()))
    end)
    s.caja:SetPoint('LEFT', titulo, 'RIGHT', 6, 0)
    s.Mostrar = function(self, v)
        titulo:SetText(self.texto .. ':')
        self.caja:Poner(v)
    end
    s:SetScript('OnValueChanged', function(self, v)
        v = Redondear(v)
        self:Mostrar(v)
        if padre.cargando or not padre.tipo then return end
        if type(campo) == 'function' then
            campo(v)
        else
            AjustesAuras(padre.tipo)[campo] = v
            ActualizarAuras()
        end
    end)
    s.campo = campo
    return s
end

-- Agrega arriba a la derecha del panel los botones Despegar y Restablecer
local function AgregarAcciones(p)
    p.restablecer = Boton(p, 'Restablecer', 110, function()
        local e = p.elemento
        if not e then return end
        RestablecerUno(e)
        Seleccionar(e) -- vuelve a cargar el panel con los valores de nuevo
    end)
    p.restablecer:SetPoint('TOPRIGHT', -14, -10)
    p.despegar = Boton(p, 'Despegar', 90, function()
        local e = p.elemento
        if not e then return end
        Despegar(e)
        Seleccionar(e)
    end)
    p.despegar:SetPoint('RIGHT', p.restablecer, 'LEFT', -4, 0)
    function p:RefrescarAcciones()
        if self.elemento and EstaPegado(self.elemento) then self.despegar:Show() else self.despegar:Hide() end
    end
end

-- Panel para los elementos sin opciones propias: solo las acciones
local function CrearPanelGeneral()
    local p = CreateFrame('Frame', 'DFEditModeGeneral', barra)
    p:SetWidth(760)
    p:SetHeight(44)
    p:SetPoint('TOP', barra, 'BOTTOM', 0, 2)
    p:SetBackdrop(FONDO_DIALOGO)
    p:EnableMouse(true)
    p.titulo = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    p.titulo:SetPoint('LEFT', 16, 0)
    AgregarAcciones(p)
    p.restablecer:ClearAllPoints()
    p.restablecer:SetPoint('RIGHT', -14, 0)
    p.raton = Casilla('DFEditModeGeneralRaton', p, 'Mostrar solo al pasar el ratón', function(v)
        local e = p.elemento
        if not e then return end
        db.barras[e.clave] = db.barras[e.clave] or {}
        db.barras[e.clave].raton = v or nil
        if not next(db.barras[e.clave]) then db.barras[e.clave] = nil end
    end)
    p.raton:SetPoint('LEFT', 330, 0)
    -- Solo para las bolsas: el número de huecos libres sobre la mochila
    p.huecos = Casilla('DFEditModeGeneralHuecos', p, 'Mostrar los huecos libres', function(v)
        if DF.Mochila and DF.Mochila.Cambiar then DF.Mochila.Cambiar('huecos', v) end
    end)
    p.huecos:SetPoint('TOPLEFT', 330, -36)
    function p:Cargar(e)
        self.elemento = e
        self.titulo:SetText(e.nombre)
        if e.soloRaton then
            self.raton:SetChecked(AjustesBarra(e).raton)
            self.raton:Show()
        else
            self.raton:Hide()
        end
        local ajustes = e.clave == 'bags' and DF.Mochila and DF.Mochila.Ajustes and DF.Mochila.Ajustes()
        self.raton:ClearAllPoints()
        if ajustes then
            self:SetHeight(68)
            self.raton:SetPoint('TOPLEFT', 330, -10)
            self.huecos:SetChecked(ajustes.huecos ~= false)
            self.huecos:Show()
        else
            self:SetHeight(44)
            self.raton:SetPoint('LEFT', 330, 0)
            self.huecos:Hide()
        end
        self:RefrescarAcciones()
        self:Show()
    end
    p:Hide()
    panelGeneral = p
end

local function CrearPanelAuras()
    local p = CreateFrame('Frame', 'DFEditModeAuras', barra)
    p:SetWidth(760)
    p:SetHeight(104)
    p:SetPoint('TOP', barra, 'BOTTOM', 0, 2)
    p:SetBackdrop(FONDO_DIALOGO)
    p:EnableMouse(true)
    p.titulo = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    p.titulo:SetPoint('TOPLEFT', 16, -12)

    p.deslizadores = {
        Deslizador('DFEditModeAurasPorFila', p, 'Iconos por fila', 1, 20, 'porFila'),
        Deslizador('DFEditModeAurasFilas', p, 'Filas', 1, 6, 'filas'),
        Deslizador('DFEditModeAurasTamano', p, 'Tamaño', 16, 60, 'tamano'),
        Deslizador('DFEditModeAurasEspacio', p, 'Separación', 0, 20, 'espacio'),
    }
    for i, s in ipairs(p.deslizadores) do s:SetPoint('TOPLEFT', 20 + (i - 1) * 160, -44) end

    local function Opcion(nombre, texto, campo)
        return Casilla(nombre, p, texto, function(v)
            AjustesAuras(p.tipo)[campo] = v
            ActualizarAuras()
        end)
    end
    p.derecha = Opcion('DFEditModeAurasDerecha', 'Crecer hacia la derecha', 'derecha')
    p.derecha:SetPoint('TOPLEFT', 16, -72)
    p.arriba = Opcion('DFEditModeAurasArriba', 'Crecer hacia arriba', 'arriba')
    p.arriba:SetPoint('LEFT', p.derecha, 'RIGHT', 150, 0)
    -- Opción del juego: agrupa los beneficios de banda (como Palabra de poder: entereza) en un solo icono
    p.consolidar = Casilla('DFEditModeAurasConsolidar', p, 'Agrupar beneficios de banda (consolidados)', function(v)
        SetCVar('consolidateBuffs', v and '1' or '0')
        ActualizarAuras()
    end)
    p.consolidar:SetPoint('LEFT', p.arriba, 'RIGHT', 130, 0)
    AgregarAcciones(p)

    function p:Cargar(e)
        local a = AjustesAuras(e.auras)
        self.tipo = nil
        self.cargando = true
        self.elemento = e
        self:RefrescarAcciones()
        self.titulo:SetText(e.nombre)
        for _, s in ipairs(self.deslizadores) do
            s:SetValue(a[s.campo])
            s:Mostrar(a[s.campo])
        end
        self.derecha:SetChecked(a.derecha)
        self.arriba:SetChecked(a.arriba)
        if e.auras == 'buffs' then
            self.consolidar:SetChecked(GetCVar('consolidateBuffs') == '1')
            self.consolidar:Show()
        else
            self.consolidar:Hide()
        end
        self.cargando = false
        self.tipo = e.auras
        self:Show()
    end
    p:Hide()
    panelAuras = p
end

local FUENTE_NORMAL = 'Fonts\\FRIZQT__.TTF'
local listaAbierta

-- Lista desplegable: opciones = { { nombre, valor, ruta } }; ruta = letra con que se escribe el nombre
local function ListaOpciones(padre, ancho, prefijo, opciones, alElegir)
    local b = Boton(padre, '', ancho, nil)
    local lista = CreateFrame('Frame', nil, b)
    lista:SetFrameStrata('FULLSCREEN_DIALOG')
    lista:SetBackdrop(FONDO_DIALOGO)
    lista:SetWidth(ancho)
    lista:SetHeight(#opciones * 22 + 20)
    lista:SetPoint('TOP', b, 'BOTTOM', 0, 2)
    lista:EnableMouse(true)
    lista:Hide()
    b.lista = lista
    b.opciones = {}
    for i, op in ipairs(opciones) do
        local o = CreateFrame('Button', nil, lista)
        o:SetWidth(ancho - 24)
        o:SetHeight(22)
        o:SetPoint('TOPLEFT', 12, -10 - (i - 1) * 22)
        o:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
        o.marca = o:CreateTexture(nil, 'OVERLAY')
        o.marca:SetTexture('Interface\\Buttons\\UI-CheckBox-Check')
        o.marca:SetWidth(16)
        o.marca:SetHeight(16)
        o.marca:SetPoint('LEFT', 0, 0)
        o.texto = o:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
        o.texto:SetPoint('LEFT', 20, 0)
        if op.ruta ~= false then o.texto:SetFont(op.ruta or FUENTE_NORMAL, 14) end
        o.texto:SetText(op.nombre)
        o:SetScript('OnClick', function()
            lista:Hide()
            alElegir(op.valor)
        end)
        b.opciones[i] = o
    end
    b:SetScript('OnClick', function()
        if lista:IsShown() then
            lista:Hide()
        else
            if listaAbierta then listaAbierta:Hide() end
            lista:Show()
            listaAbierta = lista
        end
    end)
    function b:Poner(valor)
        local elegida = opciones[1]
        for i, op in ipairs(opciones) do
            if op.valor == valor then elegida = op end
        end
        for i, o in ipairs(self.opciones) do
            if opciones[i] == elegida then o.marca:Show() else o.marca:Hide() end
        end
        self:SetText(prefijo .. elegida.nombre .. '  v')
        local texto = self:GetFontString()
        if texto and elegida.ruta ~= false then
            local _, tam, banderas = texto:GetFont()
            texto:SetFont(elegida.ruta or FUENTE_NORMAL, tam or 12, banderas)
        end
    end
    b:SetScript('OnHide', function() lista:Hide() end)
    return b
end

-- Lista de tipos de letra: cada nombre se ve con su propia letra
local function ListaFuentes(padre, alElegir)
    local opciones = {}
    for i, f in ipairs(FUENTES) do
        opciones[i] = { nombre = f.nombre, valor = i > 1 and f.nombre or nil, ruta = f.ruta }
    end
    return ListaOpciones(padre, 210, 'Letra: ', opciones, alElegir)
end

-- Panel de las barras de experiencia y reputación
local function CrearPanelEstado()
    local p = CreateFrame('Frame', 'DFEditModeEstado', barra)
    p:SetWidth(760)
    p:SetHeight(80)
    p:SetPoint('TOP', barra, 'BOTTOM', 0, 2)
    p:SetBackdrop(FONDO_DIALOGO)
    p:EnableMouse(true)
    p.titulo = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    p.titulo:SetPoint('TOPLEFT', 16, -12)

    local function Ajuste(e)
        local c = db.estado[e.clave]
        if not c then
            local barras, texto = PartesEstado(e)
            local b = barras[#barras]
            local _, tam = texto and texto:GetFont()
            c = { ancho = Redondear(b:GetWidth()), alto = Redondear(b:GetHeight()), letra = Redondear(tam or 12) }
            db.estado[e.clave] = c
        end
        return c
    end
    local function Cambiar(campo)
        return function(v)
            local e = p.elemento
            if not e then return end
            Ajuste(e)[campo] = v
            AplicarEstado(e)
            Aplicar(e)
            ActualizarTextos()
        end
    end
    p.ancho = Deslizador('DFEditModeEstadoAncho', p, 'Largo', 150, 1200, Cambiar('ancho'))
    p.ancho:SetPoint('TOPLEFT', 20, -44)
    p.alto = Deslizador('DFEditModeEstadoAlto', p, 'Alto', 4, 40, Cambiar('alto'))
    p.alto:SetPoint('TOPLEFT', 180, -44)
    p.letra = Deslizador('DFEditModeEstadoLetra', p, 'Tamaño de letra', 6, 24, Cambiar('letra'))
    p.letra:SetPoint('TOPLEFT', 340, -44)
    p.texto = ListaOpciones(p, 220, 'Texto: ', {
        { nombre = 'Al pasar el ratón', valor = 'raton', ruta = false },
        { nombre = 'Siempre visible', valor = 'siempre', ruta = false },
    }, function(valor)
        local e = p.elemento
        local c = Ajuste(e)
        c.texto = valor
        local _, texto = PartesEstado(e)
        if texto then
            if valor == 'siempre' then texto:Show() else texto:Hide() end
        end
        p:Cargar(e)
    end)
    p.texto:SetPoint('TOPLEFT', 500, -42)
    AgregarAcciones(p)

    function p:Cargar(e)
        local barras, texto = PartesEstado(e)
        local b = barras[#barras]
        local c = db.estado[e.clave] or {}
        local _, tam = texto and texto:GetFont()
        self.tipo = nil
        self.cargando = true
        self.elemento = e
        self:RefrescarAcciones()
        self.titulo:SetText(e.nombre .. ': largo, alto y texto'
            .. (e.estado == 'rep' and ' (el nombre de la reputación)' or ''))
        local ancho = Redondear(c.ancho or (b and b:GetWidth()) or 500)
        local alto = Redondear(c.alto or (b and b:GetHeight()) or 10)
        local letra = Redondear(c.letra or tam or 12)
        self.ancho:SetValue(ancho)
        self.ancho:Mostrar(ancho)
        self.alto:SetValue(alto)
        self.alto:Mostrar(alto)
        self.letra:SetValue(letra)
        self.letra:Mostrar(letra)
        self.texto:Poner(c.texto or 'raton')
        self.cargando = false
        self.tipo = e.clave
        self:Show()
    end
    p:Hide()
    panelEstado = p
end

-- Panel de los marcos de unidad: qué texto se ve en la vida y en el poder
local function CrearPanelUnidad()
    local p = CreateFrame('Frame', 'DFEditModeUnidad', barra)
    p:SetWidth(760)
    p:SetHeight(80)
    p:SetPoint('TOP', barra, 'BOTTOM', 0, 2)
    p:SetBackdrop(FONDO_DIALOGO)
    p:EnableMouse(true)
    p.titulo = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    p.titulo:SetPoint('TOPLEFT', 16, -12)
    local opciones = {}
    for i, m in ipairs(DF.Textos and DF.Textos.MODOS or {}) do
        opciones[i] = { nombre = m.nombre, valor = m.valor, ruta = false }
    end
    local function Elegir(tipo)
        return function(valor)
            local e = p.elemento
            if not e or not DF.Textos then return end
            DF.Textos.Poner(e.clave, tipo, valor)
            p:Cargar(e)
        end
    end
    p.vida = ListaOpciones(p, 230, 'Vida: ', opciones, Elegir('vida'))
    p.vida:SetPoint('TOPLEFT', 20, -42)
    p.poder = ListaOpciones(p, 230, 'Poder: ', opciones, Elegir('poder'))
    p.poder:SetPoint('TOPLEFT', 260, -42)
    p.abreviar = Casilla('DFEditModeUnidadAbreviar', p, 'Abreviar números (24,5 K)', function(si)
        if not DF.Textos then return end
        DF.Textos.Ajustes().abreviar = si
        DF.Textos.ActualizarTodo()
    end)
    p.abreviar:SetPoint('TOPLEFT', 505, -41)
    p.copiar = Boton(p, 'Copiar a los demás marcos', 200, function()
        local e = p.elemento
        if not e or not DF.Textos then return end
        DF.Textos.CopiarATodos(e.clave)
        print('|cff1784d1Retail UI|r: el texto de ' .. e.nombre .. ' se copió a los demás marcos. Cada uno se puede seguir cambiando por separado.')
    end)
    p.copiar:SetPoint('TOPLEFT', 20, -72)
    p:SetHeight(104)
    AgregarAcciones(p)

    function p:Cargar(e)
        self.elemento = e
        self:RefrescarAcciones()
        self.titulo:SetText(e.nombre .. ': texto de las barras de vida y de poder (maná, energía, ira o poder rúnico)')
        if DF.Textos then
            self.vida:Poner(DF.Textos.Modo(e.clave, 'vida'))
            self.poder:Poner(DF.Textos.Modo(e.clave, 'poder'))
            self.abreviar:SetChecked(DF.Textos.Ajustes().abreviar)
        end
        self:Show()
    end
    p:Hide()
    panelUnidad = p
end

-- Panel de los marcos de grupo y banda: tamaño de la ventana, de los cuadros y todas sus opciones
local function CrearPanelGrupos()
    local p = CreateFrame('Frame', 'DFEditModeGrupos', barra)
    p:SetWidth(760)
    p:SetHeight(238)
    p:SetPoint('TOP', barra, 'BOTTOM', 0, 2)
    p:SetBackdrop(FONDO_DIALOGO)
    p:EnableMouse(true)
    p.titulo = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    p.titulo:SetPoint('TOPLEFT', 16, -14)
    AgregarAcciones(p)

    local function Modo() return p.elemento and p.elemento.grupos end
    local function Cambiar(campo)
        return function(v)
            local m = Modo()
            if not m or not DF.Grupos or p.cargando then return end
            DF.Grupos.Cambiar(m, campo, v)
            ActualizarTextos()
        end
    end
    local function Medida(campo)
        return function(v)
            local m = Modo()
            if not m or not DF.Grupos then return end
            local c = DF.Grupos.Ajustes(m)
            local ancho, alto = c.ancho, c.alto
            if campo == 'ancho' then ancho = v else alto = v end
            local l, b, _, h = RectRegion(p.elemento)
            DF.Grupos.Medir(m, ancho, alto)
            if l then Colocar(p.elemento, l, b + h - Marco(p.elemento):GetHeight()) end
            Guardar(p.elemento)
            ActualizarTextos()
        end
    end

    p.activado = Casilla('DFEditModeGruposActivado', p, 'Activado', Cambiar('activado'))
    p.activado:SetPoint('TOPLEFT', 16, -34)

    -- Fila 1: tamaño de la ventana y de los cuadros
    p.ancho = Deslizador('DFEditModeGruposAncho', p, 'Ancho', 40, 1200, Medida('ancho'))
    p.ancho:SetPoint('TOPLEFT', 20, -84)
    p.alto = Deslizador('DFEditModeGruposAlto', p, 'Alto', 30, 1000, Medida('alto'))
    p.alto:SetPoint('TOPLEFT', 200, -84)
    p.cuadroAncho = Deslizador('DFEditModeGruposCuadroAncho', p, 'Ancho cuadro', 40, 200, Cambiar('cuadroAncho'))
    p.cuadroAncho:SetPoint('TOPLEFT', 380, -84)
    p.cuadroAlto = Deslizador('DFEditModeGruposCuadroAlto', p, 'Alto cuadro', 20, 120, Cambiar('cuadroAlto'))
    p.cuadroAlto:SetPoint('TOPLEFT', 560, -84)
    local nota = p:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    nota:SetPoint('TOPLEFT', 20, -62)
    nota:SetText('Ventana: espacio que ocupa el marco (también con la esquina del recuadro) · Cuadro: tamaño de cada jugador')

    -- Listas
    p.orden = ListaOpciones(p, 200, 'Orden: ', {
        { nombre = 'Por grupo', valor = 'group', ruta = false },
        { nombre = 'Por rol', valor = 'role', ruta = false },
        { nombre = 'Alfabético', valor = 'alphabetical', ruta = false },
    }, function(v) Cambiar('orden')(v); p:Cargar(p.elemento) end)
    p.orden:SetPoint('TOPLEFT', 130, -32)
    p.textoVida = ListaOpciones(p, 220, 'Vida: ', {
        { nombre = 'Porcentaje', valor = 'perc', ruta = false },
        { nombre = 'Vida actual', valor = 'health', ruta = false },
        { nombre = 'Vida perdida', valor = 'losthealth', ruta = false },
        { nombre = 'Nada', valor = 'none', ruta = false },
    }, function(v) Cambiar('textoVida')(v); p:Cargar(p.elemento) end)
    p.textoVida:SetPoint('LEFT', p.orden, 'RIGHT', 8, 0)

    -- Casillas, en tres columnas
    local CASILLAS = {
        { 'horizontal', 'Grupos en horizontal' }, { 'juntos', 'Mantener los grupos juntos', 'banda' },
        { 'mascotas', 'Mostrar mascotas' }, { 'tanques', 'Tanques y asistentes principales', 'banda' },
        { 'poder', 'Barra de poder' }, { 'colorClase', 'Colores de clase' },
        { 'bordes', 'Bordes' }, { 'perjuicios', 'Perjuicios (no solo de jefes)' },
        { 'soloDisipables', 'Solo perjuicios que puedes quitar' }, { 'prediccion', 'Sanación entrante' },
        { 'amenaza', 'Resaltar a quien tiene la amenaza' },
    }
    p.casillas = {}
    for i, c in ipairs(CASILLAS) do
        local caja = Casilla('DFEditModeGrupos_' .. c[1], p, c[2], Cambiar(c[1]))
        caja.campo, caja.solo = c[1], c[3]
        p.casillas[#p.casillas + 1] = caja
    end
    local function Ordenar()
        local n = 0
        for _, caja in ipairs(p.casillas) do
            caja:ClearAllPoints()
            if not caja.solo or caja.solo == Modo() then
                local col, fila = n % 3, math.floor(n / 3)
                caja:SetPoint('TOPLEFT', 16 + col * 250, -128 - fila * 24)
                caja:Show()
                n = n + 1
            else
                caja:Hide()
            end
        end
    end

    function p:Cargar(e)
        self.elemento = e
        self.tipo = nil
        self.cargando = true
        self:RefrescarAcciones()
        local c = DF.Grupos and DF.Grupos.Ajustes(e.grupos)
        if e.grupos == 'grupo' then
            self.titulo:SetText('Marco de grupo (hasta 5 jugadores)')
        else
            self.titulo:SetText('Marco de banda')
        end
        if c then
            self.activado:SetChecked(c.activado)
            for _, d in ipairs({ 'ancho', 'alto', 'cuadroAncho', 'cuadroAlto' }) do
                self[d]:SetValue(c[d])
                self[d]:Mostrar(Redondear(c[d]))
            end
            self.orden:Poner(c.orden)
            self.textoVida:Poner(c.textoVida)
            for _, caja in ipairs(self.casillas) do caja:SetChecked(c[caja.campo]) end
        end
        Ordenar()
        self.cargando = false
        self.tipo = e.clave
        self:Show()
    end
    p:Hide()
    panelGrupos = p
end

local function CrearPanelMisiones()
    local p = CreateFrame('Frame', 'DFEditModeMisiones', barra)
    p:SetWidth(760)
    p:SetHeight(80)
    p:SetPoint('TOP', barra, 'BOTTOM', 0, 2)
    p:SetBackdrop(FONDO_DIALOGO)
    p:EnableMouse(true)
    p.titulo = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    p.titulo:SetPoint('TOPLEFT', 16, -12)
    p.titulo:SetText('Misiones: espacio que ocupan, tamaño y tipo de letra')

    local function Medida(campo)
        return function(v)
            local e = PorClave.quests
            if not db.misiones.ancho then
                local _, _, w, h = Rect(Marco(e)) -- el marco, sin el margen de las barras
                db.misiones.ancho, db.misiones.alto = Redondear(w), Redondear(h)
            end
            db.misiones[campo] = v
            if not db.marcos.quests then Guardar(e) end
            Aplicar(e)
            ActualizarTextos()
        end
    end
    p.ancho = Deslizador('DFEditModeMisionesAncho', p, 'Ancho', 150, 450, Medida('ancho'))
    p.ancho:SetPoint('TOPLEFT', 20, -44)
    p.alto = Deslizador('DFEditModeMisionesAlto', p, 'Alto', 100, 800, Medida('alto'))
    p.alto:SetPoint('TOPLEFT', 180, -44)
    p.letra = Deslizador('DFEditModeMisionesLetra', p, 'Letra %', 70, 160, function(v)
        local e = PorClave.quests
        -- Se agranda la letra sin cambiar el espacio que ocupan
        if not db.misiones.ancho then
            local _, _, w, h = Rect(Marco(e))
            db.misiones.ancho, db.misiones.alto = Redondear(w), Redondear(h)
        end
        if not db.marcos.quests then Guardar(e) end
        db.marcos.quests.escala = v / 100
        Aplicar(e)
        ActualizarTextos()
    end)
    p.letra:SetPoint('TOPLEFT', 340, -44)
    p.fuente = ListaFuentes(p, function(nombre)
        db.misiones.fuente = nombre
        FuenteMisiones()
        if WatchFrame_Update then WatchFrame_Update() end
        p:Cargar(p.elemento)
    end)
    p.fuente:SetPoint('TOPLEFT', 500, -42)
    p.raton = Casilla('DFEditModeMisionesRaton', p, 'Mostrar solo al pasar el ratón', function(v)
        db.misiones.raton = v or nil
    end)
    p.raton:SetPoint('TOPLEFT', 16, -72)
    p:SetHeight(104)
    AgregarAcciones(p)

    function p:Cargar(e)
        self.raton:SetChecked(db.misiones.raton)
        local _, _, w, h = Rect(Marco(e))
        self.tipo = nil
        self.cargando = true
        self.elemento = e
        self:RefrescarAcciones()
        local ancho = Redondear(db.misiones.ancho or w or 200)
        local alto = Redondear(db.misiones.alto or h or 300)
        local letra = Redondear(EscalaActual(e) * 100)
        self.ancho:SetValue(ancho)
        self.ancho:Mostrar(ancho)
        self.alto:SetValue(alto)
        self.alto:Mostrar(alto)
        self.letra:SetValue(letra)
        self.letra:Mostrar(letra)
        self.fuente:Poner(db.misiones.fuente)
        self.cargando = false
        self.tipo = e.clave
        self:Show()
    end
    p:Hide()
    panelMisiones = p
end

local function CrearPanelChat()
    local p = CreateFrame('Frame', 'DFEditModeChat', barra)
    p:SetWidth(760)
    p:SetHeight(80)
    p:SetPoint('TOP', barra, 'BOTTOM', 0, 2)
    p:SetBackdrop(FONDO_DIALOGO)
    p:EnableMouse(true)
    p.titulo = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    p.titulo:SetPoint('TOPLEFT', 16, -12)

    local function Ajuste(e)
        local c = db.chats[e.clave]
        if not c then
            local f = Marco(e)
            local _, tam = f:GetFont()
            c = { ancho = Redondear(f:GetWidth()), alto = Redondear(f:GetHeight()), letra = Redondear(tam or 14) }
            db.chats[e.clave] = c
        end
        return c
    end
    local function Cambiar(campo)
        return function(v)
            local e = p.elemento
            if not e then return end
            Ajuste(e)[campo] = v
            AplicarChat(e)
            Aplicar(e)
            ActualizarTextos()
        end
    end
    p.ancho = Deslizador('DFEditModeChatAncho', p, 'Ancho', 200, 900, Cambiar('ancho'))
    p.ancho:SetPoint('TOPLEFT', 20, -44)
    p.alto = Deslizador('DFEditModeChatAlto', p, 'Alto', 80, 600, Cambiar('alto'))
    p.alto:SetPoint('TOPLEFT', 180, -44)
    p.letra = Deslizador('DFEditModeChatLetra', p, 'Tamaño de letra', 8, 24, Cambiar('letra'))
    p.letra:SetPoint('TOPLEFT', 340, -44)
    p.fuente = ListaFuentes(p, function(nombre)
        local e = p.elemento
        local c = Ajuste(e)
        c.fuente = nombre
        AplicarChat(e)
        p:Cargar(e)
    end)
    p.fuente:SetPoint('TOPLEFT', 500, -42)
    p.raton = Casilla('DFEditModeChatRaton', p, 'Mostrar solo al pasar el ratón', function(v)
        local e = p.elemento
        if e then Ajuste(e).raton = v or nil end
    end)
    p.raton:SetPoint('TOPLEFT', 16, -72)
    p:SetHeight(104)
    AgregarAcciones(p)

    function p:Cargar(e)
        self.raton:SetChecked(db.chats[e.clave] and db.chats[e.clave].raton)
        local f = Marco(e)
        local c = db.chats[e.clave] or {}
        local _, tam = f:GetFont()
        self.tipo = nil
        self.cargando = true
        self.elemento = e
        self:RefrescarAcciones()
        self.titulo:SetText(e.nombre .. ': tamaño de la ventana y de la letra')
        local ancho = Redondear(c.ancho or f:GetWidth())
        local alto = Redondear(c.alto or f:GetHeight())
        local letra = Redondear(c.letra or tam or 14)
        self.ancho:SetValue(ancho)
        self.ancho:Mostrar(ancho)
        self.alto:SetValue(alto)
        self.alto:Mostrar(alto)
        self.letra:SetValue(letra)
        self.letra:Mostrar(letra)
        self.fuente:Poner(c.fuente)
        self.cargando = false
        self.tipo = e.clave
        self:Show()
    end
    p:Hide()
    panelChat = p
end

local function CrearPanelBarras()
    local p = CreateFrame('Frame', 'DFEditModeBarras', barra)
    p:SetWidth(760)
    p:SetHeight(104)
    p:SetPoint('TOP', barra, 'BOTTOM', 0, 2)
    p:SetBackdrop(FONDO_DIALOGO)
    p:EnableMouse(true)
    p.titulo = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    p.titulo:SetPoint('TOPLEFT', 16, -12)

    local function Cambiar(campo)
        return function(v)
            local e = p.elemento
            db.barras[e.clave] = db.barras[e.clave] or {}
            db.barras[e.clave][campo] = v
            Editor.OrdenarBotones(e)
            ActualizarTextos()
        end
    end
    p.lineas = Deslizador('DFEditModeBarrasLineas', p, 'Filas', 1, 12, Cambiar('lineas'))
    p.lineas:SetPoint('TOPLEFT', 20, -44)
    p.espacio = Deslizador('DFEditModeBarrasEspacio', p, 'Separación', 0, 20, Cambiar('espacio'))
    p.espacio:SetPoint('TOPLEFT', 180, -44)
    p.tamano = Deslizador('DFEditModeBarrasTamano', p, 'Tamaño %', 50, 200, function(v)
        CambiarEscala(p.elemento, v / 100)
    end)
    p.tamano:SetPoint('TOPLEFT', 340, -44)

    p.raton = Casilla('DFEditModeBarrasRaton', p, 'Mostrar solo al pasar el mouse', function(v)
        Cambiar('raton')(v)
    end)
    p.raton:SetPoint('TOPLEFT', 16, -72)
    p.activa = Casilla('DFEditModeBarrasActiva', p, 'Barra activada', function(v)
        ActivarBarra(p.elemento.barra, v)
        ActualizarTextos()
    end)
    p.activa:SetPoint('LEFT', p.raton, 'RIGHT', 200, 0)
    p.vacias = Casilla('DFEditModeBarrasVacias', p, 'Mostrar casillas vacías', function(v)
        ALWAYS_SHOW_MULTIBARS = v and '1' or nil
        ActualizarBarrasBlizzard()
    end)
    p.vacias:SetPoint('LEFT', p.activa, 'RIGHT', 120, 0)
    p.gargolas = Boton(p, '', 150, function()
        if RetailUI_Apagada and RetailUI_Apagada('Barras') then
            -- Con la barra del juego solo hay dos opciones: fondo visible u oculto
            db.gargolas = EstiloGargolas() == 'none' and 'new' or 'none'
            PonerGargolas()
            if db.gargolas == 'none' then
                Editor.EstadoSobreBarra()
            else
                Editor.VolverAlFondo()
            end
        else
            local actual = 1
            for i, g in ipairs(GARGOLAS) do
                if g == EstiloGargolas() then actual = i end
            end
            db.gargolas = GARGOLAS[actual % #GARGOLAS + 1]
        end
        PonerGargolas()
        p:Cargar(p.elemento)
    end)
    p.gargolas:SetPoint('TOPLEFT', 500, -68)
    p.orientacion = Boton(p, '', 150, function()
        local a = AjustesBarra(p.elemento)
        Cambiar('orientacion')(a.orientacion == 'v' and 'h' or 'v')
        p:Cargar(p.elemento)
    end)
    p.orientacion:SetPoint('TOPLEFT', 500, -40)
    AgregarAcciones(p)

    function p:Cargar(e)
        local a = AjustesBarra(e)
        self.tipo = nil
        self.cargando = true
        self.elemento = e
        self:RefrescarAcciones()
        self.titulo:SetText(e.nombre)
        -- Con orientación vertical el deslizador cuenta columnas
        self.lineas.texto = a.orientacion == 'v' and 'Columnas' or 'Filas'
        self.lineas:SetValue(a.lineas)
        self.lineas:Mostrar(a.lineas)
        self.orientacion:SetText(a.orientacion == 'v' and 'Orientación: vertical' or 'Orientación: horizontal')
        self.espacio:SetValue(a.espacio)
        self.espacio:Mostrar(a.espacio)
        local tam = Redondear(EscalaActual(e) * 100)
        self.tamano:SetValue(tam)
        self.tamano:Mostrar(tam)
        self.raton:SetChecked(a.raton)
        self.vacias:SetChecked(ALWAYS_SHOW_MULTIBARS and true or false)
        if e.barra then
            self.activa:SetChecked(BarraActiva(e.barra))
            self.activa:Show()
        else
            self.activa:Hide()
        end
        if e.clave == 'mainbar' then
            if RetailUI_Apagada and RetailUI_Apagada('Barras') then
                self.gargolas:SetText('Fondo de la barra: ' .. (EstiloGargolas() == 'none' and 'oculto' or 'visible'))
            else
                self.gargolas:SetText('Gárgolas: ' .. NOMBRE_GARGOLAS[EstiloGargolas()])
            end
            self.gargolas:Show()
        else
            self.gargolas:Hide()
        end
        self.cargando = false
        self.tipo = e.clave
        self:Show()
    end
    p:Hide()
    panelBarras = p
end

local function CopiarAuras()
    local c = {}
    for tipo, pred in pairs(AURAS_PRED) do
        c[tipo] = {}
        for k in pairs(pred) do c[tipo][k] = db.auras[tipo][k] end
    end
    return c
end

local function PonerAuras(c)
    for tipo, valores in pairs(c) do
        for k, v in pairs(valores) do db.auras[tipo][k] = v end
    end
    ActualizarAuras()
end

local function CrearPantalla()
    fondo = CreateFrame('Frame', 'DFEditModeFondo', UIParent)
    fondo:SetAllPoints(UIParent)
    fondo:SetFrameStrata('BACKGROUND')
    fondo:EnableMouse(true) -- clic en un espacio vacío: quita la selección
    fondo:SetScript('OnMouseDown', function() Seleccionar(nil) end)
    local oscuro = fondo:CreateTexture(nil, 'BACKGROUND')
    oscuro:SetAllPoints()
    oscuro:SetTexture(0, 0, 0, 0.35)

    guias = CreateFrame('Frame', nil, UIParent)
    guias:SetAllPoints(UIParent)
    guias:SetFrameStrata('FULLSCREEN_DIALOG')
    guias:SetFrameLevel(50)
    guias.v = guias:CreateTexture(nil, 'OVERLAY')
    guias.v:SetTexture(0, 1, 1, 0.9)
    guias.h = guias:CreateTexture(nil, 'OVERLAY')
    guias.h:SetTexture(0, 1, 1, 0.9)

    controlador = CreateFrame('Frame', 'DFEditModeControlador', UIParent)
    controlador:SetScript('OnUpdate', AlActualizar)
    controlador:SetScript('OnKeyDown', function(_, tecla)
        if not seleccionado then return end
        local paso = IsShiftKeyDown() and 10 or 1
        if tecla == 'UP' then Mover(seleccionado, 0, paso)
        elseif tecla == 'DOWN' then Mover(seleccionado, 0, -paso)
        elseif tecla == 'LEFT' then Mover(seleccionado, -paso, 0)
        elseif tecla == 'RIGHT' then Mover(seleccionado, paso, 0)
        elseif tecla == 'ESCAPE' then Seleccionar(nil)
        end
    end)

    barra = CreateFrame('Frame', 'DFEditModeBarra', UIParent)
    barra:SetWidth(760)
    barra:SetHeight(96)
    barra:SetPoint('TOP', 0, -60)
    barra:SetFrameStrata('FULLSCREEN_DIALOG')
    barra:SetFrameLevel(100)
    barra:SetBackdrop(FONDO_DIALOGO)
    barra:EnableMouse(true)
    barra:SetMovable(true)
    barra:SetClampedToScreen(true)
    barra:RegisterForDrag('LeftButton')
    barra:SetScript('OnDragStart', barra.StartMoving)
    barra:SetScript('OnDragStop', barra.StopMovingOrSizing)

    local titulo = barra:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    titulo:SetPoint('TOPLEFT', 16, -14)
    titulo:SetText('Modo edición')

    info = barra:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    info:SetPoint('TOPRIGHT', -16, -16)

    -- Posición y tamaño del elemento elegido, para escribirlos con el teclado
    coordenadas = CreateFrame('Frame', 'DFEditModeCoordenadas', barra)
    coordenadas:SetAllPoints(barra)
    local function Etiqueta(texto, ancla, x)
        local t = coordenadas:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
        t:SetText(texto)
        t:SetPoint('RIGHT', ancla, 'LEFT', x, 0)
        return t
    end
    local function Centro()
        local l, b, w, h = RectRegion(seleccionado)
        return l + w / 2 - UIParent:GetWidth() / 2, b + h / 2 - UIParent:GetHeight() / 2
    end
    local signo = Etiqueta('%', info, -12)
    cajaTam = CajaNumero(coordenadas, 44, function(n)
        if seleccionado then CambiarEscala(seleccionado, n / 100) end
    end)
    cajaTam:SetPoint('RIGHT', signo, 'LEFT', -2, 0)
    local tTam = Etiqueta('Tamaño:', cajaTam, -8)
    cajaY = CajaNumero(coordenadas, 48, function(n)
        if not seleccionado or not RectRegion(seleccionado) then return end
        local _, y = Centro()
        Mover(seleccionado, 0, n - y)
    end)
    cajaY:SetPoint('RIGHT', tTam, 'LEFT', -12, 0)
    local tY = Etiqueta('Y:', cajaY, -8)
    cajaX = CajaNumero(coordenadas, 48, function(n)
        if not seleccionado or not RectRegion(seleccionado) then return end
        local x = Centro()
        Mover(seleccionado, n - x, 0)
    end)
    cajaX:SetPoint('RIGHT', tY, 'LEFT', -12, 0)
    Etiqueta('X:', cajaX, -8)
    coordenadas.x, coordenadas.y, coordenadas.tam = cajaX, cajaY, cajaTam
    coordenadas:Hide()

    local guardar = Boton(barra, 'Guardar', 90, function() Editor:Cerrar(true) end)
    guardar:SetPoint('TOPLEFT', 14, -38)
    local cancelar = Boton(barra, 'Cancelar', 90, function() Editor:Cerrar(false) end)
    cancelar:SetPoint('LEFT', guardar, 'RIGHT', 4, 0)
    local reset = Boton(barra, 'Restablecer todo', 120, function() StaticPopup_Show('DFUI_EDITMODE_RESET') end)
    reset:SetPoint('LEFT', cancelar, 'RIGHT', 4, 0)

    casillaIman = Casilla('DFEditModeIman', barra, 'Imán', function(v) db.iman = v end)
    casillaIman:SetPoint('LEFT', reset, 'RIGHT', 12, 0)
    casillaGrilla = Casilla('DFEditModeGrilla', barra, 'Grilla', function(v)
        db.verGrilla = v
        DibujarGrilla()
    end)
    casillaGrilla:SetPoint('LEFT', casillaIman, 'RIGHT', 50, 0)

    local menos = Boton(barra, '-', 24, function() CambiarGrilla(-1) end)
    menos:SetPoint('LEFT', casillaGrilla, 'RIGHT', 50, 0)
    textoGrilla = barra:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    textoGrilla:SetPoint('LEFT', menos, 'RIGHT', 6, 0)
    textoGrilla:SetText('Grilla:')
    cajaGrilla = CajaNumero(barra, 34, function(n)
        db.grilla = math.max(4, math.min(200, Redondear(n)))
        cajaGrilla:Poner(db.grilla)
        DibujarGrilla()
    end)
    cajaGrilla:SetPoint('LEFT', textoGrilla, 'RIGHT', 6, 0)
    barra.cajaGrilla = cajaGrilla
    local mas = Boton(barra, '+', 24, function() CambiarGrilla(1) end)
    mas:SetPoint('LEFT', cajaGrilla, 'RIGHT', 4, 0)
    casillaEncimar = Casilla('DFEditModeEncimar', barra, 'Barras sin encimar', function(v) db.sinEncimar = v end)
    casillaEncimar:SetPoint('LEFT', mas, 'RIGHT', 12, 0)

    local ayuda = barra:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    ayuda:SetPoint('BOTTOM', 0, 12)
    ayuda:SetText('Clic: seleccionar · Arrastra la cruz del centro para mover · Rueda o esquina: tamaño · Mayús: sin imán y deja encimar · Flechas: 1 px · Clic derecho: restablecer\nPegados (naranja) se mueven juntos solo mientras editas: al guardar todo queda libre (azul), menos los beneficios con el minimapa')

    CrearPanelAuras()
    CrearPanelBarras()
    CrearPanelMisiones()
    CrearPanelChat()
    CrearPanelEstado()
    CrearPanelUnidad()
    CrearPanelGeneral()
    CrearPanelGrupos()
end

local function MostrarPantalla(mostrar)
    for _, f in ipairs({ fondo, guias, barra, controlador }) do
        if mostrar then f:Show() else f:Hide() end
    end
    for _, e in ipairs(ELEMENTOS) do
        if e.mover and not mostrar then e.mover:Hide() end
    end
    if mostrar then
        Sincronizar()
        MostrarGuias()
    end
end

function Editor:Abrir()
    if activo then return end
    if not Iniciar() then return end
    if InCombatLockdown() then
        Aviso('no se puede editar la interfaz en combate.')
        return
    end
    if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then InterfaceOptionsFrame:Hide() end
    if GameMenuFrame and GameMenuFrame:IsShown() then HideUIPanel(GameMenuFrame) end

    -- Los marcos de arena solo se cargan al entrar a una; se cargan para poder ubicarlos
    if not IsAddOnLoaded('Blizzard_ArenaUI') then LoadAddOn('Blizzard_ArenaUI') end
    Enganchar()
    -- Se recuerda dónde estaba cada elemento antes de tocarlo, para poder volver
    for _, e in ipairs(ELEMENTOS) do
        if Marco(e) then CapturarOriginal(e) end
    end
    if not fondo then CrearPantalla() end
    for _, e in ipairs(ELEMENTOS) do
        if Marco(e) and not e.mover then CrearMover(e) end
    end
    copia = Copiar(db.marcos)
    copiaAuras = CopiarAuras()
    copiaBarras = Copiar(db.barras)
    copiaBlizzard = EstadoBarrasBlizzard()
    copiaGargolas = db.gargolas
    copiaMisiones = Copiar(db.misiones)
    copiaChats = Copiar(db.chats)
    copiaEstado = Copiar(db.estado)
    copiaTextos = DF.Textos and DF.Textos.Copiar()
    copiaGrupos = DF.Grupos and DF.Grupos.Copia()
    if DF.Grupos then DF.Grupos.Editando(true) end
    casillaEncimar:SetChecked(db.sinEncimar)
    activo = true
    casillaIman:SetChecked(db.iman)
    casillaGrilla:SetChecked(db.verGrilla)
    cajaGrilla:Poner(db.grilla)
    DibujarGrilla()
    MostrarPantalla(true)
    Seleccionar(nil)
end

-- Pegar un cuadro a otro sirve solo mientras se edita. Al guardar, todo queda libre
-- donde está (así, si uno cambia o se oculta, los demás no se mueven), menos los
-- beneficios con el minimapa y los perjuicios con los beneficios.
Editor.PEGADOS_OK = { buffs = 'minimap', debuffs = 'buffs' }
function Editor.Liberar()
    if not db or InCombatLockdown() then return end
    local nuevos = {}
    for _, e in ipairs(ELEMENTOS) do
        local conf = db.marcos[e.clave]
        local ok = Editor.PEGADOS_OK[e.clave]
        local pegado
        if conf then
            pegado = (conf.pegadoA and conf.pegadoA ~= ok) or (conf.pegado and e.padre ~= ok)
        else
            pegado = e.padre and e.padre ~= ok -- sin posición propia sigue solo a su padre
        end
        if pegado and Marco(e) and Disponible(e) and not Bloqueado(e) then
            local l, b, w, h = RectRegion(e)
            if l then
                local punto, x, y = Anclaje(l, b, w, h)
                nuevos[e.clave] = { punto = punto, x = x, y = y, escala = Redondear(EscalaActual(e), 2) }
            end
        end
    end
    if next(nuevos) then
        for clave, conf in pairs(nuevos) do db.marcos[clave] = conf end
        AplicarTodo()
    end
end

function Editor:Cerrar(guardar)
    if not activo then return end
    TerminarArrastre()
    Seleccionar(nil)
    if not guardar then
        db.marcos = copia
        PonerAuras(copiaAuras)
        db.barras = copiaBarras
        for _, e in ipairs(ELEMENTOS) do
            if e.botones and not db.barras[e.clave] then RestaurarBotones(e) end
        end
        PonerBarrasBlizzard(copiaBlizzard)
        db.gargolas = copiaGargolas
        db.misiones = copiaMisiones
        if not db.misiones.ancho then RestaurarMisiones() end
        FuenteMisiones()
        for _, e in ipairs(ELEMENTOS) do
            if e.chat and not copiaChats[e.clave] then RestaurarChat(e) end
        end
        db.chats = copiaChats
        for _, e in ipairs(ELEMENTOS) do
            if e.estado and not copiaEstado[e.clave] then RestaurarEstado(e) end
        end
        db.estado = copiaEstado
        if DF.Textos then DF.Textos.Restaurar(copiaTextos) end
        if DF.Grupos then DF.Grupos.Restaurar(copiaGrupos) end
        PonerGargolas()
        for _, e in ipairs(ELEMENTOS) do
            if not db.marcos[e.clave] then RestaurarOriginal(e) end
        end
        AplicarTodo()
    end
    if guardar then Editor.Liberar() end
    copia = nil
    activo = false
    if DF.Grupos then DF.Grupos.Editando(false) end
    MostrarPantalla(false)
    Aviso(guardar and 'posiciones guardadas.' or 'cambios descartados.')
end

function Editor:RestablecerTodo()
    db.marcos = Copiar(PREDETERMINADO.marcos)
    db.versionRegiones = nil -- los predeterminados van con la medida vieja: se convierten
    db.todoLibre = nil -- al rato, todo queda libre donde cayó
    db.barras = {}
    db.gargolas = nil
    db.misiones = Copiar(PREDETERMINADO.misiones)
    FuenteMisiones()
    for _, e in ipairs(ELEMENTOS) do
        if e.chat then RestaurarChat(e) end
        if e.estado then RestaurarEstado(e) end
        if EsUnidad(e) and DF.Textos then
            DF.Textos.Poner(e.clave, 'vida', DF.Textos.DEFECTO)
            DF.Textos.Poner(e.clave, 'poder', DF.Textos.DEFECTO)
        end
    end
    PonerGargolas()
    for _, e in ipairs(ELEMENTOS) do
        if e.botones then RestaurarBotones(e) end
    end
    PonerAuras(AURAS_PRED)
    if DF.Grupos then DF.Grupos.Restablecer() end
    -- Con las barras del juego, cada barra vuelve a su lugar sobre el fondo; posturas y
    -- mascota van encima de las barras (en los dos modos)
    local juego = RetailUI_Apagada and RetailUI_Apagada('Barras')
    if juego then
        for _, clave in ipairs(PREDETERMINADO.clavesBarras) do
            if clave ~= 'stance' and clave ~= 'pet' then db.marcos[clave] = nil end
        end
    end
    -- Solo vuelve a su lugar de fábrica lo que no tiene uno predeterminado; lo demás va
    -- directo a su sitio (antes todo saltaba a la fábrica y volvía un instante después)
    for _, e in ipairs(ELEMENTOS) do
        if not db.marcos[e.clave] then RestaurarOriginal(e) end
    end
    Editor.MigrarRegiones()
    AplicarTodo()
    if juego then Editor.VolverAlFondo() end
    ActualizarTextos()
end

function Editor:Alternar()
    if activo then self:Cerrar(true) else self:Abrir() end
end

SLASH_DFUIEDITAR1 = '/editar'
SLASH_DFUIEDITAR2 = '/dfeditar'
SlashCmdList['DFUIEDITAR'] = function() Editor:Alternar() end

-- Botón «Modo edición» en el menú del juego (Esc), justo antes de «Desconectarse»
local botonMenu = CreateFrame('Button', 'GameMenuButtonDFEditar', GameMenuFrame, 'GameMenuButtonTemplate')
botonMenu:SetText('Modo edición')
botonMenu:SetScript('OnClick', function()
    PlaySound('igMainMenuOption')
    HideUIPanel(GameMenuFrame)
    Editor:Abrir()
end)
local function UbicarBotonMenu()
    local _, relativo = GameMenuButtonLogout:GetPoint(1)
    if relativo == botonMenu then return end
    botonMenu:ClearAllPoints()
    botonMenu:SetPoint('TOP', relativo, 'BOTTOM', 0, -1)
    GameMenuButtonLogout:ClearAllPoints()
    GameMenuButtonLogout:SetPoint('TOP', botonMenu, 'BOTTOM', 0, -1)
    if not botonMenu.agrandado then
        botonMenu.agrandado = true
        GameMenuFrame:SetHeight(GameMenuFrame:GetHeight() + botonMenu:GetHeight() + 1)
    end
end
-- Se ubica después del propio OnShow del botón de desconectarse, que lo vuelve a anclar
GameMenuButtonLogout:HookScript('OnShow', UbicarBotonMenu)

-----------------------------------
-- Barras que solo se ven al pasar el mouse

local desvanecer = CreateFrame('Frame')
local espera = 0

-- Si estás escribiendo en el chat. Se mira el foco del teclado y no si la caja
-- se ve, porque con algunos estilos de chat la caja de texto está siempre visible
local escribiendoChat, abiertoHasta = false, 0
local function CajasDeChat()
    local cajas = { ChatFrameEditBox }
    for i = 1, NUM_CHAT_WINDOWS or 10 do cajas[#cajas + 1] = _G['ChatFrame' .. i .. 'EditBox'] end
    return cajas
end
for _, caja in pairs(CajasDeChat()) do
    if caja and caja.HookScript then
        caja:HookScript('OnEditFocusGained', function() escribiendoChat = true end)
        caja:HookScript('OnEditFocusLost', function() escribiendoChat = false end)
    end
end

-- De las ventanas acopladas solo se ve la pestaña elegida (aunque la hayas
-- cambiado mientras el chat estaba oculto); las sueltas, si estaban a la vista
local function DebeVerse(m)
    if GENERAL_CHAT_DOCK and FCFDock_GetSelectedWindow and (m.isDocked or m == ChatFrame1) then
        local elegida = FCFDock_GetSelectedWindow(GENERAL_CHAT_DOCK)
        if elegida then return elegida == m end
    end
    return m.dfOcultoRaton
end

local function RestaurarOcultos(e)
    for _, m in ipairs(MarcosDeChat(e)) do
        if DebeVerse(m) and not m:IsShown() then m:Show() end
        m.dfOcultoRaton = nil
    end
    e.ocultoRaton = nil
end

-- Vuelve a mostrar de inmediato los chats ocultos (por ejemplo al apretar Intro)
local function MostrarChatsYa()
    for _, e in ipairs(ELEMENTOS) do
        if e.chat and (e.ocultoRaton or e.desvanecida) then
            if e.ocultoRaton then RestaurarOcultos(e) end
            for _, m in ipairs(MarcosDeChat(e)) do
                m:SetAlpha(1)
                local pestana = _G[m:GetName() .. 'Tab']
                if pestana then pestana:SetAlpha(1) end
                if m.buttonFrame then m.buttonFrame:SetAlpha(1) end
            end
            e.ocultoRaton = nil
            e.alfaRaton = 1
        end
    end
end

-- Intro abre el chat con ChatFrame_OpenChat: si estaba oculto, se muestra y se le da el foco a la caja
if ChatFrame_OpenChat then
    hooksecurefunc('ChatFrame_OpenChat', function()
        local oculto = false
        for _, e in ipairs(ELEMENTOS) do
            if e.chat and e.ocultoRaton then oculto = true end
        end
        escribiendoChat = true
        abiertoHasta = GetTime() + 0.6
        if not oculto then return end
        MostrarChatsYa()
        local caja = (ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()) or ChatFrameEditBox
        if caja then
            caja:Show()
            caja:SetFocus()
        end
    end)
end
desvanecer:SetScript('OnUpdate', function(_, transcurrido)
    espera = espera + transcurrido
    if espera < 0.1 or not db then return end
    espera = 0
    local cx, cy = Cursor()
    for _, e in ipairs(ELEMENTOS) do
        if e.botones or e.soloRaton then
            local alfa = 1
            if AjustesBarra(e).raton and not activo and not GetCursorInfo() then
                alfa = 0
                local l, b, w, h = RectRegion(e)
                if l and cx >= l - 4 and cx <= l + w + 4 and cy >= b - 4 and cy <= b + h + 4 then alfa = 1 end
            end
            -- Solo toca la transparencia de las barras que usan esta opción (o la usaron)
            if alfa < 1 or e.desvanecida then
                e.desvanecida = alfa < 1
                for _, nombre in ipairs(e.region) do
                    local boton = _G[nombre]
                    if boton then boton:SetAlpha(alfa) end
                end
                if e.clave == 'mainbar' and pUiMainBarArt then pUiMainBarArt:SetAlpha(alfa) end
            end
        elseif e.chat or e.clave == 'quests' then
            local c = e.chat and db.chats[e.clave] or (e.clave == 'quests' and db.misiones)
            local f = _G[e.marco]
            if f and ((c and c.raton) or e.desvanecida) then
                local alfa = 1
                if c and c.raton and not activo and not GetCursorInfo() and (Disponible(e) or e.ocultoRaton) then
                    local l, b, w, h = RectRegion(e)
                    local encima = l and cx >= l - 8 and cx <= l + w + 8 and cy >= b - 8 and cy <= b + h + 30
                    -- El chat se ve mientras escribes
                    local foco = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
                    local nombreFoco = foco and foco.GetName and foco:GetName()
                    local enCaja = nombreFoco and nombreFoco:find('^ChatFrame%d*EditBox') and true
                    -- Si el juego dice quién tiene el foco, eso manda (por si se perdió un aviso)
                    if GetCurrentKeyBoardFocus and not enCaja and GetTime() > abiertoHasta then escribiendoChat = false end
                    local escribiendo = e.chat and (escribiendoChat or enCaja or GetTime() <= abiertoHasta)
                    if not encima and not escribiendo then alfa = 0 end
                end
                -- Aparece y desaparece de a poco
                local actual = e.alfaRaton or f:GetAlpha() or 1
                local nuevo = alfa > actual and math.min(alfa, actual + 0.34) or math.max(alfa, actual - 0.2)
                if nuevo ~= actual or nuevo < 1 then
                    local partes = { f }
                    if e.chat then
                        -- Las ventanas acopladas no son hijas de la primera: cada una se apaga aparte
                        partes = {}
                        for _, m in ipairs(MarcosDeChat(e)) do
                            partes[#partes + 1] = m
                            partes[#partes + 1] = _G[m:GetName() .. 'Tab']
                            partes[#partes + 1] = m.buttonFrame or _G[m:GetName() .. 'ButtonFrame']
                        end
                        if e.chat == 1 then
                            partes[#partes + 1] = ChatFrameMenuButton
                            partes[#partes + 1] = FriendsMicroButton
                        end
                    end
                    for _, parte in pairs(partes) do
                        if parte and parte.SetAlpha then parte:SetAlpha(nuevo) end
                    end
                end
                -- Los iconos dentro de los mensajes (calaveras, estrellas…) no se vuelven
                -- transparentes en este cliente: al terminar de apagarse se ocultan las ventanas
                if e.chat then
                    if nuevo == 0 then
                        for _, m in ipairs(MarcosDeChat(e)) do
                            if m:IsShown() then
                                m.dfOcultoRaton = true
                                m:Hide()
                            end
                        end
                        e.ocultoRaton = true
                    elseif nuevo > 0 and e.ocultoRaton then
                        RestaurarOcultos(e)
                    end
                end
                e.alfaRaton = nuevo
                e.desvanecida = nuevo < 1
            end
        end
    end
end)

-----------------------------------
-- Los cuadros pasaron a medir solo lo que se ve. Las posiciones guardadas se pasan a
-- la medida nueva sin que nada se mueva: se coloca todo con la medida vieja y se vuelve a anotar.
-- Versión 1: jugador, objetivo, minimapa y chats (antes, el marco entero).
-- Versión 2: el foco pisaba el nombre del dibujo del objetivo (posición del objetivo perdida).
-- Versión 3: objetivo y foco miden retrato, barras y nombre (antes, el dibujo o el marco entero).
-- Versión 4: con un margen para el aro del retrato; y sus objetivos miden retrato y barras.
local VERSION_REGIONES = 4
local CAMBIAN = { player = true, target = true, focus = true, tot = true, tof = true, minimap = true }
local function CambioRegion(e)
    return e.chat or CAMBIAN[e.clave]
end

-- viejas: elemento -> región con la que se anotó su posición
local function Remedir(viejas)
    local nuevas = {}
    for e, r in pairs(viejas) do
        nuevas[e] = { e.region, e.margen }
        -- r: la región vieja, o { region = ..., margen = ... }
        e.region, e.margen = r.region or r, r.margen
    end
    AplicarTodo()
    for e, r in pairs(nuevas) do e.region, e.margen = r[1], r[2] end
    local medidas = {}
    for _, e in ipairs(ELEMENTOS) do
        local conf = db.marcos[e.clave]
        if conf and not conf.pegado and not conf.sobreBarras and Marco(e) then
            local l, b, w, h = RectRegion(e)
            if l then medidas[e] = { l, b, w, h } end
        end
    end
    for e, m in pairs(medidas) do
        local conf = db.marcos[e.clave]
        if conf.pegadoA then
            local p = PorClave[conf.pegadoA]
            local pl, pb
            if p and medidas[p] then
                pl, pb = medidas[p][1], medidas[p][2]
            elseif p and Marco(p) then
                pl, pb = RectRegion(p)
            end
            if pl then conf.dx, conf.dy = Redondear(m[1] - pl), Redondear(m[2] - pb) end
        else
            conf.punto, conf.x, conf.y = Anclaje(m[1], m[2], m[3], m[4])
        end
    end
end

function Editor.MigrarRegiones()
    local v = db and (db.versionRegiones or 0)
    if not db or v >= VERSION_REGIONES or InCombatLockdown() then return end
    -- Hace falta que existan las piezas nuevas (se crean al activarse sus módulos)
    if not _G.RetailUIPlayerFrameBackground or not _G.RetailUITargetFrameBackground then return end
    if not (Minimap and (Minimap.Circle or (RetailUI_Apagada and RetailUI_Apagada('Minimapa')))) then return end
    local viejas = {}
    if v == 0 then
        for _, e in ipairs(ELEMENTOS) do
            if CambioRegion(e) then viejas[e] = { e.marco } end
        end
    else
        if v == 1 then
            -- La posición del objetivo se anotó con el dibujo del foco: vuelve a la de fábrica
            local pred = PREDETERMINADO.marcos.target
            db.marcos.target = pred and Copiar(pred) or nil
            if pred and PorClave.target then
                viejas[PorClave.target] = { PorClave.target.marco }
            end
        elseif v == 2 then
            viejas[PorClave.target] = { 'RetailUITargetFrameBackground' }
        end
        if v <= 2 then
            viejas[PorClave.focus] = { PorClave.focus.marco }
        else
            -- Versión 3: las mismas piezas, sin margen
            viejas[PorClave.target] = { region = PorClave.target.region }
            viejas[PorClave.focus] = { region = PorClave.focus.region }
        end
        viejas[PorClave.tot] = { PorClave.tot.marco }
        viejas[PorClave.tof] = { PorClave.tof.marco }
    end
    Remedir(viejas)
    db.versionRegiones = VERSION_REGIONES
end

-- Un predeterminado (anotado con la medida vieja) pasa a la medida nueva
function Editor.ConvertirUno(e)
    local conf = db and db.marcos[e.clave]
    if not conf or conf.pegado or conf.sobreBarras or not CambioRegion(e) or InCombatLockdown() then return end
    local nueva, margen = e.region, e.margen
    e.region, e.margen = { e.marco }, nil
    Aplicar(e)
    e.region, e.margen = nueva, margen
    local l, b, w, h = RectRegion(e)
    if not l then return end
    if conf.pegadoA then
        local p = PorClave[conf.pegadoA]
        local pl, pb
        if p and Marco(p) then pl, pb = RectRegion(p) end
        if pl then conf.dx, conf.dy = Redondear(l - pl), Redondear(b - pb) end
    else
        conf.punto, conf.x, conf.y = Anclaje(l, b, w, h)
    end
end

-- Eventos

local eventos = CreateFrame('Frame')
eventos:RegisterEvent('PLAYER_LOGIN')
eventos:RegisterEvent('PLAYER_ENTERING_WORLD')
eventos:RegisterEvent('PLAYER_REGEN_DISABLED')
eventos:RegisterEvent('PLAYER_REGEN_ENABLED')
eventos:RegisterEvent('ADDON_LOADED')
eventos:SetScript('OnEvent', function(_, evento, arg1)
    if evento == 'PLAYER_LOGIN' or evento == 'PLAYER_ENTERING_WORLD' then
        -- Algunos marcos (como la barra de lanzamiento) se crean al activarse su módulo
        if Iniciar() then
            Enganchar()
            Editor.OrdenarAuras()
            Editor.MigrarRegiones()
            AplicarTodo()
            -- Otra vez cuando los demás módulos terminaron de armar sus marcos
            Reaplicar(1)
            if db.gargolas then PonerGargolas() end
            PrepararFlecha()
        end
    elseif evento == 'PLAYER_REGEN_DISABLED' then
        -- En combate el juego no deja mover la mayoría de estos marcos
        if activo then
            Editor:Cerrar(true)
            Aviso('entraste en combate: se cerró el modo edición y se guardaron los cambios.')
        end
    elseif evento == 'ADDON_LOADED' then
        if arg1 == 'Blizzard_ArenaUI' and Iniciar() then
            Enganchar()
            Aplicar(PorClave.arena)
        end
    elseif evento == 'PLAYER_REGEN_ENABLED' then
        for _, e in ipairs(ELEMENTOS) do
            if pendientes[e.clave] then
                pendientes[e.clave] = nil
                Aplicar(e)
                if e.botones then Editor.OrdenarBotones(e) end
            end
        end
        Editor.SinEncimar()
    end
end)
