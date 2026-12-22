-- Botón del minimapa de Retail UI. Abre una ventana con:
--  * accesos a lo que se abre con comandos (botín, medidor, modo edición, escala, opciones), en el menú del botón;
--  * las bandas y mazmorras guardadas (con su ID) de todos los personajes de la cuenta,
--    como el addon SavedInstances.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Centro = {}
DF.Centro = Centro

local PREDETERMINADO = {
    profile = { boton = true, angulo = 200, ancho = 440, alto = 380, posicion = nil },
    global = { personajes = {} },
}
local db, global

local Aviso = DF.Herramientas.Aviso

-----------------------------------
-- Bandas guardadas

local function Clave() return (GetRealmName() or '?') .. ' - ' .. (UnitName('player') or '?') end

-- En Corona de Hielo y Sagrario Rubí el heroico se cambia dentro y la banda guardada
-- puede seguir figurando como normal: se anota al combatir en heroico
local function AnotarHeroico(yo)
    if not GetInstanceInfo then return end
    local nombre, tipo, dificultad, _, jugadores, dinamica, esDinamica = GetInstanceInfo()
    if tipo ~= 'raid' or not esDinamica then return end
    if dinamica ~= 1 and (dificultad or 1) < 3 then return end
    yo.heroicas = yo.heroicas or {}
    yo.heroicas[nombre .. ':' .. (jugadores or '?')] = time()
end

local SEMANA = 7 * 86400

-- ¿Este bloqueo del personaje p es heroico?
local function Heroico(p, b)
    if not b.banda then return (b.dificultad or 1) > 1 end
    if (b.dificultad or 1) > 2 then return true end
    -- Lo anotado solo vale para la semana de ese bloqueo
    local visto = p and p.heroicas and p.heroicas[b.nombre .. ':' .. (b.jugadores or '?')]
    return visto ~= nil and visto > b.expira - SEMANA
end

-- Lee los bloqueos del personaje que está jugando
function Centro.Leer()
    if not global then return end
    local yo = global.personajes[Clave()] or {}
    global.personajes[Clave()] = yo
    yo.nombre = UnitName('player')
    yo.reino = GetRealmName()
    yo.clase = select(2, UnitClass('player'))
    yo.nivel = UnitLevel('player')
    yo.leido = time()
    yo.bloqueos = {}
    for i = 1, (GetNumSavedInstances and GetNumSavedInstances() or 0) do
        local nombre, id, resta, dificultad, bloqueado, extendido, _, esBanda, jugadores, nombreDificultad = GetSavedInstanceInfo(i)
        if nombre and (bloqueado or extendido) then
            yo.bloqueos[#yo.bloqueos + 1] = {
                nombre = nombre, id = id, expira = time() + (resta or 0), dificultad = dificultad,
                extendido = extendido and true or nil, banda = esBanda and true or nil,
                jugadores = jugadores, texto = nombreDificultad,
            }
        end
    end
    table.sort(yo.bloqueos, function(a, b)
        if (a.banda or false) ~= (b.banda or false) then return a.banda == true end
        return a.nombre < b.nombre
    end)
    if Centro.ventana and Centro.ventana:IsShown() then Centro.ventana:Refrescar() end
end

local function Tiempo(s)
    if s <= 0 then return 'vencido' end
    local d, h, m = math.floor(s / 86400), math.floor(s % 86400 / 3600), math.floor(s % 3600 / 60)
    if d > 0 then return d .. 'd ' .. h .. 'h' end
    if h > 0 then return h .. 'h ' .. m .. 'm' end
    return m .. 'm'
end

local function Dificultad(p, b)
    return (b.jugadores or '?') .. (Heroico(p, b) and ' Heroico' or ' Normal')
end

local function Color(nombre, clase)
    local c = RAID_CLASS_COLORS[clase or '']
    if not c then return nombre end
    return string.format('|cff%02x%02x%02x%s|r', c.r * 255, c.g * 255, c.b * 255, nombre)
end

