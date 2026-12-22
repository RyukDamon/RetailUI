-- Pestañas al costado del registro de misiones del mapa (como Retail):
--  * Misiones: el registro de siempre.
--  * Eventos: festividades activas, Conquista del Invierno y los próximos días
--    del calendario. Al pasar el ratón se ve la descripción; al pulsar, el mapa
--    va a la zona del evento.
--  * Leyenda del mapa: qué significa cada icono.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Mapa = DF.Mapa

local RUTA = 'Interface\\AddOns\\RetailUI\\Textures\\Mapa\\'
local FUENTE = 'Fonts\\FRIZQT__.TTF'
local FILA = 290
local MESES = { 'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio',
    'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre' }

Mapa.modo = 'misiones'

-----------------------------------
-- Datos de los eventos

-- Zona de cada festividad, por el nombre de su imagen en el calendario.
-- Los números son los mapas del juego (WorldMapArea), para SetMapByID.
local function Capital()
    if UnitFactionGroup and UnitFactionGroup('player') == 'Horde' then return 321, 'Orgrimmar' end
    return 301, 'Ventormenta'
end
local ZONAS = {
    { 'darkmoonfaireelwynn', function() return 30, 'Bosque de Elwynn' end },
    { 'darkmoonfairemulgore', function() return 9, 'Mulgore' end },
    { 'darkmoonfaireterokkar', function() return 478, 'Bosque de Terokkar' end },
    { 'brewfest', function()
        if UnitFactionGroup and UnitFactionGroup('player') == 'Horde' then return 4, 'Durotar' end
        return 27, 'Dun Morogh'
    end },
    { 'fishingextravaganza', function() return 37, 'Vega de Tuercespina' end },
    { 'piratesday', function() return 37, 'Vega de Tuercespina' end },
    { 'lunarfestival', function() return 241, 'Claro de la Luna' end },
    { 'wotlklaunch', function() return nil end },
}
local function ZonaDe(textura)
    local t = strlower(textura or '')
    if t == '' then return nil end
    for _, z in ipairs(ZONAS) do
        if t:find(z[1], 1, true) then return z[2]() end
    end
    return Capital() -- el resto de festividades se celebran en las capitales
end
Mapa.ZonaDe = ZonaDe

local ICONO_TIPO = { -- eventos de jugadores y hermandad, por tipo
    [1] = 'Interface\\LFGFrame\\LFGIcon-Raid',
    [2] = 'Interface\\LFGFrame\\LFGIcon-Dungeon',
    [3] = 'Interface\\Calendar\\UI-Calendar-Event-PVP',
    [4] = 'Interface\\Calendar\\MeetingIcon',
    [5] = 'Interface\\Calendar\\UI-Calendar-Event-Other',
}

local function Tiempo(segundos)
    local h = math.floor(segundos / 3600)
    local m = math.floor((segundos % 3600) / 60)
    if h > 0 then return string.format('%d h %d min', h, m) end
    return string.format('%d min', m)
end

