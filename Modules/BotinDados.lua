-- Ronda de dados del botín: cuando el líder anuncia un objeto sale una ventana con
-- él arriba, las tiradas debajo y un dado para tirar. Para quien reparte, además,
-- los botones Main / Dual / Codicia en cada fila del historial, que lo anuncian.
-- Sin este archivo el historial sigue funcionando igual.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Botin = DF.Botin

local Dados = {}
DF.BotinDados = Dados

local FILA, VISIBLES, ESPERA = 20, 10, 90
local ventana
local botones = {} -- fila del historial -> sus tres botones

-----------------------------------
-- Anunciar (quien reparte)

-- ¿Puedo anunciar? Maestro despojador, líder o ayudante de banda, o líder de grupo
function Dados.PuedeAnunciar()
    if GetNumRaidMembers() > 0 then
        for i = 1, GetNumRaidMembers() do
            local nombre, rango, _, _, _, _, _, _, _, _, maestro = GetRaidRosterInfo(i)
            if nombre == UnitName('player') then return (rango or 0) > 0 or maestro and true or false, rango end
        end
        return false
    end
    if GetNumPartyMembers() > 0 then
        return (IsPartyLeader and IsPartyLeader()) and true or false
    end
    return false
end

function Dados.Anunciar(e, tipo)
    local puedo, rango = Dados.PuedeAnunciar()
    if not puedo then return end
    local canal = 'PARTY'
    if GetNumRaidMembers() > 0 then canal = (rango or 0) > 0 and 'RAID_WARNING' or 'RAID' end
    -- Para que la tirada vaya en la fila que se eligió, no en otra copia
    Botin.elegida = { entrada = e, hora = GetTime() }
    SendChatMessage(string.upper(tipo) .. ' ' .. e.enlace .. ' - tiren dados', canal)
end

local TIPOS = { { 'Main', 40 }, { 'Dual', 40 }, { 'Codicia', 54 } }

