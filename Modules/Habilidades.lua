-- Pestaña Habilidades (K) como la ventana de profesiones de Retail, en dos páginas de piedra:
--  * Profesiones: las dos principales en grande y las secundarias debajo, con los botones de
--    sus hechizos (abrir la profesión, fogata, buscar minerales...).
--  * Lo demás, que Retail no enseña: armas y defensa, armaduras, idiomas, clase y equitación.
-- Con las ventanas expandidas se ven las dos a la vez; contraídas, una, y un botón las cambia.
--
-- Combate: los hechizos solo se pueden lanzar con botones protegidos, y una ventana que los
-- lleva no se puede abrir en combate. Por eso los de aquí son normales y hay un solo botón
-- protegido, fuera de la ventana, que se pone encima del que señala el ratón (sin combate).
-- Necesita PersonajeListas.lua; si se quita, vuelve la lista sencilla de habilidades.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Personaje, Listas = DF.Personaje, DF.PersonajeListas
if not (Personaje and Listas) then return end
local H = DF.Herramientas

local Habilidades = {}
DF.Habilidades = Habilidades

local ICONOS = 'Interface\\AddOns\\RetailUI\\Textures\\Profesiones\\'
local PIEDRA = 'Interface\\AddOns\\RetailUI\\Textures\\LibroPiedra\\'
local ICONO_VACIO = 'Interface\\Icons\\INV_Misc_QuestionMark'

-- Medidas (las hojas, como las del libro de hechizos)
local PAG, LADO, ARRIBA, LOMO = 560, 12, 62, 8
local MARGEN, UTIL = 40, 480
local ALTO_GRANDE, ALTO_CHICA = 104, 62
local FONDO_UTIL = 490 -- hasta dónde llega el texto de la segunda página (debajo va el botón)

local TINTA = { 0.93, 0.87, 0.72 }
local SUAVE = { 0.68, 0.64, 0.56 }
local ORO = { 1, 0.82, 0 }

local function Combate() return InCombatLockdown and InCombatLockdown() end

-----------------------------------
-- Datos

-- hechizo: el que se llama como la profesión (da su nombre en el idioma del juego)
-- hechizos: los que se ponen como botones, si están en el libro
local PRINCIPALES = {
    { clave = 'alquimia', hechizo = 2259, nombres = { 'alquimia', 'alchemy' }, hechizos = { 2259 } },
    { clave = 'herreria', hechizo = 2018, nombres = { 'herreria', 'blacksmithing' }, hechizos = { 2018 } },
    { clave = 'encantamiento', hechizo = 7411, nombres = { 'encantamiento', 'enchanting' }, hechizos = { 7411, 13262 } },
    { clave = 'ingenieria', hechizo = 4036, nombres = { 'ingenieria', 'engineering' }, hechizos = { 4036 } },
    { clave = 'herboristeria', nombres = { 'herboristeria', 'botanica', 'herbalism' }, hechizos = { 2383, 55428 } },
    -- Sin icono propio: usa el de su hechizo, recortado en redondo
    { clave = 'inscripcion', sinIcono = true, hechizo = 45357, nombres = { 'inscripcion', 'inscription' }, hechizos = { 45357, 51005 } },
    { clave = 'joyeria', hechizo = 25229, nombres = { 'joyeria', 'jewelcrafting' }, hechizos = { 25229, 31252 } },
    { clave = 'peleteria', hechizo = 2108, nombres = { 'peleteria', 'leatherworking' }, hechizos = { 2108 } },
    { clave = 'mineria', nombres = { 'mineria', 'mining' }, hechizos = { 2656, 2580 } },
    { clave = 'desuello', hechizo = 8613, nombres = { 'desuello', 'skinning' }, hechizos = { 8613 } },
    { clave = 'sastreria', hechizo = 3908, nombres = { 'sastreria', 'tailoring' }, hechizos = { 3908 } },
}
local SECUNDARIAS = {
    { clave = 'cocina', titulo = 'Cocina', hechizo = 2550, nombres = { 'cocina', 'cooking' }, hechizos = { 2550, 818 } },
    { clave = 'pesca', titulo = 'Pesca', hechizo = 7620, nombres = { 'pesca', 'fishing' }, hechizos = { 7620, 43308 } },
    { clave = 'auxilios', titulo = 'Primeros auxilios', hechizo = 3273, nombres = { 'primeros auxilios', 'first aid' }, hechizos = { 3273 } },
}

