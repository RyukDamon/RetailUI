-- Talentos de la mascota del cazador, debajo de los glifos en la ventana de talentos
-- (Talentos.lua). Solo se ve con un cazador mirando sus propios talentos.
--  * Clic: poner un punto en vista previa; clic derecho: quitarlo.
--  * «Aprender» y «Cancelar» de la ventana también sirven para los de la mascota.
-- Se puede quitar: la ventana de talentos sigue funcionando sin esta sección.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Talentos = DF.Talentos
if not Talentos or not Talentos.Enganchar then return end

local Mascota = {}
DF.TalentosMascota = Mascota

local ARRIBA = -332            -- debajo de los glifos menores, dentro del panel
local ICONO, PASO_X, PASO_Y = 24, 52, 30
local POR_NIVEL = 3            -- puntos por nivel en el árbol de la mascota
local seccion

local function EsCazador() return select(2, UnitClass('player')) == 'HUNTER' end
local function HayMascota() return UnitExists and UnitExists('pet') and (not HasPetUI or HasPetUI()) end
local function GrupoMascota() return GetActiveTalentGroup and GetActiveTalentGroup(false, true) or 1 end

function Mascota.Visible()
    return EsCazador() and not Talentos.Inspeccionando()
end

-- Puntos sin aprender puestos en la mascota
function Mascota.Vista()
    return GetGroupPreviewTalentPointsSpent and GetGroupPreviewTalentPointsSpent(true, GrupoMascota()) or 0
end

