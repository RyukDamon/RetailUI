-- Detalles de Retail en los marcos de unidad: runas del caballero de la muerte,
-- puntos de combo, iconos de rol (jugador y bandas) y marcos de jefe con el mismo
-- estilo que el marco de objetivo. Texturas de runas, combo y roles: RetailUI de
-- Dmitriy (licencia MIT).
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Extra = {}
DF.MarcosExtra = Extra

local RUTA = 'Interface\\AddOns\\RetailUI\\Textures\\'
local RUNAS = RUTA .. 'Extra\\Runas'
local COMBO = RUTA .. 'Extra\\PuntosCombo'
local ROLES = RUTA .. 'Extra\\Roles'

-----------------------------------
-- Runas (128x128): sangre, profana, escarcha y muerte

local RECORTE_RUNA = {
    [1] = { 0 / 128, 34 / 128, 0 / 128, 34 / 128 },   -- sangre
    [2] = { 0 / 128, 34 / 128, 68 / 128, 102 / 128 }, -- profana
    [3] = { 34 / 128, 68 / 128, 0 / 128, 34 / 128 },  -- escarcha
    [4] = { 68 / 128, 102 / 128, 0 / 128, 34 / 128 }, -- muerte
}

function Extra.Runa(boton)
    if not boton or not boton.GetID or not GetRuneType then return end
    local tipo = GetRuneType(boton:GetID())
    local icono = _G[boton:GetName() .. 'Rune']
    local recorte = tipo and RECORTE_RUNA[tipo]
    if not (icono and recorte) then return end
    icono:SetTexture(RUNAS)
    icono:SetTexCoord(unpack(recorte))
    icono:ClearAllPoints()
    icono:SetPoint('TOPLEFT', boton, 'TOPLEFT', -2, 2)
    icono:SetPoint('BOTTOMRIGHT', boton, 'BOTTOMRIGHT', 2, -2)
    -- La runa nueva ya trae su aro: se oculta el borde del juego
    local borde = _G[boton:GetName() .. 'Border']
    if borde then borde:SetAlpha(0) end
end

local function TodasLasRunas()
    for i = 1, 6 do Extra.Runa(_G['RuneButtonIndividual' .. i]) end
end

-----------------------------------
-- Puntos de combo (128x64): hueco vacío y punto rojo encendido

function Extra.PuntosCombo()
    for i = 1, (MAX_COMBO_POINTS or 5) do
        local p = _G['ComboPoint' .. i]
        if p then
            for _, r in ipairs({ p:GetRegions() }) do
                if r.GetDrawLayer and r:GetDrawLayer() == 'BACKGROUND' then
                    r:SetTexture(COMBO)
                    r:SetTexCoord(76 / 128, 98 / 128, 19 / 64, 41 / 64)
                end
            end
            local luz = _G['ComboPoint' .. i .. 'Highlight']
            if luz then
                luz:SetTexture(COMBO)
                luz:SetTexCoord(55 / 128, 75 / 128, 21 / 64, 41 / 64)
                luz:SetWidth(11)
                luz:SetHeight(11)
                luz:ClearAllPoints()
                luz:SetPoint('CENTER', p, 'CENTER', 0, 0)
            end
            local brillo = _G['ComboPoint' .. i .. 'Shine']
            if brillo then
                brillo:ClearAllPoints()
                brillo:SetPoint('CENTER', p, 'CENTER', 0, 0)
            end
        end
    end
end

-----------------------------------
-- Iconos de rol (64x32): daño, sanador y tanque

local RECORTE_ROL = {
    DAMAGER = { 0 / 64, 18 / 64, 0 / 32, 18 / 32 },
    HEALER = { 18 / 64, 36 / 64, 0 / 32, 18 / 32 },
    TANK = { 36 / 64, 54 / 64, 0 / 32, 18 / 32 },
}

-- Pone el icono de Retail en una textura; devuelve false si el rol no es conocido
function Extra.IconoRol(textura, rol)
    local recorte = textura and RECORTE_ROL[rol]
    if not recorte then return false end
    textura:SetTexture(ROLES)
    textura:SetTexCoord(unpack(recorte))
    return true
