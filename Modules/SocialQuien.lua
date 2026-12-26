-- Ventana social: pestaña Quién (buscar jugadores conectados). Se puede quitar.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local S = DF.Social
if not S then return end

local Q = {}
S.Quien = Q

local FILAS, ALTO_FILA = 19, 16
local MAXIMO = 50                      -- los que manda el servidor como mucho
-- La columna del medio, a elegir como en el juego
local VARIABLES = { { 'zone', 'Zona', 'zona' }, { 'guild', 'Hermandad', 'hermandad' }, { 'race', 'Raza', 'raza' } }

local p
local variable = 1
local elegido

local function Menu(d)
    S.Menu(d.nombre, {
        { text = 'Susurrar', func = function() S.Susurrar(d.nombre) end },
        { text = 'Invitar a grupo', func = function() S.Invitar(d.nombre) end },
        { text = 'Añadir a amigos', func = function() AddFriend(d.nombre) end },
        CanGuildInvite() and not S.Hay(d.hermandad) and { text = 'Invitar a la hermandad', func = function() GuildInvite(d.nombre) end },
        { text = 'Ignorar', func = function() AddIgnore(d.nombre) end },
    })
end

local function CrearFila(b)
    b.nombre = S.Texto(b, 'GameFontNormalSmall')
    b.nombre:SetPoint('LEFT', 6, 0); b.nombre:SetWidth(100)
    b.medio = S.Texto(b)
    b.medio:SetPoint('LEFT', 112, 0); b.medio:SetWidth(118)
    b.nivel = S.Texto(b, nil, 'CENTER')
    b.nivel:SetPoint('LEFT', 232, 0); b.nivel:SetWidth(30)
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetWidth(14); b.icono:SetHeight(14)
    b.icono:SetPoint('LEFT', 270, 0)
    b.clase = S.Texto(b)
    b.clase:SetPoint('LEFT', 287, 0); b.clase:SetPoint('RIGHT', 0, 0)
    b:SetScript('OnClick', function(self, boton)
        if not self.dato then return end
        S.Sonido('igMainMenuOptionCheckBoxOn')
        elegido = self.dato.nombre
        Q.Pintar()
        if boton == 'RightButton' then Menu(self.dato) end
    end)
    b:SetScript('OnDoubleClick', function(self) if self.dato then S.Susurrar(self.dato.nombre) end end)
    b:SetScript('OnEnter', function(self)
        local d = self.dato
        if not d then return end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(d.nombre, S.Color(d.clave))
        if S.Hay(d.hermandad) then GameTooltip:AddLine('<' .. d.hermandad .. '>', 0.25, 1, 0.25) end
        GameTooltip:AddLine('Nivel ' .. (d.nivel or '?') .. ' ' .. (d.raza or '') .. ' ' .. (d.clase or ''), 1, 1, 1)
        GameTooltip:AddLine(d.zona or '', 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
end

local function PintarFila(b, d)
    b.nombre:SetText(d.nombre)
    b.nombre:SetTextColor(S.Color(d.clave))
    b.medio:SetText(d[VARIABLES[variable][3]] or '')
    b.nivel:SetText(d.nivel)
    S.IconoClase(b.icono, d.clave)
    b.clase:SetText(d.clase)
    b.clase:SetTextColor(S.Color(d.clave))
    S.Ver(b.marca, d.nombre == elegido)
end

function Q.Pintar()
    p.lista:Pintar()
    local hay = false
    for _, d in ipairs(p.lista.datos) do hay = hay or d.nombre == elegido end
    S.Activar(p.amigo, hay)
    S.Activar(p.invitar, hay)
end

function Q.Actualizar()
    if not p then return end
    local mostrados, total = GetNumWhoResults()
    local l = {}
    for i = 1, mostrados or 0 do
        local nombre, hermandad, nivel, raza, clase, zona, clave = GetWhoInfo(i)
        if nombre then
            l[#l + 1] = { nombre = nombre, hermandad = hermandad, nivel = nivel, raza = raza, clase = clase, zona = zona, clave = clave }
        end
    end
    p.lista.datos = l
    total = total or #l
    p.total:SetText(total == 1 and '1 persona hallada' or (total .. ' personas halladas' .. (total > MAXIMO and ' (se ven ' .. MAXIMO .. ')' or '')))
    p.columnas[2].texto:SetText(VARIABLES[variable][2])
    Q.Pintar()
end

function Q.Buscar(texto)
    texto = texto or p.cuadro:GetText() or ''
    if texto == '' then texto = WhoFrame_GetDefaultWhoCommand() end
    SendWho(texto)
    p.cuadro:ClearFocus()
end

local function Columna(clave)
    if clave ~= 'medio' then SortWho(clave) return end
    -- La del medio ofrece qué enseñar, y ordena por ello
    local l = {}
    for i, v in ipairs(VARIABLES) do
        l[i] = { text = v[2], checked = i == variable, func = function()
            variable = i
            SortWho(v[1])
            Q.Actualizar()
        end }
    end
    S.Menu('Mostrar', l)
end

local function Crear(panel)
    p = panel
    p.total = S.Texto(p, 'GameFontNormalSmall')
    p.total:SetPoint('TOPLEFT', 70, -34)
    p.columnas = S.Columnas(p, { { 'name', 'Nombre', 108 }, { 'medio', 'Zona', 122 }, { 'level', 'Niv.', 38 }, { 'class', 'Clase', 78 } }, Columna)
    p.columnas[1]:SetPoint('TOPLEFT', 11, -56)
    local flecha = p.columnas[2]:CreateTexture(nil, 'ARTWORK')
    flecha:SetTexture('Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up')
    flecha:SetWidth(18); flecha:SetHeight(18)
    flecha:SetPoint('RIGHT', -3, 0)

    p.lista = S.Lista(p, 'DFSocialQuienLista', FILAS, ALTO_FILA, CrearFila, PintarFila)
    p.lista:SetPoint('TOPLEFT', 8, -77)
    p.lista:SetPoint('BOTTOMRIGHT', -8, 60)

    p.cuadro = S.Cuadro(p, 'DFSocialQuienCuadro', 350, 'Nombre, zona, clase o nivel (por ejemplo: 70-80)')
    p.cuadro:SetPoint('BOTTOMLEFT', 18, 35)
    p.cuadro:SetScript('OnEnterPressed', function() Q.Buscar() end)
    S.Ayuda(p.cuadro, 'Buscar jugadores', 'Se puede afinar: n-"nombre", z-"zona", g-"hermandad", r-"raza", c-"clase" y niveles como 70-80. En blanco, los de tu nivel en esta zona.')

    p.buscar = S.Boton(p, 'Buscar', 90, function() Q.Buscar() end)
    p.buscar:SetPoint('BOTTOMLEFT', 10, 7)
    p.invitar = S.Boton(p, 'Invitar a grupo', 125, function() S.Invitar(elegido) end)
    p.invitar:SetPoint('BOTTOMRIGHT', -10, 7)
    p.amigo = S.Boton(p, 'Añadir amigo', 120, function() if elegido then AddFriend(elegido) end end)
    p.amigo:SetPoint('RIGHT', p.invitar, 'LEFT', -4, 0)
end

S.Registrar({
    clave = 'quien', orden = 2, nombre = 'Quién', titulo = 'Quién está conectado',
    retrato = 'Interface\\FriendsFrame\\FriendsFrameScrollIcon',
    Crear = Crear,
    AlMostrar = function()
        SetWhoToUI(1) -- los resultados, a la ventana y no al chat
        Q.Actualizar()
    end,
    AlOcultar = function() SetWhoToUI(0) end,
})

-- Los resultados abren la pestaña, como en el juego (con /quien y pocos, van al chat)
local oye = CreateFrame('Frame')
Q.Oye = oye
oye:RegisterEvent('WHO_LIST_UPDATE')
oye:SetScript('OnEvent', function()
    if not S.Activo() or (FriendsFrame and FriendsFrame:IsShown()) then return end
    if S.Viendo('quien') then Q.Actualizar() else S.Mostrar('quien') end
end)

-- Lo buscado con /quien también se ve en el cuadro
if hooksecurefunc and SendWho then
    hooksecurefunc('SendWho', function(texto)
        if p and texto and p.cuadro:GetText() ~= texto then p.cuadro:SetText(texto) end
    end)
end
