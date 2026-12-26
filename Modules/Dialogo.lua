-- Ventana para hablar con los NPC, con la piedra oscura de DialogUI (MIT; ver
-- Textures\Dialogo\LICENCIA.txt): la charla y las misiones (lista del NPC, detalle, progreso y
-- recompensa) en una sola ventana. Los marcos de Blizzard (GossipFrame y QuestFrame) no se tocan:
-- solo dejan de recibir sus eventos mientras esta ventana está activada. Si algo falla al pintar,
-- se les devuelven en el acto y la misión sigue en la ventana clásica.
-- Se puede quitar este archivo: vuelven las ventanas clásicas.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H, P = DF.Herramientas, DF.Paginas
if not P then return end

local Dialogo = {}
DF.Dialogo = Dialogo

local ANCHO, ALTO = 460, 500
local MARGEN = 38                      -- de la orilla de la piedra a lo escrito
local DENTRO = ANCHO - MARGEN * 2 - 18 -- ancho de lo escrito (a su derecha, la barra)
local ARRIBA, ABAJO = 92, 82           -- donde empieza y acaba la zona que se desplaza
local COLUMNA = math.floor((DENTRO - 6) / 2)
local RUTA = 'Interface\\AddOns\\RetailUI\\Textures\\Dialogo\\'
local ICONOS = RUTA .. 'Iconos\\'
local DEL_JUEGO = 'Interface\\GossipFrame\\'
local LIBRO = 'Interface\\QuestFrame\\UI-QuestLog-BookIcon'
local ROJO = { 1, 0.3, 0.25 }

-- Lo que escuchan los marcos de Blizzard, y a qué página nuestra corresponde
local CHARLA = { 'GOSSIP_SHOW', 'GOSSIP_CLOSED' }
local MISION = { 'QUEST_GREETING', 'QUEST_DETAIL', 'QUEST_PROGRESS', 'QUEST_COMPLETE', 'QUEST_FINISHED', 'QUEST_ITEM_UPDATE' }
local PAGINA = { GOSSIP_SHOW = 'charla', QUEST_GREETING = 'lista', QUEST_DETAIL = 'detalle',
    QUEST_PROGRESS = 'progreso', QUEST_COMPLETE = 'recompensa' }
-- Otras ventanas de NPC: al abrirse cierran esta, como hacía el juego
local OTRAS = { 'MERCHANT_SHOW', 'TRAINER_SHOW', 'TAXIMAP_OPENED', 'BANKFRAME_OPENED', 'GUILDBANKFRAME_OPENED',
    'AUCTION_HOUSE_SHOW', 'PET_STABLE_SHOW', 'MAIL_SHOW', 'OPEN_TABARD_FRAME', 'GUILD_REGISTRAR_SHOW',
    'PETITION_VENDOR_SHOW', 'BATTLEFIELDS_SHOW' }
-- Addons que ya cambian estas ventanas por otras: con ellos, esta no se activa
local AJENOS = { 'DialogUI', 'Immersion' }

local db, f
local pagina                 -- la que se ve; nil con la ventana cerrada
local eleccion = 0           -- recompensa elegida
local activa = false         -- los eventos son nuestros
local y                      -- por dónde va lo escrito

local function Iniciar()
    if db or not DF.db then return db end
    db = DF.db:RegisterNamespace('Dialogo', { profile = { activado = true, escala = 1 } }).profile
    return db
end
Dialogo.Ajustes = Iniciar

local function Sonido(s) if PlaySound then PlaySound(s) end end

-- Los textos del juego traen colores pensados para pergamino claro: los oscuros se aclaran
local function Aclarar(texto)
    return (tostring(texto or ''):gsub('|[cC]%x%x(%x%x)(%x%x)(%x%x)', function(r, g, b)
        r, g, b = tonumber(r, 16), tonumber(g, 16), tonumber(b, 16)
        if 0.3 * r + 0.59 * g + 0.11 * b >= 110 then return end
        if math.max(r, g, b) < 60 then return '|cffedddb8' end -- negro: el color de la letra
        local function Subir(c) return math.floor(c + (255 - c) * 0.55) end
        return ('|cff%02x%02x%02x'):format(Subir(r), Subir(g), Subir(b))
    end))
end
Dialogo.Aclarar = Aclarar

-----------------------------------
-- Iconos de las opciones

