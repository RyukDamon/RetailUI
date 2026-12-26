-- Modo edición de RetailUI (por Ryuk)
-- Pantalla aparte, como la de ElvUI: se arrastran los elementos sobre una grilla
-- que sirve de regla, se cambia su tamaño y se pegan a la grilla o a otros marcos.
-- Las posiciones se guardan en el perfil de RetailUI (espacio "EditMode").

local addon = select(2, ...)
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local UF = DF:GetModule('Unitframe', true)

local Editor = {}
DF.EditMode = Editor
-- Compartido entre los archivos del modo edición: S es el estado que cambia (db, activo,
-- aplicando...), I las funciones y tablas que usan los demás archivos
local S, I = {}, {}
Editor.S, Editor.I = S, I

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
    'QuestLogMicroButton', 'SocialsMicroButton', 'LFDMicroButton', 'CollectionsMicroButton',
    'RetailUIColeccionesMicroButton', 'PVPMicroButton',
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
    -- Con la franja del nombre del hechizo, que va debajo y no es hija de la barra
    { clave = 'castbar', nombre = 'Barra de lanzamiento', marco = 'ImprovedUICastBar',
        region = { 'ImprovedUICastBar', 'ImprovedUICastbarNameBackgroundFrame' },
        escala = { 'ImprovedUICastBar', 'ImprovedUICastbarNameBackgroundFrame' } },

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
    -- Panel de combate (Modules\Combate.lua): cuatro partes que se mueven por separado
    { clave = 'combate_poderes', nombre = 'Poderes de combate', marco = 'DFCombatePoderes', libre = true },
    { clave = 'combate_objetivo', nombre = 'Daños en el objetivo', marco = 'DFCombateObjetivo', libre = true },
    { clave = 'combate_foco', nombre = 'Daños en el foco', marco = 'DFCombateFoco', libre = true },
    { clave = 'combate_perjuicios', nombre = 'Perjuicios en ti', marco = 'DFCombatePerjuicios', libre = true },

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
S.activo = false
S.aplicando = false  -- evita que los ganchos reaccionen a los movimientos del propio editor

local Copiar = DF.Herramientas.Copiar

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
    -- Con las barras de Retail apagadas no hay posiciones propias de las barras: cada
    -- una va en su lugar del juego, sobre el fondo (lo mismo que «Restablecer todo»)
    -- Las barras guardan su lugar aparte en cada modo (Retail o del juego)
    clavesBarras = { 'mainbar', 'bar2', 'bar3', 'bar4', 'bar5', 'pet', 'stance', 'micro', 'bags', 'xp', 'rep',
        'salirvehiculo', 'abandonarvehiculo' },
}

local Aviso = DF.Herramientas.Aviso

-- El cuadro de la barra de lanzamiento pasó a incluir el nombre del hechizo (15 más
-- abajo): las posiciones ya guardadas se pasan a la medida nueva para que no se muevan
function Editor.CastbarConNombre(perfil)
    if perfil.castbarConNombre then return end
    perfil.castbarConNombre = true
    local conf = perfil.marcos.castbar
    if not conf then return end
    local alto = 15 * (conf.escala or 1)
    if conf.pegadoA then
        conf.dy = math.floor(conf.dy - alto + 0.5)
    elseif conf.punto and not conf.punto:find('TOP') then
        conf.y = math.floor(conf.y - (conf.punto:find('BOTTOM') and alto or alto / 2) + 0.5)
    end
    -- Lo que iba pegado a ella se mide desde su borde de abajo, que ahora está más abajo
    for _, otro in pairs(perfil.marcos) do
        if otro.pegadoA == 'castbar' then otro.dy = math.floor(otro.dy + alto + 0.5) end
    end
end

local function Iniciar()
    if db then return true end
    if not DF.db then return false end
    local espacio = DF.db:RegisterNamespace('EditMode', {
        profile = { marcos = {}, misiones = {}, grilla = 32, iman = true, verGrilla = true, sinEncimar = true, barras = {}, chats = {}, estado = {},
            auras = { buffs = Copiar(AURAS_PRED.buffs), debuffs = Copiar(AURAS_PRED.debuffs), colapsado = false } }
    })
    db = espacio.profile
    S.db = db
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
    Editor.CastbarConNombre(db)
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
function Editor.Activo() return S.activo end

local Redondear = DF.Herramientas.Redondear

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
    S.aplicando = true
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
    S.aplicando = false
end

