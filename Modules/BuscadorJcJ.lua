-- Jugador contra jugador dentro del Buscador de grupo (Buscador.lua), como en Retail:
--  * Partida rápida: los campos de batalla que da el servidor (aleatorio, el del día y los
--    específicos) y el aviso de Conquista del Invierno. Se apunta igual que la ventana del juego
--    (PVPBattlegroundFrame, que sigue funcionando por detrás sin verse).
--  * Puntuado: tus equipos de arena (en 3.3.5 la cola puntuada se pide al maestro de arena).
--  * A la derecha: honor, puntos de arena y muertes con honor.
-- Se puede quitar este archivo.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local B = DF.Buscador
if not B then return end

local NIVEL = SHOW_PVP_LEVEL or 10
local IZQUIERDA, FIN, ANCHO = 220, 590, 782  -- centro de HonorFrame y ancho con la columna de honor
local ICONOS = 'Interface\\Icons\\'

-- Tamaño e icono de cada campo de batalla (BattleGroundID de GetBattlegroundInfo)
local CAMPOS = {
    [1] = { 40, 'Achievement_BG_winAV' }, [2] = { 10, 'Achievement_BG_winWSG' }, [3] = { 15, 'Achievement_BG_winAB' },
    [7] = { 15, 'Achievement_BG_winEOS' }, [9] = { 15, 'Achievement_BG_winSOA' }, [30] = { 40, 'Achievement_BG_DefendXtowers_AV' },
    [32] = { nil, 'Achievement_BG_TOPDPS' },
}

local function Faccion() return UnitFactionGroup and UnitFactionGroup('player') or 'Alliance' end

local function Num(n) return math.floor((tonumber(n) or 0) + 0.5) end

-- 12345 -> «12.345»
local function Miles(n)
    local s = tostring(Num(n))
    local r = s:reverse():gsub('(%d%d%d)', '%1.'):reverse()
    return (r:gsub('^%.', ''))
end
B.Miles = Miles

local function Conectar(f, eventos, fn)
    for _, e in ipairs(eventos) do f:RegisterEvent(e) end
    f:SetScript('OnEvent', fn)
end

-- Fila con el arte de los botones de JcJ de Retail (casual o puntuado)
local function Fila(padre, ancho, alto, estilo)
    local b = CreateFrame('Button', nil, padre)
    b:SetWidth(ancho); b:SetHeight(alto)
    b.estilo = estilo or 'casual'
    b.fondo = b:CreateTexture(nil, 'BACKGROUND')
    b.fondo:SetAllPoints()
    B.Poner(b.fondo, b.estilo)
    local luz = b:CreateTexture(nil, 'HIGHLIGHT')
    luz:SetAllPoints()
    B.Poner(luz, b.estilo .. 'Luz')
    luz:SetBlendMode('ADD')
    b.titulo = b:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightLarge')
    b.sub = b:CreateFontString(nil, 'ARTWORK', 'GameFontDisableSmall')
    b.der = b:CreateFontString(nil, 'ARTWORK', 'GameFontGreenSmall')
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    return b
end

local function Elegir(b, si)
    B.Poner(b.fondo, b.estilo .. (si and 'Elegido' or ''))
end

-----------------------------------
-- Columna de honor (la de «Nivel de honor» de Retail)

