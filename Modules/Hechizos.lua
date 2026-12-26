-- Libro de hechizos al estilo del juego actual: un libro abierto de dos páginas con los
-- hechizos agrupados por rama, en tres columnas, con su icono y su nombre.
--  * Pestañas arriba: la clase (sus ramas), General y Mascota (si tiene hechizos).
--  * «Ocultar pasivas»: quita las pasivas, que no se pueden poner en las barras.
--  * Buscador: filtra por nombre en todas las ramas de la clase y en General.
--  * Botón de contraer: una sola página en vez de dos.
--  * Clic lanza el hechizo; arrastrar lo pone en una barra.
-- Los botones son seguros (los del juego no dejan lanzar hechizos de otra forma), así que
-- en combate no se puede cambiar de página ni filtrar: se aplica al salir del combate.
-- Abrir y cerrar sí funciona en combate con la tecla del libro y con la X.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Hechizos = {}
DF.Hechizos = Hechizos

local H = DF.Herramientas
local Aviso = H.Aviso

local PREDETERMINADO = {
    profile = { activado = true, escala = 0.9, contraido = false, ocultarPasivas = false, posicion = nil },
}
local db

local RUTA = 'Interface\\AddOns\\RetailUI\\Textures\\Libro\\'
-- Hojas, separador y aro de piedra oscura (de DialogUI-WotLK, licencia MIT; ver LICENCIA.txt)
local PIEDRA = 'Interface\\AddOns\\RetailUI\\Textures\\LibroPiedra\\'

-- Tamaño grande, como el libro de Retail (sus hojas son cuadradas). La ventana de
-- talentos toma esta misma medida cuando está la ventana de poderes.
local ANCHO_PAG, ALTO_PAG = 560, 560  -- cada hoja del libro
local MARGEN = 40                      -- interior de la hoja (el dibujo del borde)
local LOMO = 8                         -- separación entre las dos hojas
local ARRIBA, ABAJO, LADO = 62, 12, 12 -- franjas de la ventana alrededor del libro
local COLS, FILA, CABECERA = 3, 50, 44 -- filas altas: el marco del icono sobresale abajo
local ANCHO_COL = math.floor((ANCHO_PAG - 2 * MARGEN) / COLS)
local ALTO_UTIL = ALTO_PAG - 2 * MARGEN - 34 -- deja sitio para «Página 1/2» y las flechas

-- Letra clara sobre la piedra oscura
local TINTA = { 0.93, 0.87, 0.72 }
local TINTA_SUAVE = { 0.68, 0.64, 0.56 }

local ventana, alternar
local pestana = 'clase' -- 'clase', 'general' o 'mascota'
local pagina = 1
local filtro = ''
local pendiente      -- hay que redibujar al salir del combate
local tecladoPuesto  -- teclas que ya llevan al libro (para no repetir)

local function Combate() return InCombatLockdown and InCombatLockdown() end

-----------------------------------
-- Datos: los hechizos del libro

local function TipoLibro() return pestana == 'mascota' and (BOOKTYPE_PET or 'pet') or (BOOKTYPE_SPELL or 'spell') end

local function NumMascota()
    local n = HasPetSpells and HasPetSpells()
    return tonumber(n) or 0
end

-- Hechizos entre dos índices del libro. De los que tienen rangos queda solo el más alto
-- (el último): al lanzarlo por su nombre el juego usa ese.
local function Lista(desde, hasta, libro)
    local r = {}
    for i = desde, hasta do
        local nombre, rango = GetSpellName(i, libro)
        if nombre and (i == hasta or GetSpellName(i + 1, libro) ~= nombre) then
            r[#r + 1] = {
                indice = i, libro = libro, nombre = nombre, rango = rango,
                icono = GetSpellTexture(i, libro),
                pasiva = IsPassiveSpell(i, libro) and true or false,
            }
        end
    end
    return r
end

