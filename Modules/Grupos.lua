-- Marcos de grupo y de banda (los de la carpeta Bandas) manejados desde el modo edición:
-- cada uno tiene su propio lugar, tamaño de ventana, tamaño de cuadros y opciones.
-- El juego muestra uno u otro según estés en grupo o en banda.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Grupos = {}
DF.Grupos = Grupos

-- Opción nuestra -> opción del perfil de los marcos de banda
local OPCIONES = {
    cuadroAncho = 'frameWidth',
    cuadroAlto = 'frameHeight',
    horizontal = 'horizontalGroups',
    juntos = 'keepGroupsTogether',
    orden = 'sortBy',
    mascotas = 'displayPets',
    tanques = 'displayMainTankAndAssist',
    poder = 'displayPowerBar',
    colorClase = 'useClassColors',
    textoVida = 'healthText',
    bordes = 'displayBorder',
    perjuicios = 'displayNonBossDebuffs',
    soloDisipables = 'displayOnlyDispellableDebuffs',
    prediccion = 'displayHealPrediction',
    amenaza = 'displayAggroHighlight',
}
Grupos.OPCIONES = OPCIONES

local function Base()
    return {
        activado = true, ancho = 160, alto = 200,
        cuadroAncho = 72, cuadroAlto = 36, horizontal = false, juntos = false, orden = 'group',
        mascotas = false, tanques = true, poder = true, colorClase = true, textoVida = 'perc',
        bordes = true, perjuicios = true, soloDisipables = false, prediccion = true, amenaza = true,
        raton = false,
    }
end

local PREDETERMINADO = { grupo = Base(), banda = Base() }
PREDETERMINADO.banda.ancho, PREDETERMINADO.banda.alto = 380, 360
PREDETERMINADO.banda.juntos = true
Grupos.PREDETERMINADO = PREDETERMINADO

-- Lugar de fábrica de cada marco (el editor lo guarda aparte cuando se mueve)
local LUGAR = {
    grupo = { 'TOPLEFT', UIParent, 'TOPLEFT', 30, -250 },
    banda = { 'TOPLEFT', UIParent, 'TOPLEFT', 30, -200 },
}

local db
local pendiente = false
local aplicando = false
local editando = false

local Copiar = DF.Herramientas.Copiar

-----------------------------------
-- Soportes: marcos invisibles que el editor mueve; los marcos reales van pegados a ellos

local soportes = {}

local function CrearSoporte(modo, nombre)
    local s = CreateFrame('Frame', nombre, UIParent)
    s:SetWidth(PREDETERMINADO[modo].ancho)
    s:SetHeight(PREDETERMINADO[modo].alto)
    s:SetPoint(unpack(LUGAR[modo]))
    s.modo = modo
    s.cuadros = {}
    soportes[modo] = s
    return s
end
CrearSoporte('grupo', 'DFMarcoGrupo')
CrearSoporte('banda', 'DFMarcoBanda')

function Grupos.Ajustes(modo)
    if not db then return nil end
    if modo then return db[modo] end
    return db
end

-- 'banda' en banda; 'grupo' en grupo o solo
function Grupos.Modo()
    if GetNumRaidMembers and GetNumRaidMembers() > 0 then return 'banda' end
    return 'grupo'
end

-----------------------------------
-- Vista previa en el modo edición: cuadros de ejemplo del tamaño elegido

local COLORES = {
    { 0.78, 0.61, 0.43 }, { 0.96, 0.55, 0.73 }, { 0.67, 0.83, 0.45 }, { 1, 0.96, 0.41 },
    { 1, 1, 1 }, { 0.77, 0.12, 0.23 }, { 0, 0.44, 0.87 }, { 0.41, 0.8, 0.94 },
    { 0.58, 0.51, 0.79 }, { 1, 0.49, 0.04 },
}

local function Cuadro(s, i)
    local c = s.cuadros[i]
    if c then return c end
    c = CreateFrame('Frame', nil, s)
    c:SetFrameStrata('MEDIUM')
    c.fondo = c:CreateTexture(nil, 'BACKGROUND')
    c.fondo:SetAllPoints()
    c.fondo:SetTexture(0.08, 0.08, 0.08, 0.85)
    c.vida = c:CreateTexture(nil, 'BORDER')
    c.vida:SetPoint('TOPLEFT', 1, -1)
    c.vida:SetPoint('BOTTOMRIGHT', -1, 1)
    c.vida:SetTexture('Interface\\TargetingFrame\\UI-StatusBar')
    c.poder = c:CreateTexture(nil, 'ARTWORK')
    c.poder:SetPoint('BOTTOMLEFT', 1, 1)
    c.poder:SetPoint('BOTTOMRIGHT', -1, 1)
    c.poder:SetHeight(6)
    c.poder:SetTexture(0, 0.45, 0.95, 0.9)
    c.nombre = c:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    c.nombre:SetPoint('TOPLEFT', 4, -3)
    c.vidaTexto = c:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    c.vidaTexto:SetPoint('CENTER', 0, -2)
    s.cuadros[i] = c
    return c