end
-- Para los marcos de banda (código global)
RetailUI_IconoRol = Extra.IconoRol

local function RolJugador()
    local icono = PlayerFrameRoleIcon
    if not (icono and UnitGroupRolesAssigned) then return end
    local tanque, sanador, dano = UnitGroupRolesAssigned('player')
    local rol = tanque and 'TANK' or sanador and 'HEALER' or dano and 'DAMAGER'
    if rol and Extra.IconoRol(icono, rol) then icono:Show() end
end

-----------------------------------
-- Marcos de jefe: mismo estilo que el marco de objetivo, con el dragón de jefe

local BARRAS = RUTA .. 'Unitframe\\UI-HUD-UnitFrame-Target-PortraitOn-Bar-'
local ENERGIA = { MANA = 'Mana', FOCUS = 'Focus', RAGE = 'Rage', ENERGY = 'Energy', RUNIC_POWER = 'RunicPower' }

local function BarraEnergia(barra)
    local unidad = barra.unit
    local _, tipo = UnitPowerType(unidad or 'player')
    barra:GetStatusBarTexture():SetTexture(BARRAS .. (ENERGIA[tipo] or 'Mana'))
    barra:SetStatusBarColor(1, 1, 1, 1)
end

function Extra.EstiloJefe(i)
    local n = 'Boss' .. i .. 'TargetFrame'
    local f = _G[n]
    if not f or f.dfEstilo then return end
    f.dfEstilo = true
    local textura = _G[n .. 'TextureFrameTexture']
    if textura then textura:SetAlpha(0) end
    local fondoJuego = _G[n .. 'Background']
    if fondoJuego then fondoJuego:SetAlpha(0) end

    local fondo = f:CreateTexture(nil, 'BACKGROUND')
    fondo:SetTexture(RUTA .. 'UI-HUD-UnitFrame-Target-PortraitOn-BACKGROUND')
    fondo:SetPoint('LEFT', f, 'LEFT', 0, -22.5)
    local borde = f:CreateTexture(nil, 'OVERLAY')
    borde:SetTexture(RUTA .. 'UI-HUD-UnitFrame-Target-PortraitOn-BORDER')
    borde:SetPoint('LEFT', f, 'LEFT', 0, -22.5)

    -- Retrato (los marcos de jefe del juego no lo muestran)
    local retrato = _G[n .. 'Portrait']
    if not retrato then
        retrato = f:CreateTexture(nil, 'ARTWORK')
    end
    retrato:SetDrawLayer('ARTWORK')
    retrato:SetWidth(56)
    retrato:SetHeight(56)
    retrato:ClearAllPoints()
    retrato:SetPoint('TOPRIGHT', f, 'TOPRIGHT', -47, -15)
    retrato:Show()
    f.dfRetrato = retrato

    local dragon = f:CreateTexture(nil, 'OVERLAY')
    dragon:SetTexture(RUTA .. 'uiunitframeboss2x')
    dragon:SetTexCoord(0.001953125, 0.388671875, 0.001953125, 0.31835937)
    dragon:SetWidth(99)
    dragon:SetHeight(81)
    dragon:SetPoint('CENTER', retrato, 'CENTER', 13, 1)

    local vida, energia = _G[n .. 'HealthBar'], _G[n .. 'ManaBar']
    if vida then
        vida:ClearAllPoints()
        vida:SetWidth(125)
        vida:SetHeight(20)
        vida:SetPoint('RIGHT', retrato, 'LEFT', -1, 0)
        vida:GetStatusBarTexture():SetTexture(BARRAS .. 'Health')
        vida:SetStatusBarColor(1, 1, 1, 1)
    end
    if energia then
        energia:ClearAllPoints()
        energia:SetWidth(132)
        energia:SetHeight(9)
        energia:SetPoint('RIGHT', retrato, 'LEFT', 6.5, -16.5)
        energia.dfJefe = true
        BarraEnergia(energia)
    end
    local fondoNombre = _G[n .. 'NameBackground']
    if fondoNombre and vida and DF:GetModule('Unitframe', true) and DF:GetModule('Unitframe').GetCoords then
        fondoNombre:SetTexture(RUTA .. 'uiunitframe')
        fondoNombre:SetTexCoord(DF:GetModule('Unitframe').GetCoords('UI-HUD-UnitFrame-Target-PortraitOn-Type'))
        fondoNombre:SetWidth(135)
        fondoNombre:SetHeight(18)
        fondoNombre:ClearAllPoints()
        fondoNombre:SetPoint('BOTTOMLEFT', vida, 'TOPLEFT', -2, -5)
    end
    local nombre, nivel = _G[n .. 'TextureFrameName'], _G[n .. 'TextureFrameLevelText']
    if nombre and vida then
        nombre:ClearAllPoints()
        nombre:SetPoint('BOTTOM', vida, 'TOP', 10, 1)
    end
    if nivel and vida then
        nivel:ClearAllPoints()
        nivel:SetPoint('BOTTOMRIGHT', vida, 'TOPLEFT', 16, 1)
    end
    local textoVida = _G[n .. 'TextureFrameHealthBarText']
    if textoVida and vida then textoVida:ClearAllPoints(); textoVida:SetPoint('CENTER', vida, 'CENTER', 0, 0) end
    local textoEnergia = _G[n .. 'TextureFrameManaBarText']
    if textoEnergia and energia then textoEnergia:ClearAllPoints(); textoEnergia:SetPoint('CENTER', energia, 'CENTER', -3.5, 0) end