local POR_TIPO = { banker = 'Banco', battlemaster = 'Batalla', binder = 'Hogar', gossip = 'Charla', healer = 'Charla',
    petition = 'Peticion', tabard = 'Hermandad', taxi = 'Vuelo', trainer = 'Instructor', unlearn = 'Olvidar',
    vendor = 'Vendedor' }
-- Los guardias de las ciudades: todas sus opciones son «gossip», así que se miran por su texto
local POR_TEXTO = {
    { 'alquimia', 'Alquimia' }, { 'herrería', 'Herreria' }, { 'cocina', 'Cocina' }, { 'encantamiento', 'Encantamiento' },
    { 'ingeniería', 'Ingenieria' }, { 'pesca', 'Pesca' }, { 'herboristería', 'Herboristeria' },
    { 'inscripción', 'Inscripcion' }, { 'joyería', 'Joyeria' }, { 'peletería', 'Peleteria' }, { 'minería', 'Mineria' },
    { 'desuello', 'Desuello' }, { 'desollar', 'Desuello' }, { 'sastrería', 'Sastreria' }, { 'primeros auxilios', 'Auxilios' },
    { 'druida', 'Druida' }, { 'cazador', 'Cazador' }, { 'mago', 'Mago' }, { 'paladín', 'Paladin' },
    { 'sacerdote', 'Sacerdote' }, { 'pícaro', 'Picaro' }, { 'chamán', 'Chaman' }, { 'brujo', 'Brujo' },
    { 'guerrero', 'Guerrero' }, { 'instructor de clase', 'Clase' }, { 'instructor de profesi', 'Profesion' },
    { 'maestro de armas', 'Armas' }, { 'instructor de armas', 'Armas' }, { 'subastas', 'Subasta' }, { 'buzón', 'Buzon' },
    { 'establo', 'Establo' }, { 'tranvía', 'Tranvia' }, { 'mascota', 'Mascota' }, { 'banco', 'Banco' },
    { 'posada', 'Hogar' }, { 'tabernero', 'Hogar' }, { 'vuelo', 'Vuelo' }, { 'hermandad', 'Hermandad' },
    { 'campo de batalla', 'Batalla' }, { 'maestro de batalla', 'Batalla' },
}
local LARGO = 45 -- más largo ya no es el nombre de un sitio, sino una frase

local function IconoOpcion(tipo, texto)
    if tipo == 'gossip' and #texto <= LARGO then
        local t = texto:lower()
        for _, d in ipairs(POR_TEXTO) do
            if t:find(d[1], 1, true) then return ICONOS .. d[2] end
        end
    end
    if POR_TIPO[tipo] then return ICONOS .. POR_TIPO[tipo] end
    return DEL_JUEGO .. tostring(tipo) .. 'GossipIcon'
end
Dialogo.IconoOpcion = IconoOpcion

-- Misión que da el NPC: normal, diaria o repetible (las azules, del juego)
local function IconoNueva(diaria, repetible)
    if diaria then return DEL_JUEGO .. 'DailyQuestIcon' end
    if repetible then return DEL_JUEGO .. 'DailyActiveQuestIcon' end
    return ICONOS .. 'Disponible'
end

-----------------------------------
-- Piezas

local function Pieza(tipo, Crear)
    return f.zona.deposito:Tomar(tipo, Crear)
end

local function Poner(p, x, alto, hueco)
    p:ClearAllPoints()
    p:SetPoint('TOPLEFT', x, -y)
    y = y + alto + (hueco or 0)
end

local function Texto(texto, hueco, color)
    if not texto or texto == '' then return end
    local fs = Pieza('texto', function(padre)
        local t = P.Texto(padre, 'GameFontHighlight', 13)
        t:SetWidth(DENTRO)
        return t
    end)
    P.Tinta(fs, color or P.TINTA)
    fs:SetText(Aclarar(texto))
    Poner(fs, 0, fs:GetStringHeight() or 13, hueco or 12)
    return fs
end

local function Titulo(texto)
    local fs = Pieza('titulo', function(padre)
        local t = P.Texto(padre, 'GameFontNormalLarge', 17, P.ORO)
        t:SetWidth(DENTRO)
        return t
    end)
    fs:SetText(texto)
    Poner(fs, 0, fs:GetStringHeight() or 17, 6)
end

