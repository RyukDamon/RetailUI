-- Ventana social: vista Chat de la hermandad, como en Retail: la conversación de la sesión, los
-- conectados a la derecha y el cuadro para escribir. El chat normal sigue igual. Se puede quitar.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas
local S = DF.Social
local G = S and S.Hermandad
if not G then return end

local C = {}
S.HermandadChat = C

local TOPE = 200                       -- mensajes que se guardan durante la sesión
local FILAS, ALTO_FILA = 21, 16
local CANALES = { GUILD = 'Hermandad', OFFICER = 'Oficiales' }

local v
local canal = 'GUILD'
local mensajes = {}
C.mensajes = mensajes

local function Color(tipo)
    local c = ChatTypeInfo and ChatTypeInfo[tipo]
    if c then return c.r, c.g, c.b end
    return 0.25, 1, 0.25
end

local function Escribir(m)
    if v and m.tipo == canal then v.texto:AddMessage(m.linea, Color(m.tipo)) end
end

local function Repasar()
    v.texto:Clear()
    for _, m in ipairs(mensajes) do Escribir(m) end
end

function C.Canal(tipo)
    canal = tipo
    v.canal:SetText(CANALES[tipo])
    Repasar()
end

local function Enviar(e)
    local texto = e:GetText() or ''
    if texto ~= '' then SendChatMessage(texto, canal) end
    e:SetText('')
end

local function CrearFila(b)
    b.nombre = S.Texto(b, 'GameFontNormalSmall')
    b.nombre:SetPoint('LEFT', 5, 0); b.nombre:SetPoint('RIGHT', -2, 0)
    b:SetScript('OnClick', function(self, boton) G.Pulsar(self.dato, boton) end)
    b:SetScript('OnEnter', function(self) G.Ayuda(self, self.dato) end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
end

local function PintarFila(b, m)
    b.nombre:SetText(m.nombre .. (m.estado ~= '' and ' |cffffffff' .. m.estado .. '|r' or ''))
    b.nombre:SetTextColor(S.Color(m.clave))
    S.Ver(b.marca, S.Ficha and S.Ficha.Nombre() == m.nombre)
end

local function Crear(marco)
    v = marco
    v.canal = S.Boton(v, CANALES[canal], 120, function(self)
        local l = {}
        for i, tipo in ipairs({ 'GUILD', 'OFFICER' }) do
            l[i] = { texto = CANALES[tipo], opcion = true, marcado = tipo == canal, alClic = function() C.Canal(tipo) end }
        end
        S.Menu('Canal', l, self)
    end)
    v.canal:SetPoint('TOPLEFT', 2, -5)
    v.cuenta = S.Texto(v, 'GameFontNormalSmall', 'RIGHT')
    v.cuenta:SetPoint('TOPRIGHT', -8, -10)

    local hoja = CreateFrame('Frame', nil, v)
    hoja:SetPoint('TOPLEFT', 0, -30)
    hoja:SetPoint('BOTTOMRIGHT', -170, 28)
    H.Interior(hoja)
    v.texto = CreateFrame('ScrollingMessageFrame', 'DFSocialChatTexto', hoja)
    v.texto:SetPoint('TOPLEFT', 8, -8)
    v.texto:SetPoint('BOTTOMRIGHT', -26, 8)
    v.texto:SetFontObject(ChatFontNormal)
    v.texto:SetJustifyH('LEFT')
    v.texto:SetFading(false)
    v.texto:SetMaxLines(TOPE)
    if v.texto.SetIndentedWordWrap then v.texto:SetIndentedWordWrap(true) end
    v.texto:EnableMouse(true) -- para pulsar los enlaces
    v.texto:EnableMouseWheel(true)
    v.texto:SetScript('OnMouseWheel', function(self, giro)
        if giro > 0 then self:ScrollUp() else self:ScrollDown() end
    end)
    v.texto:SetScript('OnHyperlinkClick', function(self, enlace, texto, boton) SetItemRef(enlace, texto, boton) end)
    for i, d in ipairs({ { 'Up', 'ScrollUp', 'TOPRIGHT', -4 }, { 'Down', 'ScrollDown', 'BOTTOMRIGHT', 22 }, { 'End', 'ScrollToBottom', 'BOTTOMRIGHT', 4 } }) do
        local b = CreateFrame('Button', nil, hoja)
        b:SetWidth(22); b:SetHeight(22)
        b:SetPoint(d[3], -2, d[4])
        local ruta = 'Interface\\ChatFrame\\UI-ChatIcon-Scroll' .. d[1]
        b:SetNormalTexture(ruta .. '-Up'); b:SetPushedTexture(ruta .. '-Down')
        b:SetHighlightTexture('Interface\\Buttons\\UI-Common-MouseHilight', 'ADD')
        b:SetScript('OnClick', function() v.texto[d[2]](v.texto) end)
    end

    v.cuadro = S.Cuadro(v, 'DFSocialChatCuadro', 400, 'Escribe a la hermandad')
    v.cuadro:SetPoint('BOTTOMLEFT', 8, 3)
    v.cuadro:SetMaxLetters(255)
    v.cuadro:SetScript('OnEnterPressed', Enviar)

    v.lista = S.Lista(v, 'DFSocialChatLista', FILAS, ALTO_FILA, CrearFila, PintarFila)
    v.lista:SetPoint('TOPRIGHT', 0, -30)
    v.lista:SetPoint('BOTTOMLEFT', v, 'BOTTOMRIGHT', -166, 0)
    Repasar()
end

local function Actualizar(marco)
    local l = {}
    for _, m in ipairs(G.Miembros()) do if m.conectado then l[#l + 1] = m end end
    table.sort(l, function(a, b) return a.nombre < b.nombre end)
    marco.lista.datos = l
    marco.lista:Pintar()
    local si, total = G.Cuenta()
    marco.cuenta:SetText('Conectados: |cffffffff' .. si .. '/' .. total .. '|r')
end

G.RegistrarVista({ clave = 'chat', orden = 1, nombre = 'Chat', pieza = 'chat', Crear = Crear, Actualizar = Actualizar })

-- Se guarda lo hablado desde que entras, aunque la ventana esté cerrada
local oye = CreateFrame('Frame')
C.Oye = oye
oye:RegisterEvent('CHAT_MSG_GUILD')
oye:RegisterEvent('CHAT_MSG_OFFICER')
oye:SetScript('OnEvent', function(_, evento, texto, autor, ...)
    local id = select(10, ...)
    local clave
    if S.Hay(id) and GetPlayerInfoByGUID then clave = select(2, GetPlayerInfoByGUID(id)) end
    local nombre = clave and S.Hex(clave) .. autor .. '|r' or autor
    local m = { tipo = evento == 'CHAT_MSG_OFFICER' and 'OFFICER' or 'GUILD',
        linea = date('%H:%M') .. ' |Hplayer:' .. autor .. '|h[' .. nombre .. ']|h: ' .. texto }
    mensajes[#mensajes + 1] = m
    if #mensajes > TOPE then table.remove(mensajes, 1) end
    Escribir(m)
end)
