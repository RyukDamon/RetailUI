-- Ventana social: pestaña Banda: los ocho grupos (arrastrando se cambia de grupo), líder, ayudantes,
-- tanque y ayudante principal, comprobar preparados y convertir el grupo en banda. Las bandas
-- guardadas van aparte, en SocialGuardadas.lua. Se puede quitar.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas
local S = DF.Social
if not S then return end

local R = {}
S.Banda = R

local GRUPOS, PUESTOS = 8, 5
-- Medidas del juego, las mismas de Retail: marco del grupo y puesto
local ANCHO_G, ALTO_G, ANCHO, FILA = 162, 80, 156, 14
local X, Y = 20, 56                    -- donde empieza el primer grupo
local COLUMNA, HILERA = 179, 95        -- de un grupo al de al lado y al de abajo
local PLACA = 'Interface\\RaidFrame\\UI-RaidFrame-GroupButton'
local DURA = 8                         -- segundos que se ve el resultado de los preparados
local LISTO = 'Interface\\RaidFrame\\ReadyCheck-'
local ICONO = 'Interface\\GroupFrame\\UI-Group-'

local p
local puestos = {}                     -- [grupo][puesto] = botón
local listos, borrar = {}, nil         -- [nombre] = resultado de la comprobación
local arrastrado                       -- botón que se está arrastrando

-- Lugar de un grupo, y de un puesto dentro de su grupo
local function LugarGrupo(g) return ((g - 1) % 2) * COLUMNA, -math.floor((g - 1) / 2) * HILERA end
local function LugarPuesto(n) return 3, -3 - (n - 1) * (FILA + 1) end

local function EnBanda() return (GetNumRaidMembers() or 0) > 0 end
local function Manda() return (IsRaidLeader() or IsRaidOfficer()) and true or false end

-----------------------------------
-- Datos

function R.Leer()
    local l = {}
    for i = 1, GetNumRaidMembers() or 0 do
        local nombre, rango, grupo, nivel, clase, clave, zona, conectado, muerto, papel, despoja = GetRaidRosterInfo(i)
        if nombre then
            l[#l + 1] = { i = i, unidad = 'raid' .. i, nombre = nombre, rango = rango or 0, grupo = grupo or 1, nivel = nivel or 0,
                clase = clase, clave = clave, zona = zona, conectado = conectado and true or false, muerto = muerto,
                papel = papel and papel:upper() or nil, despoja = despoja }
        end
    end
    return l
end

-- Función de cada uno: la que eligió en el buscador de grupo o, si no hay, la que dicen sus
-- talentos (LibGroupTalents, de los marcos de banda). El juego no la da de otra forma, y los
-- talentos solo se leen de cerca: quien falta por leer se cuenta aparte, sin inventarlo
local POR_TALENTOS = { tank = 'TANK', healer = 'HEALER', melee = 'DAMAGER', caster = 'DAMAGER' }
function R.Funcion(unidad)
    if UnitGroupRolesAssigned then
        local tanque, sanador, dano = UnitGroupRolesAssigned(unidad)
        if type(tanque) == 'string' then -- hay servidores que la dan como texto
            if tanque == 'TANK' or tanque == 'HEALER' or tanque == 'DAMAGER' then return tanque end
        elseif tanque or sanador or dano then
            return tanque and 'TANK' or sanador and 'HEALER' or 'DAMAGER'
        end
    end
    local T = LibStub('LibGroupTalents-1.0', true)
    return T and T.GetUnitRole and POR_TALENTOS[T:GetUnitRole(unidad) or ''] or nil
end

-----------------------------------
-- Acciones

-- «Todos» de Retail: aquí no hay una orden única, se nombra o se quita a cada uno
local function TodosAyudantes(miembros)
    local hay = false
    for _, m in ipairs(miembros) do
        if m.rango == 0 then return false end
        hay = hay or m.rango == 1
    end
    return hay
end

function R.Todos()
    if not IsRaidLeader() then return end
    local quitar = TodosAyudantes(R.Leer())
    S.Confirmar(quitar and '¿Quitar el puesto de ayudante a toda la banda?' or '¿Nombrar ayudante a toda la banda?', function()
        for _, m in ipairs(R.Leer()) do
            if quitar and m.rango == 1 then
                DemoteAssistant(m.nombre, 1)
            elseif not quitar and m.rango == 0 then
                PromoteToAssistant(m.nombre, 1)
            end
        end
    end)
