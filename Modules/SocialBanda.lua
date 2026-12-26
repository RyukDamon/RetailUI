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
local ANCHO_G, ALTO_G, FILA = 181, 84, 13
local X, Y = 8, 58                     -- donde empieza el primer grupo
local DURA = 8                         -- segundos que se ve el resultado de los preparados
local LISTO = 'Interface\\RaidFrame\\ReadyCheck-'
local ICONO = 'Interface\\GroupFrame\\UI-Group-'

local p
local puestos = {}                     -- [grupo][puesto] = botón
local listos, borrar = {}, nil         -- [nombre] = resultado de la comprobación
local arrastrado                       -- botón que se está arrastrando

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

-----------------------------------
-- Acciones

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
    fantasma:SetWidth(ANCHO_G - 12); fantasma:SetHeight(FILA + 6)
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

local function Puesto(marco, g, n)
    local b = CreateFrame('Button', nil, marco)
    b:SetWidth(ANCHO_G - 10); b:SetHeight(FILA)
    b:SetPoint('TOPLEFT', 5, -16 - (n - 1) * FILA)
    b:SetFrameLevel(marco:GetFrameLevel() + 3)
    b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    b.iconos = {}
    for i = 1, 3 do
        local t = b:CreateTexture(nil, 'ARTWORK')
        t:SetWidth(11); t:SetHeight(11)
        t:SetPoint('LEFT', 1 + (i - 1) * 11, 0)
        b.iconos[i] = t
    end
    b.nombre = S.Texto(b, 'GameFontNormalSmall')
    b.nombre:SetPoint('LEFT', 36, 0); b.nombre:SetWidth(82); b.nombre:SetHeight(FILA)
    b.nivel = S.Texto(b, nil, 'RIGHT')
    b.nivel:SetPoint('RIGHT', -18, 0)
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetWidth(12); b.icono:SetHeight(12)
    b.icono:SetPoint('RIGHT', -3, 0)
    b.listo = b:CreateTexture(nil, 'OVERLAY')
    b.listo:SetWidth(13); b.listo:SetHeight(13)
    b.listo:SetPoint('RIGHT', -34, 0)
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
        if not m.conectado then
            b.nombre:SetTextColor(0.5, 0.5, 0.5)
        elseif m.muerto then
            b.nombre:SetTextColor(1, 0.1, 0.1)
        else
            b.nombre:SetTextColor(S.Color(m.clave))
        end
        S.IconoClase(b.icono, m.clave)
    else
        b.nombre:SetText(''); b.nivel:SetText('')
        b.icono:Hide()
    end
    for i, t in ipairs(b.iconos) do
        if iconos[i] then t:SetTexture(ICONO .. iconos[i]) end
        S.Ver(t, iconos[i])
    end
    local estado = m and listos[m.nombre]
    if estado then b.listo:SetTexture(LISTO .. (estado == 'ready' and 'Ready' or estado == 'waiting' and 'Waiting' or 'NotReady')) end
    S.Ver(b.listo, estado)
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
            b:SetWidth(ANCHO_G - 10); b:SetHeight(FILA)
            b:SetPoint('TOPLEFT', ((g - 1) % 2) * (ANCHO_G + 7) + 5, -math.floor((g - 1) / 2) * (ALTO_G + 2) - 16 - (n - 1) * FILA)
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

