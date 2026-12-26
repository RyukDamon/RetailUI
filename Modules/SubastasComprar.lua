-- Casa de subastas, pestaña Comprar: categorías a la izquierda, buscador con filtros y resultados
-- agrupados por objeto, como en Retail. Al entrar en un objeto salen sus subastas por precio por
-- unidad, y desde ahí se compra o se puja, con confirmación y el total a la vista.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas
local S = DF.Subastas
if not S then return end

local PAGINAS = 20          -- páginas que se leen de una vez; luego, «Cargar más»
local PAUSA = 0.7           -- segundos entre compras: un doble clic no compra dos veces
local FILAS, FILAS_OBJETO = 20, 17
local FILAS_CAT, ALTO_CAT = 20, 21
local TIEMPOS = { '< 30 min', '< 2 h', '< 12 h', '< 48 h' }
local CONSEJO = 'Escribe un nombre o elige una categoría y pulsa Buscar.\n\nMayús y clic en un objeto de tus bolsas pone su nombre en el buscador.'

local C = {}
S.Comprar = C

local f                     -- la ventana
local filtros = {}          -- min, max, calidad, usable
local cat = {}              -- clase, sub, inv
local grupos = {}           -- [clave] = objeto con todas sus subastas
local lista = {}            -- los grupos en orden de llegada
local consulta              -- la última búsqueda
local siguiente             -- página por la que seguir, si quedaron más
local completa = false      -- ¿se leyó entera?
local abierto               -- el objeto que se está viendo
local elegida               -- la subasta elegida (con sus iguales)
local dialogo

local function Sonido() if PlaySound then PlaySound('igMainMenuOptionCheckBoxOn') end end
local function Color(calidad)
    local c = H.ColorCalidad and H.ColorCalidad(calidad) or ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[calidad]
    if not c then return '|cffffffff' end
    return ('|cff%02x%02x%02x'):format(c.r * 255 + 0.5, c.g * 255 + 0.5, c.b * 255 + 0.5)
end
local function Estado(texto) f.estado:SetText(texto or '') end

-----------------------------------
-- Agrupar por objeto

-- Nivel de objeto, solo del equipo (la columna «Niv» de Retail)
local function NivelObjeto(enlace)
    local _, _, _, nivel, _, _, _, _, lugar = GetItemInfo(enlace)
    if lugar and lugar ~= '' and lugar ~= 'INVTYPE_BAG' and lugar ~= 'INVTYPE_AMMO' then return nivel end
end