end

function R.Menu(m)
    local yo = m.nombre == UnitName('player')
    local lider, manda = IsRaidLeader() and true or false, Manda()
    local grupos = {}
    for g = 1, GRUPOS do
        if g ~= m.grupo and #(R.porGrupo[g] or {}) < PUESTOS then
            grupos[#grupos + 1] = { text = 'Grupo ' .. g, notCheckable = true, func = function()
                CloseDropDownMenus()
                R.Mover(m.nombre, g)
            end }
        end
    end
    S.Menu(m.nombre, {
        not yo and m.conectado and { text = 'Susurrar', func = function() S.Susurrar(m.nombre) end },
        lider and not yo and { text = 'Nombrar líder', func = function() PromoteToLeader(m.nombre, 1) end },
        lider and m.rango == 0 and { text = 'Nombrar ayudante', func = function() PromoteToAssistant(m.nombre, 1) end },
        lider and m.rango == 1 and { text = 'Quitar de ayudante', func = function() DemoteAssistant(m.nombre, 1) end },
        lider and not m.despoja and { text = 'Nombrar maestro despojador', func = function() SetLootMethod('master', m.nombre, 1) end },
        manda and #grupos > 0 and { text = 'Mover al grupo', hasArrow = true, menuList = grupos },
        manda and not yo and m.rango < (lider and 2 or 1) and { text = 'Expulsar de la banda', func = function() R.Expulsar(m.nombre) end },
        yo and { text = 'Abandonar la banda', func = R.Salir },
    })
end

function R.Expulsar(nombre)
    S.Confirmar('¿Seguro que quieres expulsar a ' .. nombre .. ' de la banda?', function() UninviteUnit(nombre) end)
end

function R.Salir()
    S.Confirmar(EnBanda() and '¿Seguro que quieres abandonar la banda?' or '¿Seguro que quieres abandonar el grupo?', function() LeaveParty() end)
end

-- Los números cambian al entrar o salir gente: se buscan por el nombre en el momento de mover
local function Numero(nombre)
    for _, m in ipairs(R.Leer()) do if m.nombre == nombre then return m.i, m.grupo end end
end

-- Mueve a un grupo o, si se suelta sobre otro miembro, los intercambia
function R.Mover(nombre, grupo, con)
    if not Manda() then return end
    local i, suyo = Numero(nombre)
    if not i or suyo == grupo then return end
    local j = con and Numero(con)
    if j then SwapRaidSubgroup(i, j) else SetRaidSubgroup(i, grupo) end
end

-----------------------------------
-- Arrastrar

local fantasma
local function Fantasma()
    if fantasma then return fantasma end
    fantasma = CreateFrame('Frame', nil, UIParent)
    fantasma:SetWidth(ANCHO); fantasma:SetHeight(FILA + 6)
    fantasma:SetFrameStrata('TOOLTIP')
    H.MaterialFino(fantasma)
    fantasma.nombre = S.Texto(fantasma, 'GameFontNormalSmall')
    fantasma.nombre:SetPoint('LEFT', 8, 0)
    fantasma:Hide()
    fantasma:SetScript('OnUpdate', function(self)
        local x, y = GetCursorPosition()
        local e = UIParent:GetEffectiveScale()
        self:ClearAllPoints()
        self:SetPoint('LEFT', UIParent, 'BOTTOMLEFT', x / e + 10, y / e)
        for g = 1, GRUPOS do
            for n = 1, PUESTOS do
                local b = puestos[g][n]
                if b:IsMouseOver() then b:LockHighlight() else b:UnlockHighlight() end
            end
        end
    end)
    return fantasma
end

function R.Arrastrar(b)
    if not (b.dato and Manda()) then return end
    arrastrado = b.dato
    local x = Fantasma()
    x.nombre:SetText(b.dato.nombre)
    x.nombre:SetTextColor(S.Color(b.dato.clave))
    x:Show()
end