-- Una línea con su nombre y su valor: dinero, experiencia, honor...
local function Dato(nombre, valor, color)
    local d = Pieza('dato', function(padre)
        local m = CreateFrame('Frame', nil, padre)
        m:SetWidth(DENTRO); m:SetHeight(18)
        m.nombre = P.Texto(m, 'GameFontHighlight', 13)
        m.nombre:SetPoint('LEFT', 0, 0)
        m.valor = P.Texto(m, 'GameFontHighlight', 13)
        m.valor:SetPoint('LEFT', m.nombre, 'RIGHT', 8, 0)
        return m
    end)
    d.nombre:SetText(nombre)
    d.valor:SetText(valor)
    P.Tinta(d.valor, color or P.BLANCO)
    Poner(d, 0, 18, 2)
end

local function Dinero(n) return GetCoinTextureString and GetCoinTextureString(n) or P.Miles(n) end

-- Opción o misión que se puede pulsar. d: texto, icono, gris (icono apagado), placa, alPulsar
local function Opcion(d)
    local b = Pieza('opcion', function(padre)
        local o = CreateFrame('Button', nil, padre)
        o:SetWidth(DENTRO)
        o.placa = o:CreateTexture(nil, 'BACKGROUND')
        o.placa:SetTexture(RUTA .. 'Boton')
        o.placa:SetAllPoints()
        o.icono = o:CreateTexture(nil, 'ARTWORK')
        o.icono:SetWidth(20); o.icono:SetHeight(20)
        o.icono:SetPoint('LEFT', 8, 0)
        o.texto = P.Texto(o, 'GameFontHighlight', 13)
        o.texto:SetWidth(DENTRO - 46)
        o.texto:SetPoint('LEFT', 36, 0)
        o:SetHighlightTexture(RUTA .. 'Resalte', 'ADD')
        o:SetScript('OnClick', function(self) self.alPulsar() end)
        return o
    end)
    if d.placa then b.placa:Show() else b.placa:Hide() end
    b.icono:SetTexture(d.icono)
    if b.icono.SetDesaturated then b.icono:SetDesaturated(d.gris and true or false) end
    b.texto:SetText(Aclarar(d.texto))
    b.alPulsar = d.alPulsar
    local alto = math.max(d.placa and 32 or 28, (b.texto:GetStringHeight() or 13) + 12)
    b:SetHeight(alto)
    Poner(b, 0, alto, 4)
end

local function NombreMision(titulo, facil)
    return facil and TRIVIAL_QUEST_DISPLAY and TRIVIAL_QUEST_DISPLAY:format(titulo or '') or titulo
end

local function MarcarEleccion()
    for _, b in ipairs(f.zona.deposito.hechas.objeto or {}) do
        if b.tipo == 'choice' and b:GetID() == eleccion and pagina == 'recompensa' then b.elegida:Show() else b.elegida:Hide() end
    end
end

local function ObjetoAyuda(self)
    GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
    if self.tipo == 'spell' then
        GameTooltip:SetQuestRewardSpell()
    else
        GameTooltip:SetQuestItem(self.tipo, self:GetID())
        if GameTooltip_ShowCompareItem then GameTooltip_ShowCompareItem(GameTooltip) end
    end
    GameTooltip:Show()
end

local function ObjetoClic(self)
    if self.tipo == 'spell' then
        if IsModifiedClick('CHATLINK') and GetQuestSpellLink then ChatEdit_InsertLink(GetQuestSpellLink()) end
        return
    end
    -- Mayús enlaza en el chat y Ctrl abre el probador, sin cambiar la elección
    local enlace = GetQuestItemLink(self.tipo, self:GetID())
    if IsModifiedClick() and enlace and HandleModifiedItemClick(enlace) then return end
    if self.tipo == 'choice' and pagina == 'recompensa' then
        eleccion = self:GetID()
        Sonido('igMainMenuOptionCheckBoxOn')
        MarcarEleccion()
    end
end

