-- Buscador de mazmorras dentro del Buscador de grupo (Buscador.lua), como en Retail.
-- Usa las piezas del buscador de 3.3.5 (LFDQueueFrame): roles, tipo, lista de mazmorras
-- específicas, recompensas, botón de buscar y los avisos (desertor, espera, seguir el grupo).
-- Aquí solo se mueven y se visten con el arte de Retail; lo que hacen es lo del juego.
-- Se puede quitar este archivo.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local B = DF.Buscador
local Q = LFDQueueFrame

-- Fallo del juego (LFDFrame.lua de 3.3.5): con más de dos recompensas, la ventana de «grupo listo»
-- crea la casilla nueva con la plantilla escrita sin comillas (una variable que no existe), así que
-- sale sin icono y da el error «SetPortraitToTexture(): Couldn't find texture named '(null)'».
-- Con la variable puesta al nombre de la plantilla, la casilla se crea bien.
if LFDDungeonReadyRewardTemplate == nil then LFDDungeonReadyRewardTemplate = 'LFDDungeonReadyRewardTemplate' end
if not (B and Q) then return end

local NIVEL = SHOW_LFD_LEVEL or 15

-- Medidas del lado derecho de PVEFrame (LFDFrame.xml de Retail), desde la esquina del panel
local CAJA = { 6, -146, -6, 26 }      -- recuadro de la descripción y de la lista
local ROLES = { 50, -46 }             -- primer rol (tanque)

local ROLES_RETAIL = {
    LFDQueueFrameRoleButtonTank = 'tanque', LFDQueueFrameRoleButtonHealer = 'sanador',
    LFDQueueFrameRoleButtonDPS = 'dano', LFDQueueFrameRoleButtonLeader = 'lider',
}

local function Invisible(x)
    if x and x.SetAlpha then x:SetAlpha(0) end
end

-- Rol con el icono de Retail: apagado si la clase no puede hacerlo, gris si está bloqueado un rato
local function PintarRol(b)
    local nombre = b and b.GetName and b:GetName()
    local pieza = nombre and ROLES_RETAIL[nombre]
    if not pieza then return end
    local t = b:GetNormalTexture()
    if t then
        B.Poner(t, pieza .. (b.permDisabled and 'Apagado' or ''))
        if t.SetDesaturated then t:SetDesaturated(false) end
        local encendido = B.Encendido(b) or b.permDisabled
        t:SetVertexColor(encendido and 1 or 0.6, encendido and 1 or 0.6, encendido and 1 or 0.6)
    end
    if b.cover then b.cover:Hide() end
end

local function VestirRoles()
    local primero = LFDQueueFrameRoleButtonTank
    if not primero then return end
    primero:ClearAllPoints()
    primero:SetPoint('TOPLEFT', Q, 'TOPLEFT', ROLES[1], ROLES[2])
    for nombre in pairs(ROLES_RETAIL) do
        local b = _G[nombre]
        if b then
            b:SetWidth(48); b:SetHeight(48)
            Invisible(b.background)
            if b.cover then b.cover:SetAlpha(0) end
            PintarRol(b)
        end
    end
    if hooksecurefunc then
        for _, fn in ipairs({ 'LFG_PermanentlyDisableRoleButton', 'LFG_DisableRoleButton', 'LFG_EnableRoleButton' }) do
            if _G[fn] then hooksecurefunc(fn, PintarRol) end
        end
    end
end

-- Fondo del recuadro. El juego lo cambia desde varios sitios (al elegir el tipo, al llegar la
-- información del servidor y al mostrarse la descripción, este último desde su XML, donde no se
-- puede enganchar). En vez de pelearle cada cambio, su textura queda invisible y la nuestra copia
-- la imagen que elige; el papel claro de la aleatoria normal se cambia por la oscura de Retail.
local PAPEL = 'interface\\lfgframe\\ui-lfg-background-questpaper'
local OSCURA = 'Interface\\LFGFrame\\UI-LFG-BACKGROUND-RANDOMDUNGEON'
local fondo, rutaFondo

local function Fondo(ruta)
    if not fondo then return end
    ruta = ruta or (LFDQueueFrameBackground and LFDQueueFrameBackground:GetTexture())
    if type(ruta) ~= 'string' or ruta == '' then return end
    local clave = ruta:lower():gsub('/', '\\'):gsub('%.blp$', '')
    if clave == PAPEL then ruta = OSCURA end
    if ruta ~= rutaFondo then
        rutaFondo = ruta
        fondo:SetTexture(ruta)
    end
end