end

local function RetratosJefes()
    for i = 1, (MAX_BOSS_FRAMES or 4) do
        local f = _G['Boss' .. i .. 'TargetFrame']
        if f and f.dfRetrato and UnitExists('boss' .. i) then SetPortraitTexture(f.dfRetrato, 'boss' .. i) end
    end
end

-----------------------------------
-- Arranque

local function Preparar()
    TodasLasRunas()
    Extra.PuntosCombo()
    RolJugador()
    for i = 1, (MAX_BOSS_FRAMES or 4) do Extra.EstiloJefe(i) end
    RetratosJefes()
end

local enganchado
local function Enganchar()
    if enganchado then return end
    enganchado = true
    -- El juego vuelve a poner sus texturas al actualizar: se reponen detrás
    if RuneButton_Update then hooksecurefunc('RuneButton_Update', function(b) Extra.Runa(b) end) end
    if PlayerFrame_UpdateRolesAssigned then hooksecurefunc('PlayerFrame_UpdateRolesAssigned', RolJugador) end
    if UnitFrameManaBar_UpdateType then
        hooksecurefunc('UnitFrameManaBar_UpdateType', function(barra)
            if barra and barra.dfJefe then BarraEnergia(barra) end
        end)
    end
end

local eventos = CreateFrame('Frame')
for _, e in ipairs({ 'PLAYER_LOGIN', 'PLAYER_ENTERING_WORLD', 'RUNE_TYPE_UPDATE', 'PARTY_MEMBERS_CHANGED',
    'PLAYER_ROLES_ASSIGNED', 'INSTANCE_ENCOUNTER_ENGAGE_UNIT', 'UNIT_PORTRAIT_UPDATE', 'UNIT_TARGETABLE_CHANGED' }) do
    pcall(eventos.RegisterEvent, eventos, e) -- alguno puede no existir en este cliente
end
eventos:SetScript('OnEvent', function(_, evento, arg1)
    if evento == 'PLAYER_LOGIN' then
        Enganchar()
        Preparar()
    elseif evento == 'RUNE_TYPE_UPDATE' then
        Extra.Runa(_G['RuneButtonIndividual' .. tostring(arg1)])
    elseif evento == 'PARTY_MEMBERS_CHANGED' or evento == 'PLAYER_ROLES_ASSIGNED' then
        RolJugador()
    elseif evento == 'UNIT_PORTRAIT_UPDATE' then
        if arg1 and arg1:find('^boss') then RetratosJefes() end
    else
        Preparar()
    end
end)