function R.Actualizar()
    if not (p and S.Viendo('banda')) then return end
    local banda = EnBanda()
    S.Ver(p.grupos, banda); S.Ver(p.clases, banda); S.Ver(p.sola, not banda)
    local miembros = R.Leer()
    R.porGrupo = {}
    local clases, conectados = {}, 0
    for _, m in ipairs(miembros) do
        local t = R.porGrupo[m.grupo] or {}
        R.porGrupo[m.grupo] = t
        t[#t + 1] = m
        if m.clave then clases[m.clave] = (clases[m.clave] or 0) + 1 end
        if m.conectado then conectados = conectados + 1 end
    end
    for g = 1, GRUPOS do
        for n = 1, PUESTOS do PintarPuesto(puestos[g][n], (R.porGrupo[g] or {})[n]) end
    end
    for _, t in ipairs(p.clases.iconos) do
        local n = clases[t.clave] or 0
        t.numero:SetText(n > 0 and n or '')
        t:SetAlpha(n > 0 and 1 or 0.25)
    end
    p.cuenta:SetText(banda and ('Miembros: |cffffffff' .. #miembros .. '|r   Conectados: |cffffffff' .. conectados .. '|r') or '')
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
    p.grupos:SetWidth(2 * ANCHO_G + 7); p.grupos:SetHeight(4 * (ALTO_G + 2))
    for g = 1, GRUPOS do
        local c = CreateFrame('Frame', nil, p.grupos)
        c:SetWidth(ANCHO_G); c:SetHeight(ALTO_G)
        c:SetPoint('TOPLEFT', ((g - 1) % 2) * (ANCHO_G + 7), -math.floor((g - 1) / 2) * (ALTO_G + 2))
        H.Interior(c)
        local t = S.Texto(c, 'GameFontNormalSmall', 'CENTER')
        t:SetPoint('TOP', 0, -3)
        t:SetText('Grupo ' .. g)
        puestos[g] = {}
        for n = 1, PUESTOS do puestos[g][n] = Puesto(c, g, n) end
    end
    R.puestos = puestos

    -- Cuántos hay de cada clase
    p.clases = CreateFrame('Frame', nil, p)
    p.clases:SetPoint('BOTTOMLEFT', 12, 32)
    p.clases:SetWidth(360); p.clases:SetHeight(20)
    p.clases.iconos = {}
    for i, clave in ipairs(CLASS_SORT_ORDER or {}) do
        local b = CreateFrame('Frame', nil, p.clases)
        b:SetWidth(34); b:SetHeight(18)
        b:SetPoint('LEFT', (i - 1) * 36, 0)
        b.clave = clave
        b.icono = b:CreateTexture(nil, 'ARTWORK')
        b.icono:SetWidth(17); b.icono:SetHeight(17); b.icono:SetPoint('LEFT')
        S.IconoClase(b.icono, clave)
        b.numero = S.Texto(b)
        b.numero:SetPoint('LEFT', 19, 0)
        p.clases.iconos[i] = b
    end
end

local function Crear(panel)
    p = panel
    p.cuenta = S.Texto(p, 'GameFontNormalSmall')
    p.cuenta:SetPoint('TOPLEFT', 66, -36)
    if S.Guardadas then
        p.guardadas = S.Boton(p, 'Info de banda', 110, function() S.Guardadas.Alternar() end)
        p.guardadas:SetPoint('TOPRIGHT', -10, -31)
    end
    CrearGrupos()

    p.sola = CreateFrame('Frame', nil, p)
    p.sola:SetPoint('TOPLEFT', 8, -58)
    p.sola:SetPoint('BOTTOMRIGHT', -8, 34)
    H.Interior(p.sola)
    local t = S.Texto(p.sola, 'GameFontNormal')
    t:SetPoint('TOPLEFT', 14, -14); t:SetWidth(338)
    t:SetText(RAID_DESCRIPTION)
    if LFRParentFrame then
        local b = S.Boton(p.sola, 'Buscador de banda', 170, function() S.Cerrar(); ShowUIPanel(LFRParentFrame) end)
        b:SetPoint('BOTTOM', 0, 16)
    end

    p.preparados = S.Boton(p, 'Comprobar listos', 130, function() DoReadyCheck() end, 'Pregunta a toda la banda si está preparada.')
    p.preparados:SetPoint('BOTTOMLEFT', 10, 7)
    p.convertir = S.Boton(p, 'Convertir en banda', 145, function() ConvertToRaid() end)
    p.convertir:SetPoint('BOTTOMLEFT', 10, 7)
    p.salir = S.Boton(p, 'Abandonar', 95, R.Salir)
    p.salir:SetPoint('BOTTOMRIGHT', -10, 7)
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
    local espera = 0
    p:SetScript('OnUpdate', function(_, t)
        espera = espera + (t or 0)
        if espera < 0.2 then return end
        espera = 0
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
    retrato = 'Interface\\Icons\\INV_Misc_GroupNeedMore',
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