local function Colocar(e, l, b)
    local f = Marco(e)
    local ancho, alto = f:GetWidth(), f:GetHeight()
    if f:GetNumPoints() > 1 and not e.mantenerTamano then
        -- El juego o RetailUI le sumaron un anclaje sin quitar el anterior y el
        -- marco quedó estirado: se deja uno solo antes de medirlo
        local punto = { f:GetPoint(1) }
        S.aplicando = true
        Real(f, 'ClearAllPoints')
        Real(f, 'SetPoint', unpack(punto))
        S.aplicando = false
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
    S.aplicando = true
    Real(f, 'ClearAllPoints')
    Real(f, 'SetPoint', 'BOTTOMLEFT', UIParent, 'BOTTOMLEFT', nx, ny)
    -- El de misiones toma su alto de dos anclajes: se le deja el alto que tenía
    if e.mantenerTamano then
        if ancho > 0 then Real(f, 'SetWidth', ancho) end
        if alto > 0 then Real(f, 'SetHeight', alto) end
    end
    S.aplicando = false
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
    S.aplicando = true
    for _, nombre in ipairs(e.escala) do
        if _G[nombre] then Real(_G[nombre], 'SetScale', escala) end
    end
    S.aplicando = false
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
        S.aplicando = true
        -- Plegado o no, el marco guarda su ancho: la flecha no se mueve
        Real(f, 'SetWidth', ancho)
        Real(f, 'SetHeight', alto)
        S.aplicando = false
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
    S.aplicando = true
    if c.ancho then Real(f, 'SetWidth', c.ancho) end
    if c.alto then Real(f, 'SetHeight', c.alto) end
    S.aplicando = false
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
        S.aplicando = true
        Real(f, 'SetWidth', CHAT_PRED.ancho)
        Real(f, 'SetHeight', CHAT_PRED.alto)
        S.aplicando = false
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
    S.aplicando = true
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
    S.aplicando = false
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
    S.aplicando = true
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
    S.aplicando = false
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
    S.aplicando = true
    Real(f, 'ClearAllPoints')
    Real(f, 'SetPoint', 'BOTTOMLEFT', UIParent, 'BOTTOMLEFT', x / k, y / k)
    S.aplicando = false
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
    local ml, techo = Editor.TechoBarras()
    if not ml then return end
    local x = ml + (conf.dx or 0)
    if conf.trasPostura and PorClave.stance and Marco(PorClave.stance) then
        local fin = Editor.FinDePosturas()
        if fin then x = fin + Editor.Separacion() + (conf.dx or 0) end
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
        S.aplicando = true
        Real(f, 'ClearAllPoints')
        Real(f, 'SetPoint', 'BOTTOMLEFT', padre, 'BOTTOMLEFT', conf.dx, conf.dy)
        S.aplicando = false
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
        S.aplicando = true
        for i, nombre in ipairs(e.escala) do
            if _G[nombre] and o.escalas[i] then Real(_G[nombre], 'SetScale', o.escalas[i]) end
        end
        Real(f, 'ClearAllPoints')
        for _, p in ipairs(o.puntos) do Real(f, 'SetPoint', unpack(p)) end
        S.aplicando = false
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
        if db and not InCombatLockdown() and not S.aplicando then
            AplicarTodo()
            -- Una sola vez (o tras restablecer todo): lo que estaba pegado queda libre
            if db.todoLibre ~= 1 and not S.activo then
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
                    if S.aplicando or not db then return end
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
                    if not S.aplicando and db and db.marcos[e.clave] then Seguidores(e) end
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
                        if not S.aplicando and db and db.chats[e.clave] then AplicarChat(e) end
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
                            if not S.aplicando and db and db.estado[e.clave] then AplicarEstado(e) end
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
                if not S.aplicando then AjustarMisiones() end
            end)
        end
    end
end

-- Para los otros archivos del modo edición
I.ESCALA_MAX = ESCALA_MAX
I.ESCALA_MIN = ESCALA_MIN
I.DISTANCIA_IMAN = DISTANCIA_IMAN
I.TAMANOS_GRILLA = TAMANOS_GRILLA
I.ELEMENTOS = ELEMENTOS
I.PorClave = PorClave
I.pendientes = pendientes
I.Copiar = Copiar
I.AURAS_PRED = AURAS_PRED
I.FUENTES = FUENTES
I.PREDETERMINADO = PREDETERMINADO
I.Aviso = Aviso
I.Iniciar = Iniciar
I.Redondear = Redondear
I.Real = Real
I.Rect = Rect
I.Marco = Marco
I.Disponible = Disponible
I.RectRegion = RectRegion
I.Colocar = Colocar
I.Anclaje = Anclaje
I.PadreDe = PadreDe
I.EstaPegado = EstaPegado
I.EsDescendiente = EsDescendiente
I.Encima = Encima
I.Bloqueado = Bloqueado
I.CapturarOriginal = CapturarOriginal
I.PonerEscala = PonerEscala
I.EscalaActual = EscalaActual
I.FuenteMisiones = FuenteMisiones
I.RestaurarMisiones = RestaurarMisiones
I.MarcosDeChat = MarcosDeChat
I.AplicarChat = AplicarChat
I.RestaurarChat = RestaurarChat
I.PartesEstado = PartesEstado
I.AplicarEstado = AplicarEstado
I.RestaurarEstado = RestaurarEstado
I.Aplicar = Aplicar
I.AplicarHijos = AplicarHijos
I.AplicarTodo = AplicarTodo
I.Guardar = Guardar
I.Despegar = Despegar
I.RestaurarOriginal = RestaurarOriginal
I.Reaplicar = Reaplicar
I.Enganchar = Enganchar
