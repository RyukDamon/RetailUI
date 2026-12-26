-- Ventana social: pestaña Contactos como la de Retail (amigos), con la lista de ignorados en una
-- ventanita al lado que se abre desde el menú de la flecha. Se puede quitar.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas
local S = DF.Social
if not S then return end

local A = {}
S.Amigos = A

local FILAS, ALTO_FILA = 9, 34
local FILAS_IGNORADOS, ALTO_IGNORADO = 12, 17
local AMARILLO = { 0.996, 0.882, 0.361 } -- el de los amigos del juego en Retail
local ESTADO = 'Interface\\FriendsFrame\\StatusIcon-'
local ESTADOS = { { 'Online', 'Disponible' }, { 'Away', 'Ausente' }, { 'DnD', 'Ocupado' } }

local p
local ig                               -- la ventanita de ignorados
local elegido, elegidoIgnorado         -- nombres elegidos

-----------------------------------
-- Datos

local function Amigo(i)
    local nombre, nivel, clase, zona, conectado, estado, nota = GetFriendInfo(i)
    if not nombre then return end
    return { nombre = nombre, nivel = nivel, clase = clase, clave = S.Clase(clase), zona = zona,
        conectado = conectado and true or false, estado = estado, nota = nota }
end

local function Leer()
    local l, no = {}, {}
    for i = 1, GetNumFriends() or 0 do
        local a = Amigo(i)
        if a then
            local t = a.conectado and l or no
            t[#t + 1] = a
        end
    end
    -- Una raya separa a los conectados de los demás
    if #l > 0 and no[1] then no[1].raya = true end
    for _, a in ipairs(no) do l[#l + 1] = a end
    return l
end

local function LeerIgnorados()
    local l = {}
    for i = 1, GetNumIgnores() or 0 do l[#l + 1] = { nombre = GetIgnoreName(i) } end
    return l
end

local function Elegido(lista, nombre)
    for _, d in ipairs(lista.datos) do
        if d.nombre and d.nombre == nombre then return d end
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
    S.Menu(a.nombre, {
        a.conectado and { texto = 'Susurrar', alClic = function() S.Susurrar(a.nombre) end },
        a.conectado and { texto = 'Invitar a grupo', alClic = function() S.Invitar(a.nombre) end },
        -- Recluta a un amigo: traerlo contigo
        a.conectado and CanSummonFriend and CanSummonFriend(a.nombre)
            and { texto = 'Invocar', alClic = function() SummonFriend(a.nombre) end },
        { texto = 'Cambiar la nota', alClic = function() Nota(a) end },
        { texto = 'Ignorar', alClic = function() AddIgnore(a.nombre) end },
        { texto = 'Quitar de amigos', alClic = function() Quitar(a) end },
    })
end

-- Con un jugador de los tuyos como objetivo va directo; si no, pregunta el nombre
local function Objetivo()
    if not (UnitIsPlayer('target') and UnitCanCooperate('player', 'target')) or UnitIsUnit('target', 'player') then return end
    local nombre, reino = UnitName('target')
    if S.Hay(reino) then nombre = nombre .. '-' .. reino end
    return nombre
end

local function Agregar() FriendsFrameAddFriendButton_OnClick(FriendsFrameAddFriendButton) end

local function Ignorar()
    local nombre = Objetivo()
    if nombre then AddIgnore(nombre) else StaticPopup_Show('ADD_IGNORE') end
end

local function Mensaje()
    local a = Elegido(p.lista, elegido)
    if a then S.Susurrar(a.nombre) end
end

local function DejarDeIgnorar()
    local d = Elegido(ig.lista, elegidoIgnorado)
    if d then DelIgnore(d.nombre) end
end

-----------------------------------
-- Pintar

local function CrearFila(b)
    b.fondo = b:CreateTexture(nil, 'BACKGROUND')
    b.fondo:SetPoint('TOPLEFT', 0, -1)
    b.fondo:SetPoint('BOTTOMRIGHT', 0, 1)
    b.raya = b:CreateTexture(nil, 'ARTWORK')
    b.raya:SetTexture('Interface\\FriendsFrame\\UI-FriendsFrame-OnlineDivider')
    b.raya:SetHeight(16)
    b.raya:SetPoint('LEFT', b, 'TOPLEFT', 0, 0); b.raya:SetPoint('RIGHT', b, 'TOPRIGHT', 0, 0)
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
        if not a then return end
        S.Sonido('igMainMenuOptionCheckBoxOn')
        elegido = a.nombre
        A.Pintar()
        if boton == 'RightButton' then Menu(a) end
    end)
    b:SetScript('OnDoubleClick', function(self)
        local a = self.dato
        if a and a.conectado then S.Susurrar(a.nombre) end
    end)
    b:SetScript('OnEnter', function(self)
        local a = self.dato
        if not a then return end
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
    S.Ver(b.raya, a.raya)
    S.Ver(b.invitar, a.conectado)
    S.Ver(b.marca, a.nombre == elegido)
    if a.conectado then
        local cual = a.estado == (CHAT_FLAG_AFK or '<Ausente>') and 'Away' or a.estado == (CHAT_FLAG_DND or '<Ocupado>') and 'DnD' or 'Online'
        b.estado:SetTexture(ESTADO .. cual)
        b.nombre:SetText(a.nombre .. ', nivel ' .. (a.nivel or '?') .. ' ' .. (a.clase or ''))
        b.nombre:SetTextColor(unpack(AMARILLO))
        b.fondo:SetTexture(1, 0.824, 0, 0.05)
    else
        b.estado:SetTexture(ESTADO .. 'Offline')
        b.nombre:SetText(a.nombre)
        b.nombre:SetTextColor(0.49, 0.52, 0.54)
        b.fondo:SetTexture(0.588, 0.588, 0.588, 0.05)
    end
    b.info:SetText(a.conectado and a.zona or 'Desconectado')
end

local function PintarEstado()
    local n = UnitIsAFK('player') and 2 or UnitIsDND('player') and 3 or 1
    p.estado.n = n
    p.estado.icono:SetTexture(ESTADO .. ESTADOS[n][1])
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
    local a = Elegido(p.lista, elegido)
    S.Activar(p.mensaje, a and a.conectado)
end

local function PintarIgnorados()
    ig.lista:Pintar()
    S.Activar(ig.quitar, Elegido(ig.lista, elegidoIgnorado))
end

function A.Actualizar()
    if not (p and S.Viendo('amigos')) then return end
    p.lista.datos = Leer()
    PintarEstado()
    S.Ver(p.vacio, #p.lista.datos == 0)
    A.Pintar()
    if ig and ig:IsShown() then
        ig.lista.datos = LeerIgnorados()
        PintarIgnorados()
    end
end

-----------------------------------
-- Lista de ignorados

local function CrearIgnorados()
    ig = CreateFrame('Frame', 'DFSocialIgnorados', p)
    ig:SetWidth(267); ig:SetHeight(288)
    ig:SetPoint('TOPLEFT', p, 'TOPRIGHT', 12, -54)
    ig:SetFrameLevel(p:GetFrameLevel() + 14)
    ig:EnableMouse(true)
    ig:Hide()
    H.Material(ig)
    local arriba = CreateFrame('Frame', nil, ig)
    arriba:SetAllPoints()
    arriba:SetFrameLevel(ig:GetFrameLevel() + 12)
    local titulo = S.Texto(arriba, 'GameFontNormal', 'CENTER')
    titulo:SetPoint('TOPLEFT', 24, -6); titulo:SetPoint('TOPRIGHT', -24, -6)
    titulo:SetText('Lista de ignorados')
    ig.cerrar = CreateFrame('Button', nil, arriba, 'UIPanelCloseButton')
    ig.cerrar:SetPoint('TOPRIGHT', 4, 4)
    ig.cerrar:SetScript('OnClick', function() ig:Hide() end)
    ig.lista = S.Lista(ig, 'DFSocialIgnoradosLista', FILAS_IGNORADOS, ALTO_IGNORADO, function(b)
        b.nombre = S.Texto(b, 'GameFontNormalSmall')
        b.nombre:SetPoint('LEFT', 8, 0)
        b:SetScript('OnClick', function(self)
            if not self.dato then return end
            S.Sonido('igMainMenuOptionCheckBoxOn')
            elegidoIgnorado = self.dato.nombre
            PintarIgnorados()
        end)
    end, function(b, d)
        b.nombre:SetText(d.nombre)
        S.Ver(b.marca, d.nombre == elegidoIgnorado)
    end)
    ig.lista:SetPoint('TOPLEFT', 8, -26)
    ig.lista:SetPoint('BOTTOMRIGHT', -5, 34)
    ig.agregar = S.Boton(ig, 'Ignorar jugador', 118, Ignorar)
    ig.agregar:SetPoint('BOTTOMLEFT', 9, 7)
    ig.quitar = S.Boton(ig, 'Eliminar de la lista', 130, DejarDeIgnorar)
    ig.quitar:SetPoint('BOTTOMRIGHT', -6, 7)
end

function A.Ignorados(si)
    if not ig then CrearIgnorados() end
    S.Ver(ig, si)
    A.Actualizar()
end

-----------------------------------

-- El icono redondo de la clase del personaje; sin él, el de contactos
local function Retrato(t)
    local _, clave = UnitClass('player')
    local c = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[clave or '']
    if not c then t:SetTexture(S.RETRATO) return end
    t:SetTexture('Interface\\TargetingFrame\\UI-Classes-Circles')
    t:SetTexCoord(unpack(c))
end

-- Pestaña de arriba: la activa de abajo, dada la vuelta
local function PestanaArriba(texto, ancho)
    local m = CreateFrame('Frame', nil, p)
    m:SetWidth(ancho); m:SetHeight(34)
    m.texto = S.Texto(m, 'GameFontHighlightSmall', 'CENTER')
    m.texto:SetPoint('CENTER', -2, -2)
    m.texto:SetText(texto)
    local B, arte = DF.Buscador, DF.BuscadorArte
    if not (B and B.Pieza and arte and arte.activaI) then return m end
    local function T(nombre, w)
        local t, a = B.Pieza(m, 'BACKGROUND', nombre, w, 34), arte[nombre]
        t:SetTexCoord(a[1], a[2], a[4], a[3] + (a[4] - a[3]) * 8 / 42)
        return t
    end
    local i, d, c = T('activaI', 35), T('activaD', 37), T('activaC', 10)
    i:SetPoint('BOTTOMLEFT'); d:SetPoint('BOTTOMRIGHT')
    c:SetPoint('BOTTOMLEFT', i, 'BOTTOMRIGHT'); c:SetPoint('BOTTOMRIGHT', d, 'BOTTOMLEFT')
    return m
end

local function Crear(panel)
    p = panel
    p.estado = CreateFrame('Button', nil, p)
    p.estado:SetWidth(50); p.estado:SetHeight(24)
    p.estado:SetPoint('TOPLEFT', 95, -27)
    local vestido = S.Desplegable(p.estado)
    p.estado.icono = p.estado:CreateTexture(nil, 'ARTWORK')
    p.estado.icono:SetWidth(16); p.estado.icono:SetHeight(16)
    p.estado.icono:SetPoint('LEFT', 7, 0)
    if not vestido then p.estado:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD') end
    p.estado:SetScript('OnClick', function()
        local l = {}
        for i, e in ipairs(ESTADOS) do
            l[i] = { texto = '|T' .. ESTADO .. e[1] .. ':16|t ' .. e[2], opcion = true, marcado = i == p.estado.n, alClic = function() A.Estado(i) end }
        end
        S.Menu('Tu estado', l, p.estado)
    end)
    p.estado:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText('Tu estado: ' .. ESTADOS[self.n or 1][2], 1, 1, 1)
        GameTooltip:Show()
    end)
    p.estado:SetScript('OnLeave', function() GameTooltip:Hide() end)

    -- Donde Retail pone el BattleTag, el nombre del personaje
    local barra = CreateFrame('Frame', nil, p)
    barra:SetWidth(190); barra:SetHeight(28)
    barra:SetPoint('TOPLEFT', 152, -25)
    S.Estirar(barra, 'azul', 6)
    p.yo = S.Texto(barra, 'GameFontNormal', 'CENTER')
    p.yo:SetPoint('CENTER')
    p.yo:SetTextColor(0.51, 0.77, 1)
    p.yo:SetText(UnitName('player'))

    p.menu = CreateFrame('Button', nil, p)
    p.menu:SetWidth(30); p.menu:SetHeight(30)
    p.menu:SetPoint('TOPLEFT', 345, -24)
    p.menu:SetNormalTexture('Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up')
    p.menu:SetPushedTexture('Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Down')
    p.menu:SetHighlightTexture('Interface\\Buttons\\UI-Common-MouseHilight', 'ADD')
    p.menu:SetScript('OnClick', function(self)
        S.Menu('Contactos', { { texto = 'Lista de ignorados', alClic = function() A.Ignorados(not (ig and ig:IsShown())) end } }, self)
    end)
    S.Ayuda(p.menu, 'Menú')

    PestanaArriba('Amigos', 106):SetPoint('TOPLEFT', 14, -50)

    p.lista = S.Lista(p, 'DFSocialAmigosLista', FILAS, ALTO_FILA, CrearFila, PintarFila)
    p.lista:SetPoint('TOPLEFT', 5, -84)
    p.lista:SetPoint('BOTTOMRIGHT', -5, 27)
    p.vacio = S.Texto(p.lista, 'GameFontDisable', 'CENTER')
    p.vacio:SetPoint('TOP', 0, -40)
    p.vacio:SetText('Tu lista de amigos está vacía.')

    p.agregar = S.Boton(p, 'Añadir amigo', 130, Agregar)
    p.agregar:SetPoint('BOTTOMLEFT', 5, 4)
    p.mensaje = S.Boton(p, 'Enviar mensaje', 130, Mensaje)
    p.mensaje:SetPoint('BOTTOMRIGHT', -5, 4)

    p:SetScript('OnEvent', function() A.Actualizar() end)
    for _, e in ipairs({ 'FRIENDLIST_UPDATE', 'IGNORELIST_UPDATE', 'PLAYER_FLAGS_CHANGED' }) do p:RegisterEvent(e) end
end

S.Registrar({
    clave = 'amigos', orden = 1, nombre = 'Contactos', titulo = 'Contactos', alto = S.ALTO_RETAIL, retrato = Retrato,
    Crear = Crear,
    AlMostrar = function(_, sub)
        ShowFriends() -- pide la lista al servidor
        if sub == 'ignorados' then A.Ignorados(true) else A.Actualizar() end
    end,
    AlOcultar = function() if ig then ig:Hide() end end,
})
