-- Ventana social: ficha de un miembro de la hermandad, al lado de la lista: rango, notas y lo que
-- tu rango te deje hacer (ascender, degradar, expulsar). Se puede quitar.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas
local S = DF.Social
local G = S and S.Hermandad
if not G then return end

local F = {}
S.Ficha = F

local ANCHO, ALTO, ALTO_OFICIAL = 230, 262, 330
local f, elegido

function F.Nombre() return f and f:IsShown() and elegido or nil end

-- Qué te deja hacer tu rango con un miembro (las mismas reglas que la ventana del juego)
function F.Permisos(m)
    local _, _, mio = GetGuildInfo('player')
    mio = mio or 99
    local ultimo = GuildControlGetNumRanks() - 1
    local debajo = m.nRango >= 1 and m.nRango > mio
    return {
        ascender = CanGuildPromote() and m.nRango > 1 and m.nRango > mio + 1 and true or false,
        degradar = CanGuildDemote() and debajo and m.nRango ~= ultimo and true or false,
        expulsar = CanGuildRemove() and debajo and true or false,
        invitar = m.conectado and m.nombre ~= UnitName('player'),
    }
end

local function Miembro() return elegido and G.Miembro(elegido) end

-- Cambia una nota: Poner(número en la lista, texto)
local function EditarNota(titulo, campo, Poner)
    local m = Miembro()
    if not m then return end
    local nombre = m.nombre
    S.Pedir(titulo .. ' de ' .. nombre .. ':', m[campo], 31, function(texto)
        local i = G.Buscar(nombre)
        if i then Poner(i, texto) end
    end)
end

local function Expulsar()
    local m = Miembro()
    if not m then return end
    local nombre = m.nombre
    S.Confirmar('¿Seguro que quieres expulsar a ' .. nombre .. ' de la hermandad?', function()
        GuildUninvite(nombre)
        F.Cerrar()
    end)
end

local function Dato(y, titulo)
    local t = S.Texto(f, 'GameFontNormalSmall')
    t:SetPoint('TOPLEFT', 14, -y)
    t:SetText(titulo)
    local d = S.Texto(f)
    d:SetPoint('TOPLEFT', 78, -y)
    d:SetPoint('RIGHT', -12, 0)
    return d
end

local function Nota(y, titulo, alPulsar)
    local t = S.Texto(f, 'GameFontNormalSmall')
    t:SetPoint('TOPLEFT', 14, -y)
    t:SetText(titulo)
    local b = CreateFrame('Button', nil, f)
    b:SetPoint('TOPLEFT', 10, -y - 14)
    b:SetPoint('RIGHT', -10, 0)
    b:SetHeight(42)
    H.Interior(b)
    b.titulo = t
    b.texto = S.Texto(b)
    b.texto:SetPoint('TOPLEFT', 7, -6); b.texto:SetPoint('BOTTOMRIGHT', -7, 6)
    b.texto:SetJustifyV('TOP')
    b:SetScript('OnClick', alPulsar)
    return b
end

local function Flecha(cual, titulo, alPulsar)
    local b = CreateFrame('Button', nil, f)
    b:SetWidth(22); b:SetHeight(22)
    local ruta = 'Interface\\ChatFrame\\UI-ChatIcon-Scroll' .. cual
    b:SetNormalTexture(ruta .. '-Up')
    b:SetPushedTexture(ruta .. '-Down')
    b:SetDisabledTexture(ruta .. '-Disabled')
    b:SetHighlightTexture('Interface\\Buttons\\UI-Common-MouseHilight', 'ADD')
    b:SetScript('OnClick', function()
        if elegido then S.Sonido('igMainMenuOptionCheckBoxOn'); alPulsar(elegido) end
    end)
    S.Ayuda(b, titulo)
    return b
end