local RANGOS = { { 75, 'Aprendiz' }, { 150, 'Oficial' }, { 225, 'Experto' }, { 300, 'Artesano' }, { 375, 'Maestro' } }
local function Rango(maximo)
    for _, r in ipairs(RANGOS) do if (maximo or 0) <= r[1] then return r[2] end end
    return 'Gran maestro'
end

-- Minúsculas y sin tildes (lo hace Oficios.lua)
local function Normal(texto)
    if DF.Oficios and DF.Oficios.Normal then return DF.Oficios.Normal(texto) end
    return (texto or ''):lower()
end
local function Tiene(texto, ...)
    texto = Normal(texto)
    for _, t in ipairs({ ... }) do if texto:find(t, 1, true) then return true end end
    return false
end

local function Cual(tabla, nombre)
    local n = Normal(nombre)
    for _, p in ipairs(tabla) do
        if p.hechizo and GetSpellInfo and GetSpellInfo(p.hechizo) == nombre then return p end
        for _, otro in ipairs(p.nombres) do if otro == n then return p end end
    end
end

-- Todas las líneas del juego: { principales = {..}, secundarias = { clave = .. }, secciones = {..} }
local function Leer()
    local d = { principales = {}, secundarias = {}, secciones = {} }
    if not GetNumSkillLines then return d end
    -- Una cabecera plegada esconde sus habilidades: se abren todas
    for i = 1, GetNumSkillLines() do
        local _, cabecera, abierta = GetSkillLineInfo(i)
        if cabecera and not abierta then ExpandSkillHeader(0) break end
    end
    local seccion
    for i = 1, GetNumSkillLines() do
        local nombre, cabecera, _, rango, temporal, modificador, maximo, olvidable, _, _, _, _, descripcion = GetSkillLineInfo(i)
        if cabecera then
            seccion = { titulo = nombre, lineas = {} }
            d.secciones[#d.secciones + 1] = seccion
        elseif nombre then
            local l = { nombre = nombre, rango = (rango or 0) + (temporal or 0), mas = modificador or 0, maximo = maximo or 0,
                olvidable = olvidable and olvidable ~= 0, descripcion = descripcion }
            local s = Cual(SECUNDARIAS, nombre)
            local p = not s and Cual(PRINCIPALES, nombre)
            if s then
                l.prof = s
                d.secundarias[s.clave] = l
            elseif p or l.olvidable then
                l.prof = p or { hechizos = {} }
                d.principales[#d.principales + 1] = l
            elseif seccion then
                seccion.lineas[#seccion.lineas + 1] = l
            end
        end
    end
    -- Con barras, las que se suben con el uso (armas). En texto, las que se tienen o no:
    -- armaduras, y también idiomas y ramas de la clase, que van siempre completas
    for k = #d.secciones, 1, -1 do
        local s = d.secciones[k]
        if #s.lineas == 0 then
            table.remove(d.secciones, k)
        elseif not Tiene(s.titulo, 'idioma', 'lengua', 'language', 'clase', 'class') then
            local subibles = 0
            for _, l in ipairs(s.lineas) do if l.maximo > 1 then subibles = subibles + 1 end end
            s.barras = subibles > 1
            s.conNumero = true -- equitación: con sus puntos
        end
    end
    return d
end
Habilidades.Leer = Leer

local LIBRO = BOOKTYPE_SPELL or 'spell'
-- Los hechizos del libro por su nombre (el último es el rango más alto)
local function Libro()
    local t = {}
    if not GetSpellName then return t end
    for i = 1, 2000 do
        local nombre = GetSpellName(i, LIBRO)
        if not nombre then break end
        t[nombre] = i
    end
    return t
end

local function Hechizos(l, libro)
    local r = {}
    local function Sumar(nombre)
        local i = nombre and libro[nombre]
        if i and not (IsPassiveSpell and IsPassiveSpell(i, LIBRO)) then
            r[#r + 1] = { nombre = nombre, indice = i, icono = GetSpellTexture(i, LIBRO) }
        end
    end
    for _, id in ipairs(l.prof.hechizos) do Sumar((GetSpellInfo(id))) end
    -- Una profesión que no está en la tabla: el hechizo que se llame como ella
    if #l.prof.hechizos == 0 then Sumar(l.nombre) end
    return r
end

-----------------------------------
-- El botón protegido, que se pone sobre el que señala el ratón

local seguro
local function Soltar()
    if not (seguro and seguro.sobre) or Combate() then return end
    seguro.sobre.luz:Hide()
    seguro.sobre = false
    seguro:Hide()
    GameTooltip:Hide()
end

local function Ayuda(b)
    GameTooltip:SetOwner(b, 'ANCHOR_RIGHT')
    GameTooltip:SetSpell(b.h.indice, LIBRO)
    if Combate() then GameTooltip:AddLine('En combate no se puede usar desde aquí.', 1, 0.3, 0.3) end
    GameTooltip:Show()
end

local function CrearSeguro()
    seguro = CreateFrame('Button', 'DFHabilidadesHechizo', UIParent, 'SecureActionButtonTemplate')
    seguro.sobre = false
    seguro:SetFrameStrata('DIALOG')
    seguro:RegisterForClicks('LeftButtonUp')
    seguro:RegisterForDrag('LeftButton')
    seguro:Hide()
    seguro:SetScript('OnDragStart', function(self)
        if self.sobre and not Combate() then PickupSpell(self.sobre.h.indice, LIBRO) end
    end)
    seguro:SetScript('OnLeave', Soltar)
    -- Este aviso llega justo antes de que el combate bloquee los botones: se quita a tiempo
    seguro:RegisterEvent('PLAYER_REGEN_DISABLED')
    seguro:SetScript('OnEvent', Soltar)
end

local function Cubrir(b)
    if Combate() then return end
    if not seguro then CrearSeguro() end
    if seguro.sobre and seguro.sobre ~= b then seguro.sobre.luz:Hide() end
    local x, y = b:GetLeft(), b:GetBottom()
    if not (x and y) then return end
    -- Va suelto, sin amarrarse a la ventana: si no, la ventana quedaría protegida
    seguro:SetScale(b:GetEffectiveScale() / UIParent:GetEffectiveScale())
    seguro:SetWidth(b:GetWidth())
    seguro:SetHeight(b:GetHeight())
    seguro:ClearAllPoints()
    seguro:SetPoint('BOTTOMLEFT', UIParent, 'BOTTOMLEFT', x, y)
    seguro:SetAttribute('type', 'spell')
    seguro:SetAttribute('spell', b.h.nombre)
    seguro.sobre = b
    b.luz:Show()
    seguro:Show()
end

-----------------------------------
-- Piezas

local function Tinta(fs, c)
    fs:SetTextColor(c[1], c[2], c[3])
    if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
    if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 0.9) end
end

local function Texto(padre, fuente, tamano, color)
    local fs = padre:CreateFontString(nil, 'OVERLAY', fuente)
    local letra, _, estilo = fs:GetFont()
    if letra then fs:SetFont(letra, tamano, estilo) end
    fs:SetJustifyH('LEFT')
    Tinta(fs, color or TINTA)
    return fs
end

local FONDO = {
    bgFile = 'Interface\\Tooltips\\UI-Tooltip-Background', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
    tile = true, tileSize = 16, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 },
}
local BORDE_BARRA = { edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border', edgeSize = 9 }

local function Barra(padre, ancho, alto)
    local b = CreateFrame('StatusBar', nil, padre)
    b:SetWidth(ancho); b:SetHeight(alto)
    b:SetStatusBarTexture('Interface\\TargetingFrame\\UI-StatusBar')
    local f = b:CreateTexture(nil, 'BACKGROUND')
    f:SetAllPoints()
    f:SetTexture(0, 0, 0, 0.65)
    local borde = CreateFrame('Frame', nil, b)
    borde:SetPoint('TOPLEFT', -3, 3)
    borde:SetPoint('BOTTOMRIGHT', 3, -3)
    borde:SetBackdrop(BORDE_BARRA)
    borde:SetBackdropBorderColor(0.6, 0.55, 0.42, 1)
    b.texto = borde:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    b.texto:SetPoint('CENTER', 0, 0)
    return b
end

local function PonerBarra(b, l, rojo, verde, azul)
    local maximo = math.max(1, l.maximo)
    b:SetMinMaxValues(0, maximo)
    b:SetValue(math.min(l.rango, maximo))
    b:SetStatusBarColor(rojo, verde, azul)
    local mas = ''
    if l.mas > 0 then mas = ' |cff20ff20+ ' .. l.mas .. '|r' elseif l.mas < 0 then mas = ' |cffff4040- ' .. -l.mas .. '|r' end
    b.texto:SetText(l.rango .. mas .. ' / ' .. l.maximo)
end

local function BotonHechizo(padre, ancho)
    local b = CreateFrame('Button', nil, padre)
    b:SetWidth(ancho); b:SetHeight(38)
    b:RegisterForClicks('LeftButtonUp')
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetWidth(34); b.icono:SetHeight(34)
    b.icono:SetPoint('LEFT', 2, 0)
    b.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.marco = b:CreateTexture(nil, 'OVERLAY')
    b.marco:SetTexture('Interface\\AddOns\\RetailUI\\Textures\\Libro\\MarcoIcono')
    b.marco:SetPoint('TOPLEFT', b.icono, -12, 3)
    b.marco:SetPoint('BOTTOMRIGHT', b.icono, 3, -8)
    b.luz = b:CreateTexture(nil, 'OVERLAY')
    b.luz:SetTexture('Interface\\Buttons\\ButtonHilight-Square')
    b.luz:SetBlendMode('ADD')
    b.luz:SetAllPoints(b.icono)
    b.luz:Hide()
    b.nombre = Texto(b, 'GameFontNormal', 12, ORO)
    b.nombre:SetPoint('LEFT', b.icono, 'RIGHT', 8, 0)
    b.nombre:SetWidth(ancho - 46)
    b:SetScript('OnEnter', function(self)
        if not self.h then return end
        Cubrir(self)
        Ayuda(self)
    end)
    b:SetScript('OnLeave', function(self)
        -- Si el ratón pasó al botón protegido de encima, es él quien avisa al salir
        if not (seguro and seguro.sobre == self) then GameTooltip:Hide() end
    end)
    b:SetScript('OnClick', function()
        if Combate() then H.Aviso('en combate no se puede usar desde aquí.') end
    end)
    b:Hide()
    return b
end

local function PonerHechizos(c, lista)
    for k, b in ipairs(c.botones) do
        local h = lista[k]
        b.h = h
        if h then
            b.icono:SetTexture(h.icono)
            b.nombre:SetText(h.nombre)
            b:Show()
        else
            b:Hide()
        end
    end
end

local function Tarjeta(padre, y, alto)
    local c = CreateFrame('Frame', nil, padre)
    c:SetWidth(UTIL); c:SetHeight(alto)
    c:SetPoint('TOPLEFT', MARGEN, -y)
    c:SetBackdrop(FONDO)
    return c
end

-----------------------------------
-- Olvidar una profesión (con confirmación)

-- Se busca otra vez por el nombre: los números cambian al abrir y cerrar cabeceras
function Habilidades.Olvidar(nombre)
    for i = 1, GetNumSkillLines() do
        local n, cabecera, _, _, _, _, _, olvidable = GetSkillLineInfo(i)
        if n == nombre and not cabecera and olvidable then AbandonSkill(i) return true end
    end
end
StaticPopupDialogs['DF_OLVIDAR_PROFESION'] = {
    text = '¿Olvidar %s?\n\nPierdes todos sus puntos y sus recetas, y no se puede deshacer.',
    button1 = 'Olvidar',
    button2 = 'Cancelar',
    OnAccept = function(self) Habilidades.Olvidar(self.data) end,
    showAlert = 1, timeout = 0, whileDead = 1, hideOnEscape = 1,
}

-----------------------------------
-- Página 1: profesiones

local function Grande(padre, y)
    local c = Tarjeta(padre, y, ALTO_GRANDE)
    c.icono = c:CreateTexture(nil, 'ARTWORK')
    c.icono:SetWidth(70); c.icono:SetHeight(70)
    c.icono:SetPoint('LEFT', 18, 0)
    -- El dibujo del aro ocupa solo el centro de su textura
    c.aro = c:CreateTexture(nil, 'OVERLAY')
    c.aro:SetTexture(PIEDRA .. 'Aro')
    c.aro:SetWidth(144); c.aro:SetHeight(144)
    c.aro:SetPoint('CENTER', c.icono, 'CENTER', 0, 0)
    c.nombre = Texto(c, 'QuestTitleFont', 20, ORO)
    c.nombre:SetPoint('TOPLEFT', 112, -14)
    c.rango = Texto(c, 'GameFontHighlightSmall', 12)
    c.rango:SetPoint('TOPLEFT', c.nombre, 'BOTTOMLEFT', 0, -5)
    c.barra = Barra(c, 164, 14)
    c.barra:SetPoint('BOTTOMLEFT', 136, 17)
    c.botones = { BotonHechizo(c, 160), BotonHechizo(c, 160) }
    c.olvidar = CreateFrame('Button', nil, c)
    c.olvidar:SetWidth(18); c.olvidar:SetHeight(18)
    c.olvidar:SetPoint('RIGHT', c.barra, 'LEFT', -6, 0)
    c.olvidar:SetNormalTexture('Interface\\Buttons\\UI-GroupLoot-Pass-Up')
    c.olvidar:SetAlpha(0.75)
    c.olvidar:SetScript('OnEnter', function(self)
        self:SetAlpha(1)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText('Olvidar esta profesión', 1, 1, 1)
        GameTooltip:Show()
    end)
    c.olvidar:SetScript('OnLeave', function(self) self:SetAlpha(0.75); GameTooltip:Hide() end)
    c.olvidar:SetScript('OnClick', function()
        if not c.linea then return end
        local d = StaticPopup_Show('DF_OLVIDAR_PROFESION', c.linea.nombre)
        if d then d.data = c.linea.nombre end
    end)
    return c
end

local function PonerGrande(c, l, libro)
    c.linea = l
    if not l then
        c:SetBackdropColor(0, 0, 0, 0.25)
        c:SetBackdropBorderColor(0.4, 0.37, 0.3, 0.7)
        SetPortraitToTexture(c.icono, ICONO_VACIO)
        c.icono:SetAlpha(0.3)
        c.nombre:SetText('Sin profesión')
        Tinta(c.nombre, SUAVE)
        c.rango:SetText('Apréndela con un instructor de tu ciudad.')
        Tinta(c.rango, SUAVE)
        c.barra:Hide(); c.olvidar:Hide()
        PonerHechizos(c, {})
        return
    end
    local hechizos = Hechizos(l, libro)
    c:SetBackdropColor(0.16, 0.09, 0.03, 0.75)
    c:SetBackdropBorderColor(0.65, 0.55, 0.35, 1)
    c.icono:SetAlpha(1)
    if l.prof.clave and not l.prof.sinIcono then
        c.icono:SetTexture(ICONOS .. l.prof.clave)
    else
        SetPortraitToTexture(c.icono, hechizos[1] and hechizos[1].icono or ICONO_VACIO)
    end
    c.nombre:SetText(l.nombre)
    Tinta(c.nombre, ORO)
    c.rango:SetText(Rango(l.maximo))
    Tinta(c.rango, TINTA)
    PonerBarra(c.barra, l, 0.13, 0.6, 0.13)
    c.barra:Show()
    if l.olvidable then c.olvidar:Show() else c.olvidar:Hide() end
    PonerHechizos(c, hechizos)
    -- Uno solo, centrado; dos, uno sobre otro
    for k, b in ipairs(c.botones) do
        b:ClearAllPoints()
        b:SetPoint('LEFT', 314, hechizos[2] and (k == 1 and 22 or -22) or 0)
    end
end

local function Chica(padre, y)
    local c = Tarjeta(padre, y, ALTO_CHICA)
    c.nombre = Texto(c, 'QuestTitleFont', 15, ORO)
    c.nombre:SetPoint('TOPLEFT', 14, -8)
    c.rango = Texto(c, 'GameFontHighlightSmall', 10)
    c.rango:SetPoint('TOPLEFT', c.nombre, 'BOTTOMLEFT', 0, -1)
    c.barra = Barra(c, 136, 12)
    c.barra:SetPoint('BOTTOMLEFT', 14, 8)
    c.botones = { BotonHechizo(c, 138), BotonHechizo(c, 160) }
    c.botones[1]:SetPoint('LEFT', 174, 0)
    c.botones[2]:SetPoint('LEFT', 314, 0)
    return c
end

local function PonerChica(c, prof, l, libro)
    c.linea = l
    c.nombre:SetText(l and l.nombre or prof.titulo)
    Tinta(c.nombre, l and ORO or SUAVE)
    c.rango:SetText(l and Rango(l.maximo) or 'Aún no la has aprendido.')
    Tinta(c.rango, l and TINTA or SUAVE)
    c:SetBackdropColor(0.1, 0.07, 0.03, l and 0.5 or 0.2)
    c:SetBackdropBorderColor(0.5, 0.45, 0.33, l and 0.9 or 0.5)
    if l then
        PonerBarra(c.barra, l, 0.13, 0.6, 0.13)
        c.barra:Show()
    else
        c.barra:Hide()
    end
    PonerHechizos(c, l and Hechizos(l, libro) or {})
end

-----------------------------------
-- Página 2: armas, armaduras, idiomas...

local function PonerTitulo(h, k, texto, x, y, ancho)
    local t = h.titulos[k]
    if not t then
        t = { texto = Texto(h, 'QuestTitleFont', 16), linea = h:CreateTexture(nil, 'ARTWORK') }
        t.linea:SetTexture(PIEDRA .. 'Separador')
        t.linea:SetTexCoord(0.06, 1, 0.4, 0.6)
        t.linea:SetHeight(10)
        h.titulos[k] = t
    end
    t.texto:ClearAllPoints()
    t.texto:SetPoint('TOPLEFT', MARGEN + x, -y)
    t.texto:SetText(texto)
    t.linea:ClearAllPoints()
    t.linea:SetPoint('TOPLEFT', MARGEN + x - 4, -(y + 18))
    t.linea:SetWidth(ancho + 8)
    t.texto:Show(); t.linea:Show()
end

-- Al señalar: la descripción del juego de cada habilidad
local function ConAyuda(f)
    f:EnableMouse(true)
    f:SetScript('OnEnter', function(self)
        if not self.lineas then return end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(self.tituloAyuda or self.lineas[1].nombre, 1, 1, 1)
        for _, l in ipairs(self.lineas) do
            if self.tituloAyuda then GameTooltip:AddLine(l.nombre, 1, 0.82, 0) end
            if l.descripcion and l.descripcion ~= '' then GameTooltip:AddLine(l.descripcion, nil, nil, nil, true) end
        end
        GameTooltip:Show()
    end)
    f:SetScript('OnLeave', function() GameTooltip:Hide() end)
    return f
end

local MEDIA, SALTO = 228, 246 -- dos columnas

local function FilaBarra(h, k)
    local f = h.barras[k]
    if not f then
        f = ConAyuda(CreateFrame('Frame', nil, h))
        f:SetWidth(MEDIA)
        f.nombre = Texto(f, 'GameFontHighlightSmall', 12)
        f.nombre:SetPoint('TOPLEFT', 0, 0)
        f.barra = Barra(f, MEDIA - 6, 10)
        f.barra:SetPoint('TOPLEFT', 3, -17)
        h.barras[k] = f
    end
    f:Show()
    return f
end

local function Parrafo(h, k)
    local f = h.parrafos[k]
    if not f then
        f = ConAyuda(CreateFrame('Frame', nil, h))
        f:SetWidth(MEDIA); f:SetHeight(34)
        f.texto = Texto(f, 'GameFontHighlight', 12)
        f.texto:SetPoint('TOPLEFT', 0, 0)
        f.texto:SetWidth(MEDIA)
        h.parrafos[k] = f
    end
    f:Show()
    return f
end

local ALTO_TITULO, ALTO_TEXTOS = 40, 70
local function DibujarOtras(h, secciones)
    local conBarras, conTexto, filas = {}, {}, 0
    for _, s in ipairs(secciones) do
        if s.barras then
            conBarras[#conBarras + 1] = s
            filas = filas + math.ceil(#s.lineas / 2)
        else
            conTexto[#conTexto + 1] = s
        end
    end
    -- Los títulos y los textos ocupan siempre lo mismo; las barras se reparten el resto
    local libre = FONDO_UTIL - 34 - #conBarras * ALTO_TITULO - math.ceil(#conTexto / 2) * ALTO_TEXTOS
    local paso = math.max(29, math.min(40, math.floor(libre / math.max(1, filas))))
    local y, nt, nb = 34, 0, 0
    for _, s in ipairs(conBarras) do
        nt = nt + 1
        PonerTitulo(h, nt, s.titulo, 0, y, UTIL)
        y = y + ALTO_TITULO - 8
        for k, l in ipairs(s.lineas) do
            nb = nb + 1
            local f = FilaBarra(h, nb)
            f:SetHeight(paso)
            f:ClearAllPoints()
            f:SetPoint('TOPLEFT', MARGEN + ((k - 1) % 2) * SALTO, -(y + math.floor((k - 1) / 2) * paso))
            f.nombre:SetText(l.nombre)
            -- Dorada la que ya está al tope: así se ven de un vistazo las que faltan
            if l.rango >= l.maximo then PonerBarra(f.barra, l, 0.7, 0.52, 0.1) else PonerBarra(f.barra, l, 0.2, 0.38, 0.75) end
            f.lineas = { l }
        end
        y = y + math.ceil(#s.lineas / 2) * paso + 8
    end
    for k, s in ipairs(conTexto) do
        local x = ((k - 1) % 2) * SALTO
        nt = nt + 1
        PonerTitulo(h, nt, s.titulo, x, y, MEDIA)
        local f = Parrafo(h, k)
        f:ClearAllPoints()
        f:SetPoint('TOPLEFT', MARGEN + x, -(y + ALTO_TITULO - 8))
        local nombres = {}
        for n, l in ipairs(s.lineas) do
            nombres[n] = l.nombre .. ((s.conNumero and l.maximo > 1) and (' ' .. l.rango) or '')
        end
        f.texto:SetText(table.concat(nombres, ', '))
        f.lineas, f.tituloAyuda = s.lineas, s.titulo
        if k % 2 == 0 then y = y + ALTO_TEXTOS end
    end
    for i = nt + 1, #h.titulos do h.titulos[i].texto:Hide(); h.titulos[i].linea:Hide() end
    for i = nb + 1, #h.barras do h.barras[i]:Hide() end
    for i = #conTexto + 1, #h.parrafos do h.parrafos[i]:Hide() end
end

-----------------------------------
-- La ventana

local otras = false -- contraída: se mira la segunda página

local function Corta() return DF.Contraida and DF.Contraida.Activa() end

local function Hoja(v, espejo)
    local h = CreateFrame('Frame', nil, v)
    h:SetWidth(PAG); h:SetHeight(PAG)
    local f = h:CreateTexture(nil, 'BACKGROUND')
    f:SetTexture(PIEDRA .. 'Hoja')
    if espejo then f:SetTexCoord(1, 0, 0, 1) end
    f:SetAllPoints()
    return h
end

local function Medir(v)
    Soltar()
    local p, o = v.profesiones, v.otras
    o:ClearAllPoints()
    if Corta() then
        o:SetPoint('TOPLEFT', LADO, -ARRIBA)
        if otras then p:Hide(); o:Show() else o:Hide(); p:Show() end
        p.boton:Show(); o.boton:Show()
    else
        o:SetPoint('TOPLEFT', LADO + PAG + LOMO, -ARRIBA)
        p:Show(); o:Show()
        p.boton:Hide(); o.boton:Hide()
    end
end

local function Dibujar(v)
    if not v or not v:IsShown() then return end
    Soltar()
    local d, libro = Leer(), Libro()
    local p = v.profesiones
    for k, c in ipairs(p.grandes) do PonerGrande(c, d.principales[k], libro) end
    for k, prof in ipairs(SECUNDARIAS) do PonerChica(p.chicas[k], prof, d.secundarias[prof.clave], libro) end
    DibujarOtras(v.otras, d.secciones)
end

local function Crear(v)
    local p, o = Hoja(v, true), Hoja(v)
    v.profesiones, v.otras = p, o
    p:SetPoint('TOPLEFT', LADO, -ARRIBA)
    p.titulos = {}
    o.titulos, o.barras, o.parrafos = {}, {}, {}
    PonerTitulo(p, 1, 'Profesiones', 0, 34, UTIL)
    p.grandes = { Grande(p, 64), Grande(p, 173) }
    p.chicas = {}
    for k in ipairs(SECUNDARIAS) do p.chicas[k] = Chica(p, 284 + (k - 1) * 67) end
    local function Cambiar(valor)
        return function()
            otras = valor
            if PlaySound then PlaySound('igAbiliityPageTurn') end -- así se llama en el juego
            Medir(v)
        end
    end
    p.boton = H.BotonTexto(p, 'Armas, idiomas y más  >', 180, Cambiar(true))
    p.boton:SetPoint('TOPRIGHT', -MARGEN, -492)
    o.boton = H.BotonTexto(o, '<  Profesiones', 130, Cambiar(false))
    o.boton:SetPoint('TOPLEFT', MARGEN, -492)
    v:SetScript('OnHide', Soltar)
end

-- PersonajeListas la usa en lugar de su lista
Listas.LISTAS.habilidades.propia = {
    Crear = Crear,
    Medir = Medir,
    Dibujar = Dibujar,
    AlMostrar = function(v) otras = false; Medir(v) end, -- la K empieza por las profesiones
}

-- Aprender o subir un hechizo de profesión
local eventos = CreateFrame('Frame')
eventos:RegisterEvent('SPELLS_CHANGED')
eventos:SetScript('OnEvent', function() Dibujar(_G['DFPersonajehabilidades']) end)
