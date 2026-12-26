-- Ventana social: pestaña Canales. A la izquierda los canales de chat por secciones plegables, a la
-- derecha quién está en el elegido. Hace lo mismo que la del juego. Se puede quitar: entonces la
-- pestaña abre los canales en la ventana clásica.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas
local S = DF.Social
if not S then return end

local C = {}
S.Canales = C

local FILAS, ALTO_FILA = 16, 20
local FILAS_GENTE, ALTO_GENTE = 20, 16
local GRUPO, MUNDO, PERSONAL = 'CHANNEL_CATEGORY_GROUP', 'CHANNEL_CATEGORY_WORLD', 'CHANNEL_CATEGORY_CUSTOM'

local p
local nuevo                            -- la ventanita de canal nuevo
local pedido                           -- { id, opciones } del último menú de canal

local function Canal(id)
    local nombre, cabecera, plegado, numero, cuantos, activo, categoria, voz, vozActiva = GetChannelDisplayInfo(id)
    if not nombre then return end
    return { id = id, nombre = nombre, cabecera = cabecera, plegado = plegado, numero = numero, cuantos = cuantos,
        activo = activo, categoria = categoria, voz = voz, vozActiva = vozActiva }
end

-- El canal elegido, si lo hay
local function Elegido()
    local id = GetSelectedDisplayChannel()
    local c = id and id > 0 and Canal(id)
    return c and not c.cabecera and c or nil
end

-----------------------------------
-- Acciones

local function Dialogo(cual, nombre)
    local d = StaticPopup_Show(cual, nombre)
    if d then d.data = nombre end
end