local function NuevoObjeto(padre)
    local b = CreateFrame('Button', nil, padre)
    b:SetWidth(COLUMNA); b:SetHeight(46)
    b.placa = b:CreateTexture(nil, 'BACKGROUND')
    b.placa:SetTexture(RUTA .. 'Recompensa')
    b.placa:SetAllPoints()
    b.borde = b:CreateTexture(nil, 'BORDER')
    b.borde:SetWidth(36); b.borde:SetHeight(36)
    b.borde:SetPoint('LEFT', 7, 0)
    b.icono = P.Icono(b, 32)
    b.icono:SetPoint('CENTER', b.borde, 'CENTER')
    b.cuenta = b:CreateFontString(nil, 'OVERLAY', 'NumberFontNormal')
    b.cuenta:SetPoint('BOTTOMRIGHT', b.icono, 'BOTTOMRIGHT', -1, 1)
    b.nombre = P.Texto(b, 'GameFontHighlight', 12)
    b.nombre:SetPoint('LEFT', b.borde, 'RIGHT', 6, 0)
    b.nombre:SetWidth(COLUMNA - 58); b.nombre:SetHeight(38)
    b.elegida = b:CreateTexture(nil, 'OVERLAY')
    b.elegida:SetTexture(RUTA .. 'RecompensaElegida')
    b.elegida:SetPoint('TOPLEFT', -2, 2)
    b.elegida:SetPoint('BOTTOMRIGHT', 2, -2)
    b:SetHighlightTexture(RUTA .. 'Resalte', 'ADD')
    b:SetScript('OnEnter', ObjetoAyuda)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    b:SetScript('OnClick', ObjetoClic)
    return b
end

-- i: número en su lista; decide la columna. ultimo: cierra la fila
local function Objeto(tipo, i, ultimo, nombre, icono, cuantos, calidad, sirve)
    local b = Pieza('objeto', NuevoObjeto)
    b.tipo = tipo
    b:SetID(i)
    b.icono:SetTexture(icono)
    b.nombre:SetText(nombre or '')
    cuantos = cuantos or 0
    if cuantos > 1 then b.cuenta:SetText(cuantos); b.cuenta:Show() else b.cuenta:Hide() end
    local c = H.ColorCalidad(calidad)
    if c then
        b.borde:SetTexture(c.r, c.g, c.b, 1)
        b.nombre:SetTextColor(c.r, c.g, c.b)
    else
        b.borde:SetTexture(0, 0, 0, 1)
        P.Tinta(b.nombre, P.TINTA)
    end
    -- Lo que no puedes usar, en rojo
    if sirve then b.icono:SetVertexColor(1, 1, 1) else b.icono:SetVertexColor(0.9, 0.2, 0.2) end
    b.elegida:Hide()
    b:ClearAllPoints()
    b:SetPoint('TOPLEFT', (i - 1) % 2 * (COLUMNA + 6), -y)
    if i % 2 == 0 or ultimo then y = y + 50 end
end

local function Objetos(tipo, total)
    for i = 1, total do
        local nombre, icono, cuantos, calidad, sirve = GetQuestItemInfo(tipo, i)
        -- De los que piden, el juego no dice si se pueden usar
        Objeto(tipo, i, i == total, nombre, icono, cuantos, calidad, sirve or tipo == 'required')
    end
    if total > 0 then y = y + 6 end
end

-----------------------------------
-- Páginas

local PINTAR = {}

local function Botones(si, siAccion, no, noAccion)
    for b, d in pairs({ [f.si] = { si, siAccion }, [f.no] = { no, noAccion } }) do
        if d[1] then
            b.texto:SetText(d[1])
            b.alPulsar = d[2]
            Dialogo.Activar(b, true)
            b:Show()
        else
            b:Hide()
        end
    end
end

local function Rechazar()
    DeclineQuest()
    Sonido('igQuestCancel')
end

function PINTAR.charla()
    f.titulo:SetText(UnitName('npc') or '')
    Texto(GetGossipText(), 14)
    -- Estas funciones devuelven todo seguido: 5 valores por misión nueva, 4 por activa y 2 por
    -- opción, con huecos nil en medio
    local function Nuevas(...)
        for i = 1, select('#', ...), 5 do
            local titulo, _, facil, diaria, repetible = select(i, ...)
            local n = (i + 4) / 5
            Opcion({ texto = NombreMision(titulo, facil), icono = IconoNueva(diaria, repetible), gris = facil, placa = true,
                alPulsar = function() SelectGossipAvailableQuest(n) end })
        end
    end
    local function Activas(...)
        for i = 1, select('#', ...), 4 do
            local titulo, _, facil, lista = select(i, ...)
            local n = (i + 3) / 4
            Opcion({ texto = NombreMision(titulo, facil), icono = ICONOS .. 'Activa', gris = not lista, placa = true,
                alPulsar = function() SelectGossipActiveQuest(n) end })
        end
    end
    local function Opciones(...)
        for i = 1, select('#', ...), 2 do
            local texto, tipo = select(i, ...)
            local n = (i + 1) / 2
            Opcion({ texto = texto, icono = IconoOpcion(tipo, texto or ''), alPulsar = function() SelectGossipOption(n) end })
        end
    end
    -- Primero lo que ya se puede entregar o está a medias, como en Retail
    Activas(GetGossipActiveQuests())
    Nuevas(GetGossipAvailableQuests())
    if y > 0 then y = y + 4 end
    Opciones(GetGossipOptions())
    Botones(nil, nil, GOODBYE, function() f:Hide() end)