local function Juntar(a)
    local g = grupos[a.clave]
    if not g then
        g = { clave = a.clave, id = a.id, nombre = a.nombre, icono = a.icono, calidad = a.calidad, enlace = a.enlace,
            consulta = a.consulta, total = 0, subastas = {}, nivel = NivelObjeto(a.enlace) }
        grupos[a.clave] = g
        lista[#lista + 1] = g
    end
    g.subastas[#g.subastas + 1] = a
    return g
end

-- El más barato por unidad; si ninguna tiene precio de compra, la puja más baja
local function Cuentas(g)
    g.total, g.minimo, g.pujaMinima = 0, nil, nil
    for _, a in ipairs(g.subastas) do
        g.total = g.total + a.cantidad
        if a.compra > 0 then
            local u = a.compra / a.cantidad
            if not g.minimo or u < g.minimo then g.minimo = u end
        end
        local p = S.SiguientePuja(a) / a.cantidad
        if not g.pujaMinima or p < g.pujaMinima then g.pujaMinima = p end
    end
end

-- Las subastas idénticas van en una sola fila: «3 × 20»
local function Filas(g)
    local filas, por = {}, {}
    for _, a in ipairs(g.subastas) do
        local k = table.concat({ a.objeto, a.cantidad, a.minima, a.incremento, a.compra, a.puja, a.tiempo or 0,
            a.dueno or '?', a.mejor and 1 or 0 }, '|')
        local r = por[k]
        if not r then
            r = { firma = k, iguales = {}, icono = a.icono, enlace = a.enlace, a = a }
            por[k] = r
            filas[#filas + 1] = r
        end
        r.iguales[#r.iguales + 1] = a
    end
    return filas
end

-----------------------------------
-- Pintar

local MUCHO = math.huge
local function CompararGrupos(a, b, orden)
    local x, y
    if orden == 'precio' then
        x, y = a.minimo or MUCHO, b.minimo or MUCHO
        if x == y and x == MUCHO then x, y = a.pujaMinima, b.pujaMinima end
    elseif orden == 'total' then
        x, y = a.total, b.total
    elseif orden == 'nivel' then
        x, y = a.nivel or 0, b.nivel or 0
    end
    if x and x ~= y then return x < y end
    if a.nombre ~= b.nombre then return a.nombre < b.nombre end
    return a.clave < b.clave
end

local function CompararFilas(p, q, orden)
    local a, b = p.a, q.a
    local x, y
    if orden == 'puja' then x, y = S.SiguientePuja(a), S.SiguientePuja(b)
    elseif orden == 'compra' then x, y = a.compra > 0 and a.compra or MUCHO, b.compra > 0 and b.compra or MUCHO
    elseif orden == 'cantidad' then x, y = a.cantidad, b.cantidad
    elseif orden == 'tiempo' then x, y = a.tiempo or 0, b.tiempo or 0
    elseif orden == 'dueno' then x, y = a.dueno or '', b.dueno or '' end
    if x and x ~= y then return x < y end
    x = a.compra > 0 and a.compra / a.cantidad or MUCHO
    y = b.compra > 0 and b.compra / b.cantidad or MUCHO
    if x ~= y then return x < y end
    return p.firma < q.firma
end

local function PintarBotones()
    local a = elegida and elegida.a
    local libre = a and not a.mia and not S.Ocupado() and not S.Operando()
    if libre and a.compra > 0 and a.compra <= GetMoney() then f.comprar:Enable() else f.comprar:Disable() end
    local puja = a and S.SiguientePuja(a)
    if libre and not a.mejor and puja <= GetMoney() and (a.compra == 0 or puja < a.compra) then f.pujar:Enable() else f.pujar:Disable() end
    if a and a.mia then
        f.total:SetText('Es tuya')
    elseif a and a.compra > 0 then
        f.total:SetText('Total: ' .. S.Dinero(a.compra))
    elseif a then
        f.total:SetText('Solo puja: ' .. S.Dinero(puja))
    else
        f.total:SetText('')
    end
    f.buscar:SetText(S.Ocupado() and 'Parar' or 'Buscar')
    if siguiente and not abierto and not S.Ocupado() then f.mas:Show() else f.mas:Hide() end
end

local function PintarObjeto()
    local g = abierto
    local firma = elegida and elegida.firma
    elegida = nil
    f.objeto.datos = Filas(g)
    for _, r in ipairs(f.objeto.datos) do if r.firma == firma then elegida = r end end
    f.objeto.elegido = elegida
    f.objeto:Ordenar()
    f.cabecera.icono:SetTexture(g.icono)
    f.cabecera.nombre:SetText(Color(g.calidad) .. g.nombre .. '|r')
    f.cabecera.cuenta:SetText(('Disponible: |cffffffff%d|r%s'):format(g.total,
        g.minimo and '   Desde ' .. S.Dinero(g.minimo) .. ' por unidad' or ''))
    f.objeto.vacio:SetText(#g.subastas == 0 and not S.Ocupado() and 'Ya no queda ninguna a la venta.' or '')
    PintarBotones()
end

local function PintarResultados()
    f.resultados.datos = lista
    f.resultados:Ordenar()
    if #lista > 0 then
        f.resultados.vacio:SetText('')
    elseif S.Ocupado() then
        f.resultados.vacio:SetText('Buscando...')
    else
        f.resultados.vacio:SetText(consulta and 'No hay subastas que coincidan.' or CONSEJO)
    end
    PintarBotones()
end

function C.Actualizar()
    if not f then return end
    if abierto then
        f.resultados:Hide(); f.cabecera:Show(); f.objeto:Show()
        f.pujar:Show(); f.comprar:Show(); f.total:Show()
        PintarObjeto()
    else
        f.cabecera:Hide(); f.objeto:Hide(); f.resultados:Show()
        f.pujar:Hide(); f.comprar:Hide(); f.total:Hide()
        PintarResultados()
    end
end

-----------------------------------
-- Buscar

local MOTIVOS = {
    limite = 'Hay más subastas de las leídas.',
    parada = 'Búsqueda parada: faltan subastas por leer.',
    sinrespuesta = 'El servidor no responde. Prueba de nuevo en un momento.',
}

local function Progreso(info)
    Estado(('Leyendo página %d de %d...'):format(math.min(info.pagina + 1, info.paginas), info.paginas))
end

local function Leer(desde)
    siguiente, completa = nil, false
    S.Pedir(consulta, desde, PAGINAS, function(pagina, info)
        local tocados = {}
        for _, a in ipairs(pagina) do tocados[Juntar(a)] = true end
        for g in pairs(tocados) do Cuentas(g) end
        Progreso(info)
        if not abierto then PintarResultados() end
    end, function(motivo, info)
        completa = motivo == 'fin'
        if not completa and motivo ~= 'cerrada' then siguiente = info and info.siguiente or desde end
        Estado(MOTIVOS[motivo] or info and info.total .. ' subastas')
        C.Actualizar()
    end)
    C.Actualizar()
end

local function Consulta()
    local nombre = strtrim(f.texto:GetText() or '')
    return {
        nombre = nombre, min = filtros.min, max = filtros.max, calidad = filtros.calidad, usable = filtros.usable,
        clase = cat.clase, sub = cat.sub, inv = cat.inv,
    }
end

function C.Buscar()
    f.texto:ClearFocus()
    f.filtros:Hide()
    if S.Operando() then return end
    grupos, lista, abierto, elegida = {}, {}, nil, nil
    consulta = Consulta()
    f.resultados:Arriba()
    Estado('Buscando...')
    Leer(0)
end

-- Todas las subastas de un objeto: hay que leerlas todas, el servidor no las da por precio
function C.LeerObjeto()
    local g = abierto
    if not g or S.Operando() then return end
    local q = { nombre = GetItemInfo(g.id or 0) or g.nombre }
    local nuevas = {}
    Estado('Leyendo las subastas del objeto...')
    S.Pedir(q, 0, nil, function(pagina, info)
        for _, a in ipairs(pagina) do if a.clave == g.clave then nuevas[#nuevas + 1] = a end end
        Progreso(info)
    end, function(motivo, info)
        -- A medias solo se cambia si se leyó algo más de lo que había
        if motivo == 'fin' or #nuevas > #g.subastas then g.subastas = nuevas; Cuentas(g) end
        Estado(motivo ~= 'fin' and MOTIVOS[motivo] or info and #g.subastas .. ' subastas de este objeto')
        C.Actualizar()
    end)
    C.Actualizar()
end

function C.Abrir(g)
    abierto, elegida = g, nil
    f.objeto.orden, f.objeto.alReves = 'unidad', false
    f.objeto:Arriba()
    if completa then
        Estado(#g.subastas .. ' subastas de este objeto')
        C.Actualizar()
    else
        C.LeerObjeto() -- la búsqueda quedó cortada: puede haber más baratas sin leer
    end
end

function C.Atras()
    S.Parar()
    abierto, elegida = nil, nil
    Estado(completa and '' or MOTIVOS.limite)
    C.Actualizar()
end

-----------------------------------
-- Confirmar la compra o la puja

local FALLOS = {
    noesta = 'Ya no está: se vendió, terminó o cambió su precio.',
    cambio = 'La subasta cambió. Se busca otra vez...',
    dinero = 'No te alcanza el dinero.',
    importe = 'Esa puja no vale: tiene que llegar a la mínima y quedar por debajo del precio de compra.',
    sinrespuesta = 'El servidor no responde.',
    ocupado = 'Espera a que termine la operación anterior.',
}

local function Importe()
    local d = dialogo
    if d.modo == 'compra' then return d.a.compra end
    return MoneyInputFrame_GetCopper(d.puja) or 0
end

local function PintarDialogo()
    local d = dialogo
    local n = Importe()
    d.total:SetText('Total: ' .. S.Dinero(n))
    d.unidad:SetText(d.a.cantidad > 1 and S.Dinero(n / d.a.cantidad) .. ' por unidad' or '')
    local queda = GetMoney() - n
    d.queda:SetText(queda >= 0 and 'Te quedarán ' .. S.Dinero(queda) or '|cffff2020' .. FALLOS.dinero .. '|r')
    if d.lista and d.pausa <= 0 and queda >= 0 and n > 0 and not S.Operando() then d.si:Enable() else d.si:Disable() end
end

local function Preparar()
    local d = dialogo
    local vez = {}
    d.vez, d.lista = vez, false
    d.estado:SetText('Comprobando que sigue a la venta...')
    PintarDialogo()
    S.Preparar(d.a, d.modo, function(bien, motivo)
        if d.vez ~= vez or not d:IsShown() then return end -- el diálogo ya es de otra
        d.lista = bien
        d.estado:SetText(bien and (d.aviso or '') or '|cffff2020' .. (FALLOS[motivo] or 'No se pudo comprobar.') .. '|r')
        PintarDialogo()
        PintarBotones()
    end)
end

-- Quita del objeto la subasta comprada; devuelve otra igual, si queda
local function Quitar(a)
    local g, otra = abierto, nil
    if not g then return end
    for i, b in ipairs(g.subastas) do
        if b == a then table.remove(g.subastas, i) break end
    end
    if elegida then
        for i, b in ipairs(elegida.iguales) do
            if b == a then table.remove(elegida.iguales, i) break end
        end
        otra = elegida.iguales[1]
    end
    Cuentas(g)
    return otra
end

local function Confirmar()
    local d = dialogo
    if not d.lista or d.pausa > 0 then return end
    local a, modo, importe = d.a, d.modo, Importe()
    local mandada, motivo = S.Confirmar(a, modo, importe, function(bien, texto)
        d.pausa = PAUSA
        if bien and modo == 'compra' then
            H.Aviso(('Comprado: %s x%d por %s'):format(a.enlace, a.cantidad, S.Dinero(importe)))
            local otra = Quitar(a)
            C.Actualizar()
            if otra and d:IsShown() then
                d.a, d.compradas = otra, d.compradas + 1
                d.aviso = ('Compradas: %d. Queda%s %d igual%s.'):format(d.compradas, #elegida.iguales == 1 and '' or 'n',
                    #elegida.iguales, #elegida.iguales == 1 and '' or 'es')
                Preparar()
            else
                d:Hide()
            end
        elseif bien then
            H.Aviso(('Puja hecha: %s x%d por %s'):format(a.enlace, a.cantidad, S.Dinero(importe)))
            a.puja, a.mejor = importe, true
            d:Hide()
            Cuentas(abierto)
            C.Actualizar()
        else
            d.lista = false
            if d:IsShown() then
                d.estado:SetText('|cffff2020' .. (texto or '') .. '|r')
                PintarDialogo()
            else
                H.Aviso(texto or 'No se pudo completar.')
            end
            PintarBotones()
        end
    end)
    if mandada then
        d.estado:SetText('Esperando al servidor...')
        d.si:Disable()
        PintarBotones()
    elseif motivo == 'cambio' then
        Preparar()
    else
        d.estado:SetText('|cffff2020' .. (FALLOS[motivo] or '') .. '|r')
    end
end

local function CrearDialogo()
    -- Un velo sobre la ventana: mientras se confirma no se toca nada más
    local velo = CreateFrame('Frame', nil, f)
    velo:SetAllPoints()
    velo:SetFrameLevel(f:GetFrameLevel() + 20)
    velo:EnableMouse(true)
    velo.t = velo:CreateTexture(nil, 'BACKGROUND')
    velo.t:SetTexture(0, 0, 0, 0.55)
    velo.t:SetPoint('TOPLEFT', 2, -21); velo.t:SetPoint('BOTTOMRIGHT', -2, 2)
    velo:Hide()

    local d = CreateFrame('Frame', nil, velo)
    dialogo = d
    d.velo = velo
    d:SetWidth(360); d:SetHeight(230)
    d:SetPoint('CENTER', 40, 10)
    d:SetFrameLevel(velo:GetFrameLevel() + 2)
    d:EnableMouse(true)
    H.MaterialFino(d)
    d.titulo = d:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    d.titulo:SetPoint('TOP', 0, -12)
    d.icono = d:CreateTexture(nil, 'ARTWORK')
    d.icono:SetWidth(36); d.icono:SetHeight(36)
    d.icono:SetPoint('TOPLEFT', 20, -38)
    d.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    d.nombre = d:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    d.nombre:SetPoint('LEFT', d.icono, 'RIGHT', 10, 0)
    d.nombre:SetWidth(270); d.nombre:SetJustifyH('LEFT')
    d.puja = CreateFrame('Frame', 'DFSubastasPuja', d, 'MoneyInputFrameTemplate')
    d.puja:SetPoint('TOP', 0, -84)
    d.total = d:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    d.total:SetPoint('TOP', 0, -110)
    d.unidad = d:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    d.unidad:SetPoint('TOP', 0, -130)
    d.queda = d:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    d.queda:SetPoint('TOP', 0, -146)
    d.estado = d:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    d.estado:SetPoint('TOP', 0, -163)
    d.estado:SetWidth(330)
    d.si = S.BotonRojo(d, 'Comprar', 130, Confirmar)
    d.si:SetPoint('BOTTOMRIGHT', d, 'BOTTOM', -6, 12)
    d.no = S.BotonRojo(d, 'Cancelar', 130, function() d:Hide() end)
    d.no:SetPoint('BOTTOMLEFT', d, 'BOTTOM', 6, 12)
    if MoneyInputFrame_SetOnValueChangedFunc then
        MoneyInputFrame_SetOnValueChangedFunc(d.puja, function() if d:IsShown() and d.a and d.modo == 'puja' then PintarDialogo() end end)
    end
    d.pausa = 0
    d:SetScript('OnUpdate', function(self, pasado)
        if self.pausa <= 0 then return end
        self.pausa = self.pausa - pasado
        if self.pausa <= 0 then PintarDialogo() end
    end)
    d:SetScript('OnHide', function(self)
        self.vez, self.lista = nil, false
        velo:Hide()
        if not S.Operando() then S.Parar() end
        PintarBotones()
    end)
    d:Hide()
    C.Dialogo = d
end

function C.Pedir(modo)
    local a = elegida and elegida.a
    if not a or S.Ocupado() or S.Operando() then return end
    if not dialogo then CrearDialogo() end
    local d = dialogo
    a = elegida.iguales[1]
    d.a, d.modo, d.compradas, d.aviso, d.pausa = a, modo, 0, nil, 0
    d.titulo:SetText(modo == 'compra' and 'Confirmar compra' or 'Confirmar puja')
    d.si:SetText(modo == 'compra' and 'Comprar' or 'Pujar')
    d.icono:SetTexture(a.icono)
    d.nombre:SetText(a.cantidad .. ' x ' .. Color(a.calidad) .. a.nombre .. '|r')
    if modo == 'puja' then
        d.puja:Show()
        MoneyInputFrame_SetCopper(d.puja, S.SiguientePuja(a))
    else
        d.puja:Hide()
    end
    d.velo:Show(); d:Show()
    Preparar()
end

-----------------------------------
-- Categorías

local function Arbol()
    local t = {}
    for i, clase in ipairs({ GetAuctionItemClasses() }) do
        t[#t + 1] = { nivel = 1, clase = i, texto = clase }
        if cat.clase == i then
            for j, sub in ipairs({ GetAuctionItemSubClasses(i) }) do
                t[#t + 1] = { nivel = 2, clase = i, sub = j, texto = sub }
                if cat.sub == j then
                    -- Vienen por parejas: el nombre de la casilla y si se enseña
                    local inv = { GetAuctionInvTypes(i, j) }
                    for k = 1, #inv, 2 do
                        if inv[k + 1] == 1 or inv[k + 1] == true then
                            t[#t + 1] = { nivel = 3, clase = i, sub = j, inv = (k + 1) / 2, texto = _G[inv[k]] or inv[k] }
                        end
                    end
                end
            end
        end
    end
    return t
end

-- Elegida del todo: es el último nivel escogido
local function EsLaElegida(d)
    return cat.clase == d.clase and cat.sub == d.sub and cat.inv == d.inv
end

local function PintarCategorias()
    local t = Arbol()
    FauxScrollFrame_Update(f.categorias.desplazar, #t, FILAS_CAT, ALTO_CAT)
    local desde = FauxScrollFrame_GetOffset(f.categorias.desplazar) or 0
    for i, b in ipairs(f.categorias.filas) do
        local d = t[desde + i]
        b.dato = d
        if d then
            local n = d.nivel == 1 and 'boton1' or 'boton2'
            local x = (d.nivel - 1) * 10
            b.fondo:SetPoint('TOPLEFT', x - 2, 0)
            b.fondo:SetWidth(138 - x)
            b.luz:SetPoint('TOPLEFT', x, 0); b.marca:SetPoint('TOPLEFT', x, 0)
            if d.nivel == 3 then
                b.fondo:Hide()
                S.Poner(b.luz, 'filaLuz'); S.Poner(b.marca, 'filaElegida')
            else
                S.Poner(b.fondo, n); b.fondo:Show()
                S.Poner(b.luz, n .. 'Luz'); S.Poner(b.marca, n .. 'Elegido')
            end
            if EsLaElegida(d) then b.marca:Show() else b.marca:Hide() end
            b.texto:SetPoint('LEFT', x + 8, 0)
            b.texto:SetWidth(118 - x)
            b.texto:SetText(d.texto)
            if d.nivel == 1 then b.texto:SetTextColor(1, 0.82, 0) else b.texto:SetTextColor(1, 1, 1) end
            b:Show()
        else
            b:Hide()
        end
    end
end

-- Otra vez en la misma la suelta, como en Retail; no busca hasta pulsar Buscar
function C.ElegirCategoria(d)
    if EsLaElegida(d) then
        if d.nivel == 1 then cat = {} elseif d.nivel == 2 then cat = { clase = d.clase }
        else cat = { clase = d.clase, sub = d.sub } end
    else
        cat = { clase = d.clase, sub = d.sub, inv = d.inv }
    end
    PintarCategorias()
end

local function CrearCategorias()
    local c = CreateFrame('Frame', nil, f)
    f.categorias = c
    c:SetPoint('TOPLEFT', 8, -73)
    c:SetWidth(142); c:SetHeight(433)
    H.Interior(c)
    c.fondo = S.Poner(c:CreateTexture(nil, 'BORDER'), 'fondoCategorias')
    c.fondo:SetPoint('TOPLEFT', 2, -2); c.fondo:SetPoint('BOTTOMRIGHT', -2, 2)
    c.desplazar = CreateFrame('ScrollFrame', 'DFSubastasCategoriasDesplazar', c, 'FauxScrollFrameTemplate')
    c.desplazar:SetPoint('TOPLEFT', 0, 0); c.desplazar:SetPoint('BOTTOMRIGHT', -2, 0)
    c.desplazar:SetScript('OnVerticalScroll', function(self, valor)
        FauxScrollFrame_OnVerticalScroll(self, valor, ALTO_CAT, PintarCategorias)
    end)
    H.FondoBarra(c.desplazar)
    c.filas = {}
    for i = 1, FILAS_CAT do
        local b = CreateFrame('Button', nil, c)
        b:SetWidth(134); b:SetHeight(ALTO_CAT)
        b:SetPoint('TOPLEFT', 5, -6 - (i - 1) * ALTO_CAT)
        b:SetFrameLevel(c:GetFrameLevel() + 2)
        b.fondo = b:CreateTexture(nil, 'BACKGROUND')
        b.fondo:SetHeight(32)
        b.marca = b:CreateTexture(nil, 'ARTWORK')
        b.marca:SetPoint('BOTTOMRIGHT')
        b.luz = b:CreateTexture(nil, 'HIGHLIGHT')
        b.luz:SetPoint('BOTTOMRIGHT')
        b.luz:SetBlendMode('ADD') -- va por delante del texto: sumado, no lo tapa
        b.texto = b:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
        b.texto:SetHeight(ALTO_CAT)
        b.texto:SetJustifyH('LEFT')
        b:SetScript('OnClick', function(self) if self.dato then Sonido(); C.ElegirCategoria(self.dato) end end)
        c.filas[i] = b
    end
end

-----------------------------------
-- Filtros: nivel, calidad y utilizable

local function HayFiltros() return filtros.min or filtros.max or filtros.calidad or filtros.usable end

local function PintarFiltros()
    local p = f.filtros
    for _, b in ipairs(p.calidades) do
        if b.calidad == filtros.calidad then b.marca:Show() else b.marca:Hide() end
    end
    p.usable:SetChecked(filtros.usable and true or false)
    f.filtro:SetText(HayFiltros() and '|cff20ff20Filtro|r' or 'Filtro')
end

local function CajaNivel(padre, nombre, campo, x)
    local e = CreateFrame('EditBox', nombre, padre, 'InputBoxTemplate')
    e:SetAutoFocus(false)
    e:SetNumeric(true)
    e:SetMaxLetters(2)
    e:SetWidth(30); e:SetHeight(18)
    e:SetPoint('TOPLEFT', x, -30)
    e:SetScript('OnTextChanged', function(self)
        local n = tonumber(self:GetText())
        filtros[campo] = n and n > 0 and n or nil
        PintarFiltros()
    end)
    e:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)
    e:SetScript('OnEnterPressed', function() C.Buscar() end)
    return e
end

local function CrearFiltros()
    local p = CreateFrame('Frame', nil, f)
    f.filtros = p
    p:SetWidth(170); p:SetHeight(248)
    p:SetPoint('TOPRIGHT', f.filtro, 'BOTTOMRIGHT', 0, -2)
    p:SetFrameLevel(f:GetFrameLevel() + 15)
    p:EnableMouse(true)
    H.MaterialFino(p)
    p:Hide()
    local function Rotulo(texto, y)
        local t = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
        t:SetPoint('TOPLEFT', 12, y)
        t:SetText(texto)
    end
    p.calidades = {}
    p.usable = CreateFrame('CheckButton', 'DFSubastasUsable', p, 'UICheckButtonTemplate')
    p.usable:SetWidth(22); p.usable:SetHeight(22)
    p.usable:SetPoint('BOTTOMLEFT', 10, 34)
    local t = p:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    t:SetPoint('LEFT', p.usable, 'RIGHT', 2, 0)
    t:SetText('Solo lo que puedo usar')
    p.usable:SetScript('OnClick', function(self) filtros.usable = self:GetChecked() and true or nil; PintarFiltros() end)
    Rotulo('Nivel', -12)
    p.min = CajaNivel(p, 'DFSubastasNivelMin', 'min', 18)
    p.max = CajaNivel(p, 'DFSubastasNivelMax', 'max', 74)
    local guion = p:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    guion:SetPoint('LEFT', p.min, 'RIGHT', 8, 0)
    guion:SetText('-')
    Rotulo('Calidad', -56)
    for i = 0, 6 do
        local q = i > 0 and i or nil -- 1 a 5; el 0 es «Cualquiera»
        if i < 6 then
            local b = CreateFrame('Button', nil, p)
            b.calidad = q
            b:SetWidth(148); b:SetHeight(18)
            b:SetPoint('TOPLEFT', 12, -70 - i * 18)
            b.marca = S.Poner(b:CreateTexture(nil, 'BORDER'), 'filaElegida')
            b.marca:SetAllPoints()
            local luz = S.Poner(b:CreateTexture(nil, 'HIGHLIGHT'), 'filaLuz')
            luz:SetBlendMode('ADD'); luz:SetAllPoints()
            b.texto = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
            b.texto:SetPoint('LEFT', 8, 0)
            b.texto:SetText(q and Color(q) .. (_G['ITEM_QUALITY' .. q .. '_DESC'] or q) .. '|r' or 'Cualquiera')
            b:SetScript('OnClick', function() Sonido(); filtros.calidad = q; PintarFiltros() end)
            p.calidades[#p.calidades + 1] = b
        end
    end
    p.quitar = H.BotonTexto(p, 'Quitar filtros', 146, function()
        filtros = {}
        p.min:SetText(''); p.max:SetText('')
        PintarFiltros()
    end)
    p.quitar:SetPoint('BOTTOM', 0, 10)
    PintarFiltros()
end

-----------------------------------
-- Montar la pestaña

function C.PonerNombre(enlace)
    local nombre = enlace and enlace:match('%[(.-)%]')
    if not nombre then return end
    f.texto:SetText(nombre)
    return true
end

function S.CrearComprar(ventana)
    f = ventana
    f.buscar = S.BotonRojo(f, 'Buscar', 130, function() if S.Ocupado() then S.Parar() else C.Buscar() end end)
    f.buscar:SetPoint('TOPRIGHT', -14, -34)
    f.filtro = H.BotonTexto(f, 'Filtro', 100, function()
        Sonido()
        if f.filtros:IsShown() then f.filtros:Hide() else f.filtros:Show() end
    end)
    f.filtro:SetPoint('RIGHT', f.buscar, 'LEFT', -8, 0)
    f.texto = CreateFrame('EditBox', 'DFSubastasBuscar', f, 'InputBoxTemplate')
    f.texto:SetAutoFocus(false)
    f.texto:SetMaxLetters(63)
    f.texto:SetHeight(20)
    f.texto:SetPoint('TOPLEFT', 182, -35)
    f.texto:SetPoint('RIGHT', f.filtro, 'LEFT', -10, 0)
    f.texto.pista = f.texto:CreateFontString(nil, 'ARTWORK', 'GameFontDisableSmall')
    f.texto.pista:SetPoint('LEFT', 2, 0)
    f.texto.pista:SetText('Buscar')
    f.texto:SetScript('OnTextChanged', function(self)
        if (self:GetText() or '') == '' then self.pista:Show() else self.pista:Hide() end
    end)
    f.texto:SetScript('OnEnterPressed', function() C.Buscar() end)
    f.texto:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)
    CrearCategorias()
    CrearFiltros()

    f.resultados = S.CrearLista(f, 'DFSubastasResultados', {
        { titulo = 'Precio', ancho = 140, orden = 'precio', derecha = true, texto = function(g)
            if g.minimo then return S.Dinero(g.minimo) end
            return '|cff909090Puja|r ' .. S.Dinero(g.pujaMinima)
        end },
        { titulo = 'Nombre', ancho = 305, orden = 'nombre', icono = true,
            texto = function(g) return Color(g.calidad) .. g.nombre .. '|r' end },
        { titulo = 'Niv', ancho = 50, orden = 'nivel', texto = function(g) return g.nivel and tostring(g.nivel) or '' end },
        { titulo = 'Disponible', ancho = 95, orden = 'total', derecha = true, texto = function(g) return tostring(g.total) end },
    }, FILAS)
    f.resultados:SetPoint('TOPLEFT', 178, -95)
    f.resultados.orden, f.resultados.comparar = 'nombre', CompararGrupos
    f.resultados.alClic = function(g) if not S.Operando() then Sonido(); C.Abrir(g) end end

    f.cabecera = CreateFrame('Frame', nil, f)
    f.cabecera:SetPoint('TOPLEFT', 178, -70)
    f.cabecera:SetWidth(590); f.cabecera:SetHeight(62)
    local marco = S.Poner(f.cabecera:CreateTexture(nil, 'BACKGROUND'), 'cabecera')
    marco:SetAllPoints()
    f.atras = H.BotonTexto(f.cabecera, 'Atrás', 80, function() if not S.Operando() then Sonido(); C.Atras() end end)
    f.atras:SetPoint('LEFT', 12, 0)
    f.cabecera.icono = f.cabecera:CreateTexture(nil, 'ARTWORK')
    f.cabecera.icono:SetWidth(38); f.cabecera.icono:SetHeight(38)
    f.cabecera.icono:SetPoint('LEFT', 106, 0)
    f.cabecera.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    f.cabecera.nombre = f.cabecera:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    f.cabecera.nombre:SetPoint('TOPLEFT', f.cabecera.icono, 'TOPRIGHT', 10, -2)
    f.cabecera.nombre:SetWidth(320); f.cabecera.nombre:SetHeight(18); f.cabecera.nombre:SetJustifyH('LEFT')
    f.cabecera.cuenta = f.cabecera:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    f.cabecera.cuenta:SetPoint('BOTTOMLEFT', f.cabecera.icono, 'BOTTOMRIGHT', 10, 2)
    f.releer = H.BotonTexto(f.cabecera, 'Actualizar', 90, function() Sonido(); C.LeerObjeto() end,
        'Volver a leer las subastas de este objeto')
    f.releer:SetPoint('RIGHT', -12, 0)

    f.objeto = S.CrearLista(f, 'DFSubastasObjeto', {
        { titulo = 'Por unidad', ancho = 120, orden = 'unidad', derecha = true, texto = function(r)
            return r.a.compra > 0 and S.Dinero(r.a.compra / r.a.cantidad) or '|cff909090Solo puja|r'
        end },
        { titulo = 'Montones', ancho = 80, orden = 'cantidad', derecha = true,
            texto = function(r) return #r.iguales .. ' x ' .. r.a.cantidad end },
        { titulo = 'Puja', ancho = 115, orden = 'puja', derecha = true, texto = function(r)
            if r.a.mejor then return '|cff20ff20Tu puja|r ' .. S.Dinero(r.a.puja) end
            return S.Dinero(S.SiguientePuja(r.a))
        end },
        { titulo = 'Compra', ancho = 115, orden = 'compra', derecha = true,
            texto = function(r) return r.a.compra > 0 and S.Dinero(r.a.compra) or '' end },
        { titulo = 'Tiempo', ancho = 65, orden = 'tiempo', texto = function(r) return TIEMPOS[r.a.tiempo] or '' end },
        { titulo = 'Vendedor', ancho = 95, orden = 'dueno', texto = function(r)
            return r.a.mia and '|cff20ff20Tuya|r' or r.a.dueno or ''
        end },
    }, FILAS_OBJETO)
    f.objeto:SetPoint('TOPLEFT', 178, -155)
    f.objeto.orden, f.objeto.comparar = 'unidad', CompararFilas
    f.objeto.alClic = function(r)
        Sonido()
        elegida, f.objeto.elegido = r, r
        f.objeto:Pintar()
        PintarBotones()
    end

    f.comprar = S.BotonRojo(f, 'Comprar', 100, function() Sonido(); C.Pedir('compra') end)
    f.comprar:SetPoint('BOTTOMRIGHT', -8, 5)
    f.pujar = S.BotonRojo(f, 'Pujar', 100, function() Sonido(); C.Pedir('puja') end)
    f.pujar:SetPoint('RIGHT', f.comprar, 'LEFT', -4, 0)
    f.total = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    f.total:SetPoint('RIGHT', f.pujar, 'LEFT', -8, 0)
    f.mas = S.BotonRojo(f, 'Cargar más', 110, function() if siguiente and not S.Operando() then Leer(siguiente) end end)
    f.mas:SetPoint('BOTTOMRIGHT', -8, 5)
    f.estado = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    f.estado:SetPoint('BOTTOMLEFT', 182, 11)
    f.estado:SetWidth(230); f.estado:SetHeight(12); f.estado:SetJustifyH('LEFT')
end

function S.AlMostrar()
    PintarCategorias()
    C.Actualizar()
end
function S.AlOcultar()
    if dialogo then dialogo:Hide() end
    f.filtros:Hide()
end
function S.AlCambiarDinero()
    PintarBotones()
    if dialogo and dialogo:IsShown() then PintarDialogo() end
end

-- Mayús y clic en un objeto con la ventana abierta: su nombre va al buscador (si no se está
-- escribiendo en el chat). El juego abre además el cuadro de separar montones: se cierra.
if hooksecurefunc and ChatEdit_InsertLink then
    local cerrar = CreateFrame('Frame')
    cerrar:Hide()
    cerrar:SetScript('OnUpdate', function(self)
        self:Hide()
        if StackSplitFrame and StackSplitFrame:IsShown() then StackSplitFrame:Hide() end
    end)
    hooksecurefunc('ChatEdit_InsertLink', function(enlace)
        if not (f and f:IsShown() and enlace) then return end
        if dialogo and dialogo:IsShown() then return end
        if ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow() then return end
        if C.PonerNombre(enlace) then cerrar:Show() end
    end)
end
