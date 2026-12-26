-- Ventana social: pestaña Amigos, con la lista de ignorados. Se puede quitar.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local S = DF.Social
if not S then return end

local A = {}
S.Amigos = A

local FILAS, ALTO_FILA = 9, 34
local ESTADO = 'Interface\\FriendsFrame\\StatusIcon-'
local ESTADOS = { { 'Online', 'Disponible' }, { 'Away', 'Ausente' }, { 'DnD', 'Ocupado' } }

local p
local vista = 'amigos'                 -- o 'ignorados'
local elegido = {}                     -- nombre elegido en cada vista

-----------------------------------
-- Datos

local function Amigo(i)
    local nombre, nivel, clase, zona, conectado, estado, nota = GetFriendInfo(i)
    if not nombre then return end
    return { nombre = nombre, nivel = nivel, clase = clase, clave = S.Clase(clase), zona = zona,
        conectado = conectado and true or false, estado = estado, nota = nota }
end

local function Leer()
    local l = {}
    if vista == 'ignorados' then
        for i = 1, GetNumIgnores() or 0 do l[#l + 1] = { nombre = GetIgnoreName(i), ignorado = true } end
        return l
    end
    local si, no = {}, {}
    for i = 1, GetNumFriends() or 0 do
        local a = Amigo(i)
        if a then
            local t = a.conectado and si or no
            t[#t + 1] = a
        end
    end
    for _, g in ipairs({ { 'Conectados', si }, { 'Desconectados', no } }) do
        if #g[2] > 0 then
            l[#l + 1] = { seccion = g[1] .. ' (' .. #g[2] .. ')' }
            for _, a in ipairs(g[2]) do l[#l + 1] = a end
        end
    end
    return l
end

local function Elegido()
    for _, d in ipairs(p.lista.datos) do
        if d.nombre and d.nombre == elegido[vista] then return d end
    end
end

-----------------------------------
-- Acciones

local function Nota(a)
    S.Pedir('Nota para ' .. a.nombre .. ':', a.nota, 48, function(texto) SetFriendNotes(a.nombre, texto) end)
end

local function Quitar(a)
    S.Confirmar('¿Quitar a ' .. a.nombre .. ' de tu lista de amigos?', function() RemoveFriend(a.nombre) end)
end

local function Menu(a)
    if a.ignorado then
        S.Menu(a.nombre, { { text = 'Dejar de ignorar', func = function() DelIgnore(a.nombre) end } })
        return
    end
    S.Menu(a.nombre, {
        a.conectado and { text = 'Susurrar', func = function() S.Susurrar(a.nombre) end },
        a.conectado and { text = 'Invitar a grupo', func = function() S.Invitar(a.nombre) end },
        -- Recluta a un amigo: traerlo contigo
        a.conectado and CanSummonFriend and CanSummonFriend(a.nombre)
            and { text = 'Invocar', func = function() SummonFriend(a.nombre) end },
        { text = 'Cambiar la nota', func = function() Nota(a) end },
        { text = 'Ignorar', func = function() AddIgnore(a.nombre) end },
        { text = 'Quitar de amigos', func = function() Quitar(a) end },
    })
end

-- Con un jugador de los tuyos como objetivo va directo; si no, pregunta el nombre
local function Objetivo()
    if not (UnitIsPlayer('target') and UnitCanCooperate('player', 'target')) or UnitIsUnit('target', 'player') then return end
    local nombre, reino = UnitName('target')
    if S.Hay(reino) then nombre = nombre .. '-' .. reino end
    return nombre
end

local function Agregar()
    if vista == 'amigos' then return FriendsFrameAddFriendButton_OnClick(FriendsFrameAddFriendButton) end
    local nombre = Objetivo()
    if nombre then AddIgnore(nombre) else StaticPopup_Show('ADD_IGNORE') end
end

local function Accion()
    local a = Elegido()
    if not a then return end
    if a.ignorado then DelIgnore(a.nombre) else S.Susurrar(a.nombre) end
end

-----------------------------------
-- Pintar

local function CrearFila(b)
    b.fondo = b:CreateTexture(nil, 'BACKGROUND')
    b.fondo:SetPoint('TOPLEFT', 0, -1)
    b.fondo:SetPoint('BOTTOMRIGHT', 0, 1)
    b.cabeza = S.Poner(b:CreateTexture(nil, 'BORDER'), 'seccion')
    b.cabeza:SetPoint('LEFT', 0, 0); b.cabeza:SetPoint('RIGHT', 0, 0)
    b.cabeza:SetHeight(24)
    b.seccion = S.Texto(b, 'GameFontNormalSmall')
    b.seccion:SetPoint('LEFT', 10, 0)
    b.estado = b:CreateTexture(nil, 'ARTWORK')
    b.estado:SetWidth(16); b.estado:SetHeight(16)
    b.estado:SetPoint('TOPLEFT', 4, -3)
    b.nombre = S.Texto(b, 'GameFontNormal')
    b.nombre:SetPoint('TOPLEFT', 24, -4)
    b.nombre:SetPoint('RIGHT', -32, 0)
    b.info = S.Texto(b, 'GameFontDisableSmall')
    b.info:SetPoint('BOTTOMLEFT', 24, 4)
    b.info:SetPoint('RIGHT', -32, 0)
    b.invitar = CreateFrame('Button', nil, b)
    b.invitar:SetWidth(24); b.invitar:SetHeight(30)
    b.invitar:SetPoint('RIGHT', -3, 0)
    for metodo, pieza in pairs({ SetNormalTexture = 'invitar', SetPushedTexture = 'invitarPulsado', SetHighlightTexture = 'invitarLuz' }) do
        local t = b.invitar:CreateTexture(nil, pieza == 'invitarLuz' and 'HIGHLIGHT' or 'ARTWORK')
        t:SetAllPoints()
        S.Poner(t, pieza)
        b.invitar[metodo](b.invitar, t)
    end
    b.invitar:SetScript('OnClick', function() S.Invitar(b.dato and b.dato.nombre) end)
    S.Ayuda(b.invitar, 'Invitar a grupo')
    b:SetScript('OnClick', function(self, boton)
        local a = self.dato
        if not a or a.seccion then return end
        S.Sonido('igMainMenuOptionCheckBoxOn')
        elegido[vista] = a.nombre
        A.Pintar()
        if boton == 'RightButton' then Menu(a) end
    end)
    b:SetScript('OnDoubleClick', function(self)
        local a = self.dato
        if a and a.conectado then S.Susurrar(a.nombre) end
    end)
    b:SetScript('OnEnter', function(self)
        local a = self.dato
        if not a or a.seccion or a.ignorado then return end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(a.nombre, S.Color(a.clave))
        if a.conectado then
            GameTooltip:AddLine('Nivel ' .. (a.nivel or '?') .. ' ' .. (a.clase or ''), 1, 1, 1)
            GameTooltip:AddLine(a.zona or '', 1, 1, 1)
        else
            GameTooltip:AddLine('Desconectado', 0.6, 0.6, 0.6)
        end
        if S.Hay(a.nota) then GameTooltip:AddLine('Nota: ' .. a.nota, 1, 0.82, 0, true) end
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
end

local function PintarFila(b, a)
    local es = a.seccion ~= nil
    S.Ver(b.cabeza, es); S.Ver(b.seccion, es)
    S.Ver(b.fondo, not es); S.Ver(b.nombre, not es)
    S.Ver(b.info, not es and not a.ignorado)
    S.Ver(b.estado, not es and not a.ignorado)
    S.Ver(b.invitar, a.conectado)
    S.Ver(b.marca, not es and a.nombre == elegido[vista])
    if es then b.seccion:SetText(a.seccion) return end
    if a.ignorado then
        b.nombre:SetText(a.nombre or '')
        b.nombre:SetTextColor(1, 1, 1)
        b.fondo:SetTexture(0.6, 0.6, 0.6, 0.05)
        return
    end
    if a.conectado then
        local cual = a.estado == (CHAT_FLAG_AFK or '<Ausente>') and 'Away' or a.estado == (CHAT_FLAG_DND or '<Ocupado>') and 'DnD' or 'Online'
        b.estado:SetTexture(ESTADO .. cual)
        b.nombre:SetText(a.nombre .. '|cffffffff, nivel ' .. (a.nivel or '?') .. ' ' .. (a.clase or '') .. '|r')
        b.nombre:SetTextColor(S.Color(a.clave))
        b.fondo:SetTexture(1, 0.824, 0, 0.05)
    else
        b.estado:SetTexture(ESTADO .. 'Offline')
        b.nombre:SetText(a.nombre)
        b.nombre:SetTextColor(0.49, 0.52, 0.54)
        b.fondo:SetTexture(0.588, 0.588, 0.588, 0.05)
    end
    local info = a.conectado and a.zona or 'Desconectado'
    if S.Hay(a.nota) then info = info .. '  |cffffd100' .. a.nota .. '|r' end
    b.info:SetText(info)
end

local function PintarEstado()
    local n = UnitIsAFK('player') and 2 or UnitIsDND('player') and 3 or 1
    p.estado.n = n
    p.estado.icono:SetTexture(ESTADO .. ESTADOS[n][1])
    p.estado.texto:SetText(ESTADOS[n][2])
end

-- Cambia Disponible, Ausente u Ocupado (repetir el aviso lo quita)
function A.Estado(n)
    if n == p.estado.n then return end
    if n == 1 then
        SendChatMessage('', p.estado.n == 2 and 'AFK' or 'DND')
    else
        SendChatMessage('', n == 2 and 'AFK' or 'DND')
    end
end

function A.Pintar()
    p.lista:Pintar()
    local a = Elegido()
    S.Activar(p.accion, a and (a.ignorado or a.conectado))
end

function A.Actualizar()
    if not (p and S.Viendo('amigos')) then return end
    p.lista.datos = Leer()
    PintarEstado()
    local amigos = vista == 'amigos'
    S.Ver(p.vacio, #p.lista.datos == 0)
    p.vacio:SetText(amigos and 'Tu lista de amigos está vacía.' or 'No ignoras a nadie.')
    p.agregar:SetText(amigos and 'Añadir amigo' or 'Ignorar jugador')
    p.accion:SetText(amigos and 'Enviar mensaje' or 'Dejar de ignorar')
    for clave, b in pairs(p.vistas) do
        if clave == vista then b:LockHighlight() else b:UnlockHighlight() end
    end
    A.Pintar()
end

function A.Vista(v)
    if v ~= vista then
        vista = v
        if p then p.lista:Arriba() end
    end
    S.Titulo()
    A.Actualizar()
end

-----------------------------------

local function Crear(panel)
    p = panel
    p.estado = CreateFrame('Button', nil, p)
    p.estado:SetWidth(110); p.estado:SetHeight(20)
    p.estado:SetPoint('TOPLEFT', 66, -32)
    p.estado.icono = p.estado:CreateTexture(nil, 'ARTWORK')
    p.estado.icono:SetWidth(16); p.estado.icono:SetHeight(16)
    p.estado.icono:SetPoint('LEFT')
    p.estado.texto = S.Texto(p.estado)
    p.estado.texto:SetPoint('LEFT', 20, 0)
    local flecha = p.estado:CreateTexture(nil, 'ARTWORK')
    flecha:SetTexture('Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up')
    flecha:SetWidth(18); flecha:SetHeight(18)
    flecha:SetPoint('LEFT', p.estado.texto, 'RIGHT', 2, 0)
    p.estado:SetScript('OnClick', function()
        local l = {}
        for i, e in ipairs(ESTADOS) do
            l[i] = { text = '|T' .. ESTADO .. e[1] .. ':16|t ' .. e[2], checked = i == p.estado.n, func = function() A.Estado(i) end }
        end
        S.Menu('Tu estado', l)
    end)

    p.vistas = {}
    local antes
    for _, v in ipairs({ { 'ignorados', 'Ignorados' }, { 'amigos', 'Amigos' } }) do
        local b = S.Boton(p, v[2], 84, function() S.Sonido('igCharacterInfoTab'); A.Vista(v[1]) end)
        if antes then b:SetPoint('RIGHT', antes, 'LEFT', -2, 0) else b:SetPoint('TOPRIGHT', -12, -31) end
        p.vistas[v[1]], antes = b, b
    end

    p.lista = S.Lista(p, 'DFSocialAmigosLista', FILAS, ALTO_FILA, CrearFila, PintarFila)
    p.lista:SetPoint('TOPLEFT', 8, -60)
    p.lista:SetPoint('BOTTOMRIGHT', -8, 34)
    p.vacio = S.Texto(p.lista, 'GameFontDisable', 'CENTER')
    p.vacio:SetPoint('TOP', 0, -40)

    p.agregar = S.Boton(p, 'Añadir amigo', 140, Agregar)
    p.agregar:SetPoint('BOTTOMLEFT', 10, 7)
    p.accion = S.Boton(p, 'Enviar mensaje', 140, Accion)
    p.accion:SetPoint('BOTTOMRIGHT', -10, 7)

    p:SetScript('OnEvent', function() A.Actualizar() end)
    for _, e in ipairs({ 'FRIENDLIST_UPDATE', 'IGNORELIST_UPDATE', 'PLAYER_FLAGS_CHANGED' }) do p:RegisterEvent(e) end
end

S.Registrar({
    clave = 'amigos', orden = 1, nombre = 'Amigos',
    titulo = function() return vista == 'amigos' and 'Lista de amigos' or 'Lista de ignorados' end,
    retrato = 'Interface\\FriendsFrame\\FriendsFrameScrollIcon',
    Crear = Crear,
    AlMostrar = function(_, sub)
        ShowFriends() -- pide la lista al servidor
        A.Vista(sub or vista)
    end,
})