end

-- NPC con varias misiones y sin charla
function PINTAR.lista()
    f.titulo:SetText(UnitName('questnpc') or '')
    Texto(GetGreetingText(), 14)
    local activas, nuevas = GetNumActiveQuests() or 0, GetNumAvailableQuests() or 0
    if activas > 0 then
        Titulo(CURRENT_QUESTS)
        for i = 1, activas do
            local titulo, lista = GetActiveTitle(i)
            Opcion({ texto = NombreMision(titulo, IsActiveQuestTrivial(i)), icono = ICONOS .. 'Activa', gris = not lista, placa = true,
                alPulsar = function() SelectActiveQuest(i); Sonido('igQuestListSelect') end })
        end
        y = y + 8
    end
    if nuevas > 0 then
        Titulo(AVAILABLE_QUESTS)
        for i = 1, nuevas do
            local facil, diaria, repetible = GetAvailableQuestInfo(i)
            Opcion({ texto = NombreMision(GetAvailableTitle(i), facil), icono = IconoNueva(diaria, repetible), gris = facil, placa = true,
                alPulsar = function() SelectAvailableQuest(i); Sonido('igQuestListSelect') end })
        end
    end
    Botones(nil, nil, GOODBYE, function() f:Hide() end)
end

local function CabeceraMision()
    f.titulo:SetText(GetTitleText() or '')
    f.npc:SetText(UnitName('questnpc') or '')
end

local function Recompensas()
    local elegibles, fijas = GetNumQuestChoices() or 0, GetNumQuestRewards() or 0
    local hechizoIcono, hechizo, receta, aprende = GetRewardSpell()
    local dinero, xp = GetRewardMoney() or 0, GetRewardXP() or 0
    local honor, arena = GetRewardHonor() or 0, GetRewardArenaPoints() or 0
    local talentos, rango = GetRewardTalents() or 0, GetRewardTitle()
    local sueltas = fijas > 0 or dinero > 0 or xp > 0 or honor > 0 or arena > 0 or talentos > 0 or rango
    if elegibles == 0 and not hechizoIcono and not sueltas then return end
    Titulo(QUEST_REWARDS)
    if elegibles > 0 then
        Texto(pagina == 'recompensa' and REWARD_CHOOSE or REWARD_CHOICES, 6)
        Objetos('choice', elegibles)
    end
    if hechizoIcono then
        Texto(receta and REWARD_TRADESKILL_SPELL or aprende and REWARD_SPELL or REWARD_AURA, 6)
        Objeto('spell', 1, true, hechizo, hechizoIcono, 0, nil, true)
        y = y + 6
    end
    if not sueltas then return end
    Texto((elegibles > 0 or hechizoIcono) and REWARD_ITEMS or REWARD_ITEMS_ONLY, 6)
    if dinero > 0 then Dato('Dinero:', Dinero(dinero)) end
    if xp > 0 then Dato(EXPERIENCE_COLON, P.Miles(xp)) end
    if honor > 0 then Dato(HONOR_POINTS .. ':', P.Miles(honor)) end
    if arena > 0 then Dato(ARENA_POINTS .. ':', P.Miles(arena)) end
    if talentos > 0 then Dato(BONUS_TALENTS, P.Miles(talentos)) end
    if rango then Dato(REWARD_TITLE, rango, P.ORO) end
    y = y + 4
    Objetos('reward', fijas)
end