-- Líneas para mostrar. Cabecera de personaje: { nombre, resumen, true }
-- Banda guardada: { nombre, tiempo, false, dificultad, id }
function Centro.Lineas()
    local lineas, ahora = {}, time()
    local lista = {}
    for clave, p in pairs(global and global.personajes or {}) do lista[#lista + 1] = { clave, p } end
    -- El personaje actual primero; luego por reino y nombre
    local actual = Clave()
    table.sort(lista, function(a, b)
        if (a[1] == actual) ~= (b[1] == actual) then return a[1] == actual end
        return a[1] < b[1]
    end)
    for _, x in ipairs(lista) do
        local p = x[2]
        local vigentes = {}
        for _, b in ipairs(p.bloqueos or {}) do
            if b.expira > ahora then vigentes[#vigentes + 1] = b end
        end
        lineas[#lineas + 1] = { Color(p.nombre or '?', p.clase) .. ' |cff999999' .. (p.nivel or '') .. ' - ' .. (p.reino or '') .. '|r',
            #vigentes > 0 and ('|cffffd100' .. #vigentes .. ' guardada' .. (#vigentes > 1 and 's' or '') .. '|r') or '|cff777777libre|r', true }
        for _, b in ipairs(vigentes) do
            local izq = '   ' .. (b.banda and '|cffff8040' or '|cff80c0ff') .. b.nombre .. '|r'
            if b.extendido then izq = izq .. ' |cff40ff40(extendida)|r' end
            lineas[#lineas + 1] = { izq, '|cff999999' .. Tiempo(b.expira - ahora) .. '|r', false,
                (Heroico(p, b) and '|cffff6060' or '|cffbbbbbb') .. Dificultad(p, b) .. '|r', '|cffffffff' .. (b.id or '?') .. '|r' }
        end
    end
    return lineas
end

-----------------------------------
-- Accesos

local ACCESOS = {
    { 'Historial de botín', '/loot', function() if DF.Botin and DF.Botin.Abrir then DF.Botin.Abrir(true) end end },
    { 'Medidor de combate (Recount)', '/recount', function()
        if DF.RecountPiel then DF.RecountPiel.Alternar() elseif SlashCmdList.DFMEDIDOR then SlashCmdList.DFMEDIDOR('') end
    end },
    { 'Modo edición', '/editar', function() if SlashCmdList.DFUIEDITAR then SlashCmdList.DFUIEDITAR('') end end },
    { 'Tamaño de la interfaz', '/escala', function() if SlashCmdList.DFESCALA then SlashCmdList.DFESCALA('') end end },
    { 'Opciones de Retail UI', '/df', function() if DF.SlashCommand then DF:SlashCommand('') end end },
    { 'Historial de batallas', '/medidor historial', function() if DF.Medidor and DF.Medidor.Historial then DF.Medidor.Historial(true) end end },
}
Centro.ACCESOS = ACCESOS

-----------------------------------
-- Ventana

local ALTO_LINEA = 16
local ANCHO_MINIMO = 440
-- Columnas, medidas desde el borde derecho de la fila (el tiempo va pegado a ese borde)
local COL_DIFICULTAD, COL_ID, COL_NOMBRE = -184, -108, -192

local function CrearVentana()
    local H = DF.Herramientas
    local v = CreateFrame('Frame', 'DFCentro', UIParent)
    v:SetWidth(math.max(db.ancho or ANCHO_MINIMO, ANCHO_MINIMO))
    v:SetHeight(db.alto or 380)
    v:SetFrameStrata('HIGH')
    v:SetToplevel(true)
    v:SetClampedToScreen(true)
    v:EnableMouse(true)
    v:EnableMouseWheel(true)
    v:SetMovable(true)
    v:RegisterForDrag('LeftButton')
    DF.Herramientas.Material(v)
    v:SetScript('OnDragStart', v.StartMoving)
    v:SetScript('OnDragStop', function(self)
        self:StopMovingOrSizing()
        local punto, _, relativo, x, y = self:GetPoint(1)
        db.posicion = { punto, relativo, x, y }
    end)
    tinsert(UISpecialFrames, 'DFCentro')

    v.titulo = v:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    v.titulo:SetPoint('TOP', 0, -10)
    v.titulo:SetText('|cff1784d1Retail UI|r by Ryuk')
    local cerrar = CreateFrame('Button', nil, v, 'UIPanelCloseButton')
    cerrar:SetPoint('TOPRIGHT', 0, 0)
    local pie = v:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    pie:SetPoint('BOTTOMLEFT', 14, 8)
    pie:SetText('YouTube: @Dryuk   ·   GitHub: RyukDamon')

    -- Los accesos están en el menú del botón del minimapa (clic izquierdo); aquí solo las bandas
    v.accesos = {}
    local function Acomodar() end
    v.Acomodar = Acomodar

    -- Bandas guardadas
    v.seccion = v:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    v.seccion:SetPoint('TOPLEFT', 14, -36)
    v.seccion:SetText('Bandas y mazmorras guardadas')
    v.linea = v:CreateTexture(nil, 'ARTWORK')
    v.linea:SetTexture(1, 0.82, 0, 0.3)
    v.linea:SetHeight(1)
    v.linea:SetPoint('TOPLEFT', 12, -52)
    v.linea:SetPoint('TOPRIGHT', -12, -52)
    local actualizar = H.Boton(v, 'Interface\\Buttons\\UI-RotationRight-Button-Up', 'Volver a leer las bandas de este personaje', function()
        if RequestRaidInfo then RequestRaidInfo() end
        Centro.Leer()
    end)
    actualizar:SetPoint('TOPRIGHT', -14, -33)

    -- Títulos de las columnas, en el mismo sitio que las de cada fila
    local titulos = CreateFrame('Frame', nil, v)
    titulos:SetHeight(ALTO_LINEA)
    titulos:SetPoint('TOPLEFT', 14, -55)
    titulos:SetPoint('RIGHT', v, 'RIGHT', -34, 0)
    local function Titulo(texto, punto, relativo, x)
        local t = titulos:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
        t:SetPoint(punto, titulos, relativo, x, 0)
        t:SetText(texto)
        return t
    end
    v.titulos = {
        Titulo('Banda o mazmorra', 'LEFT', 'LEFT', 0), Titulo('Dificultad', 'LEFT', 'RIGHT', COL_DIFICULTAD),
        Titulo('ID', 'LEFT', 'RIGHT', COL_ID), Titulo('Falta', 'RIGHT', 'RIGHT', 0),
    }

    v.desplazar = CreateFrame('ScrollFrame', 'DFCentroDesplazar', v, 'FauxScrollFrameTemplate')
    v.desplazar:SetPoint('TOPLEFT', 12, -72)
    v.desplazar:SetPoint('BOTTOMRIGHT', -32, 22)
    H.FondoBarra(v.desplazar)
    v.desplazar:SetScript('OnVerticalScroll', function(self, x)
        FauxScrollFrame_OnVerticalScroll(self, x, ALTO_LINEA, function() v:Refrescar() end)
    end)
    v:SetScript('OnMouseWheel', function(_, d)
        local barra = _G['DFCentroDesplazarScrollBar']
        if barra then barra:SetValue(barra:GetValue() - d * ALTO_LINEA * 3) end
    end)
    v.filas = {}
    for i = 1, 60 do
        local f = CreateFrame('Frame', nil, v)
        f:SetHeight(ALTO_LINEA)
        f:SetPoint('TOPLEFT', 14, -74 - (i - 1) * ALTO_LINEA)
        f:SetPoint('RIGHT', v, 'RIGHT', -34, 0)
        f.izq = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
        f.izq:SetPoint('LEFT')
        f.izq:SetJustifyH('LEFT')
        f.izq:SetHeight(ALTO_LINEA)
        f.dif = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
        f.dif:SetPoint('LEFT', f, 'RIGHT', COL_DIFICULTAD, 0)
        f.id = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
        f.id:SetPoint('LEFT', f, 'RIGHT', COL_ID, 0)
        f.der = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
        f.der:SetPoint('RIGHT')
        f.fondo = f:CreateTexture(nil, 'BACKGROUND')
        f.fondo:SetAllPoints()
        f.fondo:SetTexture(1, 1, 1, 0.06)
        v.filas[i] = f
    end

    function v:Refrescar()
        Acomodar()
        local lineas = Centro.Lineas()
        local alto = self:GetHeight()
        if type(alto) ~= 'number' then alto = db.alto or 380 end
        local visibles = math.max(1, math.min(#self.filas, math.floor((alto - 96) / ALTO_LINEA)))
        FauxScrollFrame_Update(self.desplazar, #lineas, visibles, ALTO_LINEA)
        local desde = FauxScrollFrame_GetOffset(self.desplazar)
        for i, f in ipairs(self.filas) do
            local l = i <= visibles and lineas[desde + i]
            if l then
                f.izq:SetText(l[1])
                f.der:SetText(l[2] or '')
                f.dif:SetText(l[4] or '')
                f.id:SetText(l[5] or '')
                -- La cabecera del personaje no usa columnas: el nombre llega más lejos
                f.izq:SetPoint('RIGHT', f, 'RIGHT', l[3] and -110 or COL_NOMBRE, 0)
                if l[3] then f.fondo:Show() else f.fondo:Hide() end
                f:Show()
            else
                f:Hide()
            end
        end
    end

    H.Agarre(v, ANCHO_MINIMO, 220, function(self) self:Refrescar() end, function(self)
        db.ancho, db.alto = math.floor(self:GetWidth() + 0.5), math.floor(self:GetHeight() + 0.5)
    end)
    v:ClearAllPoints()
    local p = db.posicion
    if p then v:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else v:SetPoint('TOPRIGHT', UIParent, 'TOPRIGHT', -230, -120) end
    v:SetScript('OnShow', function(self)
        PlaySound('igCharacterInfoOpen')
        if RequestRaidInfo then RequestRaidInfo() end
        self:Refrescar()
    end)
    v:SetScript('OnHide', function() PlaySound('igCharacterInfoClose') end)
    v:Hide()
    Centro.ventana = v
    return v
end

function Centro.Alternar()
    if not db then return end
    local v = Centro.ventana or CrearVentana()
    if v:IsShown() then v:Hide() else v:Show() end
end

-----------------------------------
-- Botón del minimapa (al estilo de los botones redondos del juego)

local boton

local function Ubicar()
    if not boton then return end
    local a = math.rad(db.angulo or 200)
    -- Radio: el borde del minimapa, medido en la escala del botón
    local escala = (Minimap:GetEffectiveScale() or 1) / (boton:GetEffectiveScale() or 1)
    local ancho = Minimap:GetWidth()
    if type(ancho) ~= 'number' or ancho <= 0 then ancho = 140 end
    local r = ancho * escala / 2 + 6
    boton:ClearAllPoints()
    boton:SetPoint('CENTER', Minimap, 'CENTER', math.cos(a) * r, math.sin(a) * r)
end

local function CrearBoton()
    boton = CreateFrame('Button', 'DFCentroBoton', Minimap)
    boton:SetWidth(31)
    boton:SetHeight(31)
    boton:SetFrameStrata('MEDIUM')
    boton:SetFrameLevel(8)
    -- El minimapa de este addon está escalado: el botón conserva su tamaño normal
    local s = Minimap:GetScale()
    if type(s) == 'number' and s > 0 then boton:SetScale(1 / s) end
    boton:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    boton:RegisterForDrag('LeftButton')
    boton:SetHighlightTexture('Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight')
    local fondo = boton:CreateTexture(nil, 'BACKGROUND')
    fondo:SetWidth(20)
    fondo:SetHeight(20)
    fondo:SetPoint('TOPLEFT', 7, -5)
    fondo:SetTexture('Interface\\Minimap\\UI-Minimap-Background')
    local icono = boton:CreateTexture(nil, 'ARTWORK')
    icono:SetWidth(20)
    icono:SetHeight(20)
    icono:SetPoint('TOPLEFT', 7, -5)
    icono:SetTexture('Interface\\Icons\\Achievement_Boss_LichKing')
    icono:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local borde = boton:CreateTexture(nil, 'OVERLAY')
    borde:SetWidth(53)
    borde:SetHeight(53)
    borde:SetPoint('TOPLEFT')
    borde:SetTexture('Interface\\Minimap\\MiniMap-TrackingBorder')

    boton:SetScript('OnClick', function(self, b)
        -- Clic izquierdo: menú rápido; clic derecho: la ventana de bandas y accesos
        if b == 'LeftButton' then
            local opciones = { { text = 'Retail UI', isTitle = true, notCheckable = true } }
            opciones[#opciones + 1] = { text = 'Bandas guardadas', notCheckable = true, func = Centro.Alternar }
            for _, a in ipairs(ACCESOS) do
                opciones[#opciones + 1] = { text = a[1], notCheckable = true, func = a[3] }
            end
            opciones[#opciones + 1] = { text = 'Cerrar', notCheckable = true, func = function() end }
            Centro.menu = Centro.menu or CreateFrame('Frame', 'DFCentroMenu', UIParent, 'UIDropDownMenuTemplate')
            EasyMenu(opciones, Centro.menu, self, 0, 0, 'MENU')
        else
            Centro.Alternar()
        end
    end)
    boton:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_LEFT')
        GameTooltip:SetText('|cff1784d1Retail UI|r', 1, 1, 1)
        -- Resumen del personaje actual
        local yo = global.personajes[Clave()]
        local n = 0
        for _, b in ipairs(yo and yo.bloqueos or {}) do
            if b.expira > time() then
                n = n + 1
                GameTooltip:AddDoubleLine(b.nombre .. ' |cffbbbbbb' .. Dificultad(yo, b) .. '|r', 'ID ' .. (b.id or '?'), 1, 0.82, 0, 1, 1, 1)
            end
        end
        if n == 0 then GameTooltip:AddLine('Sin bandas guardadas', 0.6, 0.6, 0.6) end
        GameTooltip:AddLine(' ')
        GameTooltip:AddLine('Clic: menú rápido', 0.7, 0.7, 0.7)
        GameTooltip:AddLine('Clic derecho: bandas de todos tus personajes', 0.7, 0.7, 0.7)
        GameTooltip:AddLine('Arrastrar: mover alrededor del minimapa', 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    boton:SetScript('OnLeave', function() GameTooltip:Hide() end)
    -- Arrastrarlo lo mueve alrededor del borde del minimapa
    boton:SetScript('OnDragStart', function(self)
        self:SetScript('OnUpdate', function()
            local x, y = GetCursorPosition()
            local s = Minimap:GetEffectiveScale()
            local cx, cy = Minimap:GetCenter()
            db.angulo = math.deg(math.atan2(y / s - cy, x / s - cx))
            Ubicar()
        end)
    end)
    boton:SetScript('OnDragStop', function(self) self:SetScript('OnUpdate', nil) end)
    Ubicar()
end

function Centro.MostrarBoton(si)
    if not db then return end
    db.boton = si
    if si then
        if not boton then CrearBoton() end
        boton:Show()
    elseif boton then
        boton:Hide()
    end
end

-----------------------------------
-- Arranque

local function Iniciar()
    if db or not DF.db then return db end
    local espacio = DF.db:RegisterNamespace('Centro', PREDETERMINADO)
    db, global = espacio.profile, espacio.global
    return db
end

function Centro.Ajustes() return Iniciar() end

-----------------------------------
-- /rui texturas: anota las texturas de las ventanas del juego (las que cambia el
-- parche del cliente) para poder copiar su aspecto en las nuestras

local VENTANAS = { 'FriendsFrame', 'CharacterFrame', 'PaperDollFrame', 'PetPaperDollFrame', 'ReputationFrame',
    'TokenFrame', 'SkillFrame', 'PVPParentFrame', 'PVPFrame', 'LFDParentFrame', 'LFDQueueFrame', 'HelpFrame',
    'SpellBookFrame', 'QuestLogFrame', 'GossipFrame', 'MerchantFrame', 'MailFrame', 'WorldMapFrame',
    'FriendsFrameAddFriendButton', 'CharacterFrameTab1', 'FriendsFrameCloseButton', 'CharacterFramePortrait' }
local PLANTILLAS = { 'ButtonFrameTemplate', 'PortraitFrameTemplate', 'BasicFrameTemplate', 'InsetFrameTemplate',
    'InsetFrameTemplate2', 'InsetFrameTemplate3', 'TranslucentFrameTemplate', 'UIPanelDialogTemplate',
    'MagicButtonTemplate', 'UIPanelButtonTemplate', 'UIPanelButtonTemplate2', 'CharacterFrameTabButtonTemplate' }

local function Num(x) return x and math.floor(x * 1000 + 0.5) / 1000 end

local function Puntos(r)
    local lista = {}
    for i = 1, (r.GetNumPoints and r:GetNumPoints() or 0) do
        local p, rel, rp, x, y = r:GetPoint(i)
        lista[#lista + 1] = table.concat({ p or '', rel and rel.GetName and rel:GetName() or '?', rp or '', Num(x) or 0, Num(y) or 0 }, ' ')
    end
    return table.concat(lista, ' | ')
end

local function Textura(t)
    local d = { tex = t:GetTexture(), capa = t.GetDrawLayer and t:GetDrawLayer() or nil,
        nombre = t:GetName(), tam = (Num(t:GetWidth()) or 0) .. 'x' .. (Num(t:GetHeight()) or 0), puntos = Puntos(t) }
    if t.GetTexCoord then
        local c = { t:GetTexCoord() }
        for i = 1, #c do c[i] = Num(c[i]) end
        d.coords = table.concat(c, ',')
    end
    if t.GetVertexColor then
        local r, g, b, a = t:GetVertexColor()
        d.color = table.concat({ Num(r), Num(g), Num(b), Num(a) or 1 }, ',')
    end
    if t.IsShown then d.visible = t:IsShown() and 1 or 0 end
    return d
end

local function Marco(f, hondo)
    local d = { nombre = f:GetName(), tipo = f:GetObjectType(), tam = (Num(f:GetWidth()) or 0) .. 'x' .. (Num(f:GetHeight()) or 0),
        puntos = Puntos(f), texturas = {}, hijos = {} }
    if f.GetBackdrop and f:GetBackdrop() then
        local b = f:GetBackdrop()
        d.fondo = (b.bgFile or '') .. ' / ' .. (b.edgeFile or '') .. ' / ' .. tostring(b.edgeSize)
    end
    for _, r in ipairs({ f:GetRegions() }) do
        if r.GetObjectType and r:GetObjectType() == 'Texture' then d.texturas[#d.texturas + 1] = Textura(r)
        elseif r.GetObjectType and r:GetObjectType() == 'FontString' then
            d.texturas[#d.texturas + 1] = { texto = r:GetText(), fuente = r.GetFontObject and r:GetFontObject() and r:GetFontObject():GetName(), puntos = Puntos(r) }
        end
    end
    if f.GetNormalTexture then
        for _, n in ipairs({ 'GetNormalTexture', 'GetPushedTexture', 'GetHighlightTexture', 'GetDisabledTexture' }) do
            local t = f[n] and f[n](f)
            if t then d[n] = Textura(t) end
        end
    end
    if hondo > 0 then
        for _, h in ipairs({ f:GetChildren() }) do d.hijos[#d.hijos + 1] = Marco(h, hondo - 1) end
    end
    return d
end

function Centro.Escanear()
    local salida = { fecha = date('%Y-%m-%d %H:%M'), ventanas = {}, plantillas = {} }
    for _, n in ipairs(VENTANAS) do
        local f = _G[n]
        if f and f.GetRegions then
            local ok, d = pcall(Marco, f, 2)
            salida.ventanas[n] = ok and d or ('error: ' .. tostring(d))
        else
            salida.ventanas[n] = 'no existe'
        end
    end
    for _, p in ipairs(PLANTILLAS) do
        local ok, f = pcall(CreateFrame, 'Frame', nil, UIParent, p)
        if ok and f then
            local ok2, d = pcall(Marco, f, 1)
            salida.plantillas[p] = ok2 and d or 'existe'
            f:Hide()
        else
            salida.plantillas[p] = 'no existe'
        end
    end
    global.escaneo = salida
    Aviso('texturas anotadas. Escribe /reload para que se guarden en el archivo.')
end

SLASH_DFCENTRO1 = '/rui'
SLASH_DFCENTRO2 = '/bandas'
SlashCmdList['DFCENTRO'] = function(texto)
    if not Iniciar() then return end
    if texto and texto:lower():match('^%s*texturas') then return Centro.Escanear() end
    Centro.Alternar()
end

local eventos = CreateFrame('Frame')
eventos:RegisterEvent('PLAYER_LOGIN')
eventos:RegisterEvent('UPDATE_INSTANCE_INFO')
eventos:RegisterEvent('PLAYER_LEVEL_UP')
eventos:RegisterEvent('PLAYER_REGEN_DISABLED')
eventos:SetScript('OnEvent', function(_, evento)
    if not Iniciar() then return end
    if evento == 'PLAYER_LOGIN' then
        Centro.Leer()
        if RequestRaidInfo then RequestRaidInfo() end
        if db.boton then Centro.MostrarBoton(true) end
    elseif evento == 'PLAYER_REGEN_DISABLED' then
        local yo = global.personajes[Clave()]
        if yo then AnotarHeroico(yo) end
        if Centro.ventana and Centro.ventana:IsShown() then Centro.ventana:Refrescar() end
    else
        Centro.Leer()
    end
end)
