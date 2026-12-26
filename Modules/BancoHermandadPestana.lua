-- Banco de hermandad: cambiar el nombre y el icono de una pestaña (clic derecho en ella, solo quien dirige la
-- hermandad, como en el juego). Se puede quitar sin romper nada.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local B = DF.BancoHermandad
if not B then return end

local H = DF.Herramientas
local COLUMNAS, FILAS, TAM, PASO = 8, 6, 34, 38
local f, pestana, elegido
local botones, desplazado = {}, 0

local function Minusculas(t) return type(t) == 'string' and t:lower() or nil end

local function Pintar()
    local n = GetNumMacroItemIcons()
    f.barra:Rango(math.ceil(n / COLUMNAS) - FILAS, desplazado)
    for i, b in ipairs(botones) do
        b.indice = desplazado * COLUMNAS + i
        if b.indice <= n then
            b.icono:SetTexture(GetMacroItemIconInfo(b.indice))
            b:SetChecked(b.indice == elegido)
            b:Show()
        else
            b:Hide()
        end
    end
    if elegido then
        f.muestra:SetTexture(GetMacroItemIconInfo(elegido))
        f.aceptar:Enable()
    else
        f.aceptar:Disable()
    end
end

local function Aceptar()
    if not (elegido and pestana) then return end
    local nombre = f.nombre:GetText()
    if nombre == '' then nombre = string.format(GUILDBANK_TAB_NUMBER, pestana) end
    SetGuildBankTabInfo(pestana, nombre, elegido)
    f:Hide()
end

local function Crear()
    f = CreateFrame('Frame', 'DFBancoHermandadPestana', B.ventana)
    f:Hide()
    f:SetFrameStrata('DIALOG')
    f:EnableMouse(true)
    f:EnableMouseWheel(true)
    f:SetClampedToScreen(true)
    f:SetWidth(24 + COLUMNAS * PASO + 20)
    f:SetHeight(92 + FILAS * PASO + 40)
    f:SetPoint('TOPLEFT', B.ventana, 'TOPRIGHT', 48, 0)
    H.Material(f)
    f.titulo = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    f.titulo:SetPoint('TOP', 0, -5)
    f.titulo:SetText('Nombre e icono de la pestaña')

    f.muestra = f:CreateTexture(nil, 'ARTWORK')
    f.muestra:SetWidth(36)
    f.muestra:SetHeight(36)
    f.muestra:SetPoint('TOPLEFT', 14, -34)
    f.nombre = CreateFrame('EditBox', 'DFBancoHermandadPestanaNombre', f, 'InputBoxTemplate')
    f.nombre:SetAutoFocus(false)
    f.nombre:SetMaxLetters(16)
    f.nombre:SetHeight(20)
    f.nombre:SetPoint('LEFT', f.muestra, 'RIGHT', 14, 0)
    f.nombre:SetPoint('RIGHT', f, 'RIGHT', -16, 0)
    f.nombre:SetScript('OnEnterPressed', Aceptar)
    f.nombre:SetScript('OnEscapePressed', function() f:Hide() end)

    for i = 1, COLUMNAS * FILAS do
        local b = CreateFrame('CheckButton', nil, f)
        b:SetWidth(TAM)
        b:SetHeight(TAM)
        b:SetPoint('TOPLEFT', 14 + ((i - 1) % COLUMNAS) * PASO, -82 - math.floor((i - 1) / COLUMNAS) * PASO)
        b.icono = b:CreateTexture(nil, 'ARTWORK')
        b.icono:SetAllPoints()
        b:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
        local marca = b:CreateTexture(nil, 'OVERLAY')
        marca:SetTexture('Interface\\Buttons\\CheckButtonHilight')
        marca:SetBlendMode('ADD')
        marca:SetAllPoints()
        b:SetCheckedTexture(marca)
        b:SetScript('OnClick', function(self)
            elegido = self.indice
            Pintar()
        end)
        botones[i] = b
    end
    f.barra = B.CrearBarra('DFBancoHermandadPestanaBarra', f, function(valor)
        if valor == desplazado then return end
        desplazado = valor
        Pintar()
    end)
    f.barra:SetPoint('TOPRIGHT', -9, -98)
    f.barra:SetPoint('BOTTOMRIGHT', -9, 56)
    f:SetScript('OnMouseWheel', function(_, d) f.barra:Mover(-d) end)

    f.cancelar = H.BotonTexto(f, CANCEL, 100, function() f:Hide() end)
    f.cancelar:SetPoint('BOTTOMRIGHT', -12, 10)
    f.aceptar = H.BotonTexto(f, ACCEPT, 100, Aceptar)
    f.aceptar:SetPoint('RIGHT', f.cancelar, 'LEFT', -4, 0)
end

function B.EditarPestana(t)
    if not IsGuildLeader() then return end
    if not f then Crear() end
    pestana, elegido, desplazado = t, nil, 0
    -- El icono que ya tiene, para no perderlo al cambiar solo el nombre
    local _, icono = GetGuildBankTabInfo(t)
    icono = Minusculas(icono)
    f.muestra:SetTexture(icono)
    for i = 1, GetNumMacroItemIcons() do
        if Minusculas(GetMacroItemIconInfo(i)) == icono then
            elegido = i
            desplazado = math.max(0, math.min(math.floor((i - 1) / COLUMNAS), math.ceil(GetNumMacroItemIcons() / COLUMNAS) - FILAS))
            break
        end
    end
    f.nombre:SetText(B.Nombre(t))
    Pintar()
    f:Show()
end

function B.CerrarEditor() if f then f:Hide() end end
