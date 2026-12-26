-- Ventana social: pestaña Hermandad como la de Retail (Hermandad y comunidades): columna azul con
-- tu hermandad a la izquierda, y a la derecha las vistas Lista e Información, con sus pestañas de
-- icono en el borde. La vista Chat está en SocialHermandadChat.lua y la ficha del miembro en
-- SocialMiembro.lua. Medidas de CommunitiesFrame de Retail. Se puede quitar.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas
local S = DF.Social
if not S then return end

local G = {}
S.Hermandad = G

local ANCHO, COLUMNA = 780, 172        -- la ventana y la columna azul
local FILAS, ALTO_FILA = 20, 17
local TOPE_INFO = 500                  -- letras que admite la información de la hermandad

-- Vistas del borde derecho: { clave, nombre, icono, Crear(marco), Actualizar(marco), Mostrar(marco) }
local vistas, porClave = {}, {}
G.vista = 'lista'

local p
local miembros = {}                    -- toda la lista leída
local buscado = ''
local orden, alReves = 'conectado', false

-----------------------------------
-- Datos

function G.Leer()
    local l = {}
    for i = 1, GetNumGuildMembers() or 0 do
        local nombre, rango, nRango, nivel, clase, zona, nota, notaOficial, conectado, estado, clave = GetGuildRosterInfo(i)
        if nombre then
            l[#l + 1] = { indice = i, nombre = nombre, rango = rango, nRango = nRango or 0, nivel = nivel or 0, clase = clase,
                zona = zona or '', nota = nota or '', notaOficial = notaOficial or '', conectado = conectado and true or false,
                estado = estado or '', clave = clave }
        end
    end
    miembros = l
    return l
end
function G.Miembros() return miembros end

-- El número de cada uno cambia al reordenarse la lista: se busca siempre por su nombre
function G.Buscar(nombre)
    for i = 1, GetNumGuildMembers() or 0 do
        if GetGuildRosterInfo(i) == nombre then return i end
    end
end

function G.Miembro(nombre)
    for _, m in ipairs(miembros) do if m.nombre == nombre then return m end end
end

function G.Cuenta()
    local conectados = 0
    for _, m in ipairs(miembros) do if m.conectado then conectados = conectados + 1 end end
    return conectados, GetNumGuildMembers(true) or #miembros
end

function G.UltimaVez(m)
    if m.conectado then return 'Conectado' end
    return RecentTimeDate(GetGuildRosterLastOnline(m.indice))
end

local function Valor(m, clave)
    if clave == 'clase' then return S.Llano(m.clase) end
    local v = m[clave]
    return type(v) == 'string' and S.Llano(v) or v
end

local function Ordenar(l)
    local porNumero = orden == 'nivel'
    table.sort(l, function(a, b)
        -- Los conectados siempre arriba
        if a.conectado ~= b.conectado then return a.conectado end
        if orden ~= 'conectado' then
            local x, y = Valor(a, orden), Valor(b, orden)
            if x ~= y then
                if porNumero ~= alReves then return x > y end
                return x < y
            end
        end
        return a.nombre < b.nombre
    end)
    return l
end