-- Devuelve dos listas: activos (ahora) y calendario (próximos días, con
-- separadores de fecha). No cambia el mes que muestre el calendario del juego.
function Mapa.Eventos()
    local activos, calendario = {}, {}
    if GetWintergraspWaitTime then
        local espera = GetWintergraspWaitTime()
        activos[#activos + 1] = {
            titulo = 'Conquista del Invierno',
            sub = espera and ('Próxima batalla en ' .. Tiempo(espera)) or 'Batalla en curso',
            desc = 'Batalla JcJ por el control de Conquista del Invierno. El bando que la gane abre la Cámara de Archavon.',
            icono = 'Interface\\Icons\\INV_Jewelry_TrinketPVP_01', mapa = 501,
        }
    end
    if not (CalendarGetDate and CalendarGetMonth and CalendarGetNumDayEvents) then return activos, calendario end
    local _, mes, dia, anio = CalendarGetDate()
    if not mes then return activos, calendario end
    local mesVisto, anioVisto = CalendarGetMonth(0)
    mesVisto, anioVisto = mesVisto or mes, anioVisto or anio
    local vistos = {}
    for k = 0, 6 do
        local d = date('*t', time({ year = anio, month = mes, day = dia + k, hour = 12 }))
        local desfase = (d.year * 12 + d.month) - (anioVisto * 12 + mesVisto)
        local fecha = (k == 0 and 'Hoy') or (k == 1 and 'Mañana') or (d.day .. ' de ' .. MESES[d.month])
        local delDia = {}
        for i = 1, CalendarGetNumDayEvents(desfase, d.day) or 0 do
            local titulo, hora, minuto, tipoCal, secuencia, tipo, textura = CalendarGetDayEvent(desfase, d.day, i)
            if titulo then
                local e = { titulo = titulo, icono = ICONO_TIPO[tipo] or ICONO_TIPO[5] }
                if tipoCal == 'HOLIDAY' then
                    e.mapa, e.zona = ZonaDe(textura)
                    if textura and textura ~= '' then
                        -- Algunas festividades no traen imagen propia en el cliente
                        local sinImagen = strlower(textura):find('piratesday', 1, true) or strlower(textura):find('wotlklaunch', 1, true)
                        e.icono = sinImagen and 'Interface\\Calendar\\Holidays\\Calendar_DefaultHoliday'
                            or ('Interface\\Calendar\\Holidays\\' .. textura .. 'Start')
                        e.recorte = { 0, 0.7109375, 0, 0.7109375 }
                    end
                    if CalendarGetHolidayInfo then
                        local _, desc = CalendarGetHolidayInfo(desfase, d.day, i)
                        e.desc = desc
                    end
                end
                if k == 0 and tipoCal == 'HOLIDAY' and secuencia ~= 'INFO' and not vistos[titulo] then
                    vistos[titulo] = true
                    activos[#activos + 1] = {
                        titulo = titulo, icono = e.icono, recorte = e.recorte, desc = e.desc,
                        mapa = e.mapa, zona = e.zona,
                        sub = e.zona or (secuencia == 'END' and 'Termina hoy') or 'En curso',
                    }
                end
                if secuencia ~= 'ONGOING' and tipoCal ~= 'RAID_LOCKOUT' then
                    if tipoCal == 'HOLIDAY' and secuencia == 'START' then
                        e.titulo = titulo .. ' (comienza)'
                    elseif tipoCal == 'HOLIDAY' and secuencia == 'END' then
                        e.titulo = titulo .. ' (termina)'
                    end
                    local horaTexto = (hora and minuto) and string.format('%02d:%02d', hora, minuto) or ''
                    e.sub = e.zona and (horaTexto .. ' - ' .. e.zona) or horaTexto
                    delDia[#delDia + 1] = e
                end
            end
        end
        if #delDia > 0 then
            calendario[#calendario + 1] = { fecha = fecha }
            for _, e in ipairs(delDia) do calendario[#calendario + 1] = e end
        end
    end
    return activos, calendario
end

-----------------------------------
-- Leyenda

local function Leyenda()
    local R = Mapa.RECORTES or {}
    local I = Mapa.ICONOS or {}
    local PUNTOS, TIPOS = RUTA .. 'PuntosMision', RUTA .. 'TiposMision'
    return {
        { seccion = 'Misiones' },
        { 'En curso (número del mapa)', PUNTOS, R.numero, texto = '1' },
        { 'Lista para entregar', PUNTOS, R.numero, texto = '?' },
        { 'Zona de los objetivos', 'Interface\\WorldMap\\UI-QuestBlob-Inside' },
        { 'Diaria', TIPOS, I.diaria },
        { 'De grupo', TIPOS, I.grupo },
        { 'Mazmorra', TIPOS, I.mazmorra },
        { 'Heroica', TIPOS, I.heroica },
        { 'Banda', TIPOS, I.banda },
        { 'JcJ', TIPOS, I.jcj },
        { 'Fallida', TIPOS, I.fallida },
        { seccion = 'Personajes' },
        { 'Tú', 'Interface\\Minimap\\MinimapArrow' },
        { 'Grupo y banda', 'Interface\\WorldMap\\WorldMapPartyIcon' },
        { 'Tu cadáver', 'Interface\\Minimap\\POIIcons', { 0.56640625, 0.6328125, 0.00390625, 0.0703125 } },
    }
end

-- Más secciones de la leyenda, de otros módulos del mapa (MapaPuntos.lua)
Mapa.LEYENDA_EXTRA = Mapa.LEYENDA_EXTRA or {}

-- Lista con barra de desplazamiento dentro del panel (Eventos y Leyenda)
function Mapa.CrearDesplazable(padre, nombre)
    local f = CreateFrame('Frame', nil, padre)
    f:SetAllPoints()
    f:Hide()
    local desplazar = CreateFrame('ScrollFrame', nombre .. 'Desplazar', f, 'UIPanelScrollFrameTemplate')
    desplazar:SetPoint('TOPLEFT', 4, -4)
    desplazar:SetPoint('BOTTOMRIGHT', 0, 4)
    local hijo = CreateFrame('Frame', nombre .. 'Hijo', desplazar)
    hijo:SetWidth(FILA); hijo:SetHeight(10)
    desplazar:SetScrollChild(hijo)
    if DF.Herramientas and DF.Herramientas.FondoBarra then DF.Herramientas.FondoBarra(desplazar) end
    f.desplazar, f.hijo = desplazar, hijo
    function f:Alto(alto)
        hijo:SetHeight(math.max(alto, 10))
        if ScrollFrame_OnScrollRangeChanged then ScrollFrame_OnScrollRangeChanged(desplazar) end
    end
    return f
end

-----------------------------------
-- Construcción

local function Texto(padre, plantilla, tam)
    local t = padre:CreateFontString(nil, 'OVERLAY', plantilla)
    t:SetFont(FUENTE, tam)
    t:SetJustifyH('LEFT')
    return t
end
Mapa.Texto = Texto

local function Separador(padre)
    -- Franja de sección, como las pestañas de zona del registro
    local s = CreateFrame('Frame', nil, padre)
    s:SetWidth(FILA); s:SetHeight(22)
    local f = s:CreateTexture(nil, 'BACKGROUND')
    f:SetAllPoints()
    f:SetTexture(0, 0, 0, 0.45)
    local l = s:CreateTexture(nil, 'BORDER')
    l:SetPoint('BOTTOMLEFT'); l:SetPoint('BOTTOMRIGHT'); l:SetHeight(1)
    l:SetTexture(0.6, 0.5, 0.3, 0.6)
    s.texto = Texto(s, 'GameFontNormal', 12)
    s.texto:SetPoint('LEFT', 8, 0)
    s.texto:SetTextColor(0.75, 0.75, 0.75)
    return s
end

local function FilaFecha(padre)
    local s = CreateFrame('Frame', nil, padre)
    s:SetWidth(FILA); s:SetHeight(18)
    s.texto = s:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    s.texto:SetFont(FUENTE, 10)
    s.texto:SetPoint('CENTER')
    for _, lado in ipairs({ 'izq', 'der' }) do
        local l = s:CreateTexture(nil, 'BORDER')
        l:SetHeight(1)
        l:SetTexture(0.5, 0.5, 0.5, 0.5)
        if lado == 'izq' then
            l:SetPoint('LEFT', 30, 0); l:SetPoint('RIGHT', s.texto, 'LEFT', -6, 0)
        else
            l:SetPoint('LEFT', s.texto, 'RIGHT', 6, 0); l:SetPoint('RIGHT', -10, 0)
        end
    end
    return s
end

local function FilaEvento(padre)
    local b = CreateFrame('Button', nil, padre)
    b:SetWidth(FILA); b:SetHeight(34)
    local f = b:CreateTexture(nil, 'BACKGROUND')
    f:SetPoint('TOPLEFT', 2, -1); f:SetPoint('BOTTOMRIGHT', -2, 1)
    f:SetTexture(0.12, 0.1, 0.08, 0.85)
    local borde = b:CreateTexture(nil, 'BORDER')
    borde:SetPoint('BOTTOMLEFT', 2, 1); borde:SetPoint('BOTTOMRIGHT', -2, 1); borde:SetHeight(1)
    borde:SetTexture(0, 0, 0, 0.8)
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetWidth(24); b.icono:SetHeight(24)
    b.icono:SetPoint('LEFT', 8, 0)
    b.titulo = Texto(b, 'GameFontHighlightSmall', 11)
    b.titulo:SetPoint('TOPLEFT', b.icono, 'TOPRIGHT', 8, 1)
    b.titulo:SetPoint('RIGHT', -6, 0)
    b.titulo:SetHeight(13)
    b.sub = Texto(b, 'GameFontNormalSmall', 10)
    b.sub:SetPoint('TOPLEFT', b.titulo, 'BOTTOMLEFT', 0, -2)
    b.sub:SetPoint('RIGHT', -6, 0)
    b.sub:SetHeight(12)
    local luz = b:CreateTexture(nil, 'HIGHLIGHT')
    luz:SetPoint('TOPLEFT', 2, -1); luz:SetPoint('BOTTOMRIGHT', -2, 1)
    luz:SetTexture('Interface\\QuestFrame\\UI-QuestLogTitleHighlight')
    luz:SetBlendMode('ADD')
    luz:SetVertexColor(1, 0.82, 0, 0.35)
    b:SetScript('OnEnter', function(self)
        local e = self.e
        if not e then return end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(e.titulo, 1, 1, 1)
        if e.sub and e.sub ~= '' then GameTooltip:AddLine(e.sub, 1, 0.82, 0) end
        if e.desc and e.desc ~= '' then GameTooltip:AddLine(e.desc, 0.9, 0.9, 0.9, true) end
        if e.mapa then GameTooltip:AddLine('Clic: ver la zona en el mapa', 0.5, 0.8, 1) end
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    b:SetScript('OnClick', function(self)
        if self.e and self.e.mapa then Mapa.IrAMapa(self.e.mapa) end
    end)
    return b
end

local function CrearEventos(p)
    local f = Mapa.CrearDesplazable(p.area, 'RetailUIMapaEventos')
    local desplazar, hijo = f.desplazar, f.hijo
    f.sep, f.fechas, f.filas = {}, {}, {}
    f.vacio = f:CreateFontString(nil, 'OVERLAY', 'GameFontDisable')
    f.vacio:SetPoint('CENTER')

    function f:Refrescar()
        local activos, calendario = Mapa.Eventos()
        local y, ns, nf, ne = 0, 0, 0, 0
        local function Poner(w, alto)
            w:ClearAllPoints()
            w:SetPoint('TOPLEFT', hijo, 'TOPLEFT', 0, -y)
            w:Show()
            y = y + alto
        end
        local function Seccion(texto)
            ns = ns + 1
            local s = self.sep[ns] or Separador(hijo)
            self.sep[ns] = s
            s.texto:SetText(texto)
            Poner(s, 24)
        end
        local function Evento(e)
            ne = ne + 1
            local b = self.filas[ne] or FilaEvento(hijo)
            self.filas[ne] = b
            b.e = e
            b.icono:SetTexture(e.icono)
            if e.recorte then b.icono:SetTexCoord(unpack(e.recorte)) else b.icono:SetTexCoord(0, 1, 0, 1) end
            b.titulo:SetText(e.titulo)
            b.sub:SetText(e.sub or '')
            Poner(b, 34)
        end
        Seccion('Eventos activos')
        for _, e in ipairs(activos) do Evento(e) end
        Seccion('Calendario de eventos')
        if #calendario == 0 then
            nf = nf + 1
            local s = self.fechas[nf] or FilaFecha(hijo)
            self.fechas[nf] = s
            s.texto:SetText('Sin eventos en los próximos días')
            Poner(s, 22)
        end
        for _, e in ipairs(calendario) do
            if e.fecha then
                nf = nf + 1
                local s = self.fechas[nf] or FilaFecha(hijo)
                self.fechas[nf] = s
                s.texto:SetText(e.fecha)
                Poner(s, 20)
            else
                Evento(e)
            end
        end
        for i = ns + 1, #self.sep do self.sep[i]:Hide() end
        for i = nf + 1, #self.fechas do self.fechas[i]:Hide() end
        for i = ne + 1, #self.filas do self.filas[i]:Hide() end
        self:Alto(y)
    end
    return f
end

local function CrearLeyenda(p)
    local f = Mapa.CrearDesplazable(p.area, 'RetailUIMapaLeyenda')
    local hijo = f.hijo
    f.items = {}
    local lista = Leyenda()
    for _, it in ipairs(Mapa.LEYENDA_EXTRA) do lista[#lista + 1] = it end
    local y, columna = -6, 0
    for _, it in ipairs(lista) do
        if it.seccion then
            if columna == 1 then y = y - 26; columna = 0 end
            local t = Texto(hijo, 'GameFontNormal', 12)
            t:SetPoint('TOPLEFT', 6, y - 4)
            t:SetText(it.seccion)
            t:SetTextColor(1, 1, 1)
            y = y - 24
        else
            local x = 8 + columna * 142
            local icono = hijo:CreateTexture(nil, 'ARTWORK')
            icono:SetWidth(20); icono:SetHeight(20)
            icono:SetPoint('TOPLEFT', x, y)
            icono:SetTexture(it[2])
            if it[3] then icono:SetTexCoord(unpack(it[3])) end
            if it.texto then
                local n = hijo:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
                n:SetPoint('CENTER', icono, 'CENTER', 0, 1)
                n:SetText(it.texto)
                if it.texto == '?' then n:SetTextColor(1, 0.82, 0) end
            end
            local t = Texto(hijo, 'GameFontNormalSmall', 11)
            t:SetPoint('LEFT', icono, 'RIGHT', 6, 0)
            t:SetWidth(112)
            t:SetText(it[1])
            f.items[#f.items + 1] = { icono = icono, texto = t }
            columna = 1 - columna
            if columna == 0 then y = y - 26 end
        end
    end
    if columna == 1 then y = y - 26 end
    f:Alto(-y + 6)
    return f
end

-- Botones de pestaña, con el arte de las pestañas del libro de hechizos.
-- Cada pestaña que no es el registro de misiones ocupa el panel con su propio
-- marco: { modo, nombre, icono, Crear = function(panel) return marco end }.
-- El marco puede tener :Refrescar() y :Titulo() (texto de la cabecera).
local PESTANAS = {
    { 'misiones', 'Misiones', 'Interface\\GossipFrame\\AvailableQuestIcon' },
    { 'eventos', 'Eventos', 'Interface\\Icons\\INV_Misc_Note_02',
        Crear = function(p) return CrearEventos(p) end },
    { 'leyenda', 'Leyenda del mapa', 'Interface\\Icons\\INV_Misc_Map_01',
        Crear = function(p) return CrearLeyenda(p) end },
}
-- Otros módulos agregan pestañas antes de que se cree el mapa
function Mapa.RegistrarPestana(datos)
    table.insert(PESTANAS, datos.posicion or #PESTANAS + 1, datos)
end

local function CrearBoton(contenedor, datos, anterior)
    local b = CreateFrame('CheckButton', 'RetailUIMapaPestana' .. datos[1], contenedor)
    b:SetWidth(32); b:SetHeight(32)
    if anterior then
        b:SetPoint('TOPLEFT', anterior, 'BOTTOMLEFT', 0, -17)
    else
        b:SetPoint('TOPLEFT', contenedor, 'TOPLEFT', 0, 0)
    end
    local fondo = b:CreateTexture(nil, 'BACKGROUND')
    fondo:SetTexture('Interface\\SpellBook\\SpellBook-SkillLineTab')
    fondo:SetWidth(64); fondo:SetHeight(64)
    fondo:SetPoint('TOPLEFT', -3, 11)
    b:SetNormalTexture(datos[3])
    b:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
    b:SetCheckedTexture('Interface\\Buttons\\CheckButtonHilight', 'ADD')
    b.modo, b.nombre = datos[1], datos[2]
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(self.nombre, 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    b:SetScript('OnClick', function(self) Mapa.CambiarModo(self.modo) end)
    return b
end

-- En el mapa del mundo: misiones, eventos y leyenda. En una mazmorra o banda: misiones,
-- leyenda y jefes. Las que quedan se juntan, sin huecos
function Mapa.AcomodarPestanas()
    local c = Mapa.pestanas
    if not c then return end
    local enMazmorra = Mapa.JefesDe and Mapa.MapaActual and Mapa.JefesDe(Mapa.MapaActual()) and true or false
    local ocultas = { eventos = enMazmorra, jefes = not enMazmorra }
    local anterior
    for _, b in ipairs(c.botones) do
        if ocultas[b.modo] then
            b:Hide()
        else
            b:ClearAllPoints()
            if anterior then b:SetPoint('TOPLEFT', anterior, 'BOTTOMLEFT', 0, -17)
            else b:SetPoint('TOPLEFT', c, 'TOPLEFT', 0, 0) end
            b:Show()
            anterior = b
        end
    end
    if ocultas[Mapa.modo] then Mapa.CambiarModo('misiones') end
end

function Mapa.CrearPestanas(ventana, p)
    local c = CreateFrame('Frame', 'RetailUIMapaPestanas', WorldMapFrame)
    c:SetWidth(32); c:SetHeight(32 * #PESTANAS + 17 * (#PESTANAS - 1))
    c:SetPoint('TOPLEFT', ventana, 'TOPRIGHT', -1, -72)
    c:SetFrameLevel(ventana:GetFrameLevel() + 12)
    c.botones = {}
    local anterior
    for _, d in ipairs(PESTANAS) do
        local b = CrearBoton(c, d, anterior)
        b:SetFrameLevel(c:GetFrameLevel() + 1)
        c.botones[#c.botones + 1] = b
        anterior = b
    end
    c:Hide()

    p.marcos = {}
    for _, d in ipairs(PESTANAS) do
        if d.Crear then
            local m = d.Crear(p)
            m:Hide()
            p.marcos[d[1]] = { marco = m, nombre = d[2] }
        end
    end
    p.eventos = p.marcos.eventos.marco
    p.leyenda = p.marcos.leyenda.marco
    p.cabecera = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    p.cabecera:SetFont(FUENTE, 13)
    p.cabecera:SetPoint('TOP', 0, -8)
    p.cabecera:SetTextColor(1, 1, 1)
    p.cabecera:Hide()

    -- Las pestañas siguen al panel
    p:HookScript('OnShow', function() c:Show() end)
    p:HookScript('OnHide', function() c:Hide() end)
    if p:IsShown() then c:Show() end

    -- En las otras pestañas se esconde todo lo del registro
    local original = p.Refrescar
    function p:Refrescar()
        local modo = Mapa.modo
        for _, b in ipairs(c.botones) do b:SetChecked(b.modo == modo) end
        local actual = self.marcos[modo]
        for clave, m in pairs(self.marcos) do
            if clave ~= modo then m.marco:Hide() end
        end
        if actual then
            self.pendiente = nil
            for _, w in ipairs({ self.desplazar, self.det, self.vacio, self.titulo, self.buscar,
                self.engranaje, self.volver }) do
                if w then w:Hide() end
            end
            local m = actual.marco
            self.cabecera:SetText(m.Titulo and m:Titulo() or actual.nombre)
            self.cabecera:Show()
            m:Show()
            if m.Refrescar then m:Refrescar() end
            return
        end
        self.cabecera:Hide()
        return original(self)
    end

    -- El calendario llega del servidor: se pide al abrir Eventos
    local avisos = CreateFrame('Frame')
    avisos:RegisterEvent('CALENDAR_UPDATE_EVENT_LIST')
    avisos:RegisterEvent('PLAYER_ENTERING_WORLD')
    avisos:SetScript('OnEvent', function(_, evento)
        if evento == 'PLAYER_ENTERING_WORLD' then
            avisos:UnregisterEvent('PLAYER_ENTERING_WORLD')
            Mapa.PrepararCalendario()
            return
        end
        if Mapa.modo == 'eventos' and p:IsVisible() then p.eventos:Refrescar() end
    end)

    Mapa.pestanas = c
    local cambios = CreateFrame('Frame', 'RetailUIMapaPestanasAvisos')
    cambios:RegisterEvent('WORLD_MAP_UPDATE')
    cambios:SetScript('OnEvent', function() if WorldMapFrame:IsShown() then Mapa.AcomodarPestanas() end end)
    if Mapa.AlCambiarMapa then Mapa.AlCambiarMapa(Mapa.AcomodarPestanas) end
    p:HookScript('OnShow', Mapa.AcomodarPestanas)
    return c
end

-- El cliente no carga los días del calendario hasta que se fija un mes
-- (lo hace la ventana del calendario al abrirse). Se fija el mes actual
-- y se piden los datos al servidor; llegan con CALENDAR_UPDATE_EVENT_LIST.
function Mapa.PrepararCalendario()
    if not (CalendarGetDate and OpenCalendar) then return end
    local cal = CalendarFrame
    if CalendarSetAbsMonth and not (cal and cal:IsShown()) then
        local _, mes, _, anio = CalendarGetDate()
        if mes then CalendarSetAbsMonth(mes, anio) end
    end
    OpenCalendar()
end

function Mapa.CambiarModo(modo)
    Mapa.modo = modo
    if modo == 'eventos' then Mapa.PrepararCalendario() end
    if Mapa.panel then Mapa.panel:Refrescar() end
end
