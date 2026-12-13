-- JcJ del personaje inspeccionado, en la ventana de talentos (Talentos.lua): al mirar a
-- otro no se ven sus glifos, así que en ese hueco van sus muertes con honor y sus
-- equipos de arena (índice del equipo, partidas de la temporada e índice personal).
-- Se puede quitar: la inspección sigue funcionando sin esta sección.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Talentos = DF.Talentos
if not Talentos or not Talentos.Enganchar then return end

local JcJ = {}
DF.TalentosJcJ = JcJ

local seccion
local pedidoA -- a quién se le pidieron los datos

local function Linea(p, y, fuente)
    local t = p:CreateFontString(nil, 'OVERLAY', fuente or 'GameFontHighlight')
    t:SetPoint('TOPLEFT', 14, y)
    t:SetPoint('RIGHT', -14, 0)
    t:SetJustifyH('LEFT')
    return t
end

local function Crear(v)
    local p = v.panel
    seccion = CreateFrame('Frame', nil, p)
    seccion:SetAllPoints(p)
    seccion:SetFrameLevel(p:GetFrameLevel() + 2)
    JcJ.seccion = seccion
    seccion.titulo = Linea(seccion, -12, 'GameFontNormalLarge')
    seccion.titulo:SetText('JcJ')
    seccion.quien = Linea(seccion, -34, 'GameFontHighlightSmall')
    seccion.honorTitulo = Linea(seccion, -58, 'GameFontNormal')
    seccion.honorTitulo:SetText('Muertes con honor')
    seccion.honor = Linea(seccion, -78)
    seccion.honor:SetHeight(50)
    seccion.honor:SetJustifyV('TOP')
    seccion.arenaTitulo = Linea(seccion, -140, 'GameFontNormal')
    seccion.arenaTitulo:SetText('Arena')
    seccion.equipos = {}
    for i = 1, 3 do
        local f = CreateFrame('Frame', nil, seccion)
        f:SetHeight(64)
        f:SetPoint('TOPLEFT', 10, -160 - (i - 1) * 70)
        f:SetPoint('RIGHT', -10, 0)
        if DF.Herramientas.Interior then DF.Herramientas.Interior(f) end
        f.tipo = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
        f.tipo:SetPoint('TOPLEFT', 10, -8)
        f.indice = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
        f.indice:SetPoint('TOPRIGHT', -10, -7)
        f.nombre = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
        f.nombre:SetPoint('TOPLEFT', f.tipo, 'BOTTOMLEFT', 0, -4)
        f.detalle = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
        f.detalle:SetPoint('TOPLEFT', f.nombre, 'BOTTOMLEFT', 0, -4)
        seccion.equipos[i] = f
    end
    seccion:Hide()
end

-- Pide al servidor los datos JcJ del inspeccionado (llegan con INSPECT_HONOR_UPDATE)
local function Pedir(unidad)
    if pedidoA == unidad or not unidad then return end
    pedidoA = unidad
    if RequestInspectHonorData and CanInspect and CanInspect(unidad) then RequestInspectHonorData() end
end

-- Equipos de arena del inspeccionado: { tipo, nombre, índice, jugadas, ganadas, personal }
function JcJ.Arena()
    local r = {}
    for i = 1, 3 do
        local nombre, tamano, indice, _, _, jugadas, ganadas, _, _, _, personal = GetInspectArenaTeamData(i)
        if nombre and nombre ~= '' then
            r[#r + 1] = { tamano .. 'c' .. tamano, nombre, indice or 0, jugadas or 0, ganadas or 0, personal or 0 }
        end
    end
    return r
end

function JcJ.Dibujar()
    if not seccion then return end
    if not Talentos.Inspeccionando() then
        seccion:Hide()
        pedidoA = nil
        return
    end
    local unidad, nombre = Talentos.UnidadInspeccionada()
    Pedir(unidad)
    seccion:Show()
    seccion.quien:SetText('de ' .. (nombre or '?'))
    local hay = HasInspectHonorData and HasInspectHonorData()
    if not hay or not GetInspectHonorData then
        seccion.honor:SetText('|cff999999Consultando... (hay que estar cerca del jugador)|r')
        for _, f in ipairs(seccion.equipos) do f:Hide() end
        seccion.arenaTitulo:Hide()
        return
    end
    local hoyHK, _, ayerHK, _, totalHK = GetInspectHonorData()
    seccion.honor:SetText('Total: |cffffffff' .. (totalHK or 0) .. '|r\nHoy: |cffffffff' .. (hoyHK or 0) ..
        '|r     Ayer: |cffffffff' .. (ayerHK or 0) .. '|r')
    seccion.arenaTitulo:Show()
    local equipos = GetInspectArenaTeamData and JcJ.Arena() or {}
    for i, f in ipairs(seccion.equipos) do
        local e = equipos[i]
        if e then
            f.tipo:SetText(e[1])
            f.indice:SetText(e[3])
            f.nombre:SetText(e[2])
            local perdidas = e[4] - e[5]
            f.detalle:SetText('Temporada: ' .. e[5] .. ' ganadas, ' .. perdidas .. ' perdidas   ·   Personal: ' .. e[6])
            f:Show()
        else
            f:Hide()
        end
    end
    if #equipos == 0 then
        seccion.equipos[1].tipo:SetText('Sin equipo de arena')
        seccion.equipos[1].indice:SetText(''); seccion.equipos[1].nombre:SetText(''); seccion.equipos[1].detalle:SetText('')
        seccion.equipos[1]:Show()
    end
end

Talentos.Enganchar({ AlCrear = Crear, AlRefrescar = JcJ.Dibujar })

local eventos = CreateFrame('Frame')
eventos:RegisterEvent('INSPECT_HONOR_UPDATE')
eventos:SetScript('OnEvent', function()
    local v = Talentos.Ventana and Talentos.Ventana()
    if v and v:IsShown() then JcJ.Dibujar() end
end)