local function CrearFondo()
    local t = LFDQueueFrameBackground
    if not t or fondo then return end
    fondo = Q:CreateTexture(nil, 'BACKGROUND')
    fondo:SetPoint('TOPLEFT', Q, 'TOPLEFT', CAJA[1], CAJA[2])
    fondo:SetPoint('BOTTOMRIGHT', Q, 'BOTTOMRIGHT', CAJA[3], CAJA[4])
    -- 326 de ancho de una imagen de 512; el alto, entero
    fondo:SetTexCoord(0, 326 / 512, 0, 1)
    t:SetAlpha(0)
    -- Cada vez que el juego cambia su fondo, venga de donde venga
    if hooksecurefunc then hooksecurefunc(t, 'SetTexture', function(_, ruta) Fondo(ruta) end) end
    Fondo()
end

-- Textos del recuadro en blanco y dorado sobre el fondo oscuro
local function Textos()
    local base = 'LFDQueueFrameRandomScrollFrameChildFrame'
    for _, n in ipairs({ 'Description', 'RewardsDescription', 'PUGDescription', 'MoneyLabel', 'XPLabel' }) do
        local t = _G[base .. n]
        if t and t.SetTextColor then t:SetTextColor(1, 1, 1); if t.SetShadowColor then t:SetShadowColor(0, 0, 0, 1); t:SetShadowOffset(1, -1) end end
    end
    for _, n in ipairs({ 'Title', 'RewardsLabel' }) do
        local t = _G[base .. n]
        if t and t.SetTextColor then t:SetTextColor(1, 0.82, 0) end
    end
end

-----------------------------------
-- Espera: «Desertor» (no deja usar el buscador) o la espera de la mazmorra aleatoria (no deja
-- apuntarse a otra aleatoria; a las específicas sí). Lo pone el servidor al salir de la cola o
-- abandonar el grupo. Junto al botón sale un reloj con lo que falta, y el botón se apaga
-- mientras no se puede (salir de la cola sigue funcionando).

local function Espera()
    local ahora = GetTime()
    local d = GetLFGDeserterExpiration and GetLFGDeserterExpiration()
    if d and d > ahora then return 'desertor', d - ahora end
    local c = GetLFGRandomCooldownExpiration and GetLFGRandomCooldownExpiration()
    if c and c > ahora then return 'aleatoria', c - ahora end
end

-- 754 -> «12:34»; 4000 -> «1:06:40»
local function Reloj(s)
    s = math.ceil(s)
    local h, m = math.floor(s / 3600), math.floor(s % 3600 / 60)
    if h > 0 then return string.format('%d:%02d:%02d', h, m, s % 60) end
    return string.format('%d:%02d', m, s % 60)
end
B.Reloj = Reloj

-- ¿La espera impide lo que está elegido? (Q.type es un número en las aleatorias)
local function Bloqueado()
    local tipo = Espera()
    return tipo == 'desertor' or (tipo == 'aleatoria' and type(Q.type) == 'number'), tipo
end

local function EnCola()
    local modo = GetLFGMode and GetLFGMode()
    return modo == 'queued' or modo == 'rolecheck' or modo == 'proposal'
end

local function AjustarBoton()
    local b = LFDQueueFrameFindGroupButton
    if b and not EnCola() and Bloqueado() then b:Disable() end
end