local function Honor(v)
    local c = CreateFrame('Frame', nil, v)
    c:SetPoint('TOPLEFT', v, 'TOPLEFT', FIN + 2, -22)
    c:SetPoint('BOTTOMRIGHT', v, 'BOTTOMRIGHT', -2, 2)
    c:SetFrameLevel(v:GetFrameLevel() + 2)
    local fondo = c:CreateTexture(nil, 'BACKGROUND')
    fondo:SetAllPoints()
    B.Poner(fondo, 'barraLateral')
    local function Texto(plantilla, y, color)
        local t = c:CreateFontString(nil, 'ARTWORK', plantilla)
        t:SetPoint('TOP', c, 'TOP', 0, y)
        if color then t:SetTextColor(unpack(color)) end
        return t
    end
    c.titulo = Texto('GameFontNormal', -12)
    c.titulo:SetText('Puntos de JcJ')
    local aro = B.Pieza(c, 'BORDER', 'aroHonor', 132, 115)
    aro:SetPoint('TOP', c, 'TOP', 0, -30)
    c.emblema = c:CreateTexture(nil, 'ARTWORK')
    c.emblema:SetWidth(60); c.emblema:SetHeight(60)
    c.emblema:SetPoint('CENTER', aro, 'CENTER', 0, 0)
    -- Honor, arena y muertes
    c.lHonor = Texto('GameFontNormal', -160); c.lHonor:SetText('Honor')
    c.iHonor = c:CreateTexture(nil, 'ARTWORK'); c.iHonor:SetWidth(22); c.iHonor:SetHeight(22)
    c.honor = Texto('GameFontHighlight', -182)
    c.iHonor:SetPoint('RIGHT', c.honor, 'LEFT', -2, 0)
    c.lArena = Texto('GameFontNormal', -210); c.lArena:SetText('Puntos de arena')
    c.iArena = c:CreateTexture(nil, 'ARTWORK'); c.iArena:SetWidth(22); c.iArena:SetHeight(22)
    c.iArena:SetTexture('Interface\\PVPFrame\\PVP-ArenaPoints-Icon')
    c.arena = Texto('GameFontHighlight', -232)
    c.iArena:SetPoint('RIGHT', c.arena, 'LEFT', -2, 0)
    c.lMuertes = Texto('GameFontNormal', -262); c.lMuertes:SetText('Muertes con honor')
    c.hoy = Texto('GameFontHighlight', -282)
    c.total = Texto('GameFontHighlight', -298)
    function c.Actualizar()
        local fac = Faccion()
        if SetPortraitToTexture then SetPortraitToTexture(c.emblema, ICONOS .. (fac == 'Horde' and 'INV_BannerPVP_01' or 'INV_BannerPVP_02')) end
        c.iHonor:SetTexture('Interface\\PVPFrame\\PVP-Currency-' .. fac)
        c.honor:SetText(Miles(GetHonorCurrency and GetHonorCurrency() or 0))
        c.arena:SetText(Miles(GetArenaCurrency and GetArenaCurrency() or 0))
        local hk = GetPVPSessionStats and GetPVPSessionStats() or 0
        local total = GetPVPLifetimeStats and GetPVPLifetimeStats() or 0
        c.hoy:SetText('Hoy: ' .. Miles(hk))
        c.total:SetText('Total: ' .. Miles(total))
    end
    Conectar(c, { 'HONOR_CURRENCY_UPDATE', 'PLAYER_PVP_KILLS_CHANGED', 'PLAYER_ENTERING_WORLD' }, function(self)
        if self:IsVisible() then self.Actualizar() end
    end)
    c:SetScript('OnShow', function(self) self.Actualizar() end)
    c.Actualizar()
    return c
end

B.Extra(2, ANCHO, Honor, function(retrato)
    if SetPortraitToTexture then
        retrato:SetTexCoord(0, 1, 0, 1)
        SetPortraitToTexture(retrato, ICONOS .. (Faccion() == 'Horde' and 'INV_BannerPVP_01' or 'INV_BannerPVP_02'))
    end
end)

-----------------------------------
-- Partida rápida

local BG = PVPBattlegroundFrame

-- La ventana del juego sigue por detrás (pide la información de cada campo al servidor y
-- apunta), pero sin verse: lo que dibuja queda invisible y sus botones sin ratón
local function Esconder(f)
    for _, r in ipairs({ f:GetRegions() }) do if r.SetAlpha then r:SetAlpha(0) end end
    for _, h in ipairs({ f:GetChildren() }) do
        h:Hide()
        h:HookScript('OnShow', function(self) self:Hide() end)
    end
end

local function Cola(nombre)
    for i = 1, (MAX_BATTLEFIELD_QUEUES or 2) do
        local estado, mapa = GetBattlefieldStatus(i)
        if mapa == nombre and estado and estado ~= 'none' then return estado end
    end
end

local function Bonos(holiday)
    local fn = holiday and GetHolidayBGHonorCurrencyBonuses or GetRandomBGHonorCurrencyBonuses
    if not fn then return end
    local hayVictoria, honor, arena = fn()
    if not honor then return end
    local t = 'Victoria: ' .. Miles(honor) .. ' de honor'
    if (tonumber(arena) or 0) > 0 then t = t .. ' y ' .. Miles(arena) .. ' de arena' end
    if hayVictoria then t = t .. ' (ya ganaste hoy)' end
    return t
end

local rapida = {}