function PINTAR.detalle()
    CabeceraMision()
    Texto(GetQuestText())
    Titulo(QUEST_OBJECTIVES)
    Texto(GetObjectiveText())
    local grupo = GetSuggestedGroupNum() or 0
    if grupo > 0 then Texto(QUEST_SUGGESTED_GROUP_NUM:format(grupo), nil, P.SUAVE) end
    Recompensas()
    -- Las que se aceptan solas ya están en el registro: solo queda cerrar
    if QuestGetAutoAccept and QuestGetAutoAccept() then
        Botones(ACCEPT, function() f:Hide() end)
        return
    end
    Botones(ACCEPT, function()
        if QuestFlagsPVP and QuestFlagsPVP() then
            StaticPopup_Show('DF_MISION_JCJ')
        else
            AcceptQuest()
        end
    end, DECLINE, Rechazar)
end

function PINTAR.progreso()
    CabeceraMision()
    Texto(GetProgressText())
    local piden, dinero = GetNumQuestItems() or 0, GetQuestMoneyToGet() or 0
    if piden > 0 or dinero > 0 then
        Titulo(TURN_IN_ITEMS)
        if dinero > 0 then
            Dato(REQUIRED_MONEY, Dinero(dinero), dinero > GetMoney() and ROJO or nil)
            y = y + 4
        end
        Objetos('required', piden)
    end
    Botones(CONTINUE, function() CompleteQuest() end, CANCEL, Rechazar)
    if not IsQuestCompletable() then Dialogo.Activar(f.si, false) end
end

function PINTAR.recompensa()
    CabeceraMision()
    Texto(GetRewardText())
    local elegibles = GetNumQuestChoices() or 0
    if elegibles == 1 then eleccion = 1 end -- con una sola no hay nada que elegir
    if eleccion > elegibles then eleccion = 0 end
    Recompensas()
    MarcarEleccion()
    Botones(COMPLETE_QUEST, function()
        if eleccion == 0 and (GetNumQuestChoices() or 0) > 0 then
            QuestChooseRewardError()
            return
        end
        local dinero = GetQuestMoneyToGet() or 0
        if dinero > 0 then
            local aviso = StaticPopup_Show('DF_MISION_CARA')
            if aviso then MoneyFrame_Update(aviso:GetName() .. 'MoneyFrame', dinero) end
        else
            GetQuestReward(eleccion)
        end
    end, CANCEL, Rechazar)
end

local function Bloquear() Dialogo.Activar(f.si, false); Dialogo.Activar(f.no, false) end
local function Desbloquear() Dialogo.Activar(f.si, true); Dialogo.Activar(f.no, true) end

-- Los avisos del juego usan los botones de su ventana: aquí van los mismos con los nuestros
StaticPopupDialogs['DF_MISION_JCJ'] = {
    text = CONFIRM_ACCEPT_PVP_QUEST, button1 = ACCEPT, button2 = CANCEL,
    OnAccept = function() AcceptQuest() end,
    OnCancel = Rechazar, OnShow = Bloquear, OnHide = Desbloquear,
    timeout = 0, hideOnEscape = 1,
}
StaticPopupDialogs['DF_MISION_CARA'] = {
    text = CONFIRM_COMPLETE_EXPENSIVE_QUEST, button1 = COMPLETE_QUEST, button2 = CANCEL,
    OnAccept = function()
        GetQuestReward(eleccion)
        Sonido('igQuestListComplete')
    end,
    OnCancel = Rechazar, OnShow = Bloquear, OnHide = Desbloquear,
    timeout = 0, hideOnEscape = 1, hasMoneyFrame = 1,
}

-----------------------------------
-- La ventana

function Dialogo.Activar(b, si)
    if si then b:Enable() else b:Disable() end
    P.Tinta(b.texto, si and P.TINTA or P.SUAVE)
    b.placa:SetVertexColor(si and 1 or 0.5, si and 1 or 0.5, si and 1 or 0.5)
end

local function BotonAbajo(placa, lado, x)
    local b = CreateFrame('Button', nil, f)
    b:SetWidth(170); b:SetHeight(34)
    b:SetPoint(lado, f, lado, x, 36)
    b.placa = b:CreateTexture(nil, 'BACKGROUND')
    b.placa:SetTexture(RUTA .. placa)
    b.placa:SetAllPoints()
    b.texto = P.Texto(b, 'GameFontHighlight', 13, nil, 'CENTER')
    b.texto:SetPoint('CENTER', 0, 0)
    b:SetHighlightTexture(RUTA .. 'Resalte', 'ADD')
    b:SetScript('OnClick', function(self) self.alPulsar() end)
    return b
end