function R.Soltar()
    if not arrastrado then return end
    local m = arrastrado
    arrastrado = nil
    fantasma:Hide()
    for g = 1, GRUPOS do
        for n = 1, PUESTOS do
            local b = puestos[g][n]
            b:UnlockHighlight()
            if b:IsMouseOver() then R.Mover(m.nombre, g, b.dato and b.dato.nombre) return end
        end
    end
end

-----------------------------------
-- Puestos

local function Ayuda(b)
    local m = b.dato
    if not m then return end
    GameTooltip:SetOwner(b, 'ANCHOR_RIGHT')
    GameTooltip:SetText(m.nombre, S.Color(m.clave))
    GameTooltip:AddLine('Nivel ' .. m.nivel .. ' ' .. (m.clase or ''), 1, 1, 1)
    GameTooltip:AddLine(m.conectado and (m.zona or '') or 'Desconectado', 1, 1, 1)
    for _, x in ipairs({ { m.rango == 2, 'Líder de la banda' }, { m.rango == 1, 'Ayudante' }, { m.papel == 'MAINTANK', 'Tanque principal' },
        { m.papel == 'MAINASSIST', 'Ayudante principal' }, { m.despoja, 'Maestro despojador' } }) do
        if x[1] then GameTooltip:AddLine(x[2], 1, 0.82, 0) end
    end
    if not S.Combate() then
        GameTooltip:AddLine(' ')
        GameTooltip:AddLine('Clic: seleccionar. Clic derecho: opciones.', 0.6, 0.6, 0.6, true)
        if Manda() then
            GameTooltip:AddLine('Arrastrar: cambiar de grupo.\nCtrl+clic: tanque principal. Mayús+clic: ayudante principal.', 0.6, 0.6, 0.6, true)
        end
    end
    GameTooltip:Show()
end

local function Puesto(marco, n)
    local b = CreateFrame('Button', nil, marco)
    b:SetWidth(ANCHO); b:SetHeight(FILA)
    b:SetPoint('TOPLEFT', LugarPuesto(n))
    b:SetFrameLevel(marco:GetFrameLevel() + 3)
    b.placa = b:CreateTexture(nil, 'BACKGROUND')
    b.placa:SetTexture(PLACA)
    b.placa:SetTexCoord(0, 0.640625, 0, 0.4375)
    b.placa:SetAllPoints()
    local luz = b:CreateTexture(nil, 'HIGHLIGHT')
    luz:SetTexture(PLACA)
    luz:SetTexCoord(0, 0.640625, 0.46875, 0.90625)
    luz:SetBlendMode('ADD')
    luz:SetAllPoints()
    b:SetHighlightTexture(luz)
    b.vacio = S.Texto(b, 'GameFontDisableSmall', 'CENTER')
    b.vacio:SetPoint('CENTER')
    b.vacio:SetText('Vacío')
    b.iconos = {}
    for i = 1, 3 do
        local t = b:CreateTexture(nil, 'ARTWORK')
        t:SetWidth(11); t:SetHeight(11)
        t:SetPoint('LEFT', 2 + (i - 1) * 9, 0)
        b.iconos[i] = t
    end
    b.nombre = S.Texto(b, 'GameFontNormalSmall')
    b.nombre:SetPoint('LEFT', 30, 0); b.nombre:SetWidth(54)
    b.nivel = S.Texto(b, 'GameFontNormalSmall', 'CENTER')
    b.nivel:SetPoint('LEFT', 84, 0); b.nivel:SetWidth(20)
    b.clase = S.Texto(b, 'GameFontNormalSmall', 'CENTER')
    b.clase:SetPoint('LEFT', 104, 0); b.clase:SetWidth(50)
    for _, t in ipairs({ b.nombre, b.nivel, b.clase }) do t:SetHeight(FILA) end -- una sola línea
    -- El resultado de comprobar listos ocupa el sitio de la clase
    b.listo = b:CreateTexture(nil, 'OVERLAY')
    b.listo:SetWidth(13); b.listo:SetHeight(13)
    b.listo:SetPoint('CENTER', b.clase, 'CENTER')
    b:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    b:RegisterForDrag('LeftButton')
    b:SetScript('OnClick', function(self, boton) if self.dato and boton == 'RightButton' then R.Menu(self.dato) end end)
    b:SetScript('OnDragStart', R.Arrastrar)
    b:SetScript('OnDragStop', R.Soltar)
    b:SetScript('OnEnter', Ayuda)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    return b