local function Seleccionar(indice)
    if not BG then return end
    BG.selectedBG = indice
    if PVPBattleground_ResetInfo then pcall(PVPBattleground_ResetInfo) end
    if PVPBattleground_UpdateJoinButton then pcall(PVPBattleground_UpdateJoinButton) end
    rapida.Actualizar()
end

local function Unirse()
    if not (BG and BG.selectedBG) then return end
    -- Como en Retail: en grupo y siendo el líder, se apunta todo el grupo
    local enGrupo = (GetNumPartyMembers() > 0 or GetNumRaidMembers() > 0) and IsPartyLeader and IsPartyLeader()
    JoinBattlefield(0, enGrupo and true or nil)
end

function rapida.Crear(panel)
    rapida.panel = panel
    if BG then
        BG:SetParent(panel)
        BG:ClearAllPoints()
        BG:SetAllPoints(panel)
        Esconder(BG)
        BG:EnableMouse(false)
        BG:Show()
    end
    local t = panel:CreateFontString(nil, 'ARTWORK', 'GameFontNormalLarge')
    t:SetPoint('TOPLEFT', panel, 'TOPLEFT', 14, -34)
    t:SetText('Campos de batalla')
    local x1, y1 = 4, -70
    local caja = CreateFrame('Frame', nil, panel)
    caja:SetPoint('TOPLEFT', panel, 'TOPLEFT', x1, y1)
    caja:SetPoint('BOTTOMRIGHT', panel, 'BOTTOMRIGHT', -2, 26)
    caja:SetFrameLevel(panel:GetFrameLevel() + 2)
    rapida.fondo = caja:CreateTexture(nil, 'BACKGROUND')
    rapida.fondo:SetAllPoints()
    if DF.Herramientas.Borde9 then DF.Herramientas.Borde9(caja, 'interior') end
    rapida.caja = caja
    -- Arriba: aleatorio, el del día y Conquista del Invierno; abajo, los específicos
    rapida.grandes, rapida.chicas = {}, {}
    for i = 1, 3 do
        local b = Fila(caja, 330, 52)
        b:SetPoint('TOP', caja, 'TOP', 0, -8 - (i - 1) * 54)
        b.icono:SetWidth(32); b.icono:SetHeight(32); b.icono:SetPoint('RIGHT', b, 'RIGHT', -16, 0)
        b.titulo:SetPoint('LEFT', b, 'LEFT', 16, 8); b.titulo:SetJustifyH('LEFT')
        b.sub:SetPoint('LEFT', b, 'LEFT', 16, -9); b.sub:SetJustifyH('LEFT')
        b.der:SetPoint('RIGHT', b.icono, 'LEFT', -8, 0)
        rapida.grandes[i] = b
    end
    rapida.lEspecificos = caja:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
    rapida.lEspecificos:SetText('Campos de batalla específicos')
    for i = 1, 8 do
        local b = Fila(caja, 162, 31)
        local col, fil = (i - 1) % 2, math.floor((i - 1) / 2)
        b.col, b.fil = col, fil
        b.icono:SetWidth(23); b.icono:SetHeight(23); b.icono:SetPoint('LEFT', b, 'LEFT', 5, 0)
        b.titulo:SetFontObject(GameFontHighlightSmall)
        b.titulo:SetPoint('TOPLEFT', b.icono, 'TOPRIGHT', 5, 0); b.titulo:SetJustifyH('LEFT')
        b.titulo:SetPoint('RIGHT', b, 'RIGHT', -4, 0)
        b.sub:SetPoint('BOTTOMLEFT', b.icono, 'BOTTOMRIGHT', 5, 0); b.sub:SetJustifyH('LEFT')
        b.der:SetPoint('BOTTOMRIGHT', b, 'BOTTOMRIGHT', -6, 4)
        rapida.chicas[i] = b
    end
    rapida.unirse = B.BotonRojo(panel, 'Unirse a la batalla', 150, Unirse)
    rapida.unirse:SetPoint('BOTTOM', panel, 'BOTTOM', 0, 4)
    rapida.unirse:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_TOP')
        GameTooltip:SetText('Unirse a la batalla', 1, 1, 1)
        GameTooltip:AddLine('Si eres el líder de un grupo, se apunta todo el grupo.', 1, 0.82, 0, true)
        GameTooltip:Show()
    end)
    rapida.unirse:SetScript('OnLeave', function() GameTooltip:Hide() end)
    Conectar(panel, { 'PVPQUEUE_ANYWHERE_SHOW', 'PVPQUEUE_ANYWHERE_UPDATE_AVAILABLE', 'UPDATE_BATTLEFIELD_STATUS',
        'PARTY_MEMBERS_CHANGED', 'HONOR_CURRENCY_UPDATE', 'PLAYER_ENTERING_WORLD' }, function(self)
        if self:IsVisible() then rapida.Actualizar() end
    end)
    -- El reloj de Conquista del Invierno, cada segundo
    local paso = 0
    panel:SetScript('OnUpdate', function(_, e)
        paso = paso + (e or 0)
        if paso < 1 then return end
        paso = 0
        rapida.Invierno()
    end)
