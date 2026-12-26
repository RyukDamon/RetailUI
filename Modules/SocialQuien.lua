-- Ventana social: pestaña Quién (buscar jugadores conectados). Se puede quitar.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local S = DF.Social
if not S then return end

local Q = {}
S.Quien = Q

local FILAS, ALTO_FILA = 10, 24
local MAXIMO = 50                      -- los que manda el servidor como mucho
-- La columna del medio, a elegir como en el juego
local VARIABLES = { { 'zone', 'Zona', 'zona' }, { 'guild', 'Hermandad', 'hermandad' }, { 'race', 'Raza', 'raza' } }

local p
local variable = 1
local elegido

local function Menu(d)
    S.Menu(d.nombre, {
        { texto = 'Susurrar', alClic = function() S.Susurrar(d.nombre) end },
        { texto = 'Invitar a grupo', alClic = function() S.Invitar(d.nombre) end },
        { texto = 'Añadir a amigos', alClic = function() AddFriend(d.nombre) end },
        CanGuildInvite() and not S.Hay(d.hermandad) and { texto = 'Invitar a la hermandad', alClic = function() GuildInvite(d.nombre) end },
        { texto = 'Ignorar', alClic = function() AddIgnore(d.nombre) end },
    })
end

local function CrearFila(b)
    b.nombre = S.Texto(b, 'GameFontNormalSmall')
    b.nombre:SetPoint('LEFT', 5, 0); b.nombre:SetWidth(106)
    b.medio = S.Texto(b)
    b.medio:SetPoint('LEFT', 116, 0); b.medio:SetWidth(98)
    b.nivel = S.Texto(b, nil, 'CENTER')
    b.nivel:SetPoint('LEFT', 220, 0); b.nivel:SetWidth(30)
    b.clase = S.Texto(b)
    b.clase:SetPoint('LEFT', 266, 0); b.clase:SetPoint('RIGHT', 0, 0)
    for _, t in ipairs({ b.nombre, b.medio, b.clase }) do t:SetHeight(14) end -- cabe una sola línea: lo demás se corta con «...»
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
    b.medio:SetText(d[VARIABLES[variable][3]] or '')
    b.nivel:SetText(d.nivel)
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
        l[i] = { texto = v[2], opcion = true, marcado = i == variable, alClic = function()
            variable = i
            SortWho(v[1])
            Q.Actualizar()
        end }
    end
    S.Menu('Mostrar', l, p.columnas[2])
end

-- Buscador grande de Retail: caja negra de borde redondeado con su lupa
local function Buscador()
    local e = S.Cuadro(p, 'DFSocialQuienCuadro', 362, 'Buscar zonas, hermandades, clases, razas y niveles', true)
    e:SetHeight(31)
    e:SetTextInsets(24, 8, 0, 0)
    e:SetBackdrop({ bgFile = 'Interface\\Tooltips\\UI-Tooltip-Background', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
        tile = true, tileSize = 16, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    e:SetBackdropColor(0, 0, 0, 1)
    e:SetBackdropBorderColor(0.45, 0.45, 0.45, 1)
    e.pista:SetPoint('LEFT', 24, 0)
    local lupa = e:CreateTexture(nil, 'OVERLAY')
    lupa:SetTexture('Interface\\Common\\UI-Searchbox-Icon')
    lupa:SetWidth(14); lupa:SetHeight(14)
    lupa:SetPoint('LEFT', 7, -2)
    lupa:SetVertexColor(0.6, 0.6, 0.6)
    if DF.Herramientas.Borrador then DF.Herramientas.Borrador(e, { pista = e.pista, izquierda = 24, margen = 8 }) end
    return e
end

local function Crear(panel)
    p = panel
    p.columnas = S.Columnas(p, { { 'name', 'Nombre', 115 }, { 'medio', 'Zona', 103 }, { 'level', 'Niv', 52 }, { 'class', 'Clase', 86 } }, Columna)
    p.columnas[1]:SetPoint('TOPLEFT', 6, -60)
    -- La del medio es un desplegable
    local medio = p.columnas[2]
    if S.Desplegable(medio) then
        for _, t in ipairs(medio.placa) do t:Hide() end
        medio.texto:SetPoint('RIGHT', -24, 0)
    end

    p.lista = S.Lista(p, 'DFSocialQuienLista', FILAS, ALTO_FILA, CrearFila, PintarFila)
    p.lista:SetPoint('TOPLEFT', 5, -82)
    p.lista:SetPoint('BOTTOMRIGHT', -5, 27)
    -- Debajo de las filas, en el mismo recuadro, van la cuenta y el buscador
    p.lista.barra:SetPoint('BOTTOMRIGHT', -26, 62)
    p.total = S.Texto(p.lista, 'GameFontNormalSmall', 'CENTER')
    p.total:SetPoint('BOTTOM', 0, 43)
    p.cuadro = Buscador()
    p.cuadro:SetFrameLevel(p.lista:GetFrameLevel() + 4)
    p.cuadro:SetPoint('BOTTOM', p.lista, 'BOTTOM', 0, 6)
    p.cuadro:SetScript('OnEnterPressed', function() Q.Buscar() end)
    S.Ayuda(p.cuadro, 'Buscar jugadores', 'Se puede afinar: n-"nombre", z-"zona", g-"hermandad", r-"raza", c-"clase" y niveles como 70-80. En blanco, los de tu nivel en esta zona.')

    p.invitar = S.Boton(p, 'Invitar al grupo', 118, function() S.Invitar(elegido) end)
    p.invitar:SetPoint('BOTTOMRIGHT', -5, 4)
    p.amigo = S.Boton(p, 'Añadir amigo', 118, function() if elegido then AddFriend(elegido) end end)
    p.amigo:SetPoint('RIGHT', p.invitar, 'LEFT', -3, 0)
    p.buscar = S.Boton(p, 'Actualizar', 84, function() Q.Buscar() end)
    p.buscar:SetPoint('RIGHT', p.amigo, 'LEFT', -3, 0)
end

S.Registrar({
    clave = 'quien', orden = 2, nombre = '¿Quién?', titulo = 'Lista de miembros', alto = S.ALTO_RETAIL,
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