end

local function PintarPuesto(b, m)
    b.dato = m
    local iconos = {}
    if m then
        if m.rango == 2 then iconos[#iconos + 1] = 'LeaderIcon' elseif m.rango == 1 then iconos[#iconos + 1] = 'AssistantIcon' end
        if m.papel == 'MAINTANK' then iconos[#iconos + 1] = 'MainTankIcon' elseif m.papel == 'MAINASSIST' then iconos[#iconos + 1] = 'MainAssistIcon' end
        if m.despoja then iconos[#iconos + 1] = 'MasterLooter' end
        b.nombre:SetText(m.nombre)
        b.nivel:SetText(m.nivel > 0 and m.nivel or '')
        b.clase:SetText(m.clase or '')
        local rojo, verde, azul = S.Color(m.clave)
        if not m.conectado then
            rojo, verde, azul = 0.5, 0.5, 0.5
        elseif m.muerto then
            rojo, verde, azul = 1, 0.1, 0.1
        end
        for _, t in ipairs({ b.nombre, b.nivel, b.clase }) do t:SetTextColor(rojo, verde, azul) end
    end
    S.Ver(b.placa, m); S.Ver(b.vacio, not m)
    S.Ver(b.nombre, m); S.Ver(b.nivel, m)
    for i, t in ipairs(b.iconos) do
        if iconos[i] then t:SetTexture(ICONO .. iconos[i]) end
        S.Ver(t, iconos[i])
    end
    local estado = m and listos[m.nombre]
    if estado then b.listo:SetTexture(LISTO .. (estado == 'ready' and 'Ready' or estado == 'waiting' and 'Waiting' or 'NotReady')) end
    S.Ver(b.listo, estado)
    S.Ver(b.clase, m and not estado)
end

-----------------------------------
-- Capa segura: seleccionar a alguien y nombrar tanque o ayudante principal solo lo permite el juego
-- desde botones protegidos. Van en un marco aparte, puesto encima con coordenadas de pantalla y sin
-- anclarlo a la ventana: así la ventana nunca queda protegida y se abre y se cierra en combate.
-- En combate la capa se esconde y quedan los puestos normales (menú y arrastrar).
local capa

local function CrearCapa()
    capa = CreateFrame('Frame', 'DFSocialCapaBanda', UIParent)
    R.capa = capa
    capa:SetFrameStrata('HIGH')
    capa:Hide()
    capa.botones = {}
    for g = 1, GRUPOS do
        for n = 1, PUESTOS do
            local b = CreateFrame('Button', 'DFSocialCapaBanda' .. g .. '_' .. n, capa, 'SecureActionButtonTemplate')
            b.puesto = puestos[g][n]
            b:SetWidth(ANCHO); b:SetHeight(FILA)
            local x, y = LugarGrupo(g)
            local x2, y2 = LugarPuesto(n)
            b:SetPoint('TOPLEFT', x + x2, y + y2)
            b:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
            b:RegisterForDrag('LeftButton')
            b:SetAttribute('*type1', 'target')
            b:SetAttribute('ctrl-type1', 'maintank'); b:SetAttribute('ctrl-action1', 'toggle')
            b:SetAttribute('shift-type1', 'mainassist'); b:SetAttribute('shift-action1', 'toggle')
            b:HookScript('OnClick', function(self, boton)
                if boton == 'RightButton' and self.puesto.dato then R.Menu(self.puesto.dato) end
            end)
            b:SetScript('OnDragStart', function(self) R.Arrastrar(self.puesto) end)
            b:SetScript('OnDragStop', R.Soltar)
            b:SetScript('OnEnter', function(self) self.puesto:LockHighlight(); Ayuda(self.puesto) end)
            b:SetScript('OnLeave', function(self) self.puesto:UnlockHighlight(); GameTooltip:Hide() end)
            capa.botones[#capa.botones + 1] = b
        end
    end
end

local function QuitarCapa() if capa and capa:IsShown() and not S.Combate() then capa:Hide() end end

function R.Capa()
    if S.Combate() then return end
    if not (S.Viendo('banda') and EnBanda()) then QuitarCapa() return end
    if not capa then CrearCapa() end
    local grupos = p.grupos
    local x, y = grupos:GetLeft(), grupos:GetTop()
    if not (x and y) then return end
    local e = grupos:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local nivel = grupos:GetFrameLevel() + 10
    if capa.x ~= x or capa.y ~= y or capa.e ~= e or capa.nivel ~= nivel then
        capa.x, capa.y, capa.e, capa.nivel = x, y, e, nivel
        capa:SetScale(e)
        capa:SetWidth(grupos:GetWidth()); capa:SetHeight(grupos:GetHeight())
        capa:ClearAllPoints()
        capa:SetPoint('TOPLEFT', UIParent, 'BOTTOMLEFT', x, y)
        capa:SetFrameLevel(nivel)
        for _, b in ipairs(capa.botones) do b:SetFrameLevel(nivel + 1) end
    end
    for _, b in ipairs(capa.botones) do
        local m = b.puesto.dato
        if m then
            b:SetAttribute('unit', m.unidad)
            b:Show()
        else
            b:Hide()
        end
    end
    capa:Show()
end

-----------------------------------

-- Cuántos hay de cada función
function R.Contar(miembros)
    local n = { TANK = 0, HEALER = 0, DAMAGER = 0, falta = 0 }
    for _, m in ipairs(miembros) do
        local f = R.Funcion(m.unidad) or 'falta'
        n[f] = n[f] + 1
    end
    R.cuenta = n
    for f, t in pairs(p.funciones.numeros) do t:SetText(n[f]) end
    p.funciones.falta:SetText(n.falta > 0 and '+' .. n.falta .. '?' or '')
end

-- Al pasar el ratón por el recuento: lo que falta por saber, conectados y clases
local function AyudaRecuento(m)
    local n = R.cuenta
    if not n then return end
    local miembros, conectados, clases = R.Leer(), 0, {}
    for _, d in ipairs(miembros) do
        if d.conectado then conectados = conectados + 1 end
        if d.clave then clases[d.clave] = clases[d.clave] or { d.clase, 0 }; clases[d.clave][2] = clases[d.clave][2] + 1 end
    end
    GameTooltip:SetOwner(m, 'ANCHOR_RIGHT')
    GameTooltip:SetText('Composición de la banda', 1, 1, 1)
    GameTooltip:AddLine('Conectados: ' .. conectados .. ' de ' .. #miembros, 1, 0.82, 0)
    for _, clave in ipairs(CLASS_SORT_ORDER or {}) do
        if clases[clave] then GameTooltip:AddDoubleLine(clases[clave][1], clases[clave][2], S.Color(clave)) end
    end
    GameTooltip:AddLine(' ')
    if n.falta > 0 then
        GameTooltip:AddLine('Sin saber la función de ' .. n.falta .. ': aún no se han podido leer sus talentos.', 1, 0.3, 0.3, true)
    end
    GameTooltip:AddLine('La función sale del buscador de grupo o de los talentos de cada uno.', 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
end

function R.Actualizar()
    if not (p and S.Viendo('banda')) then return end
    local banda = EnBanda()
    for _, m in ipairs({ p.grupos, p.todos, p.funciones }) do S.Ver(m, banda) end
    S.Ver(p.sola, not banda)
    local miembros = R.Leer()
    R.porGrupo = {}
    for _, m in ipairs(miembros) do
        local t = R.porGrupo[m.grupo] or {}
        R.porGrupo[m.grupo] = t
        t[#t + 1] = m
    end
    for g = 1, GRUPOS do
        for n = 1, PUESTOS do PintarPuesto(puestos[g][n], (R.porGrupo[g] or {})[n]) end
    end
    R.Contar(miembros)
    p.todos:SetChecked(TodosAyudantes(miembros))
    S.Activar(p.todos, IsRaidLeader())
    local gris = IsRaidLeader() and 1 or 0.5
    p.todos.texto:SetTextColor(gris, gris, gris)
    local grupo = (GetNumPartyMembers() or 0) > 0
    local restringido = HasLFGRestrictions and HasLFGRestrictions()
    S.Activar(p.convertir, not banda and grupo and IsPartyLeader() and UnitLevel('player') >= 10 and not restringido)
    S.Ver(p.convertir, not banda)
    S.Ver(p.preparados, banda)
    S.Activar(p.preparados, Manda())
    S.Activar(p.invitar, not grupo and not banda or IsPartyLeader() or Manda())
    S.Activar(p.salir, grupo or banda)
    R.Capa()
end

local function Comprobar(evento)
    if evento == 'READY_CHECK' then listos, borrar = {}, nil end
    for _, m in ipairs(R.Leer()) do
        local e = GetReadyCheckStatus(m.unidad)
        if e then listos[m.nombre] = e end
        -- Quien no contestó cuenta como no preparado
        if evento == 'READY_CHECK_FINISHED' and listos[m.nombre] == 'waiting' then listos[m.nombre] = 'notready' end
    end
    if evento == 'READY_CHECK_FINISHED' then borrar = GetTime() + DURA end
end

local function CrearGrupos()
    p.grupos = CreateFrame('Frame', nil, p)
    p.grupos:SetPoint('TOPLEFT', X, -Y)
    p.grupos:SetWidth(COLUMNA + ANCHO_G); p.grupos:SetHeight(3 * HILERA + ALTO_G)
    for g = 1, GRUPOS do
        local c = CreateFrame('Frame', nil, p.grupos)
        c:SetWidth(ANCHO_G); c:SetHeight(ALTO_G)
        c:SetPoint('TOPLEFT', LugarGrupo(g))
        local marco = c:CreateTexture(nil, 'BACKGROUND')
        marco:SetTexture('Interface\\RaidFrame\\UI-RaidFrame-GroupOutline')
        marco:SetTexCoord(0, 0.6640625, 0, 0.625)
        marco:SetAllPoints()
        local t = S.Texto(c, 'GameFontNormalSmall', 'CENTER')
        t:SetPoint('BOTTOM', c, 'TOP', 0, 2)
        t:SetText('Grupo ' .. g)
        puestos[g] = {}
        for n = 1, PUESTOS do puestos[g][n] = Puesto(c, n) end
    end
    R.puestos = puestos
end

-- Arriba, como en Retail: la casilla «Todos» y el recuento de funciones
local FUNCIONES = { { 'TANK', 'tanque' }, { 'HEALER', 'sanador' }, { 'DAMAGER', 'dano' } }
local function CrearCabecera()
    p.todos = CreateFrame('CheckButton', nil, p, 'UICheckButtonTemplate')
    p.todos:SetWidth(22); p.todos:SetHeight(22)
    p.todos:SetPoint('TOPLEFT', 57, -23)
    p.todos.texto = S.Texto(p.todos)
    p.todos.texto:SetPoint('LEFT', p.todos, 'RIGHT', 0, 0)
    p.todos.texto:SetText('Todos')
    local corona = p.todos:CreateTexture(nil, 'ARTWORK')
    corona:SetTexture(ICONO .. 'AssistantIcon')
    corona:SetWidth(14); corona:SetHeight(14)
    corona:SetPoint('LEFT', p.todos.texto, 'RIGHT', 2, 0)
    p.todos:SetScript('OnClick', function(self)
        self:SetChecked(not self:GetChecked()) -- la marca cambia cuando responda el servidor
        R.Todos()
    end)
    S.Ayuda(p.todos, 'Todos ayudantes', 'Nombra ayudante a toda la banda, o se lo quita. Solo para quien la lidera. Quien entre después no queda incluido.')

    local c = CreateFrame('Frame', nil, p)
    c:SetWidth(142); c:SetHeight(20)
    c:SetPoint('TOPLEFT', 140, -24)
    c:EnableMouse(true)
    c:SetScript('OnEnter', AyudaRecuento)
    c:SetScript('OnLeave', function() GameTooltip:Hide() end)
    c.numeros = {}
    for i, f in ipairs(FUNCIONES) do
        local t = c:CreateTexture(nil, 'ARTWORK')
        t:SetWidth(17); t:SetHeight(17)
        t:SetPoint('LEFT', 17 + (i - 1) * 37, 0)
        if DF.Buscador and DF.Buscador.Poner and DF.BuscadorArte then
            DF.Buscador.Poner(t, f[2])
        elseif RetailUI_IconoRol then
            RetailUI_IconoRol(t, f[1])
        end
        local n = S.Texto(c, nil, 'RIGHT')
        n:SetPoint('RIGHT', t, 'LEFT', -2, 0)
        c.numeros[f[1]] = n
    end
    c.falta = S.Texto(c, 'GameFontDisableSmall')
    c.falta:SetPoint('LEFT', 109, 0)
    p.funciones = c
end

local function Crear(panel)
    p = panel
    if S.Guardadas then
        p.guardadas = S.Boton(p, 'Info de banda', 90, function() S.Guardadas.Alternar() end)
        p.guardadas:SetPoint('TOPRIGHT', -9, -23)
    end
    CrearCabecera()
    CrearGrupos()

    p.sola = CreateFrame('Frame', nil, p)
    p.sola:SetPoint('TOPLEFT', 5, -50)
    p.sola:SetPoint('BOTTOMRIGHT', -5, 28)
    H.Interior(p.sola)
    local t = S.Texto(p.sola, 'GameFontNormal')
    t:SetPoint('TOPLEFT', 14, -14); t:SetWidth(338)
    t:SetText(RAID_DESCRIPTION)
    if LFRParentFrame then
        local b = S.Boton(p.sola, 'Buscador de banda', 170, function() S.Cerrar(); ShowUIPanel(LFRParentFrame) end)
        b:SetPoint('BOTTOM', 0, 16)
    end

    p.preparados = S.Boton(p, 'Comprobar listos', 130, function() DoReadyCheck() end, 'Pregunta a toda la banda si está preparada.')
    p.preparados:SetPoint('BOTTOMLEFT', 5, 4)
    p.convertir = S.Boton(p, 'Convertir en banda', 145, function() ConvertToRaid() end)
    p.convertir:SetPoint('BOTTOMLEFT', 5, 4)
    p.salir = S.Boton(p, 'Abandonar', 95, R.Salir)
    p.salir:SetPoint('BOTTOMRIGHT', -5, 4)
    p.invitar = S.Boton(p, 'Invitar', 85, function() StaticPopup_Show('ADD_RAIDMEMBER') end)
    p.invitar:SetPoint('RIGHT', p.salir, 'LEFT', -4, 0)

    p:SetScript('OnEvent', function(_, evento)
        if evento == 'PLAYER_REGEN_DISABLED' then QuitarCapa() return end
        if evento:find('^READY_CHECK') then Comprobar(evento) end
        R.Actualizar()
    end)
    for _, e in ipairs({ 'RAID_ROSTER_UPDATE', 'PARTY_MEMBERS_CHANGED', 'PARTY_LEADER_CHANGED', 'READY_CHECK', 'READY_CHECK_CONFIRM',
        'READY_CHECK_FINISHED', 'PLAYER_REGEN_DISABLED', 'PLAYER_REGEN_ENABLED' }) do p:RegisterEvent(e) end
    -- La capa sigue a la ventana si se mueve; y los preparados se borran a los pocos segundos
    local espera, talentos = 0, 0
    p:SetScript('OnUpdate', function(_, t)
        espera = espera + (t or 0)
        if espera < 0.2 then return end
        espera = 0
        -- Los talentos van llegando poco a poco: el recuento se repasa cada 2 segundos
        talentos = talentos + 1
        if talentos >= 10 then
            talentos = 0
            if EnBanda() then R.Contar(R.Leer()) end
        end
        if borrar and GetTime() > borrar then
            listos, borrar = {}, nil
            R.Actualizar()
        else
            R.Capa()
        end
    end)
end

S.Registrar({
    clave = 'banda', orden = 4, nombre = 'Banda', titulo = 'Banda',
    -- Los ocho grupos miden como en Retail; debajo va la fila de botones que allí no está
    alto = 451, retrato = 'Interface\\LFGFrame\\UI-LFR-PORTRAIT',
    Crear = Crear,
    AlMostrar = function(_, sub)
        R.Actualizar()
        if sub == 'guardadas' and S.Guardadas then S.Guardadas.Mostrar() end
    end,
    AlOcultar = function()
        arrastrado = nil
        if fantasma then fantasma:Hide() end
        QuitarCapa()
        if S.Guardadas then S.Guardadas.Cerrar() end
    end,
})
