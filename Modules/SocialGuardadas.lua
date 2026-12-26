-- Ventana social: bandas y mazmorras guardadas de tu personaje, al lado de la pestaña Banda, con el
-- botón para ampliar el registro y el acceso a las de todos tus personajes (Centro.lua). Se puede
-- quitar.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas
local S = DF.Social
if not S then return end

local I = {}
S.Guardadas = I

local FILAS, ALTO_FILA = 6, 36
local f, elegida

local function Leer()
    local l = {}
    for i = 1, GetNumSavedInstances() or 0 do
        local nombre, id, resta, _, bloqueada, ampliada, alto, _, _, dificultad = GetSavedInstanceInfo(i)
        if nombre then
            l[#l + 1] = { i = i, nombre = nombre, id = id, clave = tostring(alto) .. ':' .. tostring(id), resta = resta,
                bloqueada = bloqueada and true or false, ampliada = ampliada and true or false, dificultad = dificultad }
        end
    end
    return l
end

local function Elegida()
    for _, d in ipairs(f.lista.datos) do if d.clave == elegida then return d end end
end

local function CrearFila(b)
    b.nombre = S.Texto(b, 'GameFontNormal')
    b.nombre:SetPoint('TOPLEFT', 6, -4); b.nombre:SetPoint('RIGHT', -6, 0)
    b.dificultad = S.Texto(b)
    b.dificultad:SetPoint('BOTTOMLEFT', 6, 4)
    b.resta = S.Texto(b, nil, 'RIGHT')
    b.resta:SetPoint('BOTTOMRIGHT', -6, 4)
    b:SetScript('OnClick', function(self)
        if not self.dato then return end
        S.Sonido('igMainMenuOptionCheckBoxOn')
        elegida = self.dato.clave
        I.Actualizar()
    end)
    b:SetScript('OnEnter', function(self)
        local d = self.dato
        if not d then return end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(d.nombre, 1, 1, 1)
        GameTooltip:AddLine(d.dificultad or '', 1, 0.82, 0)
        GameTooltip:AddLine('Id. de estancia: ' .. tostring(d.id), 1, 1, 1)
        if d.ampliada then GameTooltip:AddLine('Registro ampliado', 0.25, 1, 0.25) end
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
end

local function PintarFila(b, d)
    local viva = d.bloqueada or d.ampliada
    b.nombre:SetText(d.nombre)
    if viva then b.nombre:SetTextColor(1, 0.82, 0) else b.nombre:SetTextColor(0.5, 0.5, 0.5) end
    b.dificultad:SetText(d.dificultad or '')
    b.resta:SetText(not viva and '|cff808080Acabado|r' or (d.ampliada and '|cff40ff40Ampliado|r  ' or '') .. SecondsToTime(d.resta or 0, true, nil, 3))
    S.Ver(b.marca, d.clave == elegida)
end

function I.Actualizar()
    if not (f and f:IsShown()) then return end
    f.lista.datos = Leer()
    f.lista:Pintar()
    S.Ver(f.vacio, #f.lista.datos == 0)
    local d = Elegida()
    S.Activar(f.ampliar, d)
    f.ampliar:SetText(d and d.ampliada and 'Cancelar ampliación' or d and not d.bloqueada and 'Reactivar registro' or 'Ampliar registro')
end

local function Crear()
    local v = S.Ventana()
    f = CreateFrame('Frame', 'DFSocialGuardadas', v)
    f:SetWidth(310); f:SetHeight(FILAS * ALTO_FILA + 84)
    f:SetPoint('TOPLEFT', v, 'TOPRIGHT', 4, -20)
    f:SetFrameLevel(v:GetFrameLevel() + 14)
    f:EnableMouse(true)
    f:Hide()
    H.MaterialFino(f)
    f.titulo = S.Texto(f, 'GameFontNormal', 'CENTER')
    f.titulo:SetPoint('TOP', 0, -12)
    f.titulo:SetText('Bandas y mazmorras guardadas')
    f.cerrar = CreateFrame('Button', nil, f, 'UIPanelCloseButton')
    f.cerrar:SetPoint('TOPRIGHT', 2, 2)
    f.cerrar:SetScript('OnClick', function() I.Cerrar() end)
    f.lista = S.Lista(f, 'DFSocialGuardadasLista', FILAS, ALTO_FILA, CrearFila, PintarFila)
    f.lista:SetPoint('TOPLEFT', 8, -34)
    f.lista:SetPoint('BOTTOMRIGHT', -8, 38)
    f.vacio = S.Texto(f.lista, 'GameFontDisable', 'CENTER')
    f.vacio:SetPoint('TOP', 0, -40)
    f.vacio:SetText('No tienes ninguna guardada.')
    f.ampliar = S.Boton(f, 'Ampliar registro', 145, function()
        local d = Elegida()
        if not d then return end
        SetSavedInstanceExtend(d.i, not d.ampliada)
        RequestRaidInfo()
        I.Actualizar()
    end)
    f.ampliar:SetPoint('BOTTOMLEFT', 8, 10)
    if DF.Centro then
        f.todos = S.Boton(f, 'Mis personajes', 135, function() DF.Centro.Alternar() end, 'Las bandas guardadas de todos tus personajes.')
        f.todos:SetPoint('BOTTOMRIGHT', -8, 10)
    end
    f:RegisterEvent('UPDATE_INSTANCE_INFO')
    f:SetScript('OnEvent', function() I.Actualizar() end)
end

function I.Ventana() return f end

function I.Mostrar()
    if not f then Crear() end
    f:Show()
    RequestRaidInfo()
    I.Actualizar()
end

function I.Cerrar() if f then f:Hide() end end

function I.Alternar() if f and f:IsShown() then I.Cerrar() else I.Mostrar() end end