local function CrearBoton(i)
    local b = CreateFrame('Button', nil, seccion)
    b:SetWidth(ICONO); b:SetHeight(ICONO)
    b:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetAllPoints()
    b.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.borde = b:CreateTexture(nil, 'OVERLAY')
    b.borde:SetPoint('TOPLEFT', -2, 2); b.borde:SetPoint('BOTTOMRIGHT', 2, -2)
    b.borde:SetTexture('Interface\\Buttons\\UI-Quickslot2')
    b.borde:SetTexCoord(0.2, 0.8, 0.2, 0.8)
    b.rango = b:CreateFontString(nil, 'OVERLAY', 'NumberFontNormalSmall')
    b.rango:SetPoint('BOTTOMRIGHT', 6, -4)
    b:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
    b.indice = i
    b:SetScript('OnClick', function(self, boton)
        if not HayMascota() then return end
        local _, _, _, _, rango, _, _, _, vista = GetTalentInfo(1, self.indice, false, true, GrupoMascota())
        if boton == 'RightButton' then
            if (vista or 0) > (rango or 0) then AddPreviewTalentPoints(1, self.indice, -1, true, GrupoMascota()) end
        else
            AddPreviewTalentPoints(1, self.indice, 1, true, GrupoMascota())
        end
    end)
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetTalent(1, self.indice, false, true, GrupoMascota(), true)
        GameTooltip:AddLine('Clic: poner un punto  -  Clic derecho: quitarlo', 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    return b
end

local function Crear(v)
    if Talentos.EsInspeccion() then return end -- solo en tu ventana
    local p = v.panel
    seccion = CreateFrame('Frame', nil, p)
    seccion:SetPoint('TOPLEFT', p, 'TOPLEFT', 8, ARRIBA)
    seccion:SetPoint('BOTTOMRIGHT', p, 'BOTTOMRIGHT', -8, 6)
    seccion:SetFrameLevel(p:GetFrameLevel() + 2)
    Mascota.seccion = seccion
    local raya = seccion:CreateTexture(nil, 'ARTWORK')
    raya:SetHeight(1)
    raya:SetPoint('TOPLEFT', 0, 0); raya:SetPoint('TOPRIGHT', 0, 0)
    raya:SetTexture(1, 0.82, 0, 0.3)
    seccion.titulo = seccion:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    seccion.titulo:SetPoint('TOPLEFT', 6, -6)
    seccion.puntos = seccion:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    seccion.puntos:SetPoint('TOPRIGHT', -6, -7)
    seccion.aviso = seccion:CreateFontString(nil, 'OVERLAY', 'GameFontDisable')
    seccion.aviso:SetPoint('CENTER', 0, -10)
    seccion.aviso:SetText('Invoca a tu mascota para ver sus talentos')
    seccion.botones = {}
    seccion:Hide()
end

-- Debajo de los glifos en la ventana grande; en la contraída tiene su propia página, más grande
local function Colocar(v)
    local C = DF.TalentosContraida
    local pagina = C and C.Pagina()
    if pagina and pagina ~= 'mascota' then return end
    seccion:ClearAllPoints()
    seccion:SetPoint('TOPLEFT', v.panel, 'TOPLEFT', 8, pagina and -8 or ARRIBA)
    seccion:SetPoint('BOTTOMRIGHT', v.panel, 'BOTTOMRIGHT', -8, 6)
    if pagina then return 40, 104, 66, (DF.Contraida.Medida()) - 24 - 16 end
    return ICONO, PASO_X, PASO_Y, 300
end

function Mascota.Dibujar(v)
    if not seccion or Talentos.EsInspeccion() then return end
    if not Mascota.Visible() then seccion:Hide() return end
    local ICONO, PASO_X, PASO_Y, ANCHO = Colocar(v)
    if not ICONO then seccion:Hide() return end
    seccion:Show()
    if not HayMascota() then
        seccion.titulo:SetText('MASCOTA')
        seccion.puntos:SetText('')
        seccion.aviso:Show()
        for _, b in ipairs(seccion.botones) do b:Hide() end
        return
    end
    seccion.aviso:Hide()
    local grupo = GrupoMascota()
    local nombre, _, gastados, _, vistaArbol = GetTalentTabInfo(1, false, true, grupo)
    local enArbol = (gastados or 0) + (vistaArbol or 0)
    local libres = (GetUnspentTalentPoints and GetUnspentTalentPoints(false, true, grupo) or 0) - (vistaArbol or 0)
    seccion.titulo:SetText('MASCOTA: ' .. string.upper(nombre or ''))
    seccion.puntos:SetText(enArbol .. ' puntos   |   Disponibles: |cffffffff' .. libres .. '|r')
    -- Centrado: 4 columnas
    local ancho = 3 * PASO_X + ICONO
    local x0 = (ANCHO - ancho) / 2
    local n = GetNumTalents and GetNumTalents(1, false, true) or 0
    for i = 1, n do
        local b = seccion.botones[i] or CrearBoton(i)
        seccion.botones[i] = b
        local nom, tex, nivel, columna, rango, maximo, _, _, vista, cumpleVista = GetTalentInfo(1, i, false, true, grupo)
        if nom then
            b:ClearAllPoints()
            b:SetWidth(ICONO); b:SetHeight(ICONO)
            b:SetPoint('TOPLEFT', seccion, 'TOPLEFT', x0 + (columna - 1) * PASO_X, (ICONO > 24 and -44 or -24) - (nivel - 1) * PASO_Y)
            b.icono:SetTexture(tex)
            local r = vista or rango or 0
            local abierto = (nivel - 1) * POR_NIVEL <= enArbol
            local disponible = abierto and cumpleVista and libres > 0 and r < maximo
            b.rango:SetText(r .. '/' .. maximo)
            if r >= maximo then
                b.icono:SetDesaturated(false); b.borde:SetVertexColor(1, 0.82, 0); b.rango:SetTextColor(1, 0.82, 0)
            elseif r > 0 or disponible then
                b.icono:SetDesaturated(false); b.borde:SetVertexColor(0.2, 1, 0.2); b.rango:SetTextColor(0.2, 1, 0.2)
            else
                b.icono:SetDesaturated(true); b.borde:SetVertexColor(0.5, 0.5, 0.5); b.rango:SetTextColor(0.6, 0.6, 0.6)
            end
            b:Show()
        else
            b:Hide()
        end
    end
    for i = n + 1, #seccion.botones do seccion.botones[i]:Hide() end
    -- Con puntos sin aprender en la mascota, «Aprender» y «Cancelar» se encienden
    if Mascota.Vista() > 0 then
        v.aprender:Enable(); v.cancelar:Enable()
    end
end

Talentos.Enganchar({
    AlCrear = Crear,
    AlRefrescar = Mascota.Dibujar,
    pagina = { clave = 'mascota', texto = 'Mascota', icono = 'Interface\\Icons\\Ability_Hunter_BeastCall',
        Visible = Mascota.Visible },
    AlAprender = function()
        if Mascota.Visible() and Mascota.Vista() > 0 and LearnPreviewTalents then LearnPreviewTalents(true) end
    end,
    AlCancelar = function()
        if Mascota.Visible() and ResetGroupPreviewTalentPoints then ResetGroupPreviewTalentPoints(true, GrupoMascota()) end
    end,
})

-- La mascota cambia o gana puntos: se vuelve a dibujar
local eventos = CreateFrame('Frame')
for _, e in ipairs({ 'PET_TALENT_UPDATE', 'UNIT_PET', 'PREVIEW_PET_TALENT_POINTS_CHANGED' }) do eventos:RegisterEvent(e) end
eventos:SetScript('OnEvent', function(_, evento, unidad)
    if evento == 'UNIT_PET' and unidad ~= 'player' then return end
    local v = Talentos.Ventana and Talentos.Ventana()
    if v and v:IsShown() then Talentos.Refrescar() end
end)