-- Los que se ven en la lista: los que pasan el buscador, en el orden elegido
function G.Filtrados()
    local l, quiero = {}, S.Llano(buscado)
    for _, m in ipairs(miembros) do
        if quiero == '' or S.Llano(m.nombre .. ' ' .. (m.clase or '') .. ' ' .. m.zona .. ' ' .. (m.rango or '') .. ' ' .. m.nota):find(quiero, 1, true) then
            l[#l + 1] = m
        end
    end
    return Ordenar(l)
end

-----------------------------------
-- Acciones

function G.Salir()
    local nombre = GetGuildInfo('player')
    if IsGuildLeader() then
        StaticPopup_Show('CONFIRM_GUILD_DISBAND') -- pregunta antes de disolver
    else
        StaticPopup_Show('CONFIRM_GUILD_LEAVE', nombre)
    end
end

function G.Invitar()
    local nombre = UnitIsPlayer('target') and UnitCanCooperate('player', 'target') and UnitName('target')
    if nombre and not GetGuildInfo('target') then
        S.Confirmar('¿Invitar a ' .. nombre .. ' a la hermandad?', function() GuildInvite(nombre) end)
    else
        StaticPopup_Show('ADD_GUILDMEMBER')
    end
end

-- Rangos y permisos: la ventana del juego, al lado de la nuestra
function G.Rangos()
    local r = GuildControlPopupFrame
    if not r then return end
    if r:IsShown() then r:Hide() return end
    if S.Combate() then H.Aviso('Los rangos no se pueden cambiar en combate.') return end
    if S.Ficha then S.Ficha.Cerrar() end
    GuildControlPopupFrame_Initialize()
    -- El juego lo usa para no dejar borrar un rango con gente
    local ultimo, n = GuildControlGetNumRanks() - 1, 0
    for _, m in ipairs(miembros) do if m.nRango == ultimo then n = n + 1 end end
    FriendsFrame.playersInBotRank = n
    r:ClearAllPoints()
    r:SetPoint('TOPLEFT', S.Ventana(), 'TOPRIGHT', 34, 0)
    r:SetFrameStrata('HIGH')
    r:Show()
    r:Raise()
end

function G.Menu(m)
    local yo = m.nombre == UnitName('player')
    S.Menu(m.nombre, {
        m.conectado and not yo and { texto = 'Susurrar', alClic = function() S.Susurrar(m.nombre) end },
        m.conectado and not yo and { texto = 'Invitar a grupo', alClic = function() S.Invitar(m.nombre) end },
        not yo and { texto = 'Añadir a amigos', alClic = function() AddFriend(m.nombre) end },
        not yo and { texto = 'Ignorar', alClic = function() AddIgnore(m.nombre) end },
        IsGuildLeader() and not yo and { texto = 'Nombrar maestro de la hermandad', alClic = function()
            local d = StaticPopup_Show('CONFIRM_GUILD_PROMOTE', m.nombre)
            if d then d.data = m.nombre end
        end },
        yo and { texto = IsGuildLeader() and 'Disolver la hermandad' or 'Abandonar la hermandad', alClic = G.Salir },
    })
end

function G.Pulsar(m, boton)
    if not m then return end
    S.Sonido('igMainMenuOptionCheckBoxOn')
    if boton == 'RightButton' then
        G.Menu(m)
    elseif S.Ficha then
        S.Ficha.Alternar(m.nombre)
    end
end

-----------------------------------
-- Vista Lista

local COLUMNAS = { { 'nivel', 'Niv.', 38 }, { 'clase', 'Clase', 46 }, { 'nombre', 'Nombre', 118 }, { 'zona', 'Zona', 134 },
    { 'nRango', 'Rango', 108 }, { 'nota', 'Nota', 116 } }

local function CrearFila(b)
    b.nivel = S.Texto(b); b.nivel:SetPoint('LEFT', 6, 0); b.nivel:SetWidth(28)
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetWidth(15); b.icono:SetHeight(15); b.icono:SetPoint('LEFT', 49, 0)
    b.nombre = S.Texto(b, 'GameFontNormalSmall'); b.nombre:SetPoint('LEFT', 85, 0); b.nombre:SetWidth(112)
    b.zona = S.Texto(b); b.zona:SetPoint('LEFT', 202, 0); b.zona:SetWidth(128)
    b.rango = S.Texto(b); b.rango:SetPoint('LEFT', 335, 0); b.rango:SetWidth(102)
    b.nota = S.Texto(b); b.nota:SetPoint('LEFT', 442, 0); b.nota:SetPoint('RIGHT', -2, 0)
    for _, t in ipairs({ b.nombre, b.zona, b.rango, b.nota }) do t:SetHeight(ALTO_FILA) end
    b:SetScript('OnClick', function(self, boton) G.Pulsar(self.dato, boton) end)
    b:SetScript('OnEnter', function(self) G.Ayuda(self, self.dato) end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
end

function G.Ayuda(marco, m)
    if not m then return end
    GameTooltip:SetOwner(marco, 'ANCHOR_RIGHT')
    GameTooltip:SetText(m.nombre .. (m.estado ~= '' and ' ' .. m.estado or ''), S.Color(m.clave))
    GameTooltip:AddLine('Nivel ' .. m.nivel .. ' ' .. (m.clase or ''), 1, 1, 1)
    GameTooltip:AddLine(m.rango or '', 1, 0.82, 0)
    GameTooltip:AddLine(m.conectado and m.zona or ('Visto hace ' .. G.UltimaVez(m)), 1, 1, 1)
    if m.nota ~= '' then GameTooltip:AddLine('Nota: ' .. m.nota, 1, 0.82, 0, true) end
    if m.notaOficial ~= '' and CanViewOfficerNote() then
        GameTooltip:AddLine('Nota de oficial: ' .. m.notaOficial, 0.25, 0.75, 0.25, true)
    end
    GameTooltip:Show()
end

local function PintarFila(b, m)
    local c = m.conectado
    b.nivel:SetText(m.nivel)
    S.IconoClase(b.icono, m.clave)
    b.icono:SetAlpha(c and 1 or 0.4)
    b.nombre:SetText(m.nombre)
    if c then b.nombre:SetTextColor(S.Color(m.clave)) else b.nombre:SetTextColor(0.5, 0.5, 0.5) end
    b.zona:SetText(c and m.zona or G.UltimaVez(m))
    b.rango:SetText(m.rango)
    b.nota:SetText(m.nota)
    local t = c and 1 or 0.5
    for _, x in ipairs({ b.nivel, b.zona, b.rango, b.nota }) do x:SetTextColor(t, t, t) end
    S.Ver(b.marca, S.Ficha and S.Ficha.Nombre() == m.nombre)
end

local function CrearLista(v)
    v.fuera = CreateFrame('CheckButton', 'DFSocialDesconectados', v, 'UICheckButtonTemplate')
    v.fuera:SetWidth(22); v.fuera:SetHeight(22)
    v.fuera:SetPoint('TOPLEFT', 2, -4)
    local t = _G['DFSocialDesconectadosText']
    if t then t:SetText('Miembros desconectados') end
    v.fuera:SetScript('OnClick', function(self)
        S.Sonido('igMainMenuOptionCheckBoxOn')
        SetGuildRosterShowOffline(self:GetChecked() and true or false)
        G.Actualizar()
    end)
    v.buscar = S.Cuadro(v, 'DFSocialHermandadBuscar', 150, 'Buscar')
    v.buscar:SetPoint('TOPRIGHT', -8, -5)
    v.buscar.AlCambiar = function(_, texto)
        buscado = texto
        v.lista:Arriba()
        G.Actualizar()
    end
    if DF.Herramientas.Borrador then DF.Herramientas.Borrador(v.buscar, { pista = v.buscar.pista }) end
    v.cuenta = S.Texto(v, 'GameFontNormalSmall', 'RIGHT')
    v.cuenta:SetPoint('RIGHT', v.buscar, 'LEFT', -14, 0)
    v.columnas = S.Columnas(v, COLUMNAS, function(clave)
        if orden == clave then
            if alReves then orden, alReves = 'conectado', false else alReves = true end
        else
            orden, alReves = clave, false
        end
        G.Actualizar()
    end)
    v.columnas[1]:SetPoint('TOPLEFT', 3, -30)
    v.lista = S.Lista(v, 'DFSocialHermandadLista', FILAS, ALTO_FILA, CrearFila, PintarFila)
    v.lista:SetPoint('TOPLEFT', 0, -51)
    v.lista:SetPoint('BOTTOMRIGHT', 0, 0)
end

local function ActualizarLista(v)
    v.fuera:SetChecked(GetGuildRosterShowOffline())
    local si, total = G.Cuenta()
    v.cuenta:SetText('Conectados: |cffffffff' .. si .. '/' .. total .. '|r')
    v.lista.datos = G.Filtrados()
    v.lista:Pintar()
end

-----------------------------------
-- Vista Información: mensaje del día, información y registro

local function Caja(v, titulo, x, y, ancho, alto)
    local t = S.Texto(v, 'GameFontNormal')
    t:SetPoint('TOPLEFT', x + 4, -y)
    t:SetText(titulo)
    local c = CreateFrame('Frame', nil, v)
    c:SetPoint('TOPLEFT', x, -y - 18)
    c:SetWidth(ancho); c:SetHeight(alto)
    H.Interior(c)
    return c
end

local EVENTOS = { invite = GUILDEVENT_TYPE_INVITE, join = GUILDEVENT_TYPE_JOIN, promote = GUILDEVENT_TYPE_PROMOTE,
    demote = GUILDEVENT_TYPE_DEMOTE, remove = GUILDEVENT_TYPE_REMOVE, quit = GUILDEVENT_TYPE_QUIT }

local function Registro()
    local l = {}
    for i = GetNumGuildEvents() or 0, 1, -1 do
        local tipo, uno, otro, rango, anio, mes, dia, hora = GetGuildEventInfo(i)
        local frase = EVENTOS[tipo]
        if frase then
            l[#l + 1] = frase:format(uno or UNKNOWN, otro or UNKNOWN, rango or '')
                .. ' |cff009999(hace ' .. RecentTimeDate(anio, mes, dia, hora) .. ')|r'
        end
    end
    return l
end

local function Zona(c, nombre, ancho)
    local z = CreateFrame('ScrollFrame', nombre, c, 'UIPanelScrollFrameTemplate')
    z:SetPoint('TOPLEFT', 8, -8)
    z:SetPoint('BOTTOMRIGHT', -28, 8)
    H.FondoBarra(z)
    z.ancho = ancho
    return z
end

local function CrearInformacion(v)
    local dia = Caja(v, 'Mensaje del día', 0, 6, 310, 72)
    v.dia = S.Texto(dia)
    v.dia:SetPoint('TOPLEFT', 8, -8); v.dia:SetPoint('BOTTOMRIGHT', -8, 8)
    v.dia:SetJustifyV('TOP')
    v.editarDia = S.Boton(v, 'Editar', 70, function()
        S.Pedir('Mensaje del día de la hermandad:', GetGuildRosterMOTD(), 128, function(texto) GuildSetMOTD(texto) end)
    end)
    v.editarDia:SetPoint('BOTTOMRIGHT', dia, 'TOPRIGHT', 0, 0)

    local info = Caja(v, 'Información de la hermandad', 0, 104, 310, 250)
    v.zonaInfo = Zona(info, 'DFSocialInfoZona')
    v.info = CreateFrame('EditBox', 'DFSocialInfo', v.zonaInfo)
    v.info:SetMultiLine(true)
    v.info:SetAutoFocus(false)
    v.info:SetMaxLetters(TOPE_INFO)
    v.info:SetFontObject(GameFontHighlightSmall)
    v.info:SetWidth(270); v.info:SetHeight(230)
    v.zonaInfo:SetScrollChild(v.info)
    v.info.cursorOffset, v.info.cursorHeight = 0, 0 -- los usa el desplazamiento del juego
    v.info:SetScript('OnEscapePressed', function(self) self:ClearFocus(); G.guardado = nil; G.Actualizar() end)
    v.info:SetScript('OnTextChanged', function(self, propio)
        if ScrollingEdit_OnTextChanged then ScrollingEdit_OnTextChanged(self, v.zonaInfo) end
        if propio then S.Activar(v.guardar, CanEditGuildInfo()) end
    end)
    if ScrollingEdit_OnCursorChanged then
        v.info:SetScript('OnCursorChanged', ScrollingEdit_OnCursorChanged)
        v.info:SetScript('OnUpdate', function(self, t) ScrollingEdit_OnUpdate(self, t, v.zonaInfo) end)
    end
    info:EnableMouse(true)
    info:SetScript('OnMouseDown', function() if CanEditGuildInfo() then v.info:SetFocus() end end)
    v.guardar = S.Boton(v, 'Guardar', 80, function()
        G.guardado = v.info:GetText() or '' -- el juego devuelve lo anterior hasta el próximo aviso
        SetGuildInfoText(G.guardado)
        GuildRoster()
        v.info:ClearFocus()
        v.guardar:Disable()
    end)
    v.guardar:SetPoint('BOTTOMRIGHT', info, 'TOPRIGHT', 0, 0)

    local reg = Caja(v, 'Registro', 318, 6, 264, 348)
    v.zonaReg = Zona(reg, 'DFSocialRegistroZona')
    v.dentroReg = CreateFrame('Frame', nil, v.zonaReg)
    v.dentroReg:SetWidth(222); v.dentroReg:SetHeight(10)
    v.registro = S.Texto(v.dentroReg)
    v.registro:SetPoint('TOPLEFT'); v.registro:SetWidth(222)
    v.registro:SetJustifyV('TOP')
    v.zonaReg:SetScrollChild(v.dentroReg)
end

local function ActualizarInformacion(v)
    local dia = GetGuildRosterMOTD()
    v.dia:SetText(S.Hay(dia) and dia or '|cff808080Sin mensaje.|r')
    S.Activar(v.editarDia, CanEditMOTD())
    local editable = CanEditGuildInfo()
    v.info:EnableMouse(editable and true or false)
    if not (v.info.HasFocus and v.info:HasFocus()) then
        v.info:SetText(G.guardado or GetGuildInfoText() or '')
        v.guardar:Disable()
    end
    local l = Registro()
    v.registro:SetText(#l > 0 and table.concat(l, '\n') or 'Sin movimientos.')
    v.dentroReg:SetHeight(math.max(10, v.registro:GetHeight() or 10))
    if v.zonaReg.UpdateScrollChildRect then v.zonaReg:UpdateScrollChildRect() end
end

-----------------------------------
-- Pestañas de icono del borde derecho

function G.RegistrarVista(v)
    vistas[#vistas + 1] = v
    porClave[v.clave] = v
    table.sort(vistas, function(a, b) return a.orden < b.orden end)
end

local function Icono(v, i)
    local b = CreateFrame('CheckButton', nil, p)
    b:SetWidth(32); b:SetHeight(32)
    b:SetPoint('TOPLEFT', p, 'TOPRIGHT', 1, -36 - (i - 1) * 50)
    local placa = b:CreateTexture(nil, 'BACKGROUND')
    placa:SetTexture('Interface\\SpellBook\\SpellBook-SkillLineTab')
    placa:SetWidth(64); placa:SetHeight(64)
    placa:SetPoint('TOPLEFT', -3, 11)
    local t = b:CreateTexture(nil, 'ARTWORK')
    t:SetAllPoints()
    if v.icono then t:SetTexture(v.icono) else S.Poner(t, v.pieza) end
    b:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
    b:SetCheckedTexture('Interface\\Buttons\\CheckButtonHilight')
    local c = b.GetCheckedTexture and b:GetCheckedTexture()
    if c then c:SetBlendMode('ADD') end
    b:SetScript('OnClick', function() S.Sonido('igMainMenuOptionCheckBoxOn'); G.Vista(v.clave) end)
    S.Ayuda(b, v.nombre)
    return b
end

function G.Vista(clave)
    if not porClave[clave] then clave = 'lista' end
    G.vista = clave
    for _, v in ipairs(vistas) do
        local es = v.clave == clave
        if es and not v.marco then
            v.marco = CreateFrame('Frame', nil, p)
            v.marco:SetPoint('TOPLEFT', COLUMNA + 14, -24)
            v.marco:SetPoint('BOTTOMRIGHT', -8, 34)
            v.marco:SetFrameLevel(p:GetFrameLevel() + 1)
            v.Crear(v.marco)
        end
        if v.marco then S.Ver(v.marco, es) end
        v.boton:SetChecked(es)
    end
    local v = porClave[clave]
    if v.Mostrar then v.Mostrar(v.marco) end
    G.Actualizar()
end

-----------------------------------
-- Columna de la izquierda

-- Tabardo de la hermandad sobre el estandarte: fondo, emblema y borde, cada uno con su mitad de
-- arriba y de abajo; el lado derecho es el izquierdo en espejo (como en el banco de hermandad)
local CAPAS = { 'BORDER', 'ARTWORK', 'OVERLAY' }
local function Emblema(b)
    local m = CreateFrame('Frame', nil, b) -- por encima del estandarte
    m:SetPoint('TOPLEFT', b.estandarte, 'TOPLEFT', 9, -6)
    m:SetWidth(34); m:SetHeight(26)
    b.trozos = {}
    for i = 1, 6 do
        local arriba = i % 2 == 1
        for lado = 0, 1 do
            local t = m:CreateTexture(nil, CAPAS[math.ceil(i / 2)])
            t:SetWidth(17); t:SetHeight(arriba and 17 or 8.5)
            t:SetPoint('TOPLEFT', lado * 17, arriba and 0 or -17)
            if lado == 0 then t:SetTexCoord(0.5, 1, 0, 1) else t:SetTexCoord(1, 0.5, 0, 1) end
            b.trozos[#b.trozos + 1] = { t, i }
        end
    end
end

local function PintarEmblema(b)
    local archivos = { GetGuildTabardFileNames() }
    for _, t in ipairs(b.trozos) do
        local archivo = archivos[3] and archivos[t[2]] -- sin emblema no hay tabardo
        if archivo then t[1]:SetTexture(archivo) end
        S.Ver(t[1], archivo)
    end
end

local function CrearColumna()
    local c = CreateFrame('Frame', nil, p)
    c:SetPoint('TOPLEFT', 8, -24)
    c:SetPoint('BOTTOMLEFT', 8, 34)
    c:SetWidth(COLUMNA)
    H.Interior(c, true)
    local B = DF.Buscador
    if B and B.Suelta then
        -- El fondo azul y las filigranas de Retail (bluemenu), los mismos del buscador de grupo
        local azul = B.Suelta(c, 'BORDER', 'Columna', 0.00390625, 0.82421875, 0.18554688, 0.58984375)
        azul:SetPoint('TOPLEFT', 3, -3); azul:SetPoint('BOTTOMRIGHT', -3, 3)
        local a = B.Suelta(c, 'ARTWORK', 'Columna', 0.00390625, 0.72656250, 0.12988281, 0.18359375)
        a:SetWidth(155); a:SetHeight(55); a:SetPoint('TOP', 0, -5)
        local d = B.Suelta(c, 'ARTWORK', 'Columna', 0.26171875, 0.98437500, 0.06542969, 0.11914063)
        d:SetWidth(155); d:SetHeight(55); d:SetPoint('BOTTOM', 0, 4)
    end

    local b = CreateFrame('Button', nil, c)
    b:SetWidth(COLUMNA - 8); b:SetHeight(60)
    b:SetPoint('TOP', 0, -40)
    b:SetFrameLevel(c:GetFrameLevel() + 3)
    local verde = S.Poner(b:CreateTexture(nil, 'BACKGROUND'), 'verde')
    verde:SetAllPoints()
    b.estandarte = S.Poner(b:CreateTexture(nil, 'BORDER'), 'estandarte')
    b.estandarte:SetWidth(52); b.estandarte:SetHeight(50)
    b.estandarte:SetPoint('LEFT', 5, -3)
    b.estandarte:SetVertexColor(0.22, 0.21, 0.18)
    Emblema(b)
    b.nombre = S.Texto(b, 'GameFontNormal')
    b.nombre:SetPoint('LEFT', 60, 0); b.nombre:SetPoint('RIGHT', -8, 0)
    b.nombre:SetHeight(32) -- hasta dos líneas
    b.nombre:SetTextColor(0.25, 1, 0.25)
    local luz = S.Poner(b:CreateTexture(nil, 'HIGHLIGHT'), 'verde')
    luz:SetAllPoints(); luz:SetBlendMode('ADD'); luz:SetAlpha(0.6)
    b:SetScript('OnClick', function() G.Vista('lista') end)
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(GetGuildInfo('player') or '', 0.25, 1, 0.25)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    c.boton = b

    c.datos = S.Texto(c, 'GameFontHighlightSmall', 'CENTER')
    c.datos:SetPoint('TOP', b, 'BOTTOM', 0, -12)
    c.datos:SetWidth(COLUMNA - 24)
    c.salir = S.Boton(c, 'Abandonar', COLUMNA - 40, G.Salir)
    c.salir:SetPoint('BOTTOM', 0, 14)
    c.salir:SetFrameLevel(c:GetFrameLevel() + 3)
    return c
end

-----------------------------------

function G.Actualizar()
    if not (p and S.Viendo('hermandad')) then return end
    if not IsInGuild() then return end
    G.Leer()
    local nombre, rango = GetGuildInfo('player')
    local si, total = G.Cuenta()
    local c = p.columna
    c.boton.nombre:SetText(nombre or '')
    PintarEmblema(c.boton)
    c.datos:SetText('Tu rango: |cffffd100' .. (rango or '') .. '|r\n\nConectados: |cffffd100' .. si .. '/' .. total .. '|r')
    c.salir:SetText(IsGuildLeader() and 'Disolver' or 'Abandonar')
    S.Activar(p.invitar, CanGuildInvite())
    S.Activar(p.rangos, IsGuildLeader())
    local v = porClave[G.vista]
    if v and v.marco then v.Actualizar(v.marco) end
    if S.Ficha then S.Ficha.Actualizar() end
end

local function Crear(panel)
    p = panel
    p.columna = CrearColumna()
    for i, v in ipairs(vistas) do v.boton = Icono(v, i) end
    p.invitar = S.Boton(p, 'Invitar a miembro', 140, G.Invitar)
    p.invitar:SetPoint('BOTTOMRIGHT', -10, 7)
    p.rangos = S.Boton(p, 'Rangos y permisos', 150, G.Rangos)
    p.rangos:SetPoint('RIGHT', p.invitar, 'LEFT', -4, 0)
    p:SetScript('OnEvent', function(_, evento, pedir)
        if evento == 'PLAYER_GUILD_UPDATE' then
            S.PintarPestanas()
            if S.Viendo('hermandad') and not IsInGuild() then S.Mostrar('amigos') end
        elseif evento == 'GUILD_ROSTER_UPDATE' then
            if S.Viendo('hermandad') then
                G.guardado = nil
                if pedir then GuildRoster() end
            end
        end
        G.Actualizar()
    end)
    for _, e in ipairs({ 'GUILD_ROSTER_UPDATE', 'PLAYER_GUILD_UPDATE', 'GUILD_MOTD', 'GUILD_EVENT_LOG_UPDATE' }) do p:RegisterEvent(e) end
end

G.RegistrarVista({ clave = 'lista', orden = 2, nombre = 'Lista', icono = 'Interface\\Icons\\INV_Misc_GroupLooking',
    Crear = CrearLista, Actualizar = ActualizarLista })
G.RegistrarVista({ clave = 'info', orden = 3, nombre = 'Información', icono = 'Interface\\Icons\\INV_Scroll_03',
    Crear = CrearInformacion, Actualizar = ActualizarInformacion, Mostrar = function() QueryGuildEventLog() end })

S.Registrar({
    clave = 'hermandad', orden = 3, nombre = 'Hermandad', titulo = 'Hermandad',
    ancho = ANCHO, sobresale = 34,
    retrato = 'Interface\\Icons\\INV_Shirt_GuildTabard_01',
    Disponible = function()
        if IsInGuild() then return true end
        return false, 'No perteneces a ninguna hermandad.'
    end,
    Crear = Crear,
    AlMostrar = function()
        GuildRoster() -- pide la lista al servidor
        G.Vista(G.vista)
    end,
    AlOcultar = function()
        if GuildControlPopupFrame and GuildControlPopupFrame:IsShown() then GuildControlPopupFrame:Hide() end
        if S.Ficha then S.Ficha.Cerrar() end
    end,
})