-- Los botones de una fila del historial
function Dados.Fila(f, e)
    local ver = e and (e.maestro or e.modo == 'dados') and Dados.PuedeAnunciar()
    if not botones[f] then
        if not ver then return end
        botones[f] = {}
        local x = -2
        for i = #TIPOS, 1, -1 do
            local tipo, ancho = TIPOS[i][1], TIPOS[i][2]
            local b = CreateFrame('Button', nil, f, 'UIPanelButtonTemplate')
            b:SetWidth(ancho)
            b:SetHeight(16)
            b:SetPoint('BOTTOMRIGHT', x, 1)
            b:SetText(tipo)
            local letra = b.GetFontString and b:GetFontString()
            if letra and GameFontNormalSmall then letra:SetFontObject(GameFontNormalSmall) end
            b:SetScript('OnClick', function()
                if f.fila and f.fila.entrada then Dados.Anunciar(f.fila.entrada, tipo) end
            end)
            botones[f][#botones[f] + 1] = b
            x = x - ancho - 1
        end
    end
    for _, b in ipairs(botones[f]) do
        if ver then b:Show() else b:Hide() end
    end
end

-----------------------------------
-- La ventana

local function YaTire(e)
    return not e.nuevaRonda and e.tiradas[UnitName('player')] ~= nil
end

local function Guardar(v)
    local db = Botin.Ajustes()
    local punto, _, relativo, x, y = v:GetPoint()
    if db then db.posicionDados = { punto, relativo, x, y } end
end

local function Crear()
    local v = Botin.Marco('DFBotinDados', UIParent, 250, 82 + VISIBLES * FILA + 36)
    local db = Botin.Ajustes()
    local p = db and db.posicionDados
    if p and p[1] then v:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else v:SetPoint('CENTER', 260, 80) end
    v:SetFrameStrata('DIALOG')
    v:SetMovable(true)
    v:SetClampedToScreen(true)
    v:RegisterForDrag('LeftButton')
    v:SetScript('OnDragStart', v.StartMoving)
    v:SetScript('OnDragStop', function(self) self:StopMovingOrSizing(); Guardar(self) end)
    tinsert(UISpecialFrames, 'DFBotinDados')
    v.titulo:SetText('Dados')
    v.cerrar:SetScript('OnClick', function() v:Hide() end)

    -- Cabecera: el objeto y qué se pide
    v.objeto = CreateFrame('Button', nil, v)
    v.objeto:SetPoint('TOPLEFT', 10, -32)
    v.objeto:SetPoint('RIGHT', v, 'RIGHT', -10, 0)
    v.objeto:SetHeight(34)
    v.icono = v.objeto:CreateTexture(nil, 'ARTWORK')
    v.icono:SetWidth(34)
    v.icono:SetHeight(34)
    v.icono:SetPoint('LEFT', 0, 0)
    v.nombre = v.objeto:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    v.nombre:SetPoint('TOPLEFT', v.icono, 'TOPRIGHT', 6, -1)
    v.nombre:SetPoint('RIGHT', 0, 0)
    v.nombre:SetJustifyH('LEFT')
    v.nombre:SetHeight(20)
    v.pide = v.objeto:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    v.pide:SetPoint('BOTTOMLEFT', v.icono, 'BOTTOMRIGHT', 6, 1)
    v.pide:SetPoint('RIGHT', 0, 0)
    v.pide:SetJustifyH('LEFT')
    v.objeto:SetScript('OnEnter', function(self)
        local e = v.entrada
        if not e then return end
        GameTooltip:SetOwner(self, 'ANCHOR_LEFT')
        GameTooltip:SetHyperlink(e.enlace:match('|H(item:[^|]+)|h') or e.enlace)
        GameTooltip:Show()
    end)
    v.objeto:SetScript('OnLeave', function() GameTooltip:Hide() end)

    v.filas = {}
    for i = 1, VISIBLES do
        local f = CreateFrame('Frame', nil, v)
        f:SetHeight(FILA)
        f:SetPoint('TOPLEFT', 12, -74 - (i - 1) * FILA)
        f:SetPoint('RIGHT', v, 'RIGHT', -12, 0)
        f.nombre = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
        f.nombre:SetPoint('LEFT', 0, 0)
        f.numero = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
        f.numero:SetPoint('RIGHT', 0, 0)
        v.filas[i] = f
    end
    v.vacio = v:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    v.vacio:SetTextColor(0.8, 0.8, 0.8)
    v.vacio:SetPoint('TOP', 0, -96)

    v.dado = CreateFrame('Button', nil, v, 'UIPanelButtonTemplate')
    v.dado:SetWidth(130)
    v.dado:SetHeight(24)
    v.dado:SetPoint('BOTTOM', 0, 10)
    v.dado:SetText('|TInterface\\Buttons\\UI-GroupLoot-Dice-Up:18|t Tirar dados')
    v.dado:SetScript('OnClick', function() RandomRoll(1, 100) end)

    -- Se cierra sola si nadie tira durante un rato
    v:SetScript('OnUpdate', function(self, dt)
        self.quieta = MouseIsOver(self) and 0 or (self.quieta or 0) + dt
        if self.quieta > ESPERA then self:Hide() end
    end)
    v:Hide()
    return v
end

function Dados.Refrescar()
    local v = ventana
    local e = v and v.entrada
    if not e then return end
    v.icono:SetTexture(GetItemIcon and GetItemIcon(e.enlace) or select(10, GetItemInfo(e.enlace)))
    v.nombre:SetText(e.enlace)
    v.pide:SetText(v.aviso or '')
    -- En una ronda nueva, hasta la primera tirada no se ven las anteriores
    local lista = e.nuevaRonda and {} or Botin.Jugadores(e)
    table.sort(lista, function(a, b) return (a.t.v or -1) > (b.t.v or -1) end)
    if #lista ~= v.cuantos then v.cuantos, v.quieta = #lista, 0 end
    for i, f in ipairs(v.filas) do
        local x = lista[i]
        if x then
            local texto = Botin.Color(x.nombre, x.t.c)
            if x.nombre == e.ganador then texto = texto .. ' |cff20ff20(va ganando)|r' end
            f.nombre:SetText(texto)
            f.numero:SetText(x.t.v and tostring(x.t.v) or '')
            f:Show()
        else
            f:Hide()
        end
    end
    v.vacio:SetText(#lista == 0 and 'Nadie tiró todavía' or '')
    if YaTire(e) then v.dado:Disable() else v.dado:Enable() end
end

-- aviso: lo que dijo el líder sin el enlace ("MAIN - tiren dados")
function Dados.Mostrar(e, aviso)
    ventana = ventana or Crear()
    ventana.entrada, ventana.aviso, ventana.quieta, ventana.cuantos = e, aviso, 0, nil
    ventana:Show()
    Dados.Refrescar()
end
