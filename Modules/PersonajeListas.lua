-- Monedas, Habilidades y Reputación: cada una es una pestaña de la ventana
-- grande (después de Talentos), con la lista en dos columnas para aprovechar el ancho (una
-- sola con las ventanas contraídas, Contraida.lua).
-- Las teclas del juego (reputación, monedas, habilidades) abren su pestaña directo.
-- Los títulos se eligen en el nombre, sobre el modelo (Personaje.lua).
-- Necesita Personaje.lua; se puede quitar y Personaje sigue funcionando.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Personaje = DF.Personaje
if not Personaje then return end
local H = DF.Herramientas

local Listas = {}
DF.PersonajeListas = Listas

local ALTO_FILA = 24
local LISTAS, ORDEN = {}, {}
local ventanas = {}

-- datos: Cuantos(), Fila(i) -> { texto, cabecera, plegada, hijo, icono, barra = { valor, max,
-- r, g, b, texto }, derecha, marcada }, Clic(i, boton), Ayuda(i), vacio
local function Lista(clave, nombre, orden, tecla, datos)
    datos.clave, datos.nombre, datos.orden, datos.tecla = clave, nombre, orden, tecla
    LISTAS[clave] = datos
    ORDEN[#ORDEN + 1] = clave
end
Listas.LISTAS = LISTAS

-----------------------------------
-- Las cuatro listas

-- Monedas (con el oro arriba)
local ICONOS_EXTRA = { [1] = 'Interface\\PVPFrame\\PVP-ArenaPoints-Icon' }
Lista('monedas', 'Monedas', 4, 'TokenFrame', {
    Cuantos = function() return (GetCurrencyListSize and GetCurrencyListSize() or 0) + 1 end,
    Fila = function(i)
        if i == 1 then
            return { texto = 'Oro', derecha = GetCoinTextureString and GetCoinTextureString(GetMoney()) or tostring(GetMoney()) }
        end
        local nombre, cabecera, abierta, _, seguida, cantidad, extra, icono = GetCurrencyListInfo(i - 1)
        if extra == 2 then icono = 'Interface\\PVPFrame\\PVP-Currency-' .. (UnitFactionGroup('player') or 'Alliance')
        elseif ICONOS_EXTRA[extra] then icono = ICONOS_EXTRA[extra] end
        return { texto = nombre, cabecera = cabecera, plegada = cabecera and not abierta, icono = not cabecera and icono or nil,
            derecha = not cabecera and tostring(cantidad or 0) or nil, marcada = seguida }
    end,
    Clic = function(i)
        if i == 1 then return end
        local _, cabecera, abierta, _, seguida = GetCurrencyListInfo(i - 1)
        if cabecera then
            if ExpandCurrencyList then ExpandCurrencyList(i - 1, abierta and 0 or 1) end
        elseif SetCurrencyBackpack then
            SetCurrencyBackpack(i - 1, seguida and 0 or 1)
        end
    end,
    Ayuda = function(i)
        if i == 1 then GameTooltip:SetText('Oro', 1, 1, 1) return end
        if GameTooltip.SetCurrencyToken then GameTooltip:SetCurrencyToken(i - 1) end
        GameTooltip:AddLine('Clic: mostrarla en la mochila (hasta 3)', 0.6, 0.6, 0.6)
    end,
})

-- Habilidades (armas, defensa, idiomas...): en WotLK importan
Lista('habilidades', 'Habilidades', 5, 'SkillFrame', {
    Cuantos = function() return GetNumSkillLines and GetNumSkillLines() or 0 end,
    Fila = function(i)
        local nombre, cabecera, abierta, rango, temporal, modificador, maximo = GetSkillLineInfo(i)
        local f = { texto = nombre, cabecera = cabecera, plegada = cabecera and not abierta }
        if not cabecera and maximo and maximo > 1 then
            local total = (rango or 0) + (temporal or 0) + (modificador or 0)
            f.barra = { rango or 0, maximo, 0.25, 0.45, 0.85, total .. ' / ' .. maximo }
        end
        return f
    end,
    Clic = function(i)
        local _, cabecera, abierta = GetSkillLineInfo(i)
        if cabecera then
            if abierta then CollapseSkillHeader(i) else ExpandSkillHeader(i) end
        end
    end,
    Ayuda = function(i)
        local nombre, _, _, _, _, _, _, _, _, _, _, _, descripcion = GetSkillLineInfo(i)
        GameTooltip:SetText(nombre or '', 1, 1, 1)
        if descripcion and descripcion ~= '' then GameTooltip:AddLine(descripcion, nil, nil, nil, true) end
    end,
})

-- Reputación
local function NombreNivel(n)
    local sexo = UnitSex and UnitSex('player') or 2
    return (GetText and GetText('FACTION_STANDING_LABEL' .. n, sexo)) or _G['FACTION_STANDING_LABEL' .. n] or ''
end
Lista('reputacion', 'Reputación', 6, 'ReputationFrame', {
    Cuantos = function() return GetNumFactions and GetNumFactions() or 0 end,
    Fila = function(i)
        local nombre, _, nivel, minimo, maximo, valor, _, _, cabecera, plegada, tieneRep, seguida, hijo = GetFactionInfo(i)
        local f = { texto = nombre, cabecera = cabecera, plegada = plegada, hijo = hijo, marcada = seguida }
        if not cabecera or tieneRep then
            local c = FACTION_BAR_COLORS and FACTION_BAR_COLORS[nivel] or { r = 0.6, g = 0.6, b = 0.6 }
            f.barra = { (valor or 0) - (minimo or 0), math.max(1, (maximo or 1) - (minimo or 0)), c.r, c.g, c.b,
                NombreNivel(nivel) .. '  ' .. ((valor or 0) - (minimo or 0)) .. ' / ' .. ((maximo or 0) - (minimo or 0)) }
        end
        return f
    end,
    Clic = function(i)
        local _, _, _, _, _, _, _, _, cabecera, plegada, tieneRep, seguida = GetFactionInfo(i)
        if cabecera and not tieneRep then
            if plegada then ExpandFactionHeader(i) else CollapseFactionHeader(i) end
        elseif SetWatchedFactionIndex then
            SetWatchedFactionIndex(seguida and 0 or i)
        end
    end,
    Ayuda = function(i)
        local nombre, descripcion, nivel, minimo, maximo, valor, _, _, cabecera = GetFactionInfo(i)
        GameTooltip:SetText(nombre or '', 1, 1, 1)
        if descripcion and descripcion ~= '' then GameTooltip:AddLine(descripcion, nil, nil, nil, true) end
        if not cabecera or (valor and maximo) then
            GameTooltip:AddLine(NombreNivel(nivel) .. ': ' .. ((valor or 0) - (minimo or 0)) .. ' / ' .. ((maximo or 0) - (minimo or 0)), 1, 0.82, 0)
        end
        GameTooltip:AddLine('Clic: seguirla en la barra de experiencia', 0.6, 0.6, 0.6)
    end,
})

-----------------------------------
-- Filas

local function CrearFila(v, k)
    local b = CreateFrame('Button', nil, v.panel)
    b:SetHeight(ALTO_FILA)
    b:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    b.fondo = b:CreateTexture(nil, 'BACKGROUND')
    b.fondo:SetAllPoints()
    b.signo = b:CreateTexture(nil, 'ARTWORK')
    b.signo:SetWidth(14); b.signo:SetHeight(14)
    b.signo:SetPoint('LEFT', 4, 0)
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetWidth(18); b.icono:SetHeight(18)
    b.texto = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    b.texto:SetJustifyH('LEFT')
    b.derecha = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    b.derecha:SetPoint('RIGHT', -8, 0)
    b.derecha:SetJustifyH('RIGHT')
    b.barra = CreateFrame('StatusBar', nil, b)
    b.barra:SetWidth(230); b.barra:SetHeight(16)
    b.barra:SetPoint('RIGHT', -6, 0)
    b.barra:SetStatusBarTexture('Interface\\TargetingFrame\\UI-StatusBar')
    b.barra.fondo = b.barra:CreateTexture(nil, 'BACKGROUND')
    b.barra.fondo:SetAllPoints()
    b.barra.fondo:SetTexture(0, 0, 0, 0.6)
    b.barra.texto = b.barra:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    b.barra.texto:SetPoint('CENTER')
    b:SetScript('OnClick', function(self, boton)
        local l = LISTAS[v.clave]
        if l.Clic and self.indice then
            l.Clic(self.indice, boton)
            Listas.Dibujar(v)
        end
    end)
    b:SetScript('OnEnter', function(self)
        local l = LISTAS[v.clave]
        if not (l.Ayuda and self.indice) then return end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        l.Ayuda(self.indice)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    v.filas[k] = b
    return b
end

local function PonerFila(b, f)
    local x
    if f.cabecera then
        b.signo:SetTexture(f.plegada and 'Interface\\Buttons\\UI-PlusButton-Up' or 'Interface\\Buttons\\UI-MinusButton-Up')
        b.signo:Show()
        b.fondo:SetTexture(0.25, 0.18, 0.05, 0.5)
        b.texto:SetFontObject(GameFontNormal)
        x = 22
    else
        b.signo:Hide()
        b.fondo:SetTexture(0, 0, 0, 0)
        b.texto:SetFontObject(GameFontHighlight)
        x = f.hijo and 34 or 16
    end
    if f.icono then
        b.icono:SetTexture(f.icono)
        b.icono:ClearAllPoints(); b.icono:SetPoint('LEFT', x, 0)
        b.icono:Show()
        x = x + 22
    else
        b.icono:Hide()
    end
    b.texto:ClearAllPoints()
    b.texto:SetPoint('LEFT', x, 0)
    b.texto:SetText(f.texto or '')
    if f.marcada then b.texto:SetTextColor(1, 0.82, 0) elseif not f.cabecera then b.texto:SetTextColor(1, 1, 1) end
    if f.barra then
        local v = f.barra
        b.barra:SetMinMaxValues(0, v[2])
        b.barra:SetValue(math.min(v[1], v[2]))
        b.barra:SetStatusBarColor(v[3], v[4], v[5])
        b.barra.texto:SetText(v[6] or '')
        b.barra:Show()
        b.texto:SetPoint('RIGHT', b.barra, 'LEFT', -6, 0)
    else
        b.barra:Hide()
        b.texto:SetPoint('RIGHT', b.derecha, 'LEFT', -6, 0)
    end
    b.derecha:SetText(f.derecha or '')
end

-- Dos columnas que se leen de arriba abajo: primero la izquierda, luego la derecha
function Listas.Dibujar(v)
    if not v or not v:IsShown() then return end
    local l = LISTAS[v.clave]
    if l.propia then return l.propia.Dibujar(v) end
    local total = l.Cuantos()
    local visibles = v.porColumna * v.columnas
    FauxScrollFrame_Update(v.desplazar, total, visibles, ALTO_FILA)
    local desde = FauxScrollFrame_GetOffset(v.desplazar) or 0
    for k = 1, visibles do
        local b = v.filas[k] or CrearFila(v, k)
        local col, fila = math.floor((k - 1) / v.porColumna), (k - 1) % v.porColumna
        b:ClearAllPoints()
        b:SetPoint('TOPLEFT', 8 + col * (v.anchoColumna + 16), -8 - fila * ALTO_FILA)
        b:SetWidth(v.anchoColumna)
        local i = desde + k
        if i <= total then
            b.indice = i
            PonerFila(b, l.Fila(i))
            b:Show()
        else
            b.indice = nil
            b:Hide()
        end
    end
    for k = visibles + 1, #v.filas do v.filas[k].indice = nil; v.filas[k]:Hide() end
    if total == 0 and l.vacio then v.vacio:SetText(l.vacio); v.vacio:Show() else v.vacio:Hide() end
end

-----------------------------------
-- Ventanas

-- Medida de la ventana: dos columnas, o una si las ventanas están contraídas
local function Medir(v)
    local C = DF.Contraida
    local corta = C and C.Activa()
    local ancho, alto = Personaje.Medida()
    if corta then ancho, alto = C.Medida() end
    v.columnas = corta and 1 or 2
    v.anchoColumna = math.floor((ancho - 24 - 16 - 30 - 16 * (v.columnas - 1)) / v.columnas)
    v.porColumna = math.floor((alto - Personaje.ARRIBA - 12 - 16) / ALTO_FILA)
    if C then C.Medir(v, ancho, alto) end
    local propia = LISTAS[v.clave].propia
    if propia then propia.Medir(v) end
end

function Listas.Ventana(clave)
    if ventanas[clave] then return ventanas[clave] end
    local l = LISTAS[clave]
    local v = Personaje.CrearMarco('DFPersonaje' .. clave, l.nombre)
    v.clave = clave
    v.filas = {}
    if l.propia then -- con su propio dibujo (Habilidades.lua)
        l.propia.Crear(v)
        if DF.Contraida then v.contraer = DF.Contraida.Boton(v.arriba, v.cerrar) end
        Medir(v)
        v:SetScript('OnShow', function(self)
            if PlaySound then PlaySound('igCharacterInfoTab') end
            Personaje.Encabezado(self)
            l.propia.AlMostrar(self)
            l.propia.Dibujar(self)
        end)
        ventanas[clave] = v
        return v
    end
    local p = CreateFrame('Frame', nil, v)
    p:SetPoint('TOPLEFT', 12, -Personaje.ARRIBA)
    p:SetPoint('BOTTOMRIGHT', -12, 12)
    H.Interior(p)
    v.panel = p
    if DF.Contraida then v.contraer = DF.Contraida.Boton(v.arriba, v.cerrar) end
    Medir(v)
    v.desplazar = CreateFrame('ScrollFrame', 'DFPersonaje' .. clave .. 'Desplazar', p, 'FauxScrollFrameTemplate')
    v.desplazar:SetPoint('TOPLEFT', 8, -8)
    v.desplazar:SetPoint('BOTTOMRIGHT', -30, 8)
    v.desplazar:SetScript('OnVerticalScroll', function(self, d)
        FauxScrollFrame_OnVerticalScroll(self, d, ALTO_FILA, function() Listas.Dibujar(v) end)
    end)
    v.vacio = p:CreateFontString(nil, 'OVERLAY', 'GameFontDisable')
    v.vacio:SetPoint('TOPLEFT', 16, -16)
    v:SetScript('OnShow', function(self)
        if PlaySound then PlaySound('igCharacterInfoTab') end
        Personaje.Encabezado(self)
        Listas.Dibujar(self)
    end)
    ventanas[clave] = v
    return v
end

if DF.Contraida then
    DF.Contraida.Enganchar(function()
        for _, v in pairs(ventanas) do Medir(v); Listas.Dibujar(v) end
    end)
end

function Listas.Alternar(clave)
    if not Personaje.Activo() then return end
    local v = Listas.Ventana(clave)
    if v:IsShown() then v:Hide() else v:Show() end
end

-- Las teclas del juego abren su pestaña
for _, clave in ipairs(ORDEN) do
    local l = LISTAS[clave]
    if l.tecla then Personaje.Teclas[l.tecla] = function() Listas.Alternar(clave) end end
end

-- Escala y apagado, como Personaje
Personaje.Enganchar({
    AlEscalar = function(valor) for _, v in pairs(ventanas) do v:SetScale(valor) end end,
    AlApagar = function() for _, v in pairs(ventanas) do v:Hide() end end,
})

local eventos = CreateFrame('Frame')
for _, e in ipairs({ 'UPDATE_FACTION', 'CURRENCY_DISPLAY_UPDATE', 'PLAYER_MONEY',
    'SKILL_LINES_CHANGED', 'CHAT_MSG_SKILL', 'PLAYER_LEVEL_UP', 'UNIT_NAME_UPDATE' }) do
    eventos:RegisterEvent(e)
end
eventos:SetScript('OnEvent', function()
    for _, v in pairs(ventanas) do
        if v:IsShown() then Personaje.Encabezado(v); Listas.Dibujar(v) end
    end
end)

-----------------------------------
-- Pestañas en la ventana de poderes (después de Personaje, Libro y Talentos)

if DF.Poderes then
    for _, clave in ipairs(ORDEN) do
        local l = LISTAS[clave]
        DF.Poderes.Registrar({
            clave = clave, texto = l.nombre, orden = l.orden,
            Crear = function()
                if not Personaje.Activo() then return end
                return Listas.Ventana(clave)
            end,
        })
    end
end