local function CrearEspera(boton)
    local e = CreateFrame('Frame', nil, Q)
    e:SetHeight(22); e:SetWidth(84)
    e:SetPoint('LEFT', boton, 'RIGHT', 6, 0)
    e:EnableMouse(true)
    e.icono = e:CreateTexture(nil, 'ARTWORK')
    e.icono:SetWidth(18); e.icono:SetHeight(18)
    e.icono:SetPoint('LEFT')
    e.icono:SetTexture('Interface\\Icons\\INV_Misc_PocketWatch_01')
    e.icono:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    e.texto = e:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
    e.texto:SetPoint('LEFT', e.icono, 'RIGHT', 4, 0)
    e.texto:SetTextColor(1, 0.25, 0.25)
    e:Hide()
    e:SetScript('OnEnter', function(self)
        local tipo, falta = Espera()
        if not tipo then return end
        GameTooltip:SetOwner(self, 'ANCHOR_TOP')
        if tipo == 'desertor' then
            GameTooltip:SetText('Desertor', 1, 0.1, 0.1)
            GameTooltip:AddLine('No puedes usar el buscador de mazmorras hasta que pase.', 1, 1, 1, true)
        else
            GameTooltip:SetText('Espera de mazmorra aleatoria', 1, 0.82, 0)
            GameTooltip:AddLine('No puedes apuntarte a otra mazmorra aleatoria hasta que pase. A las mazmorras específicas sí.', 1, 1, 1, true)
        end
        GameTooltip:AddLine('Falta: ' .. Reloj(falta), 1, 0.25, 0.25)
        GameTooltip:Show()
    end)
    e:SetScript('OnLeave', function() GameTooltip:Hide() end)
    Q.dfEspera = e
    -- Cada medio segundo: el reloj, y el botón se vuelve a encender justo al terminar
    local paso, antes = 1, nil
    local vigia = CreateFrame('Frame', nil, Q)
    vigia:SetScript('OnUpdate', function(_, dt)
        paso = paso + (dt or 0)
        if paso < 0.5 then return end
        paso = 0
        local tipo, falta = Espera()
        if tipo then
            e.texto:SetText(Reloj(falta))
            if tipo == 'desertor' then e.texto:SetTextColor(1, 0.25, 0.25) else e.texto:SetTextColor(1, 0.6, 0.1) end
            e:Show()
        else
            e:Hide()
        end
        local ahora = Bloqueado() and true or false
        if ahora ~= antes then
            antes = ahora
            if LFDQueueFrameFindGroupButton_Update then pcall(LFDQueueFrameFindGroupButton_Update) end
            AjustarBoton()
        end
    end)
    if hooksecurefunc and LFDQueueFrameFindGroupButton_Update then
        hooksecurefunc('LFDQueueFrameFindGroupButton_Update', AjustarBoton)
    end
    -- Al cambiar de tipo (aleatoria / específicas) cambia si la espera bloquea
    if hooksecurefunc and LFDQueueFrame_SetType then
        hooksecurefunc('LFDQueueFrame_SetType', function() antes = nil; paso = 1 end)
    end
    boton:HookScript('OnEnter', function(self)
        local bloqueado, tipo = Bloqueado()
        if not bloqueado or EnCola() then return end
        GameTooltip:SetOwner(self, 'ANCHOR_TOP')
        GameTooltip:SetText(tipo == 'desertor' and 'Eres desertor' or 'Espera de mazmorra aleatoria', 1, 0.1, 0.1)
        local _, falta = Espera()
        GameTooltip:AddLine('Podrás apuntarte en ' .. Reloj(falta) .. '.', 1, 1, 1, true)
        GameTooltip:Show()
    end)
    boton:HookScript('OnLeave', function() GameTooltip:Hide() end)
end