end

-- Conquista del Invierno: solo informa (se apunta desde la zona, como en el juego)
function rapida.Invierno()
    local b = rapida.invierno
    if not b then return end
    local espera = GetWintergraspWaitTime and GetWintergraspWaitTime()
    local sub
    if IsInInstance and IsInInstance() then
        sub = 'No disponible dentro de una instancia'
    elseif espera and espera > 0 then
        sub = 'Siguiente batalla en ' .. (SecondsToTime and SecondsToTime(espera, espera <= 60) or (Num(espera / 60) .. ' min'))
    else
        sub = 'Batalla en curso'
    end
    b.sub:SetText(sub)
    local puede = CanQueueForWintergrasp and CanQueueForWintergrasp()
    b.der:SetText(puede and 'Puedes apuntarte' or '')
end

function rapida.Actualizar()
    if not rapida.caja then return end
    local fac = Faccion()
    B.Poner(rapida.fondo, fac == 'Horde' and 'fondoHorda' or 'fondoAlianza')
    local grandes, chicas = {}, {}
    for i = 1, (GetNumBattlegroundTypes and GetNumBattlegroundTypes() or 0) do
        local nombre, puede, delDia, aleatorio, id = GetBattlegroundInfo(i)
        if nombre and puede then
            local c = { indice = i, nombre = nombre, delDia = delDia, aleatorio = aleatorio, id = id }
            if aleatorio or delDia then grandes[#grandes + 1] = c else chicas[#chicas + 1] = c end
        end
    end
    local elegido = BG and BG.selectedBG
    local function PonerCampo(b, c, grande)
        local datos = CAMPOS[c.id or 0] or {}
        b.indice = c.indice
        b:Enable()
        b.titulo:SetText(c.delDia and (c.nombre .. ' (del día)') or c.nombre)
        if grande then
            b.sub:SetText(Bonos(c.delDia and not c.aleatorio) or '')
        else
            b.sub:SetText(datos[1] and (datos[1] .. ' contra ' .. datos[1]) or '')
        end
        if SetPortraitToTexture then SetPortraitToTexture(b.icono, ICONOS .. (datos[2] or 'INV_Misc_QuestionMark')) end
        local cola = Cola(c.nombre)
        b.der:SetText(cola == 'queued' and 'En cola' or cola == 'confirm' and '¡Listo!' or cola == 'active' and 'Dentro' or '')
        Elegir(b, c.indice == elegido)
        b:SetScript('OnClick', function() if PlaySound then PlaySound('igMainMenuOptionCheckBoxOn') end; Seleccionar(c.indice) end)
        b:Show()
    end
    -- Arriba: los grandes y Conquista del Invierno
    local n = 0
    for _, c in ipairs(grandes) do
        n = n + 1
        if n > 2 then break end
        PonerCampo(rapida.grandes[n], c, true)
    end
    n = n + 1
    local inv = rapida.grandes[n]
    if inv then
        inv.indice = nil
        inv.titulo:SetText('Conquista del Invierno')
        if SetPortraitToTexture then SetPortraitToTexture(inv.icono, ICONOS .. 'INV_Misc_Platnumdisks') end
        Elegir(inv, false)
        inv:SetScript('OnClick', nil)
        inv:Show()
        rapida.invierno = inv
        rapida.Invierno()
    end
    for i = n + 1, #rapida.grandes do rapida.grandes[i]:Hide() end
    -- Debajo, los específicos en dos columnas
    local alto = 8 + n * 54
    rapida.lEspecificos:ClearAllPoints()
    rapida.lEspecificos:SetPoint('TOPLEFT', rapida.caja, 'TOPLEFT', 20, -alto - 4)
    for i, b in ipairs(rapida.chicas) do
        local c = chicas[i]
        b:ClearAllPoints()
        b:SetPoint('TOPLEFT', rapida.caja, 'TOPLEFT', 18 + b.col * 167, -alto - 22 - b.fil * 34)
        if c then PonerCampo(b, c, false) else b:Hide() end
    end
    if #chicas > 0 then rapida.lEspecificos:Show() else rapida.lEspecificos:Hide() end
    if rapida.unirse then
        if elegido then rapida.unirse:Enable() else rapida.unirse:Disable() end
    end
end

B.Registrar({
    clave = 'rapida', pestana = 2, orden = 1,
    nombre = 'Partida rápida', icono = ICONOS .. 'achievement_bg_winwsg',
    izquierda = IZQUIERDA, derecha = FIN,
    Crear = rapida.Crear,
    AlMostrar = function()
        -- Al verse, la ventana del juego vuelve a pedir la información del campo elegido
        if BG then
            if not BG:IsShown() then BG:Show() end
            if RequestBattlegroundInstanceInfo then pcall(RequestBattlegroundInstanceInfo, BG.selectedBG or 1) end
        end
        rapida.Actualizar()
    end,
    Disponible = function()
        if UnitLevel('player') >= NIVEL then return true end
        return false, 'Disponible a partir del nivel ' .. NIVEL
    end,
})

-----------------------------------
-- Puntuado: equipos de arena

local puntuado = {}
local TAMANOS = { 2, 3, 5 }

-- La ventana de detalles del equipo del juego, junto a la nuestra
local function Detalles(id)
    local d = PVPTeamDetails
    if not d then return end
    if d:GetParent() ~= B.Ventana() then
        d:SetParent(B.Ventana())
        d:SetFrameStrata('HIGH')
    end
    d:ClearAllPoints()
    d:SetPoint('TOPLEFT', B.Ventana(), 'TOPRIGHT', 4, -24)
    if d:IsShown() and d.team == id then d:Hide(); return end
    d.team = id
    if ArenaTeamRoster then ArenaTeamRoster(id) end
    if PVPTeamDetails_Update then pcall(PVPTeamDetails_Update, id) end
    d:Show()
end

function puntuado.Crear(panel)
    puntuado.panel = panel
    local t = panel:CreateFontString(nil, 'ARTWORK', 'GameFontNormalLarge')
    t:SetPoint('TOPLEFT', panel, 'TOPLEFT', 14, -34)
    t:SetText('Equipos de arena')
    local aviso = panel:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
    aviso:SetPoint('TOPLEFT', t, 'BOTTOMLEFT', 0, -4)
    aviso:SetPoint('RIGHT', panel, 'RIGHT', -14, 0)
    aviso:SetJustifyH('LEFT')
    aviso:SetText('Para jugar puntuado, apúntate con el maestro de batalla de arena.')
    local caja = CreateFrame('Frame', nil, panel)
    caja:SetPoint('TOPLEFT', panel, 'TOPLEFT', 4, -70)
    caja:SetPoint('BOTTOMRIGHT', panel, 'BOTTOMRIGHT', -2, 26)
    caja:SetFrameLevel(panel:GetFrameLevel() + 2)
    local fondo = caja:CreateTexture(nil, 'BACKGROUND')
    fondo:SetAllPoints()
    B.Poner(fondo, 'fondoPuntuado')
    if DF.Herramientas.Borde9 then DF.Herramientas.Borde9(caja, 'interior') end
    puntuado.filas = {}
    for i, tam in ipairs(TAMANOS) do
        local b = Fila(caja, 350, 56, 'puntuado')
        b:SetPoint('TOP', caja, 'TOP', 0, -10 - (i - 1) * 62)
        b.titulo:SetFontObject(GameFontHighlightHuge or GameFontHighlightLarge)
        b.titulo:SetPoint('TOPLEFT', b, 'TOPLEFT', 16, -10)
        b.titulo:SetText(tam .. 'c' .. tam)
        b.sub:SetPoint('BOTTOMLEFT', b, 'BOTTOMLEFT', 16, 10)
        b.lIndice = b:CreateFontString(nil, 'ARTWORK', 'GameFontNormalSmall')
        b.lIndice:SetPoint('TOP', b, 'TOPLEFT', 190, -10); b.lIndice:SetText('Índice')
        b.indice = b:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightLarge')
        b.indice:SetPoint('TOP', b.lIndice, 'BOTTOM', 0, -3)
        b.lPartidas = b:CreateFontString(nil, 'ARTWORK', 'GameFontNormalSmall')
        b.lPartidas:SetPoint('TOP', b, 'TOPLEFT', 285, -10); b.lPartidas:SetText('Ganadas - perdidas')
        b.partidas = b:CreateFontString(nil, 'ARTWORK', 'GameFontHighlight')
        b.partidas:SetPoint('TOP', b.lPartidas, 'BOTTOM', 0, -3)
        b:SetScript('OnClick', function(self)
            if self.equipo then
                if PlaySound then PlaySound('igMainMenuOptionCheckBoxOn') end
                Detalles(self.equipo)
            end
        end)
        b:SetScript('OnEnter', function(self)
            if not self.equipo then return end
            GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
            GameTooltip:SetText('Clic: ver los miembros del equipo', 1, 1, 1)
            GameTooltip:Show()
        end)
        b:SetScript('OnLeave', function() GameTooltip:Hide() end)
        puntuado.filas[i] = b
    end
    puntuado.semana = caja:CreateFontString(nil, 'ARTWORK', 'GameFontHighlight')
    puntuado.semana:SetPoint('TOPLEFT', caja, 'TOPLEFT', 16, -204)
    puntuado.semana:SetPoint('RIGHT', caja, 'RIGHT', -16, 0)
    puntuado.semana:SetJustifyH('LEFT')
    puntuado.temporada = caja:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
    puntuado.temporada:SetPoint('TOPLEFT', puntuado.semana, 'BOTTOMLEFT', 0, -8)
    puntuado.temporada:SetPoint('RIGHT', caja, 'RIGHT', -16, 0)
    puntuado.temporada:SetJustifyH('LEFT')
    Conectar(panel, { 'ARENA_TEAM_UPDATE', 'ARENA_TEAM_ROSTER_UPDATE', 'PLAYER_ENTERING_WORLD' }, function(self)
        if self:IsVisible() then puntuado.Actualizar() end
    end)
end

function puntuado.Actualizar()
    if not puntuado.filas then return end
    local porTamano = {}
    for i = 1, (MAX_ARENA_TEAMS or 3) do
        local nombre, tam = GetArenaTeam(i)
        if nombre and tam then porTamano[tam] = i end
    end
    local jugadas = 0
    for i, tam in ipairs(TAMANOS) do
        local b = puntuado.filas[i]
        local id = porTamano[tam]
        b.equipo = id
        if id then
            local nombre, _, indice, jugadasEquipo, ganadas, _, _, jugadasYo = GetArenaTeam(id)
            jugadas = math.max(jugadas, tonumber(jugadasYo) or 0)
            b.sub:SetText(nombre or '')
            b.sub:SetTextColor(0.8, 0.8, 0.8)
            b.indice:SetText(Miles(indice))
            b.partidas:SetText(Miles(ganadas) .. ' - ' .. Miles((jugadasEquipo or 0) - (ganadas or 0)))
            b.lPartidas:Show()
            Elegir(b, PVPTeamDetails and PVPTeamDetails:IsShown() and PVPTeamDetails.team == id)
        else
            b.sub:SetText('Sin equipo')
            b.sub:SetTextColor(0.5, 0.5, 0.5)
            b.indice:SetText('—')
            b.partidas:SetText('')
            b.lPartidas:Hide()
            Elegir(b, false)
        end
    end
    local temporada = GetCurrentArenaSeason and GetCurrentArenaSeason()
    if temporada == 0 then
        puntuado.semana:SetText('')
        puntuado.temporada:SetText('Fuera de temporada de arena.')
    else
        puntuado.semana:SetText('Puntos de arena: ' .. Miles(GetArenaCurrency and GetArenaCurrency() or 0))
        puntuado.temporada:SetText(temporada and ('Temporada ' .. temporada) or '')
    end
end

B.Registrar({
    clave = 'puntuado', pestana = 2, orden = 2,
    nombre = 'Puntuado', icono = ICONOS .. 'achievement_bg_killxenemies_generalsroom',
    izquierda = IZQUIERDA, derecha = FIN,
    Crear = puntuado.Crear,
    AlMostrar = function()
        for i = 1, (MAX_ARENA_TEAMS or 3) do GetArenaTeam(i) end
        puntuado.Actualizar()
    end,
    AlOcultar = function() if PVPTeamDetails then PVPTeamDetails:Hide() end end,
    Disponible = function()
        if UnitLevel('player') >= NIVEL then return true end
        return false, 'Disponible a partir del nivel ' .. NIVEL
    end,
})
