-- Casa de subastas, pestaña Subastas: lo que tienes a la venta y donde has pujado, con el resumen por
-- objeto a la izquierda, como en Retail. Desde aquí se cancela, se vuelve a pujar o se compra, siempre
-- de una en una y con confirmación. «Comprobar precios» dice cuáles tienen a alguien por debajo.
-- La idea de buscar las rebajadas es de Auctionator; código propio.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas
local S = DF.Subastas
if not (S and S.Seccion) then return end

local FILAS = 20
local REINTENTOS, CADA = 5, 1 -- si faltan nombres por llegar, se vuelve a mirar cada segundo
local MUCHO = math.huge

local M = {}
S.Mias = M

local f
local vista = 'owner'                     -- 'owner' (tus subastas) o 'bidder' (tus pujas)
local datos = { owner = {}, bidder = {} } -- lo último leído
local totales = { owner = 0, bidder = 0 } -- cuántas dice el servidor
local filtro                              -- clave del objeto elegido en el resumen
local elegida
local precios = {}                        -- [clave] = lo más barato de los demás, por unidad; false si nadie más
local comprobando, faltan, espera = nil, 0, 0
local sesion                              -- la visita al subastador a la que pertenecen los precios
local estado = ''                         -- aviso pasajero; si no hay, se ve la cuenta

local function Sonido() if PlaySound then PlaySound('igMainMenuOptionCheckBoxOn') end end
local function Rojo(t) return '|cffff2020' .. t .. '|r' end
local function Verde(t) return '|cff20ff20' .. t .. '|r' end
local function Gris(t) return '|cff909090' .. t .. '|r' end

-----------------------------------
-- Qué se dice de cada una

-- El precio por unidad de quien vende más barato que esta; nil si no lo hay o no se sabe
local function Rebajada(a)
    local otro = precios[a.clave]
    if a.vendida or a.compra <= 0 or not otro then return end
    if otro < a.compra / a.cantidad then return otro end
end

local function Situacion(a)
    if vista == 'bidder' then return a.mejor and Verde('Vas ganando') or Rojo('Superada') end
    if a.vendida then return Verde('Vendida') end
    local otro = Rebajada(a)
    if otro then return Rojo('Hay a ') .. S.Dinero(otro) end
    if a.puja > 0 then return 'Con pujas' end
    if a.compra > 0 and precios[a.clave] ~= nil then return Verde('La más barata') end
    return Gris('Sin pujas')
end

-- El tiempo de una vendida es lo que tarda en llegar el dinero, en segundos
local function Tiempo(a)
    if not a.vendida then return S.TIEMPOS[a.tiempo] or '' end
    return 'Cobro ' .. math.max(1, math.ceil((a.tiempo or 0) / 60)) .. ' min'
end

local function Orden(a)
    if vista == 'bidder' then return a.mejor and 1 or 0 end
    return a.vendida and 0 or Rebajada(a) and 1 or a.puja > 0 and 2 or 3
end

local function Comparar(p, q, orden)
    local a, b = p.a, q.a
    local x, y
    if orden == 'puja' then x, y = math.max(a.puja, a.minima), math.max(b.puja, b.minima)
    elseif orden == 'compra' then x, y = a.compra > 0 and a.compra or MUCHO, b.compra > 0 and b.compra or MUCHO
    elseif orden == 'tiempo' then x, y = a.tiempo or 0, b.tiempo or 0
    elseif orden == 'estado' then x, y = Orden(a), Orden(b) end
    if x and x ~= y then return x < y end
    if a.nombre ~= b.nombre then return a.nombre < b.nombre end
    return p.firma < q.firma
end

-----------------------------------
-- Pintar