local function AlCerrar(self)
    local antes = pagina
    pagina = nil
    StaticPopup_Hide('DF_MISION_JCJ')
    StaticPopup_Hide('DF_MISION_CARA')
    GameTooltip:Hide()
    -- Oculta con toda la interfaz (Alt+Z): la charla se corta, así que no debe reaparecer vacía
    if self:IsShown() then self:Hide() end
    if not antes then return end
    if antes == 'charla' then CloseGossip() else CloseQuest() end
    Sonido('igQuestListClose')
end

local function Crear()
    if f then return f end
    f = CreateFrame('Frame', 'DFDialogo', UIParent)
    f:Hide()
    f:SetWidth(ANCHO); f:SetHeight(ALTO)
    f:SetScale(db.escala or 1)
    f:SetFrameStrata('HIGH')
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag('LeftButton')
    f:SetScript('OnDragStart', function(self) self:StartMoving() end)
    f:SetScript('OnDragStop', function(self) self:StopMovingOrSizing() end)
    f:SetPoint('TOPLEFT', UIParent, 'TOPLEFT', 16, -104)
    tinsert(UISpecialFrames, 'DFDialogo')

    -- La piedra entera, con su borde rasgado: es la propia ventana
    f.fondo = f:CreateTexture(nil, 'BACKGROUND')
    f.fondo:SetTexture(P.PIEDRA .. 'Pergamino')
    f.fondo:SetAllPoints()

    f.retrato = f:CreateTexture(nil, 'ARTWORK')
    f.retrato:SetWidth(50); f.retrato:SetHeight(50)
    f.retrato:SetPoint('TOPLEFT', 32, -30)
    f.aro = f:CreateTexture(nil, 'OVERLAY')
    f.aro:SetTexture(P.PIEDRA .. 'Aro')
    f.aro:SetWidth(105); f.aro:SetHeight(105)
    f.aro:SetPoint('CENTER', f.retrato, 'CENTER', 0, 0)
    f.titulo = P.Texto(f, 'GameFontNormalLarge', 18, P.ORO)
    f.titulo:SetWidth(ANCHO - 92 - 84); f.titulo:SetHeight(22)
    f.npc = P.Texto(f, 'GameFontHighlight', 12, P.SUAVE)
    f.npc:SetPoint('TOPLEFT', f.titulo, 'BOTTOMLEFT', 0, -1)
    P.Linea(f, 88, 76, ANCHO - 88 - MARGEN)

    f.zona = P.Zona(f, 'DFDialogoZona', ARRIBA, 0)
    f.zona:ClearAllPoints()
    f.zona:SetPoint('TOPLEFT', MARGEN, -ARRIBA)
    f.zona:SetPoint('BOTTOMRIGHT', -(MARGEN + 18), ABAJO)
    f.zona.dentro:SetWidth(DENTRO)
    H.FondoBarra(f.zona)

    f.si = BotonAbajo('BotonRojo', 'BOTTOMLEFT', MARGEN)
    f.no = BotonAbajo('Boton', 'BOTTOMRIGHT', -MARGEN)

    f.cerrar = CreateFrame('Button', nil, f, 'UIPanelCloseButton')
    f.cerrar:SetPoint('TOPRIGHT', -18, -14)
    f.cerrar:SetScript('OnClick', function() f:Hide() end)

    f:SetScript('OnShow', function() Sonido('igQuestListOpen') end)
    f:SetScript('OnHide', AlCerrar)
    return f
end
Dialogo.Ventana = function() return f end
Dialogo.Pagina = function() return pagina end
Dialogo.Eleccion = function() return eleccion end

local function Pintar()
    local unidad = pagina == 'charla' and 'npc' or 'questnpc'
    if UnitExists(unidad) then
        SetPortraitTexture(f.retrato, unidad)
    else
        f.retrato:SetTexture(LIBRO) -- la misión sale de un objeto
    end
    f.npc:SetText('')
    y = 0
    f.zona.deposito:Empezar()
    PINTAR[pagina]()
    f.zona.deposito:Terminar()
    f.zona:Alto(y)
    -- El título, a media altura del retrato si no lleva debajo el nombre del NPC
    local debajo = f.npc:GetText()
    f.titulo:ClearAllPoints()
    f.titulo:SetPoint('TOPLEFT', 94, (debajo and debajo ~= '') and -34 or -44)
end

-----------------------------------
-- Eventos

local function Clasicos(Hacer)
    for marco, lista in pairs({ [GossipFrame] = CHARLA, [QuestFrame] = MISION }) do
        for _, e in ipairs(lista) do marco[Hacer](marco, e) end
    end
