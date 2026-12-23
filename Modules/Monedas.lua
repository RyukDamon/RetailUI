-- Pestaña Monedas como la de Retail, sobre piedra, y con el reparto entre tus personajes:
--  * Secciones con su barra; cada moneda con su cantidad, su icono y una marca si se
--    muestra en la mochila (Shift+clic en la moneda, o clic en su marca, para ponerla o quitarla, hasta 5).
--  * Las de expansiones anteriores van al final, en «Antiguas», separadas por expansión.
--  * Clic derecho: mochila y «No las uso» (la sección del juego para las que no usas).
--  * Arriba se elige entre lo de este personaje y lo de toda la cuenta.
--  * Clic en una moneda: quién la tiene. Con las ventanas contraídas se despliega debajo;
--    expandidas, se ve en la página de la derecha.
-- Los datos son de MonedasCuenta.lua y las piezas de Paginas.lua. Necesita también
-- PersonajeListas.lua; si se quita, vuelve la lista sencilla de monedas.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Personaje, Listas, Cuenta, P = DF.Personaje, DF.PersonajeListas, DF.MonedasCuenta, DF.Paginas
if not (Personaje and Listas and Cuenta and P) then return end
local H = DF.Herramientas

local Monedas = {}
DF.Monedas = Monedas

local ICONO_ORO = 'Interface\\Icons\\INV_Misc_Coin_01'
-- La mochila del addon guarda la elección; sin ella vale la del juego, con su tope
local Mochila = DF.Mochila and DF.Mochila.ElegirMoneda and DF.Mochila
local MAX_JUEGO = MAX_WATCHED_TOKENS or 3
local MAX_MOCHILA = Mochila and Mochila.MAXIMO_MONEDAS or MAX_JUEGO
local ANCHO, MARGEN = P.ANCHO, P.MARGEN
local ALTO_SECCION, ALTO_FILA, ALTO_PJ, ALTO_PJ_GRANDE = 26, 28, 20, 36
local TINTA, SUAVE, ORO, BLANCO = P.TINTA, P.SUAVE, P.ORO, P.BLANCO
local Tinta, Texto, Caja, Corta = P.Tinta, P.Texto, P.Caja, P.Corta

-- Monedas de expansiones anteriores (número de su objeto). Las del servidor no se tocan
local ANTIGUAS = {
    { titulo = 'Burning Crusade', monedas = { 29434, 29024 } },    -- Insignia de justicia, marca del Ojo de la Tormenta
    { titulo = 'Clásico', monedas = { 20560, 20559, 20558 } },      -- marcas de Alterac, Arathi y Grito de Guerra
}
local EXPANSION = {}
for k, e in ipairs(ANTIGUAS) do for _, id in ipairs(e.monedas) do EXPANSION[id] = k end end

local elegida = false         -- clave de la moneda desplegada
local deCuenta = false        -- la lista enseña la suma de todos los personajes
local antiguasAbiertas = false

-----------------------------------
-- Datos

local function Cifra(clave, n)
    if clave ~= 'oro' then return P.Miles(n) end
    return GetCoinTextureString and GetCoinTextureString(n) or P.Miles(math.floor(n / 10000))
end