local function Cuenta()
    if vista == 'bidder' then
        local superadas = 0
        for _, a in ipairs(datos.bidder) do if not a.mejor then superadas = superadas + 1 end end
        return ('%d pujas%s'):format(#datos.bidder, superadas > 0 and ', ' .. superadas .. ' superadas' or '')
    end
    local venta, vendidas, pide, cobra = 0, 0, 0, 0
    for _, a in ipairs(datos.owner) do
        if a.vendida then vendidas, cobra = vendidas + 1, cobra + a.puja else venta, pide = venta + 1, pide + a.compra end
    end
    local t = ('%d a la venta por %s'):format(venta, S.Dinero(pide))
    if vendidas > 0 then t = t .. ('   %d vendidas por %s'):format(vendidas, S.Dinero(cobra)) end
    return t
end

local function PintarBotones()
    if not f then return end
    local a = elegida and elegida.a
    local libre = a and not S.Ocupado() and not S.Operando()
    local mias = vista == 'owner'
    for _, b in ipairs({ f.pujar, f.comprar }) do if mias then b:Hide() else b:Show() end end
    for _, b in ipairs({ f.cancelar, f.comprobar }) do if mias then b:Show() else b:Hide() end end
    if libre and mias and not a.vendida then f.cancelar:Enable() else f.cancelar:Disable() end
    if libre and not mias and a.compra > 0 and a.compra <= GetMoney() then f.comprar:Enable() else f.comprar:Disable() end
    local puja = a and S.SiguientePuja(a) or 0
    if libre and not mias and not a.mejor and puja <= GetMoney() and (a.compra == 0 or puja < a.compra) then f.pujar:Enable() else f.pujar:Disable() end
    f.comprobar:SetText(comprobando and 'Parar' or 'Comprobar precios')
    if S.Operando() or (not comprobando and #datos.owner == 0) then f.comprobar:Disable() else f.comprobar:Enable() end
    f.estado:SetText(estado ~= '' and estado or Cuenta())
end

local TODAS = {}
local function Resumen()
    local lista, por = {}, {}
    for _, a in ipairs(datos[vista]) do
        local g = por[a.clave]
        if not g then
            g = { clave = a.clave, nombre = a.nombre, icono = a.icono, calidad = a.calidad, enlace = a.enlace, n = 0 }
            por[a.clave] = g
            lista[#lista + 1] = g
        end
        g.n = g.n + 1
        if Rebajada(a) or (vista == 'bidder' and not a.mejor) then g.alerta = true end
    end
    table.sort(lista, function(a, b)
        if a.nombre ~= b.nombre then return a.nombre < b.nombre end
        return a.clave < b.clave
    end)
    if filtro and not por[filtro] then filtro = nil end -- ya no queda ninguna de ese
    TODAS.n = #datos[vista]
    table.insert(lista, 1, TODAS)
    return lista, filtro and por[filtro] or TODAS
end

function M.Pintar()
    if not f then return end
    f.resumen.datos, f.resumen.elegido = Resumen()
    f.resumen:Pintar()
    local visibles = {}
    for _, a in ipairs(datos[vista]) do
        if not filtro or a.clave == filtro then visibles[#visibles + 1] = a end
    end
    local firma = elegida and elegida.firma
    elegida = nil
    f.lista.datos = S.Agrupar(visibles)
    for _, r in ipairs(f.lista.datos) do if r.firma == firma then elegida = r end end
    f.lista.elegido = elegida
    f.lista:Ordenar()
    if #visibles > 0 then
        f.lista.vacio:SetText('')
    elseif totales[vista] > 0 then
        f.lista.vacio:SetText('Cargando...')
    else
        f.lista.vacio:SetText(vista == 'owner' and 'No tienes nada a la venta.' or 'No has pujado por nada.')
    end
    for _, p in ipairs(f.vistas) do S.PintarPestana(p, p.vista == vista, true) end
    PintarBotones()
end

local function Leer(tipo)
    local n
    datos[tipo], totales[tipo], n = S.LeerLista(tipo)
    -- Los objetos que el juego aún no conoce llegan sin nombre: se vuelve a mirar en un momento
    if #datos[tipo] < n and faltan < REINTENTOS then
        faltan, espera = faltan + 1, CADA
        f.repaso:Show()
    end
end

-- El juego avisa cuando cambian tus subastas o tus pujas
function S.AlCambiarLista(tipo)
    if not (f and f:IsVisible()) then return end
    faltan = 0
    Leer(tipo)
    if tipo == vista then M.Pintar() end
end

function M.Pedir()
    GetOwnerAuctionItems(0)
    GetBidderAuctionItems(0)
end

function M.Ver(tipo)
    if S.Operando() or tipo == vista then return end
    S.Parar()
    vista, filtro, elegida, estado = tipo, nil, nil, ''
    f.lista.orden, f.lista.alReves = 'estado', false
    f.lista:Arriba(); f.resumen:Arriba()
    M.Pintar()
end

-----------------------------------
-- ¿Alguien vende más barato?

-- Lee las subastas de cada objeto tuyo, uno detrás de otro
function M.Comprobar()
    if comprobando then S.Parar() return end
    if S.Operando() then return end
    local cola, visto = {}, {}
    for _, a in ipairs(datos.owner) do
        if not a.vendida and a.compra > 0 and not visto[a.clave] then
            visto[a.clave] = true
            cola[#cola + 1] = a
        end
    end
    if #cola == 0 then return end
    local function Acabar(texto)
        comprobando = nil
        estado = texto
        M.Pintar()
    end
    local function Siguiente(k)
        local a = cola[k]
        if not a then
            local rebajadas = 0
            for _, b in ipairs(datos.owner) do if Rebajada(b) then rebajadas = rebajadas + 1 end end
            return Acabar(rebajadas > 0 and Rojo(rebajadas .. ' con alguien más barato') or Verde('Nadie vende más barato que tú'))
        end
        local menor
        comprobando = true
        estado = ('Comprobando %d de %d: %s'):format(k, #cola, a.nombre)
        S.Pedir({ nombre = GetItemInfo(a.id or 0) or a.nombre }, 0, nil, function(pagina)
            for _, b in ipairs(pagina) do
                if b.clave == a.clave and not b.mia and b.compra > 0 then
                    local u = b.compra / b.cantidad
                    if not menor or u < menor then menor = u end
                end
            end
        end, function(motivo)
            if motivo ~= 'fin' then
                return Acabar(motivo == 'sinrespuesta' and 'El servidor no responde.' or motivo == 'parada' and 'Comprobación parada.' or '')
            end
            precios[a.clave] = menor or false
            M.Pintar()
            Siguiente(k + 1)
        end)
        PintarBotones()
    end
    Siguiente(1)
end

-----------------------------------
-- Cancelar, pujar y comprar

function M.Operar(modo)
    if not elegida then return end
    estado = ''
    local r, tipo, hechas = elegida, vista, 0
    S.AbrirDialogo(r.iguales[1], modo, function(a, _, importe)
        hechas = hechas + 1
        if modo == 'puja' then
            a.puja, a.mejor = importe, true
        else
            for i, b in ipairs(datos[tipo]) do if b == a then table.remove(datos[tipo], i) break end end
        end
        table.remove(r.iguales, 1)
        M.Pintar()
        if modo == 'puja' then GetBidderAuctionItems(0) return end
        local quedan = #r.iguales
        if quedan > 0 then
            return r.iguales[1], ('%s: %d. Queda%s %d igual%s.'):format(modo == 'cancelar' and 'Canceladas' or 'Compradas', hechas,
                quedan == 1 and '' or 'n', quedan, quedan == 1 and '' or 'es')
        end
    end)
end

-----------------------------------
-- Montar la pestaña

local function Crear(marco)
    f = marco
    M.Marco = f
    f.vistas = {}
    for i, v in ipairs({ { 'owner', 'Subastas' }, { 'bidder', 'Pujas' } }) do
        local p = S.CrearPestana(f, v[2], 100)
        p.vista = v[1]
        p:SetPoint('BOTTOMLEFT', f, 'TOPLEFT', 180 + (i - 1) * (p.texto and 88 or 104), -74)
        p:SetScript('OnClick', function() Sonido(); M.Ver(v[1]) end)
        f.vistas[i] = p
    end
    f.releer = H.BotonTexto(f, 'Actualizar', 90, function() Sonido(); estado = ''; M.Pedir() end, 'Volver a pedir la lista')
    f.releer:SetPoint('TOPRIGHT', -14, -40)
    f.comprobar = H.BotonTexto(f, 'Comprobar precios', 140, function() Sonido(); M.Comprobar() end,
        'Busca si alguien vende más barato que tú')
    f.comprobar:SetPoint('RIGHT', f.releer, 'LEFT', -6, 0)

    f.resumen = S.CrearLista(f, 'DFSubastasResumen', {
        { titulo = 'Objeto', ancho = 142, icono = true, texto = function(g)
            if g == TODAS then return 'Todas (' .. g.n .. ')' end
            return S.Color(g.calidad) .. g.nombre .. '|r' .. (g.alerta and Rojo(' !') or '')
        end },
    }, FILAS)
    f.resumen:SetPoint('TOPLEFT', 8, -95)
    f.resumen.alClic = function(g)
        if S.Operando() then return end
        Sonido()
        filtro = g.clave
        f.lista:Arriba()
        M.Pintar()
    end

    f.lista = S.CrearLista(f, 'DFSubastasMias', {
        { titulo = 'Nombre', ancho = 185, orden = 'nombre', icono = true, texto = function(r)
            local n = r.a.cantidad > 1 and ' x' .. r.a.cantidad or ''
            local veces = #r.iguales > 1 and #r.iguales .. ' de ' or ''
            if r.a.vendida then return Gris(veces .. r.a.nombre .. n) end
            return veces .. S.Color(r.a.calidad) .. r.a.nombre .. '|r' .. n
        end },
        { titulo = 'Puja', ancho = 105, orden = 'puja', derecha = true, texto = function(r)
            return r.a.puja > 0 and S.Dinero(r.a.puja) or Gris('desde ') .. S.Dinero(r.a.minima)
        end },
        { titulo = 'Compra', ancho = 105, orden = 'compra', derecha = true,
            texto = function(r) return r.a.compra > 0 and not r.a.vendida and S.Dinero(r.a.compra) or '' end },
        { titulo = 'Tiempo', ancho = 75, orden = 'tiempo', texto = function(r) return Tiempo(r.a) end },
        { titulo = 'Estado', ancho = 120, orden = 'estado', texto = function(r) return Situacion(r.a) end },
    }, FILAS)
    f.lista:SetPoint('TOPLEFT', 178, -95)
    f.lista.orden, f.lista.comparar = 'estado', Comparar
    f.lista.alClic = function(r)
        Sonido()
        elegida, f.lista.elegido = r, r
        f.lista:Pintar()
        PintarBotones()
    end

    f.cancelar = S.BotonRojo(f, 'Cancelar subasta', 150, function() Sonido(); M.Operar('cancelar') end)
    f.cancelar:SetPoint('BOTTOMRIGHT', -8, 5)
    f.comprar = S.BotonRojo(f, 'Comprar', 100, function() Sonido(); M.Operar('compra') end)
    f.comprar:SetPoint('BOTTOMRIGHT', -8, 5)
    f.pujar = S.BotonRojo(f, 'Pujar', 100, function() Sonido(); M.Operar('puja') end)
    f.pujar:SetPoint('RIGHT', f.comprar, 'LEFT', -4, 0)
    f.estado = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    f.estado:SetPoint('BOTTOMLEFT', 182, 11)
    f.estado:SetWidth(400); f.estado:SetHeight(12); f.estado:SetJustifyH('LEFT')

    f.repaso = CreateFrame('Frame', nil, f)
    f.repaso:Hide()
    f.repaso:SetScript('OnUpdate', function(self, pasado)
        espera = espera - pasado
        if espera > 0 then return end
        self:Hide()
        Leer('owner'); Leer('bidder')
        M.Pintar()
    end)
end

S.Seccion('subastas', {
    titulo = 'Subastas', ventana = 'Subastas', Crear = Crear, Botones = PintarBotones,
    AlMostrar = function()
        if sesion ~= S.sesion then sesion, precios, estado = S.sesion, {}, '' end
        faltan = 0
        M.Pedir()
        Leer('owner'); Leer('bidder')
        M.Pintar()
    end,
})