-- Secciones de la pestaña actual (una por rama), ya filtradas
local function Secciones()
    local s = {}
    if pestana == 'mascota' then
        s[1] = { titulo = UnitName('pet') or 'Mascota', hechizos = Lista(1, NumMascota(), TipoLibro()) }
    else
        local tabs = GetNumSpellTabs and GetNumSpellTabs() or 0
        local desde, hasta = 2, tabs
        if filtro ~= '' then desde = 1          -- buscando: en todo el libro
        elseif pestana == 'general' then hasta = 1; desde = 1 end
        for t = desde, hasta do
            local nombre, _, offset, num = GetSpellTabInfo(t)
            if nombre and num and num > 0 then
                s[#s + 1] = { titulo = nombre, hechizos = Lista(offset + 1, offset + num, TipoLibro()) }
            end
        end
    end
    local r = {}
    for _, sec in ipairs(s) do
        local f = {}
        for _, e in ipairs(sec.hechizos) do
            if not (db.ocultarPasivas and e.pasiva)
                and (filtro == '' or e.nombre:lower():find(filtro, 1, true)) then
                f[#f + 1] = e
            end
        end
        if #f > 0 then r[#r + 1] = { titulo = sec.titulo, hechizos = f } end
    end
    return r
end
Hechizos.Secciones = Secciones

-- Reparte las secciones en hojas. Cada hoja es una lista de piezas:
-- { titulo, y } o { hechizo, x, y }. Si una rama no cabe, sigue en la hoja siguiente
-- con su título repetido.
local function Paginar(secciones)
    local hojas, actual, y = {}, nil, 0
    local function Nueva() actual = {}; hojas[#hojas + 1] = actual; y = 0 end
    for _, sec in ipairs(secciones) do
        if not actual or (y > 0 and y + CABECERA + FILA > ALTO_UTIL) then Nueva() end
        actual[#actual + 1] = { titulo = sec.titulo, y = y }
        y = y + CABECERA
        local filas = math.ceil(#sec.hechizos / COLS)
        for f = 1, filas do
            if y + FILA > ALTO_UTIL then
                Nueva()
                actual[#actual + 1] = { titulo = sec.titulo, y = y }
                y = y + CABECERA
            end
            for c = 1, COLS do
                local e = sec.hechizos[(f - 1) * COLS + c]
                if e then actual[#actual + 1] = { hechizo = e, x = (c - 1) * ANCHO_COL, y = y } end
            end
            y = y + FILA
        end
        y = y + 12 -- aire entre ramas
    end
    return hojas
end
Hechizos.Paginar = Paginar

-- Contraído: todas las ventanas a la vez (Contraida.lua); sin ese módulo, solo el libro
local function Contraido()
    if DF.Contraida then return DF.Contraida.Activa() end
    return db.contraido
end
local function PorVista() return Contraido() and 1 or 2 end

-- Medida del libro abierto con las dos hojas (la usa también la ventana de talentos)
function Hechizos.MedidaGrande()
    return 2 * LADO + 2 * ANCHO_PAG + LOMO, ARRIBA + ALTO_PAG + ABAJO
end
-- La del libro contraído, con una sola hoja (Contraida.lua)
function Hechizos.MedidaCorta()
    return 2 * LADO + ANCHO_PAG, ARRIBA + ALTO_PAG + ABAJO
end

-----------------------------------
-- Piezas de las hojas

local botones, titulos = {}, {}

local function Tinta(fs, c)
    fs:SetTextColor(c[1], c[2], c[3])
    -- Sombra negra fina: sobre la piedra se lee mejor
    if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
    if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 0.9) end
end

local function Ayuda(self)
    if not self.e then return end
    GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
    GameTooltip:SetSpell(self.e.indice, self.e.libro)
    GameTooltip:Show()
end

local function CrearBoton(i)
    local b = CreateFrame('Button', 'DFLibroHechizo' .. i, ventana, 'SecureActionButtonTemplate')
    b:SetWidth(ANCHO_COL - 4)
    b:SetHeight(FILA - 6)
    b:SetFrameLevel(ventana.capa:GetFrameLevel())
    b:RegisterForClicks('LeftButtonUp')
    b:RegisterForDrag('LeftButton')
    -- Placa suave detrás de cada hechizo, como en Retail (más clara al pasar el ratón)
    b.placa = b:CreateTexture(nil, 'BACKGROUND')
    b.placa:SetTexture(RUTA .. 'PlacaHechizo')
    b.placa:SetPoint('TOPLEFT', -6, 6)
    b.placa:SetPoint('BOTTOMRIGHT', 10, -10)
    b.placa:SetAlpha(0.25)
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetWidth(32)
    b.icono:SetHeight(32)
    b.icono:SetPoint('LEFT', 6, 0)
    b.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    -- Marco ornamentado de Retail (sobresale a la izquierda y abajo, como en el juego);
    -- las pasivas llevan icono redondo con un aro
    b.marco = b:CreateTexture(nil, 'OVERLAY')
    b.brillo = b:CreateTexture(nil, 'HIGHLIGHT')
    b.brillo:SetTexture(RUTA .. 'MarcoIconoBrillo')
    b.brillo:SetBlendMode('ADD')
    b.brillo:SetAlpha(0.35)
    b.cd = CreateFrame('Cooldown', nil, b, 'CooldownFrameTemplate')
    b.cd:SetAllPoints(b.icono)
    b.nombre = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    local fuente = b.nombre:GetFont()
    if fuente then b.nombre:SetFont(fuente, 13) end
    b.nombre:SetWidth(ANCHO_COL - 46)
    b.nombre:SetJustifyH('LEFT')
    Tinta(b.nombre, TINTA)
    b.sub = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    b.sub:SetPoint('TOPLEFT', b.nombre, 'BOTTOMLEFT', 0, -1)
    b.sub:SetText('Pasiva')
    Tinta(b.sub, TINTA_SUAVE)
    b:SetScript('OnEnter', function(self) self.placa:SetAlpha(0.8); Ayuda(self) end)
    b:SetScript('OnLeave', function(self) self.placa:SetAlpha(0.25); GameTooltip:Hide() end)
    b:SetScript('OnDragStart', function(self)
        if self.e and not self.e.pasiva then PickupSpell(self.e.indice, self.e.libro) end
    end)
    botones[i] = b
    return b
end

-- Pone un hechizo en el botón (solo fuera de combate: cambia atributos seguros)
local function PonerMarco(b, pasiva)
    b.marco:ClearAllPoints(); b.brillo:ClearAllPoints()
    if pasiva then
        -- Aro de piedra (el dibujo ocupa el centro de la textura)
        b.marco:SetTexture(PIEDRA .. 'Aro')
        b.marco:SetPoint('TOPLEFT', b.icono, -26, 26)
        b.marco:SetPoint('BOTTOMRIGHT', b.icono, 26, -26)
    else
        b.marco:SetTexture(RUTA .. 'MarcoIcono')
        b.marco:SetPoint('TOPLEFT', b.icono, -12, 3)
        b.marco:SetPoint('BOTTOMRIGHT', b.icono, 3, -8)
    end
    if pasiva then b.brillo:SetAllPoints(b.icono) else b.brillo:SetAllPoints(b.marco) end
end

local function Poner(b, e)
    b.e = e
    if e.pasiva and SetPortraitToTexture and e.icono then
        b.icono:SetTexCoord(0, 1, 0, 1)
        SetPortraitToTexture(b.icono, e.icono)
    else
        b.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        b.icono:SetTexture(e.icono)
    end
    PonerMarco(b, e.pasiva)
    b.nombre:SetText(e.nombre)
    b.nombre:ClearAllPoints()
    if e.pasiva then
        b.nombre:SetPoint('TOPLEFT', b.icono, 'TOPRIGHT', 12, 1)
        b.sub:Show()
        b:SetAttribute('type', nil)
    else
        b.nombre:SetPoint('LEFT', b.icono, 'RIGHT', 7, 0)
        b.sub:Hide()
        if e.libro == (BOOKTYPE_PET or 'pet') then
            b:SetAttribute('type', 'macro')
            b:SetAttribute('macrotext', '/cast ' .. e.nombre)
        else
            b:SetAttribute('type', 'spell')
            b:SetAttribute('spell', e.nombre)
        end
    end
end

local function Enfriamientos()
    if not ventana or not ventana:IsShown() then return end
    for _, b in ipairs(botones) do
        if b:IsShown() and b.e and GetSpellCooldown then
            local inicio, duracion, activo = GetSpellCooldown(b.e.indice, b.e.libro)
            if CooldownFrame_SetTimer then CooldownFrame_SetTimer(b.cd, inicio or 0, duracion or 0, activo or 0) end
        end
    end
end

local function CrearTitulo(i)
    local t = {}
    t.texto = ventana.capa:CreateFontString(nil, 'OVERLAY', 'QuestTitleFont')
    Tinta(t.texto, TINTA)
    t.linea = ventana.capa:CreateTexture(nil, 'ARTWORK')
    -- Solo la franja de la línea (la textura tiene aire arriba y abajo)
    t.linea:SetTexture(PIEDRA .. 'Separador')
    t.linea:SetTexCoord(0.06, 1, 0.4, 0.6)
    t.linea:SetHeight(10)
    t.linea:SetWidth(ANCHO_PAG - 2 * MARGEN + 10)
    -- Placa suave detrás del título
    t.placa = ventana.capa:CreateTexture(nil, 'BACKGROUND')
    t.placa:SetTexture(RUTA .. 'PlacaTitulo')
    t.placa:SetWidth(280)
    t.placa:SetHeight(70)
    t.placa:SetPoint('LEFT', t.texto, 'LEFT', -50, -2)
    t.placa:SetAlpha(0.65)
    titulos[i] = t
    return t
end

-----------------------------------
-- Dibujar

local function Dibujar()
    if not ventana then return end
    if Combate() then pendiente = true return end
    pendiente = nil
    local hojas = Paginar(Secciones())
    local porVista = PorVista()
    local vistas = math.max(1, math.ceil(#hojas / porVista))
    if pagina > vistas then pagina = vistas end
    if pagina < 1 then pagina = 1 end
    local nb, nt = 0, 0
    for lado = 1, porVista do
        local hoja = ventana.hojas[lado]
        for _, p in ipairs(hojas[(pagina - 1) * porVista + lado] or {}) do
            if p.titulo then
                nt = nt + 1
                local t = titulos[nt] or CrearTitulo(nt)
                t.texto:ClearAllPoints()
                t.texto:SetPoint('TOPLEFT', hoja, 'TOPLEFT', MARGEN, -(MARGEN + p.y))
                t.texto:SetText(p.titulo)
                t.linea:ClearAllPoints()
                t.linea:SetPoint('TOPLEFT', t.texto, 'BOTTOMLEFT', -6, -2)
                t.texto:Show(); t.linea:Show(); t.placa:Show()
            else
                nb = nb + 1
                local b = botones[nb] or CrearBoton(nb)
                Poner(b, p.hechizo)
                b:ClearAllPoints()
                b:SetPoint('TOPLEFT', hoja, 'TOPLEFT', MARGEN + p.x, -(MARGEN + p.y))
                b:Show()
            end
        end
    end
    for i = nb + 1, #botones do botones[i].e = nil; botones[i]:Hide() end
    for i = nt + 1, #titulos do titulos[i].texto:Hide(); titulos[i].linea:Hide(); titulos[i].placa:Hide() end
    if nb == 0 then
        ventana.vacio:SetText(filtro ~= '' and 'Ningún hechizo coincide con la búsqueda.' or 'No hay hechizos para mostrar.')
        ventana.vacio:Show()
    else
        ventana.vacio:Hide()
    end
    ventana.numero:SetText('Página ' .. pagina .. '/' .. vistas)
    if pagina > 1 then ventana.anterior:Enable() else ventana.anterior:Disable() end
    if pagina < vistas then ventana.siguiente:Enable() else ventana.siguiente:Disable() end
    ventana.vistas = vistas
    Enfriamientos()
end
Hechizos.Dibujar = Dibujar

-- El buscador ocupa lo que dejan las pestañas de arriba (contraído y con mascota queda poco).
-- Si con el nombre de la clase no cabe, la pestaña dice «Clase»
local BUSCAR, BUSCAR_MIN = 190, 100
local PESTANA_X, PASIVAS_X = 62, 110 -- dónde empiezan las pestañas, y la casilla desde la derecha
local function PonerNombre(b, texto)
    b:SetText(texto)
    if PanelTemplates_TabResize then PanelTemplates_TabResize(b, 0) end
end
local function AjustarBuscador()
    local p = ventana.pestanas
    local porVista = PorVista()
    local hasta = 2 * LADO + porVista * ANCHO_PAG + (porVista - 1) * LOMO - PASIVAS_X - 24 - 14
    local function Libre()
        local x = PESTANA_X
        for _, clave in ipairs({ 'clase', 'general', 'mascota' }) do
            if clave ~= 'mascota' or NumMascota() > 0 then x = x + (tonumber((p[clave]:GetWidth())) or 70) end
        end
        return hasta - x - 14
    end
    PonerNombre(p.clase, (UnitClass('player')))
    if Libre() < BUSCAR_MIN then PonerNombre(p.clase, 'Clase') end
    ventana.buscar:SetWidth(math.max(60, math.min(BUSCAR, Libre())))
end

-- Tamaño de la ventana según tenga una o dos hojas
local hojasPuestas
local function Medidas()
    if not ventana or Combate() then return end
    local porVista = PorVista()
    -- Al cambiar se mantiene a la vista el primer hechizo que se veía
    if hojasPuestas and hojasPuestas ~= porVista then
        pagina = math.floor((pagina - 1) * hojasPuestas / porVista) + 1
    end
    hojasPuestas = porVista
    ventana:SetWidth(2 * LADO + porVista * ANCHO_PAG + (porVista - 1) * LOMO)
    ventana:SetHeight(ARRIBA + ALTO_PAG + ABAJO)
    if DF.Poderes and DF.Poderes.AjustarPestanas then
        DF.Poderes.AjustarPestanas(ventana, 2 * LADO + porVista * ANCHO_PAG + (porVista - 1) * LOMO)
    end
    local ultima = ventana.hojas[porVista]
    if porVista == 2 then
        ventana.hojas[2]:Show(); ventana.lomo:Show(); ventana.cinta:Show()
    else
        ventana.hojas[2]:Hide(); ventana.lomo:Hide(); ventana.cinta:Hide()
    end
    ventana.siguiente:ClearAllPoints()
    ventana.siguiente:SetPoint('BOTTOMRIGHT', ultima, 'BOTTOMRIGHT', -MARGEN, MARGEN + 2)
    local icono = Contraido() and 'Interface\\Buttons\\UI-Panel-BiggerButton' or 'Interface\\Buttons\\UI-Panel-SmallerButton'
    ventana.contraer:SetNormalTexture(icono .. '-Up')
    ventana.contraer:SetPushedTexture(icono .. '-Down')
    AjustarBuscador()
end

-- Cosas que cambian botones seguros: fuera de combate
local function SinCombate(fn)
    return function(...)
        if Combate() then Aviso('en combate no se puede cambiar el libro de hechizos; espera a salir del combate.') return end
        return fn(...)
    end
end

local function IrA(n) pagina = n; Dibujar() end

local function Pestanas()
    if not ventana then return end
    local hayMascota = NumMascota() > 0
    if pestana == 'mascota' and not hayMascota then pestana = 'clase' end
    if hayMascota then ventana.pestanas.mascota:Show() else ventana.pestanas.mascota:Hide() end
    for clave, b in pairs(ventana.pestanas) do
        if clave == pestana then
            if PanelTemplates_SelectTab then PanelTemplates_SelectTab(b) end
        elseif PanelTemplates_DeselectTab then
            PanelTemplates_DeselectTab(b)
        end
    end
    AjustarBuscador()
end

function Hechizos.Pestana(clave)
    if Combate() then Aviso('en combate no se puede cambiar el libro de hechizos; espera a salir del combate.') return end
    pestana = clave
    pagina = 1
    Pestanas()
    Dibujar()
end

-----------------------------------
-- Ventana

local function CrearHoja(v, espejo)
    local h = CreateFrame('Frame', nil, v)
    h:SetWidth(ANCHO_PAG)
    h:SetHeight(ALTO_PAG)
    local fondo = h:CreateTexture(nil, 'BACKGROUND', nil, 1)
    -- Hoja de piedra; la izquierda es la misma en espejo
    fondo:SetTexture(PIEDRA .. 'Hoja')
    if espejo then fondo:SetTexCoord(1, 0, 0, 1) end
    fondo:SetAllPoints()
    return h
end

local function CrearVentana()
    local v = CreateFrame('Frame', 'DFLibro', UIParent, 'SecureHandlerStateTemplate')
    ventana = v
    v:SetScale(db.escala or 0.9)
    v:SetFrameStrata('HIGH')
    v:SetToplevel(true)
    v:SetClampedToScreen(true)
    v:EnableMouse(true)
    v:EnableMouseWheel(true)
    v:SetMovable(true)
    v:RegisterForDrag('LeftButton')
    v.retrato = H.Material(v, true) or false
    if v.retrato then v.retrato:SetTexture('Interface\\Spellbook\\Spellbook-Icon') end
    v:SetScript('OnDragStart', function(self) if not Combate() then self:StartMoving() end end)
    v:SetScript('OnDragStop', function(self)
        self:StopMovingOrSizing()
        local punto, _, relativo, x, y = self:GetPoint(1)
        db.posicion = { punto, relativo, x, y }
    end)
    v:SetScript('OnMouseWheel', function(_, delta)
        if Combate() then return end
        local n = pagina - delta
        if n >= 1 and n <= (v.vistas or 1) then IrA(n) end
    end)
    tinsert(UISpecialFrames, 'DFLibro')

    v.titulo = v:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    v.titulo:SetPoint('TOP', 0, -8)
    v.titulo:SetText('Libro de hechizos')

    -- Cerrar: botón seguro, así cierra también en combate. Con el aspecto de la X de
    -- las ventanas del juego (el cliente no deja juntar dos plantillas al crearlo)
    local cerrar = CreateFrame('Button', 'DFLibroCerrar', v, 'SecureHandlerClickTemplate')
    cerrar:SetWidth(32)
    cerrar:SetHeight(32)
    cerrar:SetPoint('TOPRIGHT', 2, 2)
    cerrar:SetNormalTexture('Interface\\Buttons\\UI-Panel-MinimizeButton-Up')
    cerrar:SetPushedTexture('Interface\\Buttons\\UI-Panel-MinimizeButton-Down')
    cerrar:SetHighlightTexture('Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight', 'ADD')
    cerrar:RegisterForClicks('LeftButtonUp')
    -- Por encima del borde de metal del marco (que va 8 niveles más arriba)
    cerrar:SetFrameLevel(v:GetFrameLevel() + 10)
    cerrar:SetFrameRef('libro', v)
    cerrar:SetAttribute('_onclick', [=[ self:GetFrameRef('libro'):Hide() ]=])

    v.contraer = H.Boton(v, 'Interface\\Buttons\\UI-Panel-SmallerButton-Up', DF.Contraida and 'Contraer o expandir las ventanas' or 'Contraer o expandir el libro (una o dos páginas)',
        SinCombate(function()
            if DF.Contraida then DF.Contraida.Poner(not Contraido()) return end
            db.contraido = not db.contraido
            Medidas()
            Dibujar()
        end))
    v.contraer:SetWidth(32)
    v.contraer:SetHeight(32)
    v.contraer:SetPoint('RIGHT', cerrar, 'LEFT', 6, 0)
    v.contraer:SetPushedTexture('Interface\\Buttons\\UI-Panel-SmallerButton-Down')
    v.contraer:SetFrameLevel(v:GetFrameLevel() + 10)
    v.contraer:SetHighlightTexture('Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight', 'ADD')

    -- Pestañas de arriba: clase, General y Mascota
    v.pestanas = {}
    local anterior
    local function Pestana(clave, texto)
        local b = CreateFrame('Button', 'DFLibroPestana' .. clave, v, 'TabButtonTemplate')
        PonerNombre(b, texto)
        if anterior then b:SetPoint('LEFT', anterior, 'RIGHT', 0, 0) else b:SetPoint('TOPLEFT', PESTANA_X, -32) end
        b:SetScript('OnClick', function() Hechizos.Pestana(clave) end)
        v.pestanas[clave] = b
        anterior = b
        return b
    end
    Pestana('clase', (UnitClass('player')))
    Pestana('general', 'General')
    Pestana('mascota', 'Mascota')

    -- Ocultar pasivas y buscador, a la derecha
    local pasivas = CreateFrame('CheckButton', 'DFLibroPasivas', v, 'UICheckButtonTemplate')
    pasivas:SetWidth(24)
    pasivas:SetHeight(24)
    pasivas:SetPoint('TOPRIGHT', -PASIVAS_X, -32)
    local textoPasivas = _G['DFLibroPasivasText']
    if textoPasivas then textoPasivas:SetText('Ocultar pasivas') end
    pasivas:SetChecked(db.ocultarPasivas)
    pasivas:SetScript('OnClick', function(self)
        if Combate() then
            self:SetChecked(db.ocultarPasivas)
            Aviso('en combate no se puede cambiar el libro de hechizos; espera a salir del combate.')
            return
        end
        db.ocultarPasivas = self:GetChecked() and true or false
        pagina = 1
        Dibujar()
    end)
    pasivas:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_TOP')
        GameTooltip:SetText('Oculta los hechizos pasivos: siempre están activos y no se pueden poner en las barras.', 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    pasivas:SetScript('OnLeave', function() GameTooltip:Hide() end)
    v.pasivas = pasivas

    local buscar = CreateFrame('EditBox', 'DFLibroBuscar', v, 'InputBoxTemplate')
    buscar:SetWidth(BUSCAR)
    buscar:SetHeight(20)
    buscar:SetAutoFocus(false)
    buscar:SetPoint('RIGHT', pasivas, 'LEFT', -14, 0)
    local pista = buscar:CreateFontString(nil, 'OVERLAY', 'GameFontDisable')
    pista:SetPoint('LEFT', 2, 0)
    pista:SetText('Buscar hechizos')
    buscar:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)
    buscar:SetScript('OnEnterPressed', function(self) self:ClearFocus() end)
    buscar:SetScript('OnEditFocusGained', function() pista:Hide() end)
    buscar:SetScript('OnEditFocusLost', function(self) if (self:GetText() or '') == '' then pista:Show() end end)
    buscar:SetScript('OnTextChanged', function(self)
        local texto = (self:GetText() or ''):lower()
        if texto ~= '' then pista:Hide() end
        if texto == filtro then return end
        filtro = texto
        pagina = 1
        Dibujar() -- en combate queda pendiente y se aplica al salir
    end)
    if DF.Herramientas.Borrador then DF.Herramientas.Borrador(buscar, { pista = pista }) end
    v.buscar, v.pista = buscar, pista

    -- Las hojas del libro
    v.hojas = { CrearHoja(v, true), CrearHoja(v, false) }
    v.hojas[1]:SetPoint('TOPLEFT', LADO, -ARRIBA)
    v.hojas[2]:SetPoint('TOPLEFT', v.hojas[1], 'TOPRIGHT', LOMO, 0)
    -- Las hojas sobre el fondo de la ventana; títulos, botones y flechas sobre las hojas
    local base = v:GetFrameLevel()
    v.hojas[1]:SetFrameLevel(base + 1)
    v.hojas[2]:SetFrameLevel(base + 1)
    v.capa = CreateFrame('Frame', nil, v)
    v.capa:SetAllPoints()
    v.capa:SetFrameLevel(base + 3)
    v.lomo = v:CreateTexture(nil, 'BORDER')
    v.lomo:SetTexture(0.04, 0.09, 0.1, 1) -- las tapas azules del libro de Retail
    v.lomo:SetPoint('TOPLEFT', v.hojas[1], 'TOPRIGHT', -6, 0)
    v.lomo:SetPoint('BOTTOMRIGHT', v.hojas[2], 'BOTTOMLEFT', 6, 0)
    -- Cinta azul en el lomo, sobre las hojas
    v.cinta = v.capa:CreateTexture(nil, 'BACKGROUND')
    v.cinta:SetTexture(RUTA .. 'Cinta')
    v.cinta:SetWidth(71)
    v.cinta:SetHeight(387)
    v.cinta:SetPoint('TOP', v.hojas[1], 'TOPRIGHT', LOMO / 2, 6)
    -- Franja de madera de arriba, detrás de las pestañas y el buscador
    v.cabecera = v:CreateTexture(nil, 'BORDER')
    v.cabecera:SetTexture(RUTA .. 'Cabecera')
    v.cabecera:SetPoint('TOPLEFT', 3, -21)
    v.cabecera:SetPoint('BOTTOMRIGHT', v, 'TOPRIGHT', -3, -ARRIBA + 2)

    v.vacio = v.capa:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    v.vacio:SetPoint('TOP', v.hojas[1], 'TOP', 0, -MARGEN - 40)
    Tinta(v.vacio, TINTA_SUAVE)

    -- Páginas: «Página 1/2» y flechas, abajo a la derecha de la última hoja
    v.siguiente = CreateFrame('Button', 'DFLibroSiguiente', v.capa)
    v.siguiente:SetWidth(28)
    v.siguiente:SetHeight(28)
    v.siguiente:SetNormalTexture('Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up')
    v.siguiente:SetPushedTexture('Interface\\Buttons\\UI-SpellbookIcon-NextPage-Down')
    v.siguiente:SetDisabledTexture('Interface\\Buttons\\UI-SpellbookIcon-NextPage-Disabled')
    v.siguiente:SetHighlightTexture('Interface\\Buttons\\UI-Common-MouseHilight', 'ADD')
    v.siguiente:SetScript('OnClick', SinCombate(function() IrA(pagina + 1) end))
    v.anterior = CreateFrame('Button', 'DFLibroAnterior', v.capa)
    v.anterior:SetWidth(28)
    v.anterior:SetHeight(28)
    v.anterior:SetPoint('RIGHT', v.siguiente, 'LEFT', -2, 0)
    v.anterior:SetNormalTexture('Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up')
    v.anterior:SetPushedTexture('Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Down')
    v.anterior:SetDisabledTexture('Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Disabled')
    v.anterior:SetHighlightTexture('Interface\\Buttons\\UI-Common-MouseHilight', 'ADD')
    v.anterior:SetScript('OnClick', SinCombate(function() IrA(pagina - 1) end))
    v.numero = v.capa:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    v.numero:SetPoint('RIGHT', v.anterior, 'LEFT', -6, 0)
    Tinta(v.numero, TINTA)

    -- Pestañas de abajo: libro de hechizos y talentos
    local function PestanaAbajo(n, texto, alClic)
        local b = CreateFrame('Button', 'DFLibroAbajo' .. n, v, 'CharacterFrameTabButtonTemplate')
        b:SetText(texto)
        if PanelTemplates_TabResize then PanelTemplates_TabResize(b, 0) end
        if n == 1 then b:SetPoint('TOPLEFT', v, 'BOTTOMLEFT', 14, 2)
        else b:SetPoint('LEFT', _G['DFLibroAbajo' .. (n - 1)], 'RIGHT', -14, 0) end
        b:SetScript('OnClick', alClic)
        return b
    end
    local libro = PestanaAbajo(1, 'Libro de hechizos', function(self)
        if PanelTemplates_SelectTab then PanelTemplates_SelectTab(self) end
    end)
    local talentos = PestanaAbajo(2, 'Talentos', SinCombate(function()
        v:Hide()
        if ToggleTalentFrame then ToggleTalentFrame() end
    end))
    if PanelTemplates_SelectTab then PanelTemplates_SelectTab(libro) end
    if PanelTemplates_DeselectTab then PanelTemplates_DeselectTab(talentos) end
    v.abajo = { libro, talentos }

    local p = db.posicion
    if p then v:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else v:SetPoint('CENTER', 0, 20) end

    v:SetScript('OnShow', function()
        PlaySound('igSpellBookOpen')
        Pestanas()
        Dibujar()
    end)
    v:SetScript('OnHide', function()
        PlaySound('igSpellBookClose')
        if v.buscar then v.buscar:ClearFocus() end
    end)

    -- Botón invisible que abre y cierra el libro; la tecla del libro lo pulsa.
    -- Es seguro, así que funciona también en combate.
    alternar = CreateFrame('Button', 'DFLibroAlternar', UIParent, 'SecureHandlerClickTemplate')
    alternar:SetFrameRef('libro', v)
    alternar:SetAttribute('_onclick', [=[
        local libro = self:GetFrameRef('libro')
        if libro:IsShown() then libro:Hide() else libro:Show() end
    ]=])

    Medidas()
    v:Hide()
end

-----------------------------------
-- Abrir y cerrar (reemplaza al libro del juego)

local original

-- La tecla del libro pulsa nuestro botón seguro
local function PonerTeclas()
    if not alternar then return end
    if Combate() then pendiente = true return end
    local teclas = {}
    if db.activado then
        for _, k in ipairs({ GetBindingKey('TOGGLESPELLBOOK') }) do teclas[#teclas + 1] = k end
    end
    local clave = table.concat(teclas, ' ')
    if clave == tecladoPuesto then return end
    tecladoPuesto = clave
    ClearOverrideBindings(alternar)
    for _, k in ipairs(teclas) do SetOverrideBindingClick(alternar, false, k, 'DFLibroAlternar') end
end
Hechizos.PonerTeclas = PonerTeclas

function Hechizos.Alternar(libro)
    if not db then return end
    if not ventana then CrearVentana() end
    if Combate() then
        -- Nuestra ventana es segura: en combate solo se abre y cierra con la tecla o la X
        -- (el libro del juego, con el parche, también es seguro: desde aquí no se abre)
        local tecla = GetBindingKey and GetBindingKey('TOGGLESPELLBOOK')
        local con = tecla and ('con la tecla ' .. tecla) or 'con la tecla del libro'
        if ventana:IsShown() then
            Aviso('en combate el libro se cierra ' .. con .. ' o con la X.')
        else
            Aviso('en combate el libro se abre ' .. con .. '.')
        end
        return
    end
    if libro == (BOOKTYPE_PET or 'pet') and NumMascota() > 0 then
        pestana = 'mascota'
        pagina = 1
        if ventana:IsShown() then Pestanas(); Dibujar(); return end
    end
    if ventana:IsShown() then ventana:Hide() else ventana:Show() end
end

function Hechizos.Clasico(libro)
    if original then original(libro or BOOKTYPE_SPELL) end
end

local function Reemplazar(si)
    if not original then original = ToggleSpellBook end
    if si then
        ToggleSpellBook = Hechizos.Alternar
    else
        ToggleSpellBook = original
        if ventana and ventana:IsShown() and not Combate() then ventana:Hide() end
    end
    -- El botón del micromenú llama a la función que haya en ese momento
    local boton = SpellbookMicroButton
    if boton and boton.SetScript then
        boton:SetScript('OnClick', function() ToggleSpellBook(BOOKTYPE_SPELL) end)
    end
    PonerTeclas()
end

-----------------------------------
-- Arranque

local function Iniciar()
    if db or not DF.db then return db end
    db = DF.db:RegisterNamespace('Hechizos', PREDETERMINADO).profile
    return db
end

function Hechizos.Ajustes() return Iniciar() end

function Hechizos.Cambiar(campo, valor)
    if not Iniciar() then return end
    db[campo] = valor
    if campo == 'activado' then
        if not ventana then CrearVentana() end
        Reemplazar(valor)
    end
    if campo == 'escala' and ventana and not Combate() then ventana:SetScale(valor) end
end

-- Al contraer o expandir desde cualquier ventana. El libro es seguro: en combate espera a salir
if DF.Contraida then
    DF.Contraida.Enganchar(function()
        if not ventana then return end
        if Combate() then pendiente = true return end
        Medidas()
        Dibujar()
    end)
end

SLASH_DFHECHIZOS1 = '/hechizos'
SlashCmdList['DFHECHIZOS'] = function() if Iniciar() then Hechizos.Alternar(BOOKTYPE_SPELL) end end

local eventos = CreateFrame('Frame')
for _, e in ipairs({ 'PLAYER_LOGIN', 'SPELLS_CHANGED', 'LEARNED_SPELL_IN_TAB', 'UNIT_PET', 'PET_BAR_UPDATE',
    'SPELL_UPDATE_COOLDOWN', 'PLAYER_REGEN_DISABLED', 'PLAYER_REGEN_ENABLED', 'UPDATE_BINDINGS' }) do
    eventos:RegisterEvent(e)
end
eventos:SetScript('OnEvent', function(_, evento, arg1)
    if not Iniciar() then return end
    if evento == 'PLAYER_LOGIN' then
        -- La ventana se crea ya: sus botones seguros no se pueden preparar en combate
        CrearVentana()
        if db.activado then Reemplazar(true) end
        Pestanas(); Dibujar()
        return
    end
    if not ventana then return end
    if evento == 'SPELL_UPDATE_COOLDOWN' then
        Enfriamientos()
    elseif evento == 'UPDATE_BINDINGS' then
        PonerTeclas()
    elseif evento == 'PLAYER_REGEN_DISABLED' then
        -- Escape cierra las ventanas desde código que no puede tocar marcos seguros en combate
        for i = #UISpecialFrames, 1, -1 do
            if UISpecialFrames[i] == 'DFLibro' then table.remove(UISpecialFrames, i) end
        end
        if ventana.buscar then ventana.buscar:ClearFocus() end
        -- Este aviso llega justo antes de que el juego bloquee los botones seguros:
        -- se deja el libro dibujado para que al abrirlo en combate tenga sus hechizos
        if not Combate() then Medidas(); Pestanas(); Dibujar() end
    elseif evento == 'PLAYER_REGEN_ENABLED' then
        local esta = false
        for _, n in ipairs(UISpecialFrames) do if n == 'DFLibro' then esta = true end end
        if not esta then tinsert(UISpecialFrames, 'DFLibro') end
        if pendiente then
            pendiente = nil
            PonerTeclas()
            Medidas()
            Pestanas(); Dibujar()
        end
    elseif evento == 'UNIT_PET' and arg1 ~= 'player' then
        return
    else
        -- Se dibuja aunque esté cerrado, así siempre está listo para abrirse en combate
        Pestanas()
        Dibujar()
    end
end)

-----------------------------------
-- Pestaña en la ventana de poderes (VentanaPoderes.lua), si está cargada

if DF.Poderes then
    DF.Poderes.Registrar({
        clave = 'libro', texto = 'Libro de hechizos', orden = 2, seguro = true,
        Crear = function()
            if not Iniciar() or not db.activado then return end
            if not ventana then CrearVentana() end
            return ventana
        end,
        -- Con las pestañas de la ventana de poderes sobran las propias del libro
        ConPestanas = function()
            for _, b in ipairs(ventana.abajo or {}) do b:Hide() end
        end,
        tecla = function()
            local tecla = GetBindingKey and GetBindingKey('TOGGLESPELLBOOK')
            return 'el libro se abre ' .. (tecla and ('con la tecla ' .. tecla) or 'con su tecla')
        end,
    })
end