-- Secciones: { titulo, indice, plegada, filas = { { clave, nombre, icono, cantidad, indice, marcada, sinUso } } }
-- La de «Antiguas» lleva grupos = { { titulo, filas } } en vez de filas
local function Leer()
    local secciones, porNombre, vistas = {}, {}, {}
    local s
    local function Seccion(titulo, indice, plegada)
        s = { titulo = titulo, indice = indice, plegada = plegada, filas = {} }
        secciones[#secciones + 1] = s
        porNombre[titulo] = s
        return s
    end
    for i = 1, GetCurrencyListSize and GetCurrencyListSize() or 0 do
        local nombre, cabecera, abierta, sinUso, marcada, cantidad, especial, icono, id = GetCurrencyListInfo(i)
        if cabecera then
            Seccion(nombre, i, not abierta)
        else
            local clave = Cuenta.Clave(especial, id) or nombre
            vistas[clave] = true
            if Mochila then marcada = Mochila.MonedaElegida(nombre) and true or false end
            if not s then Seccion('Monedas') end
            s.filas[#s.filas + 1] = { clave = clave, nombre = nombre, icono = Cuenta.Icono(clave, icono),
                cantidad = deCuenta and Cuenta.Total(clave) or cantidad or 0, indice = i, marcada = marcada, sinUso = sinUso }
        end
    end
    -- En toda la cuenta, también las que solo tienen los otros personajes
    if deCuenta then
        for _, m in ipairs(Cuenta.Conocidas()) do
            local total = not vistas[m.clave] and Cuenta.Total(m.clave) or 0
            if total > 0 then
                local titulo = m.categoria or 'Otras'
                local suya = porNombre[titulo] or Seccion(titulo)
                if not suya.plegada then
                    suya.filas[#suya.filas + 1] = { clave = m.clave, nombre = m.nombre, icono = m.icono, cantidad = total }
                end
            end
        end
    end
    -- Las antiguas salen de su sección (salvo de «No las uso», que eligió el jugador)
    local grupos, hay = {}, false
    for k, e in ipairs(ANTIGUAS) do grupos[k] = { titulo = e.titulo, filas = {} } end
    for _, sec in ipairs(secciones) do
        for k = #sec.filas, 1, -1 do
            local f = sec.filas[k]
            local e = EXPANSION[f.clave]
            if e and not f.sinUso then
                table.insert(grupos[e].filas, 1, table.remove(sec.filas, k))
                hay = true
            end
        end
    end
    for k = #secciones, 1, -1 do
        local sec = secciones[k]
        if #sec.filas == 0 and not sec.plegada and sec.indice then table.remove(secciones, k) end
    end
    if hay then
        local antiguas = { titulo = 'Antiguas', antiguas = true, plegada = not antiguasAbiertas, grupos = {} }
        for _, g in ipairs(grupos) do if #g.filas > 0 then antiguas.grupos[#antiguas.grupos + 1] = g end end
        secciones[#secciones + 1] = antiguas
    end
    return secciones
end
Monedas.Leer = Leer

local function EnMochila()
    local n = 0
    for i = 1, MAX_JUEGO do if GetBackpackCurrencyInfo and GetBackpackCurrencyInfo(i) then n = n + 1 end end
    return n
end

local Redibujar

local function Marcar(f)
    if not (f and f.indice and SetCurrencyBackpack) then return end
    local llena
    if Mochila then llena = Mochila.NumMonedas() >= MAX_MOCHILA else llena = EnMochila() >= MAX_MOCHILA end
    if not f.marcada and llena then
        H.Aviso('la mochila muestra hasta ' .. MAX_MOCHILA .. ' monedas; quita la marca de otra primero.')
        return
    end
    if Mochila then Mochila.ElegirMoneda(f.nombre, not f.marcada) end
    -- El juego sigue como mucho 3 (son las de su propia mochila)
    if f.marcada then
        SetCurrencyBackpack(f.indice, 0)
    elseif EnMochila() < MAX_JUEGO then
        SetCurrencyBackpack(f.indice, 1)
    end
    if PlaySound then PlaySound('igMainMenuOptionCheckBoxOn') end
    Redibujar()
end

local function SinUso(f)
    if not (f and f.indice and SetCurrencyUnused) then return end
    SetCurrencyUnused(f.indice, f.sinUso and 0 or 1)
    Redibujar()
end

-----------------------------------
-- Quitar un personaje de la cuenta (con confirmación)

StaticPopupDialogs['DF_QUITAR_PERSONAJE_MONEDAS'] = {
    text = '¿Quitar a %s de la lista de monedas?\n\nSolo deja de contarse aquí. Si entras otra vez con ese personaje, vuelve a aparecer.',
    button1 = 'Quitar',
    button2 = 'Cancelar',
    OnAccept = function(self)
        Cuenta.Quitar(self.data)
        Redibujar()
    end,
    timeout = 0, whileDead = 1, hideOnEscape = 1,
}

-----------------------------------
-- La lista

local ventana -- la pestaña (para el menú del clic derecho)

local function Elegir(clave)
    if elegida == clave and Corta() then elegida = false else elegida = clave end
    if PlaySound then PlaySound('igMainMenuOptionCheckBoxOn') end
    Redibujar()
end

local function Opciones(b)
    local f = b.f
    if not (f and f.indice and ventana) then return end
    ventana.menu:Abrir(b, {
        { texto = f.marcada and 'Quitar de la mochila' or 'Mostrar en la mochila', alClic = function() Marcar(f) end },
        { texto = f.sinUso and 'Devolver a su sección' or 'Mover a «No las uso»', alClic = function() SinUso(f) end, ayuda = function()
            GameTooltip:SetText('No las uso', 1, 1, 1)
            GameTooltip:AddLine('La sección del juego para las monedas que no usas. La guarda el servidor.', nil, nil, nil, true)
        end },
    })
end

local function CrearFila(padre)
    local b = CreateFrame('Button', nil, padre)
    b:SetWidth(ANCHO); b:SetHeight(ALTO_FILA)
    b:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    b.luz = b:CreateTexture(nil, 'BACKGROUND')
    b.luz:SetAllPoints()
    b.luz:SetTexture(0.55, 0.4, 0.1, 0.4)
    b.flecha = b:CreateTexture(nil, 'ARTWORK')
    b.flecha:SetWidth(14); b.flecha:SetHeight(14)
    b.icono = P.Icono(b, 20)
    b.icono:SetPoint('RIGHT', -32, 0)
    b.cantidad = Texto(b, 'GameFontHighlight', 13, BLANCO, 'RIGHT')
    b.nombre = Texto(b, 'GameFontHighlight', 13, BLANCO)
    b.nombre:SetPoint('RIGHT', b.cantidad, 'LEFT', -8, 0)
    -- Marca: se muestra en la mochila. Es un botón aparte de la fila
    b.marca = CreateFrame('Button', nil, b)
    b.marca:SetWidth(24); b.marca:SetHeight(24)
    b.marca:SetPoint('RIGHT', -4, 0)
    b.marca.visto = b.marca:CreateTexture(nil, 'ARTWORK')
    b.marca.visto:SetTexture('Interface\\Buttons\\UI-CheckBox-Check')
    b.marca.visto:SetAllPoints()
    b.marca:SetScript('OnClick', function() Marcar(b.f) end)
    b.marca:SetScript('OnEnter', function(self)
        if not b.f.marcada then self.visto:SetAlpha(0.6) end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(b.f.marcada and 'Quitar de la mochila' or 'Mostrar en la mochila', 1, 1, 1)
        GameTooltip:Show()
    end)
    b.marca:SetScript('OnLeave', function(self)
        if not b.f.marcada then self.visto:SetAlpha(0.12) end
        GameTooltip:Hide()
    end)
    b:SetScript('OnClick', function(self, boton)
        if boton == 'RightButton' then Opciones(self)
        elseif IsShiftKeyDown() and self.f.indice then Marcar(self.f)
        else Elegir(self.f.clave) end
    end)
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        if self.f.indice and GameTooltip.SetCurrencyToken then
            GameTooltip:SetCurrencyToken(self.f.indice)
        elseif type(self.f.clave) == 'number' then
            GameTooltip:SetHyperlink('item:' .. self.f.clave)
        else
            GameTooltip:SetText(self.f.nombre, 1, 1, 1)
        end
        GameTooltip:AddLine('Clic: ver qué personajes la tienen', 0.6, 0.6, 0.6)
        if self.f.indice then
            GameTooltip:AddLine(self.f.marcada and 'Shift+clic: quitar de la mochila' or 'Shift+clic: mostrar en la mochila', 0.6, 0.6, 0.6)
        end
        if self.f.indice then GameTooltip:AddLine('Clic derecho: más opciones', 0.6, 0.6, 0.6) end
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    return b
end

local function PonerFila(b, f, abierta, sangria)
    b.f = f
    b.flecha:ClearAllPoints()
    b.flecha:SetPoint('LEFT', 12 + sangria, 0)
    b.nombre:ClearAllPoints()
    b.nombre:SetPoint('LEFT', 32 + sangria, 0)
    b.nombre:SetPoint('RIGHT', b.cantidad, 'LEFT', -8, 0)
    b.nombre:SetText(f.nombre)
    b.cantidad:SetText(Cifra(f.clave, f.cantidad))
    b.cantidad:ClearAllPoints()
    local gris = f.cantidad == 0 and SUAVE or nil
    Tinta(b.cantidad, gris or BLANCO)
    if f.clave == 'oro' then -- su cifra ya lleva las monedas dibujadas
        b.cantidad:SetPoint('RIGHT', -10, 0)
        b.icono:Hide()
        Tinta(b.nombre, ORO)
    else
        b.cantidad:SetPoint('RIGHT', b.icono, 'LEFT', -7, 0)
        b.icono:SetTexture(f.icono)
        b.icono:Show()
        Tinta(b.nombre, gris or BLANCO)
    end
    if f.indice then
        b.marca.visto:SetAlpha(f.marcada and 1 or 0.12)
        b.marca:Show()
    else
        b.marca:Hide()
    end
    b.flecha:SetTexture(abierta and Corta() and 'Interface\\Buttons\\UI-MinusButton-Up' or 'Interface\\Buttons\\UI-PlusButton-Up')
    if Corta() then b.flecha:Show() else b.flecha:Hide() end
    if abierta then b.luz:Show() else b.luz:Hide() end
end

-- Personaje del reparto: en pequeño debajo de la moneda, o en grande a la derecha
local function ClicPersonaje(self, boton)
    if boton ~= 'RightButton' or not self.pj or self.pj.yo then return end
    local d = StaticPopup_Show('DF_QUITAR_PERSONAJE_MONEDAS', self.pj.nombre)
    if d then d.data = self.pj.nombre end
end
local function AyudaPersonaje(self)
    if not self.pj or self.pj.yo then return end
    GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
    GameTooltip:SetText(self.pj.nombre, 1, 1, 1)
    GameTooltip:AddLine('Lo que tenía la última vez que entraste.', nil, nil, nil, true)
    GameTooltip:AddLine('Clic derecho: quitarlo de la lista', 0.6, 0.6, 0.6)
    GameTooltip:Show()
end

local function CrearPersonaje(padre)
    local b = CreateFrame('Button', nil, padre)
    b:RegisterForClicks('RightButtonUp')
    b.nombre = Texto(b, 'GameFontHighlight', 12, BLANCO)
    b.nombre:SetPoint('LEFT', 14, 0)
    b.cantidad = Texto(b, 'GameFontHighlight', 12, BLANCO, 'RIGHT')
    b.cantidad:SetPoint('RIGHT', -14, 0)
    b:SetScript('OnClick', ClicPersonaje)
    b:SetScript('OnEnter', AyudaPersonaje)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    return b
end

local function CrearPersonajeGrande(padre)
    local b = CrearPersonaje(padre)
    b:SetWidth(ANCHO); b:SetHeight(ALTO_PJ_GRANDE - 4)
    Caja(b, 0, 0, 0, 0.45, P.BORDE)
    b.barra = CreateFrame('StatusBar', nil, b)
    b.barra:SetWidth(150); b.barra:SetHeight(10)
    b.barra:SetPoint('LEFT', 160, 0)
    b.barra:SetStatusBarTexture('Interface\\TargetingFrame\\UI-StatusBar')
    local f = b.barra:CreateTexture(nil, 'BACKGROUND')
    f:SetAllPoints()
    f:SetTexture(0, 0, 0, 0.65)
    return b
end

local function PonerPersonaje(b, pj, clave)
    b.pj = pj
    b.nombre:SetText(pj.nombre .. (pj.yo and ' |cffa0a0a0(tú)|r' or ''))
    Tinta(b.nombre, P.ColorClase(pj.clase))
    b.cantidad:SetText(pj.cantidad > 0 and Cifra(clave, pj.cantidad) or '-')
    Tinta(b.cantidad, pj.cantidad > 0 and BLANCO or SUAVE)
end

local function PonerTotal(b, texto, clave, n)
    b.pj = false
    b.nombre:SetText(texto)
    b.cantidad:SetText(Cifra(clave, n))
    Tinta(b.nombre, ORO); Tinta(b.cantidad, ORO)
end

-- Debajo de la moneda elegida (contraída). Devuelve lo que ocupa
local function Desplegar(d, clave, y)
    local l, total = Cuenta.Reparto(clave)
    local fuera = clave == 'oro' and Cuenta.OroFuera() or 0
    local caja = d:Tomar('caja', function(p)
        local c = CreateFrame('Frame', nil, p)
        c:SetWidth(ANCHO - 40)
        Caja(c, 0, 0, 0, 0.75, P.BORDE)
        c.linea = c:CreateTexture(nil, 'ARTWORK')
        c.linea:SetTexture(0.5, 0.44, 0.3, 0.8)
        c.linea:SetHeight(1)
        return c
    end)
    local function Renglon(k)
        local b = d:Tomar('personaje', CrearPersonaje)
        b:SetFrameLevel(caja:GetFrameLevel() + 2)
        b:SetWidth(ANCHO - 40); b:SetHeight(ALTO_PJ)
        b:ClearAllPoints()
        b:SetPoint('TOPLEFT', 20, -(y + 5 + (k - 1) * ALTO_PJ))
        return b
    end
    for k, pj in ipairs(l) do PonerPersonaje(Renglon(k), pj, clave) end
    local n = #l + 1
    PonerTotal(Renglon(n), 'Total', clave, total)
    if fuera > 0 then
        n = n + 1
        PonerTotal(Renglon(n), 'En otros reinos', clave, fuera)
    end
    local alto = n * ALTO_PJ + 10
    caja:SetHeight(alto)
    caja:ClearAllPoints()
    caja:SetPoint('TOPLEFT', 20, -y)
    caja.linea:ClearAllPoints()
    caja.linea:SetPoint('TOPLEFT', 12, -(5 + #l * ALTO_PJ))
    caja.linea:SetPoint('TOPRIGHT', -12, -(5 + #l * ALTO_PJ))
    return alto + 6
end

-- Grupo dentro de «Antiguas» (una expansión): texto dorado con una línea
local function CrearGrupo(padre)
    local b = CreateFrame('Frame', nil, padre)
    b:SetWidth(ANCHO); b:SetHeight(22)
    b.texto = Texto(b, 'GameFontNormal', 12, ORO)
    b.texto:SetPoint('LEFT', 24, 0)
    b.linea = b:CreateTexture(nil, 'ARTWORK')
    b.linea:SetTexture(0.5, 0.44, 0.3, 0.6)
    b.linea:SetHeight(1)
    b.linea:SetPoint('LEFT', b.texto, 'RIGHT', 8, 0)
    b.linea:SetPoint('RIGHT', -10, 0)
    return b
end

local function CrearSeccion(padre)
    local b = P.CrearSeccion(padre, ALTO_SECCION)
    b:SetScript('OnClick', function(self)
        local s = self.seccion
        if s.antiguas then
            antiguasAbiertas = not antiguasAbiertas
        elseif s.indice and ExpandCurrencyList then
            ExpandCurrencyList(s.indice, s.plegada and 1 or 0)
        end
        Redibujar()
    end)
    return b
end

local function DibujarLista(v, secciones, oro)
    local z = v.lista.zona
    local d, y = z.deposito, 0
    d:Empezar()
    local function Fila(f, sangria)
        local abierta = f.clave == v.vista
        local b = d:Tomar('fila', CrearFila)
        PonerFila(b, f, abierta, sangria or 0)
        b:ClearAllPoints()
        b:SetPoint('TOPLEFT', 0, -y)
        y = y + ALTO_FILA
        if abierta and Corta() then y = y + Desplegar(d, f.clave, y) end
    end
    Fila(oro)
    y = y + 6
    for _, s in ipairs(secciones) do
        local b = d:Tomar('seccion', CrearSeccion)
        b.seccion = s
        b.texto:SetText(s.titulo)
        b:Plegada(s.plegada)
        if s.indice or s.antiguas then b.signo:Show() else b.signo:Hide() end
        b:ClearAllPoints()
        b:SetPoint('TOPLEFT', 0, -y)
        y = y + ALTO_SECCION + 2
        if s.grupos and not s.plegada then
            for _, g in ipairs(s.grupos) do
                local t = d:Tomar('grupo', CrearGrupo)
                t.texto:SetText(g.titulo)
                t:ClearAllPoints()
                t:SetPoint('TOPLEFT', 0, -y)
                y = y + 22
                for _, f in ipairs(g.filas) do Fila(f, 12) end
            end
        end
        for _, f in ipairs(s.filas or {}) do Fila(f) end
        y = y + 4
    end
    d:Terminar()
    z:Alto(y)
end

-----------------------------------
-- La página de la derecha (expandida)

local function DibujarDetalle(v, f)
    local h = v.detalle
    local l, total, con = Cuenta.Reparto(f.clave)
    h.f = f
    h.icono:SetTexture(f.icono)
    h.nombre:SetText(f.nombre)
    h.resumen:SetText(Cifra(f.clave, total) .. ' en ' .. con .. (con == 1 and ' personaje' or ' personajes'))
    local z = h.zona
    local d, y = z.deposito, 0
    local mayor = math.max(1, l[1] and l[1].cantidad or 1)
    d:Empezar()
    for _, pj in ipairs(l) do
        local b = d:Tomar('personaje', CrearPersonajeGrande)
        PonerPersonaje(b, pj, f.clave)
        local c = P.ColorClase(pj.clase)
        b.barra:SetMinMaxValues(0, mayor)
        b.barra:SetValue(pj.cantidad)
        b.barra:SetStatusBarColor(c[1], c[2], c[3])
        b:ClearAllPoints()
        b:SetPoint('TOPLEFT', 0, -y)
        y = y + ALTO_PJ_GRANDE
    end
    local function Total(texto, n)
        local b = d:Tomar('total', CrearPersonaje)
        b:SetWidth(ANCHO); b:SetHeight(24)
        PonerTotal(b, texto, f.clave, n)
        b:ClearAllPoints()
        b:SetPoint('TOPLEFT', 0, -y)
        y = y + 24
    end
    Total('Total', total)
    local fuera = f.clave == 'oro' and Cuenta.OroFuera() or 0
    if fuera > 0 then Total('En otros reinos', fuera) end
    d:Terminar()
    z:Alto(y)
    if f.indice then
        h.mochila:SetChecked(f.marcada and 1 or nil)
        h.mochila:Show()
    else
        h.mochila:Hide()
    end
end

-----------------------------------
-- La ventana

local function NombreModo() return deCuenta and 'Toda la cuenta' or 'Solo ' .. (UnitName('player') or '') end

local function Medir(v)
    if Corta() then v.detalle:Hide() else v.detalle:Show() end
end

local function Dibujar(v)
    if not v or not v:IsShown() then return end
    Cuenta.Guardar()
    v.modo.texto:SetText(NombreModo())
    local oro = { clave = 'oro', nombre = 'Oro', icono = ICONO_ORO, cantidad = deCuenta and Cuenta.Total('oro') or GetMoney() }
    local secciones = Leer()
    -- Expandida siempre hay una a la derecha: si no se eligió ninguna, el oro
    local f = not Corta() and oro or nil
    for _, s in ipairs(secciones) do
        for _, otra in ipairs(s.filas or {}) do if otra.clave == elegida then f = otra end end
        for _, g in ipairs(s.grupos or {}) do
            for _, otra in ipairs(g.filas) do if otra.clave == elegida then f = otra end end
        end
    end
    if elegida == 'oro' then f = oro end
    v.vista = f and f.clave or false
    local enMochila = Mochila and Mochila.NumMonedas() or EnMochila()
    v.lista.cuenta:SetText('Mochila: ' .. enMochila .. ' de ' .. MAX_MOCHILA)
    DibujarLista(v, secciones, oro)
    if not Corta() then DibujarDetalle(v, f) end
end

function Redibujar() Dibujar(_G['DFPersonajemonedas']) end

local function Crear(v)
    ventana = v
    v.vista = false
    local h = P.Hoja(v, true)
    v.lista = h
    h:SetPoint('TOPLEFT', P.LADO, -P.ARRIBA)
    h.titulo = Texto(h, 'QuestTitleFont', 18)
    h.titulo:SetPoint('TOPLEFT', MARGEN, -32)
    h.titulo:SetText('Monedas')
    h.cuenta = Texto(h, 'GameFontHighlight', 12)
    h.cuenta:SetPoint('LEFT', h.titulo, 'RIGHT', 10, -1)
    -- Desplegable: este personaje o toda la cuenta
    local m = P.Desplegable(h, 200)
    v.modo = m
    v.menu = Personaje.CrearMenu(h, 220, 4)
    local function Modo(valor)
        return function()
            deCuenta = valor
            Redibujar()
        end
    end
    m:SetScript('OnClick', function()
        v.menu:Alternar(m, {
            { texto = 'Solo ' .. (UnitName('player') or ''), marcado = not deCuenta, alClic = Modo(false) },
            { texto = 'Toda la cuenta', marcado = deCuenta, alClic = Modo(true), ayuda = function()
                GameTooltip:SetText('Toda la cuenta', 1, 1, 1)
                GameTooltip:AddLine('La suma de tus personajes de este reino. Cada uno se apunta al entrar con él.', nil, nil, nil, true)
            end },
        })
    end)
    h.zona = P.Zona(h, 'DFMonedasLista', 60, 522)

    local o = P.Hoja(v)
    v.detalle = o
    o:SetPoint('TOPLEFT', P.LADO + P.PAG + P.LOMO, -P.ARRIBA)
    o.icono = P.Icono(o, 48)
    o.icono:SetPoint('TOPLEFT', MARGEN + 4, -36)
    o.marco = o:CreateTexture(nil, 'OVERLAY')
    o.marco:SetTexture('Interface\\AddOns\\RetailUI\\Textures\\Libro\\MarcoIcono')
    o.marco:SetPoint('TOPLEFT', o.icono, -17, 4)
    o.marco:SetPoint('BOTTOMRIGHT', o.icono, 4, -11)
    o.nombre = Texto(o, 'QuestTitleFont', 19, ORO)
    o.nombre:SetPoint('TOPLEFT', o.icono, 'TOPRIGHT', 14, -4)
    o.resumen = Texto(o, 'GameFontHighlight', 13)
    o.resumen:SetPoint('TOPLEFT', o.nombre, 'BOTTOMLEFT', 0, -5)
    P.Linea(o, MARGEN - 4, 98, ANCHO + 18)
    o.zona = P.Zona(o, 'DFMonedasDetalle', 114, 486)
    o.mochila = CreateFrame('CheckButton', 'DFMonedasMochila', o, 'UICheckButtonTemplate')
    o.mochila:SetWidth(24); o.mochila:SetHeight(24)
    o.mochila:SetPoint('TOPLEFT', MARGEN, -492)
    local t = _G['DFMonedasMochilaText']
    if t then t:SetText('Mostrar en la mochila (hasta ' .. MAX_MOCHILA .. ')') end
    o.mochila:SetScript('OnClick', function(self)
        Marcar(o.f)
        self:SetChecked(o.f.marcada and 1 or nil) -- si no se pudo, queda como estaba
    end)
end

-- PersonajeListas la usa en lugar de su lista
Listas.LISTAS.monedas.propia = {
    Crear = Crear,
    Medir = Medir,
    Dibujar = Dibujar,
    AlMostrar = function(v)
        elegida = false
        v.menu:Hide()
        Medir(v)
    end,
}
Cuenta.AlGuardar = Redibujar