-- completar: rellena el que ya está abierto
local function MenuCanal(c, completar)
    local personal, hayVoz = c.categoria == PERSONAL, IsVoiceChatEnabled() and c.categoria ~= MUNDO
    local l = {}
    local function Opcion(si, texto, fn) if si then l[#l + 1] = { texto = texto, alClic = fn } end end
    Opcion(hayVoz and not c.voz and IsDisplayChannelOwner(), 'Activar voz', function() DisplayChannelVoiceOn(c.id) end)
    Opcion(hayVoz and c.voz and not c.vozActiva, 'Chat de voz', function() SetActiveVoiceChannel(c.id) end)
    Opcion(personal and IsDisplayChannelOwner(), 'Establecer contraseña', function() Dialogo('CHANNEL_PASSWORD', c.nombre) end)
    Opcion(personal and IsDisplayChannelModerator(), 'Invitar', function() Dialogo('CHANNEL_INVITE', c.nombre) end)
    Opcion(c.categoria == MUNDO and not c.activo, 'Unirse', function() JoinPermanentChannel(c.nombre) end)
    Opcion(c.categoria ~= GRUPO and c.activo, 'Salir', function() LeaveChannelByName(c.nombre) end)
    pedido = { id = c.id, opciones = #l }
    if #l > 0 then S.Menu(c.nombre, l, nil, completar) end
end

-- El servidor contesta después si eres quien manda en el canal: el menú se completa si sigue abierto
local function Completar(id)
    if not (pedido and pedido.id == id and S.MenuAbierto()) then return end
    local c = Canal(id)
    local antes = pedido.opciones
    if c and c.categoria == PERSONAL and antes < 1 + (IsDisplayChannelOwner() and 1 or 0) + (IsDisplayChannelModerator() and 1 or 0) then
        MenuCanal(c, true)
    end
end

local function MenuPersona(d)
    local c = Elegido()
    if not c then return end
    local yo = d.nombre == UnitName('player')
    local manda = c.categoria ~= GRUPO and IsDisplayChannelOwner() and not d.lider and not yo
    local voz = IsVoiceChatEnabled() and not yo
    local callable = voz and IsDisplayChannelModerator() and GetVoiceStatus(d.nombre)
    S.Menu(d.nombre, {
        not yo and { texto = 'Susurrar', alClic = function() S.Susurrar(d.nombre) end },
        voz and (IsMuted(d.nombre) and { texto = 'Oír', alClic = function() DelMute(d.nombre) end }
            or { texto = 'Silenciar', alClic = function() AddMute(d.nombre) end }),
        callable and (IsSilenced(d.nombre) and { texto = 'Oír en el canal', alClic = function() ChannelUnSilenceVoice(c.nombre, d.nombre) end }
            or { texto = 'Silenciar en el canal', alClic = function() ChannelSilenceVoice(c.nombre, d.nombre) end }),
        manda and not d.ayudante and { texto = 'Ascender', alClic = function() ChannelModerator(c.nombre, d.nombre) end },
        manda and d.ayudante and { texto = 'Degradar', alClic = function() ChannelUnmoderator(c.nombre, d.nombre) end },
        manda and { texto = 'Hacer dueño', alClic = function() SetChannelOwner(c.nombre, d.nombre) end },
    })
end

local function Pulsar(c, boton)
    if c.cabecera then
        if boton == 'RightButton' or not c.cuantos then return end
        S.Sonido('igMainMenuOptionCheckBoxOn')
        if c.plegado then ExpandChannelHeader(c.id) else CollapseChannelHeader(c.id) end
        C.Actualizar()
        return
    end
    S.Sonido('igMainMenuOptionCheckBoxOn')
    if c.activo then
        SetSelectedDisplayChannel(c.id)
        p.gente:Arriba()
        C.Actualizar()
        p.pendiente = true -- la lista de gente llega un momento después
    end
    if boton == 'RightButton' then
        if c.activo then GetNumChannelMembers(c.id) end -- pide además si eres quien manda
        MenuCanal(c)
    end
end

-- Entra en un canal, o lo crea si no existe, y lo muestra en la ventana de chat principal
function C.Entrar(nombre, clave)
    if not S.Hay(nombre) then return end
    local chat = DEFAULT_CHAT_FRAME
    local zona, deVerdad = JoinPermanentChannel(nombre, clave, chat:GetID(), 1)
    if not zona then
        H.Aviso('Ese nombre de canal no es válido.')
        return
    end
    if chat.channelList and chat.zoneChannelList then
        local i = #chat.channelList + 1
        chat.channelList[i], chat.zoneChannelList[i] = deVerdad or nombre, zona
    end
end

-----------------------------------
-- Pintar

local function CrearFila(b)
    b.placa = b:CreateTexture(nil, 'BACKGROUND')
    b.placa:SetTexture('Interface\\AuctionFrame\\UI-AuctionFrame-FilterBg')
    b.placa:SetTexCoord(0, 0.53125, 0, 0.625)
    b.placa:SetAllPoints()
    b.signo = b:CreateTexture(nil, 'ARTWORK')
    b.signo:SetWidth(14); b.signo:SetHeight(14)
    b.signo:SetPoint('RIGHT', -4, 0)
    b.nombre = S.Texto(b)
    b.nombre:SetHeight(14)
    b:SetScript('OnClick', function(self, boton) if self.dato then Pulsar(self.dato, boton) end end)
    b:SetScript('OnEnter', function(self)
        local c = self.dato
        if not c or c.cabecera then return end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(c.nombre, 1, 1, 1)
        if not c.activo then GameTooltip:AddLine('No estás en este canal.', 0.6, 0.6, 0.6) end
        GameTooltip:AddLine('Clic derecho para ver las opciones.', 1, 0.82, 0)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
end

local function PintarFila(b, c)
    S.Ver(b.placa, c.cabecera)
    S.Ver(b.signo, c.cabecera and c.cuantos)
    S.Ver(b.marca, not c.cabecera and c.id == p.elegido)
    b.nombre:SetPoint('LEFT', c.cabecera and 7 or 14, 0)
    b.nombre:SetPoint('RIGHT', c.cabecera and -20 or -3, 0)
    if c.cabecera then
        b.signo:SetTexture('Interface\\Buttons\\UI-' .. (c.plegado and 'Plus' or 'Minus') .. 'Button-Up')
        b.nombre:SetText(c.nombre)
        b.nombre:SetTextColor(1, 0.82, 0)
        return
    end
    local texto = (c.numero and c.numero .. '. ' or '') .. c.nombre
    if c.activo and c.cuantos and c.categoria == GRUPO then texto = texto .. ' (' .. c.cuantos .. ')' end
    b.nombre:SetText(texto)
    local claro = c.activo and 1 or 0.5
    b.nombre:SetTextColor(claro, claro, claro)
end

local function CrearPersona(b)
    b.rango = b:CreateTexture(nil, 'ARTWORK')
    b.rango:SetWidth(12); b.rango:SetHeight(12)
    b.rango:SetPoint('LEFT', 3, 0)
    b.nombre = S.Texto(b, 'GameFontNormalSmall')
    b.nombre:SetPoint('LEFT', 18, 0); b.nombre:SetPoint('RIGHT', -2, 0)
    b.nombre:SetHeight(14)
    b:SetScript('OnClick', function(self, boton)
        if self.dato and boton == 'RightButton' then MenuPersona(self.dato) end
    end)
end

local function PintarPersona(b, d)
    b.nombre:SetText(d.nombre)
    S.Ver(b.rango, d.lider or d.ayudante)
    b.rango:SetTexture('Interface\\GroupFrame\\UI-Group-' .. (d.lider and 'Leader' or 'Assistant') .. 'Icon')
end

-- Sin barra, las filas ocupan todo el ancho
local function Pintar(l, filas)
    l:Pintar()
    local derecha = #l.datos > filas and -27 or -5
    for _, b in ipairs(l.filas) do b:SetPoint('RIGHT', l, 'RIGHT', derecha, 0) end
end

function C.Actualizar()
    if not (p and S.Viendo('canales')) then return end
    p.pendiente = nil
    local canales = {}
    for i = 1, GetNumDisplayChannels() or 0 do canales[#canales + 1] = Canal(i) end
    local c = Elegido()
    p.elegido = c and c.id
    p.lista.datos = canales
    Pintar(p.lista, FILAS)

    local gente = {}
    for i = 1, c and c.cuantos or 0 do
        local nombre, lider, ayudante = GetChannelRosterInfo(c.id, i)
        if nombre then gente[#gente + 1] = { nombre = nombre, lider = lider, ayudante = ayudante } end
    end
    p.gente.datos = gente
    Pintar(p.gente, FILAS_GENTE)
    p.titulo:SetText(c and c.nombre .. (c.categoria == GRUPO and c.cuantos and ' (' .. c.cuantos .. ')' or '') or '')
    p.vacio:SetText(not c and 'Elige un canal para ver quién está.'
        or #gente == 0 and 'No hay datos de quién está en este canal.' or '')
end

-----------------------------------
-- Canal nuevo

local function CrearNuevo()
    nuevo = CreateFrame('Frame', 'DFSocialCanalNuevo', p)
    nuevo:SetWidth(240); nuevo:SetHeight(158)
    nuevo:SetPoint('BOTTOMLEFT', p, 'BOTTOMRIGHT', 12, 0)
    nuevo:SetFrameLevel(p:GetFrameLevel() + 14)
    nuevo:EnableMouse(true)
    nuevo:Hide()
    H.Material(nuevo)
    local arriba = CreateFrame('Frame', nil, nuevo)
    arriba:SetAllPoints()
    arriba:SetFrameLevel(nuevo:GetFrameLevel() + 12)
    local titulo = S.Texto(arriba, 'GameFontNormal', 'CENTER')
    titulo:SetPoint('TOPLEFT', 24, -6); titulo:SetPoint('TOPRIGHT', -24, -6)
    titulo:SetText('Canal nuevo')
    nuevo.cerrar = CreateFrame('Button', nil, arriba, 'UIPanelCloseButton')
    nuevo.cerrar:SetPoint('TOPRIGHT', 4, 4)
    nuevo.cerrar:SetScript('OnClick', function() nuevo:Hide() end)

    local function Campo(nombre, texto, y)
        local t = S.Texto(nuevo, 'GameFontNormalSmall')
        t:SetPoint('TOPLEFT', 16, y)
        t:SetText(texto)
        local e = S.Cuadro(nuevo, nombre, 202, '')
        e:SetPoint('TOPLEFT', 20, y - 13)
        e:SetMaxLetters(31)
        return e
    end
    nuevo.nombre = Campo('DFSocialCanalNombre', 'Nombre del canal', -32)
    nuevo.clave = Campo('DFSocialCanalClave', 'Contraseña (opcional)', -74)
    local function Aceptar()
        local nombre = (nuevo.nombre:GetText() or ''):match('^%s*(.-)%s*$')
        if nombre == '' then nuevo.nombre:SetFocus() return end
        C.Entrar(nombre, nuevo.clave:GetText() or '')
        nuevo:Hide()
    end
    for e, otro in pairs({ [nuevo.nombre] = nuevo.clave, [nuevo.clave] = nuevo.nombre }) do
        e:SetScript('OnEnterPressed', Aceptar)
        e:SetScript('OnTabPressed', function() otro:SetFocus() end)
        e:SetScript('OnEscapePressed', function() nuevo:Hide() end)
    end
    nuevo.aceptar = S.Boton(nuevo, 'Aceptar', 104, Aceptar)
    nuevo.aceptar:SetPoint('BOTTOMLEFT', 12, 9)
    nuevo.cancelar = S.Boton(nuevo, 'Cancelar', 104, function() nuevo:Hide() end)
    nuevo.cancelar:SetPoint('BOTTOMRIGHT', -9, 9)
    nuevo:SetScript('OnShow', function() nuevo.nombre:SetFocus() end)
    nuevo:SetScript('OnHide', function()
        for _, e in ipairs({ nuevo.nombre, nuevo.clave }) do e:SetText(''); e:ClearFocus() end
    end)
end

function C.Nuevo()
    if not nuevo then CrearNuevo() end
    S.Ver(nuevo, not nuevo:IsShown())
end

-----------------------------------

local function Crear(panel)
    p = panel
    p.titulo = S.Texto(p, 'GameFontNormal', 'CENTER')
    p.titulo:SetPoint('TOPLEFT', 203, -38); p.titulo:SetPoint('TOPRIGHT', -8, -38)
    p.titulo:SetHeight(14)

    p.lista = S.Lista(p, 'DFSocialCanalesLista', FILAS, ALTO_FILA, CrearFila, PintarFila)
    p.lista:SetPoint('TOPLEFT', 5, -58)
    p.lista:SetPoint('BOTTOMRIGHT', p, 'BOTTOMLEFT', 198, 27)
    p.gente = S.Lista(p, 'DFSocialCanalesGente', FILAS_GENTE, ALTO_GENTE, CrearPersona, PintarPersona)
    p.gente:SetPoint('TOPLEFT', 201, -58)
    p.gente:SetPoint('BOTTOMRIGHT', -5, 27)
    p.vacio = S.Texto(p.gente, 'GameFontDisableSmall', 'CENTER')
    p.vacio:SetPoint('TOPLEFT', 14, -40); p.vacio:SetPoint('TOPRIGHT', -14, -40)

    p.agregar = S.Boton(p, 'Añadir', 118, C.Nuevo, 'Entra en un canal o crea uno nuevo.')
    p.agregar:SetPoint('BOTTOMLEFT', 5, 4)

    -- Llegan muchos avisos juntos: se repinta una vez por cuadro
    p:SetScript('OnUpdate', function(self) if self.pendiente then C.Actualizar() end end)
    p:SetScript('OnEvent', function(self, evento, id)
        self.pendiente = true
        if evento == 'CHANNEL_FLAGS_UPDATED' then Completar(id) end
    end)
    for _, e in ipairs({ 'CHANNEL_UI_UPDATE', 'CHANNEL_FLAGS_UPDATED', 'CHANNEL_COUNT_UPDATE', 'CHANNEL_ROSTER_UPDATE', 'CHANNEL_VOICE_UPDATE',
        'PARTY_MEMBERS_CHANGED', 'PARTY_LEADER_CHANGED', 'RAID_ROSTER_UPDATE' }) do p:RegisterEvent(e) end
end

S.Registrar({
    clave = 'canales', orden = 5, nombre = 'Canales', titulo = 'Canales de chat', alto = S.ALTO_RETAIL,
    retrato = 'Interface\\FriendsFrame\\FriendsFrameScrollIcon',
    Crear = Crear,
    AlMostrar = function() C.Actualizar() end,
    AlOcultar = function() if nuevo then nuevo:Hide() end end,
})