end

local TEXTO_VIDA = { perc = '85%', health = '21400', losthealth = '-3800', none = '' }

function Grupos.Previa(modo)
    local s = soportes[modo]
    local c = db and db[modo]
    for _, cuadro in ipairs(s.cuadros) do cuadro:Hide() end
    if not editando or not c then return end
    local w, h = c.cuadroAncho, c.cuadroAlto
    local total = modo == 'grupo' and 5 or 25
    local porGrupo = 5
    local x, y, n = 0, 0, 0
    local ancho, alto = s:GetWidth(), s:GetHeight()
    for i = 1, total do
        -- En banda con grupos juntos, cada grupo empieza columna (o fila) nueva
        if i > 1 and ((modo == 'banda' and c.juntos and (i - 1) % porGrupo == 0)) then
            if c.horizontal then x, y = 0, y + h + 4 else x, y = x + w + 4, 0 end
        end
        if c.horizontal then
            if x + w > ancho + 0.5 then x, y = 0, y + h end
        else
            if y + h > alto + 0.5 then x, y = x + w, 0 end
        end
        if x + w > ancho + 0.5 or y + h > alto + 0.5 then break end
        n = n + 1
        local q = Cuadro(s, n)
        q:SetWidth(w)
        q:SetHeight(h)
        q:ClearAllPoints()
        q:SetPoint('TOPLEFT', s, 'TOPLEFT', x, -y)
        local color = c.colorClase and COLORES[(i - 1) % #COLORES + 1] or { 0, 0.8, 0 }
        q.vida:SetVertexColor(color[1], color[2], color[3], 0.9)
        if c.poder then q.poder:Show() else q.poder:Hide() end
        q.nombre:SetText('Jugador ' .. i)
        q.vidaTexto:SetText(TEXTO_VIDA[c.textoVida] or '')
        q:Show()
        if c.horizontal then x = x + w else y = y + h end
    end
end

function Grupos.Editando(si)
    editando = si and true or false
    Grupos.Previa('grupo')
    Grupos.Previa('banda')
end

-----------------------------------
-- Marcos reales

local function Listo()
    return db and CompactRaidFrameManager and CompactRaidFrameManager.containerResizeFrame
        and HasLoadedCUFProfiles and HasLoadedCUFProfiles() and GetActiveRaidProfile and GetActiveRaidProfile()
end

-- El contenedor de la banda va pegado al soporte del modo actual, con su tamaño
local AFUERA_X, AFUERA_Y = 4, 7
function Grupos.Anclar()
    if not Listo() then return end
    if InCombatLockdown() then pendiente = true return end
    local m = CompactRaidFrameManager
    local r = m.containerResizeFrame
    local s = soportes[Grupos.Modo()]
    aplicando = true
    m.dynamicContainerPosition = false
    r:ClearAllPoints()
    r:SetPoint('TOPLEFT', s, 'TOPLEFT', -AFUERA_X, AFUERA_Y)
    r:SetWidth(s:GetWidth() + AFUERA_X * 2)
    r:SetHeight(s:GetHeight() + AFUERA_Y * 2)
    m.container:SetWidth(s:GetWidth())
    if CompactRaidFrameManager_ResizeFrame_UpdateContainerSize then
        CompactRaidFrameManager_ResizeFrame_UpdateContainerSize(m)
    end
    aplicando = false
end

-- Pasa nuestras opciones del modo actual al perfil de los marcos de banda
function Grupos.Aplicar()
    if not Listo() then return end
    if InCombatLockdown() then pendiente = true return end
    if aplicando then return end
    local modo = Grupos.Modo()
    local c = db[modo]
    aplicando = true
    -- Grupo desactivado: vuelven los marcos de grupo clásicos del juego
    local estilo = db.grupo.activado and '1' or '0'
    local cambioEstilo = CUF_CVar:GetValue('useCompactPartyFrames') ~= estilo
    CUF_CVar:SetValue('useCompactPartyFrames', estilo)
    local perfil = GetActiveRaidProfile()
    local cambio = false
    local function Poner(opcion, valor)
        if GetRaidProfileOption(perfil, opcion) ~= valor then
            SetRaidProfileOption(perfil, opcion, valor)
            cambio = true
        end
    end
    for campo, opcion in pairs(OPCIONES) do
        local v = c[campo]
        if v == nil then v = PREDETERMINADO[modo][campo] end
        if modo == 'grupo' and campo == 'juntos' then v = false end
        Poner(opcion, v)
    end
    Poner('shown', modo == 'grupo' or db.banda.activado and true or false)
    Poner('locked', true)
    -- Sin cambios de perfil automáticos (por tamaño de grupo, talentos, JcJ o JcE): siempre el mismo aspecto
    for _, n in ipairs({ '2Players', '3Players', '5Players', '10Players', '15Players', '25Players', '40Players', 'PvP', 'PvE', 'Spec1', 'Spec2' }) do
        if GetRaidProfileOption(perfil, 'autoActivate' .. n) then Poner('autoActivate' .. n, false) end
    end
    if cambio and CompactUnitFrameProfiles_ApplyCurrentSettings then
        CompactUnitFrameProfiles_ApplyCurrentSettings()
    end
    if cambioEstilo then
        if RaidOptionsFrame_UpdatePartyFrames then RaidOptionsFrame_UpdatePartyFrames() end
        if CompactRaidFrameManager_UpdateShown then CompactRaidFrameManager_UpdateShown(CompactRaidFrameManager) end
        if CompactRaidFrameManager_UpdateContainerVisibility then CompactRaidFrameManager_UpdateContainerVisibility() end
    end
    aplicando = false
    Grupos.Anclar()
end

-- Tamaño de la ventana del marco (lo que ocupan sus cuadros)
function Grupos.Medir(modo, ancho, alto)
    if not db then return end
    local s = soportes[modo]
    ancho = math.floor(math.max(40, math.min(1200, ancho)) + 0.5)
    alto = math.floor(math.max(30, math.min(1000, alto)) + 0.5)
    db[modo].ancho, db[modo].alto = ancho, alto
    -- El lugar lo mantiene el modo edición (deja fija la esquina superior izquierda)
    s:SetWidth(ancho)
    s:SetHeight(alto)
    Grupos.Previa(modo)
    if modo == Grupos.Modo() then Grupos.Anclar() end
end

function Grupos.Cambiar(modo, campo, valor)
    if not db then return end
    db[modo][campo] = valor
    Grupos.Previa(modo)
    if campo == 'activado' or modo == Grupos.Modo() then Grupos.Aplicar() end
end

-- Lo devuelve todo a como viene (solo las opciones; el lugar lo restablece el editor)
function Grupos.Restablecer(modo)
    if not db then return end
    for _, m in ipairs(modo and { modo } or { 'grupo', 'banda' }) do
        db[m] = Copiar(PREDETERMINADO[m])
        Grupos.Medir(m, db[m].ancho, db[m].alto)
    end
    Grupos.Aplicar()
end

-- Para Cancelar en el modo edición
function Grupos.Copia()
    return db and { grupo = Copiar(db.grupo), banda = Copiar(db.banda) }
end

function Grupos.Restaurar(c)
    if not db or not c then return end
    db.grupo, db.banda = c.grupo, c.banda
    for _, m in ipairs({ 'grupo', 'banda' }) do
        local s = soportes[m]
        s:SetWidth(db[m].ancho)
        s:SetHeight(db[m].alto)
        Grupos.Previa(m)
    end
    Grupos.Aplicar()
end

-----------------------------------
-- Banda «solo al pasar el ratón»: se toca únicamente la transparencia, que se puede
-- cambiar en combate (ocultar de verdad los marcos protegidos, no)

local oculta, espera = false, 0

local function AlfaBanda(transcurrido)
    espera = espera + transcurrido
    local contenedor = CompactRaidFrameContainer
    if espera < 0.1 or not db or not contenedor then return end
    espera = 0
    local alfa = 1
    if db.banda.raton and not editando and Grupos.Modo() == 'banda' then
        -- Con un margen alrededor de la ventana (arriba, el nombre de los grupos)
        if not MouseIsOver(soportes.banda, 20, -8, -8, 8) then alfa = 0 end
    end
    if alfa == 0 or oculta then
        contenedor:SetAlpha(alfa)
        oculta = alfa == 0
    end
end
CreateFrame('Frame'):SetScript('OnUpdate', function(_, transcurrido) AlfaBanda(transcurrido) end)

-----------------------------------
-- En combate, dentro de una banda de 10, 20 o 25, se ocultan los grupos que no entran
-- (los suplentes). Lo hace el controlador seguro del juego, que sí puede en combate

local ocultos = {}

local function LimiteGrupos()
    if not GetInstanceInfo then return 8 end
    local _, tipo, _, _, maximo = GetInstanceInfo()
    if tipo ~= 'raid' or not maximo or maximo <= 0 then return 8 end
    return math.ceil(maximo / 5)
end

function Grupos.LimitarCombate()
    if not RegisterStateDriver then return end
    -- En combate no se puede cambiar nada: se revisa al salir
    if InCombatLockdown() then pendiente = true return end
    local limite = LimiteGrupos()
    for g = 1, 8 do
        local f = _G['CompactRaidGroup' .. g]
        if f then
            -- Fuera de combate solo está visible si el grupo tiene a alguien
            if g > limite and f:IsShown() then
                if not ocultos[g] then
                    RegisterStateDriver(f, 'visibility', '[combat] hide; show')
                    ocultos[g] = true
                end
            elseif ocultos[g] then
                UnregisterStateDriver(f, 'visibility')
                ocultos[g] = nil
            end
        end
    end
end

-----------------------------------
-- Inicio

local function Enganchar()
    -- Cada vez que los marcos de banda se recolocan solos, vuelven a su soporte
    local function Volver()
        if not aplicando then Grupos.Anclar() end
    end
    for _, nombre in ipairs({ 'CompactRaidFrameManager_ResizeFrame_LoadPosition', 'CompactRaidFrameManager_UpdateContainerBounds' }) do
        if _G[nombre] then hooksecurefunc(nombre, Volver) end
    end
    -- Si el juego cambia de perfil (por ejemplo, al entrar a una banda de 25), se vuelven a poner los nuestros
    if CompactUnitFrameProfiles_ActivateRaidProfile then
        hooksecurefunc('CompactUnitFrameProfiles_ActivateRaidProfile', function()
            if not aplicando then Grupos.Aplicar() end
        end)
    end
    -- Cada vez que se reparten los grupos se revisa cuáles sobran en combate
    if CompactRaidFrameContainer_LayoutFrames then
        hooksecurefunc('CompactRaidFrameContainer_LayoutFrames', Grupos.LimitarCombate)
    end
    -- El botón de desbloquear del panel de banda ahora abre el modo edición
    local boton = CompactRaidFrameManagerDisplayFrameLockedModeToggle
    if boton then
        boton:SetScript('OnClick', function()
            if DF.EditMode then DF.EditMode:Abrir() end
        end)
    end
    if CompactRaidFrameManager_UnlockContainer then
        hooksecurefunc('CompactRaidFrameManager_UnlockContainer', function(m)
            if m and m.containerResizeFrame then m.containerResizeFrame:Hide() end
        end)
    end
end

local function Iniciar()
    if db or not DF.db then return end
    local espacio = DF.db:RegisterNamespace('Grupos', { profile = Copiar(PREDETERMINADO) })
    db = espacio.profile
    for _, m in ipairs({ 'grupo', 'banda' }) do
        for k, v in pairs(PREDETERMINADO[m]) do
            if db[m][k] == nil then db[m][k] = v end
        end
        soportes[m]:SetWidth(db[m].ancho)
        soportes[m]:SetHeight(db[m].alto)
    end
    Enganchar()
end

local eventos = CreateFrame('Frame')
eventos:RegisterEvent('PLAYER_LOGIN')
eventos:RegisterEvent('PLAYER_ENTERING_WORLD')
eventos:RegisterEvent('PARTY_MEMBERS_CHANGED')
eventos:RegisterEvent('RAID_ROSTER_UPDATE')
eventos:RegisterEvent('PLAYER_REGEN_ENABLED')
eventos:RegisterEvent('PLAYER_DIFFICULTY_CHANGED')
eventos:SetScript('OnEvent', function(_, evento)
    if evento == 'PLAYER_LOGIN' then
        Iniciar()
        return
    end
    if evento == 'PLAYER_REGEN_ENABLED' and not pendiente then return end
    pendiente = false
    Grupos.Aplicar()
    Grupos.LimitarCombate()
end)