local function Crear(panel)
    -- Fondo azul de los roles (UI-LFG-BlueBG, 512 de ancho: se ven 336)
    local azul = panel:CreateTexture(nil, 'BACKGROUND')
    azul:SetTexture(B.RUTA .. 'FondoRoles')
    azul:SetTexCoord(0, 336 / 512, 0, 1)
    azul:SetPoint('TOPLEFT', panel, 'TOPLEFT', 2, -25)
    azul:SetWidth(336); azul:SetHeight(128)
    -- Las piezas del buscador del juego, dentro del panel
    Q:SetParent(panel)
    Q:ClearAllPoints()
    Q:SetAllPoints(panel)
    Q:SetFrameLevel(panel:GetFrameLevel() + 1)
    Q:Show()
    Invisible(LFDQueueFrameLayout)
    if LFDQueueFrameTitleText then LFDQueueFrameTitleText:Hide() end
    for _, n in ipairs({ 'LFDQueueFrameRandomScrollFrameScrollBackground', 'LFDQueueFrameRandomScrollFrameScrollBackgroundTopLeft',
        'LFDQueueFrameRandomScrollFrameScrollBackgroundBottomRight', 'LFDQueueFrameSpecificListScrollFrameScrollBackgroundTopLeft',
        'LFDQueueFrameSpecificListScrollFrameScrollBackgroundBottomRight' }) do
        Invisible(_G[n])
    end
    -- Recuadro con el borde hundido de Retail
    local caja = CreateFrame('Frame', nil, Q)
    caja:SetPoint('TOPLEFT', Q, 'TOPLEFT', CAJA[1], CAJA[2])
    caja:SetPoint('BOTTOMRIGHT', Q, 'BOTTOMRIGHT', CAJA[3], CAJA[4])
    caja:SetFrameLevel(Q:GetFrameLevel() + 6)
    if DF.Herramientas.Borde9 then DF.Herramientas.Borde9(caja, 'interior') end
    CrearFondo()
    Textos()
    if hooksecurefunc and LFDQueueFrameRandom_UpdateFrame then hooksecurefunc('LFDQueueFrameRandom_UpdateFrame', Textos) end
    VestirRoles()
    -- Tipo: el desplegable del juego con el aspecto de Retail
    local dd = LFDQueueFrameTypeDropDown
    if dd then
        -- Como en Retail: recuadro de 180 que empieza en x 131 y baja hasta 287 desde abajo
        -- (el soporte queda 12 píxeles dentro del marco del desplegable)
        if UIDropDownMenu_SetWidth then UIDropDownMenu_SetWidth(dd, 180, 24) end
        dd:ClearAllPoints()
        dd:SetPoint('TOPLEFT', Q, 'TOPLEFT', 131 - 12, -114)
        B.VestirDesplegable(dd)
        local nombre = LFDQueueFrameTypeDropDownName
        if nombre then
            nombre:SetText('Tipo:')
            nombre:SetTextColor(1, 0.82, 0)
            nombre:ClearAllPoints()
            nombre:SetPoint('RIGHT', dd, 'LEFT', 12 - 10, 2)
            nombre:SetJustifyH('RIGHT')
        end
    end
    -- Aleatoria: la descripción y las recompensas dentro del recuadro
    local sf = LFDQueueFrameRandomScrollFrame
    if sf then
        sf:ClearAllPoints()
        sf:SetPoint('TOPLEFT', Q, 'TOPLEFT', CAJA[1] + 4, CAJA[2] - 6)
        sf:SetPoint('BOTTOMRIGHT', Q, 'BOTTOMRIGHT', CAJA[3] - 26, CAJA[4] + 6)
    end
    -- Específicas: la lista de 15 filas dentro del recuadro
    if LFDQueueFrameSpecificListButton1 then
        LFDQueueFrameSpecificListButton1:ClearAllPoints()
        LFDQueueFrameSpecificListButton1:SetPoint('TOPLEFT', Q, 'TOPLEFT', CAJA[1] + 8, CAJA[2] - 8)
    end
    -- Los avisos (desertor, espera, seguir con el grupo) tapan el recuadro. El juego les vuelve a
    -- poner su nivel (11) cada vez que los actualiza, y quedaban debajo del borde del recuadro:
    -- se suben otra vez al mostrarse y tras cada actualización
    local function Subir(c)
        if c then c:SetFrameLevel(caja:GetFrameLevel() + 3) end
    end
    for _, n in ipairs({ 'LFDQueueFrameCooldownFrame', 'LFDQueueFramePartyBackfill', 'LFDQueueFrameNoLFDWhileLFR' }) do
        local c = _G[n]
        if c then
            c:ClearAllPoints()
            c:SetPoint('TOPLEFT', caja, 'TOPLEFT', 4, -4)
            c:SetPoint('BOTTOMRIGHT', caja, 'BOTTOMRIGHT', -4, 4)
            Subir(c)
            c:HookScript('OnShow', Subir)
        end
    end
    if hooksecurefunc and LFDQueueFrameRandomCooldownFrame_Update then
        hooksecurefunc('LFDQueueFrameRandomCooldownFrame_Update', function() Subir(LFDQueueFrameCooldownFrame) end)
    end
    -- Abajo solo el botón rojo «Buscar grupo» (la X ya cierra)
    local cancelar = LFDQueueFrameCancelButton
    if cancelar then
        cancelar:Hide()
        cancelar:HookScript('OnShow', function(self) self:Hide() end)
    end
    local buscar = LFDQueueFrameFindGroupButton
    if buscar then
        buscar:ClearAllPoints()
        buscar:SetPoint('BOTTOM', Q, 'BOTTOM', 0, 4)
        buscar:SetWidth(135)
        B.VestirRojo(buscar)
        CrearEspera(buscar)
    end
end

B.Registrar({
    clave = 'mazmorras', pestana = 1, orden = 1,
    nombre = 'Buscador de mazmorras', icono = 'Interface\\Icons\\INV_Helmet_08',
    izquierda = 224, derecha = B.ANCHO,
    Crear = Crear,
    AlMostrar = function()
        if not Q:IsShown() then Q:Show() end
        if LFDFrame_OnShow and LFDParentFrame then pcall(LFDFrame_OnShow, LFDParentFrame) end
        if LFDQueueFrame_Update then pcall(LFDQueueFrame_Update) end
    end,
    Disponible = function()
        if UnitLevel('player') >= NIVEL then return true end
        return false, 'Disponible a partir del nivel ' .. NIVEL
    end,
})