end

local oido = CreateFrame('Frame')
Dialogo.Oido = oido

-- Toma los eventos de los marcos del juego, o se los devuelve
local function Tomar(si)
    if si == activa or not (GossipFrame and QuestFrame) then return end
    if si then
        -- Si se activa hablando con alguien, esa charla se cierra
        HideUIPanel(GossipFrame); HideUIPanel(QuestFrame)
        Clasicos('UnregisterEvent')
    else
        if f then f:Hide() end
        Clasicos('RegisterEvent')
    end
    activa = si
    local Hacer = si and 'RegisterEvent' or 'UnregisterEvent'
    for _, lista in ipairs({ CHARLA, MISION, OTRAS }) do
        for _, e in ipairs(lista) do oido[Hacer](oido, e) end
    end
end

-- Algo falló: vuelve la ventana del juego, y este mismo aviso lo atiende ella
local function Rendirse(error)
    Dialogo.fallo = error
    local evento
    for e, p in pairs(PAGINA) do if p == pagina then evento = e end end
    pagina = nil -- sin cerrar la charla ni la misión
    Tomar(false)
    H.Aviso('La ventana de diálogo falló y vuelve la del juego hasta que recargues la interfaz.')
    local marco = evento == 'GOSSIP_SHOW' and GossipFrame or QuestFrame
    local Atender = evento and marco:GetScript('OnEvent')
    if Atender then Atender(marco, evento) end
    if geterrorhandler then geterrorhandler()(error) end
end

local function Abrir(nueva)
    Crear()
    local antes = pagina
    pagina = nueva
    eleccion = 0
    -- De la charla a la misión, o al revés: se cierra la otra, como al cambiar de ventana en el
    -- juego. La página ya es la nueva, así que el aviso de cierre no cierra esta
    if antes == 'charla' and nueva ~= 'charla' then
        CloseGossip()
    elseif antes and antes ~= 'charla' and nueva == 'charla' then
        CloseQuest()
    end
    StaticPopup_Hide('DF_MISION_JCJ')
    StaticPopup_Hide('DF_MISION_CARA')
    f:Show()
    if f.zona.SetVerticalScroll then f.zona:SetVerticalScroll(0) end
    Pintar()
    if DF.Orden and DF.Orden.Ordenar then DF.Orden.Ordenar() end
end

-- Un NPC con una sola opción que no es de charla (vendedor, instructor...): directo a ella
local function Directo()
    if GetNumGossipAvailableQuests() ~= 0 or GetNumGossipActiveQuests() ~= 0 or GetNumGossipOptions() ~= 1 then return end
    if ForceGossip and ForceGossip() then return end
    local _, tipo = GetGossipOptions()
    if tipo == 'gossip' then return end
    SelectGossipOption(1)
    return true
end

oido:SetScript('OnEvent', function(_, evento)
    if evento == 'PLAYER_LOGIN' then
        if not Iniciar() then return end
        for _, n in ipairs(AJENOS) do
            if IsAddOnLoaded and IsAddOnLoaded(n) then Dialogo.ajeno = n; return end
        end
        Tomar(db.activado and true or false)
    elseif evento == 'GOSSIP_CLOSED' then
        if pagina == 'charla' then f:Hide() end
    elseif evento == 'QUEST_FINISHED' then
        if pagina and pagina ~= 'charla' then f:Hide() end
    elseif evento == 'QUEST_ITEM_UPDATE' then
        -- Llegaron datos de los objetos: se repinta sin perder la recompensa elegida
        if pagina == 'detalle' or pagina == 'progreso' or pagina == 'recompensa' then
            local bien, error = pcall(Pintar)
            if not bien then Rendirse(error) end
        end
    elseif PAGINA[evento] then
        if evento == 'GOSSIP_SHOW' and Directo() then return end
        local bien, error = pcall(Abrir, PAGINA[evento])
        if not bien then Rendirse(error) end
    elseif pagina then
        f:Hide()
    end
end)
oido:RegisterEvent('PLAYER_LOGIN')

function Dialogo.Cambiar(campo, valor)
    if not Iniciar() then return end
    db[campo] = valor
    if campo == 'escala' and f then f:SetScale(valor) end
    if campo == 'activado' and not Dialogo.ajeno and not Dialogo.fallo then Tomar(valor and true or false) end
end