local function Crear()
    f = CreateFrame('Frame', 'DFSocialMiembro', S.Ventana())
    f:SetWidth(ANCHO)
    f:SetPoint('TOPLEFT', S.Ventana(), 'TOPRIGHT', 36, -20)
    f:SetFrameLevel(S.Ventana():GetFrameLevel() + 14)
    f:EnableMouse(true)
    f:Hide()
    H.MaterialFino(f)
    f.nombre = S.Texto(f, 'GameFontNormalLarge')
    f.nombre:SetPoint('TOPLEFT', 14, -14)
    f.nivel = S.Texto(f)
    f.nivel:SetPoint('TOPLEFT', 14, -34)
    f.cerrar = CreateFrame('Button', nil, f, 'UIPanelCloseButton')
    f.cerrar:SetPoint('TOPRIGHT', 2, 2)
    f.cerrar:SetScript('OnClick', function() F.Cerrar() end)
    f.zona = Dato(56, 'Zona:')
    f.rango = Dato(74, 'Rango:')
    f.visto = Dato(92, 'Visto:')
    f.degradar = Flecha('Down', 'Degradar', function(n) GuildDemote(n) end)
    f.degradar:SetPoint('TOPRIGHT', -8, -69)
    f.ascender = Flecha('Up', 'Ascender', function(n) GuildPromote(n) end)
    f.ascender:SetPoint('RIGHT', f.degradar, 'LEFT', 2, 0)
    f.nota = Nota(114, 'Nota', function() EditarNota('Nota pública', 'nota', GuildRosterSetPublicNote) end)
    f.oficial = Nota(180, 'Nota de oficial', function() EditarNota('Nota de oficial', 'notaOficial', GuildRosterSetOfficerNote) end)
    f.expulsar = S.Boton(f, 'Expulsar', 100, Expulsar)
    f.expulsar:SetPoint('BOTTOMLEFT', 12, 12)
    f.invitar = S.Boton(f, 'Invitar', 100, function() S.Invitar(elegido) end)
    f.invitar:SetPoint('BOTTOMRIGHT', -12, 12)
    f.susurrar = S.Boton(f, 'Susurrar', 206, function() S.Susurrar(elegido) end)
    f.susurrar:SetPoint('BOTTOM', 0, 38)
end

local function PintarNota(b, texto, editable)
    b:EnableMouse(editable and true or false)
    if texto ~= '' then
        b.texto:SetText(texto)
    else
        b.texto:SetText(editable and '|cff808080Haz clic para escribirla.|r' or '')
    end
    local t = editable and 1 or 0.65
    b.texto:SetTextColor(t, t, t)
end

function F.Actualizar()
    if not (f and f:IsShown()) then return end
    local m = Miembro()
    if not m then F.Cerrar() return end
    f.nombre:SetText(m.nombre)
    f.nombre:SetTextColor(S.Color(m.clave))
    f.nivel:SetText('Nivel ' .. m.nivel .. ' ' .. (m.clase or ''))
    f.zona:SetText(m.zona)
    f.rango:SetText(m.rango)
    f.visto:SetText(m.conectado and 'Conectado' or ('hace ' .. G.UltimaVez(m)))
    PintarNota(f.nota, m.nota, CanEditPublicNote())
    local ve = CanViewOfficerNote()
    S.Ver(f.oficial, ve); S.Ver(f.oficial.titulo, ve)
    if ve then PintarNota(f.oficial, m.notaOficial, CanEditOfficerNote()) end
    f:SetHeight(ve and ALTO_OFICIAL or ALTO)
    local r = F.Permisos(m)
    S.Activar(f.ascender, r.ascender); S.Activar(f.degradar, r.degradar)
    S.Ver(f.ascender, r.ascender or r.degradar); S.Ver(f.degradar, r.ascender or r.degradar)
    S.Activar(f.expulsar, r.expulsar)
    S.Activar(f.invitar, r.invitar); S.Activar(f.susurrar, r.invitar)
end

function F.Cerrar()
    if not (f and f:IsShown()) then return end
    f:Hide()
    elegido = nil
    G.Actualizar()
end

function F.Alternar(nombre)
    if F.Nombre() == nombre then F.Cerrar() return end
    if not f then Crear() end
    if GuildControlPopupFrame and GuildControlPopupFrame:IsShown() then GuildControlPopupFrame:Hide() end
    elegido = nombre
    f:Show()
    G.Actualizar()
end
