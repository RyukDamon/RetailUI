-- Casa de subastas, pestaña Vender: el objeto, montones, precio por unidad y duración a la izquierda;
-- a la derecha, lo que piden ahora los demás, y de ahí sale el precio sugerido (justo por debajo del
-- más barato, sin rebajar tus propias subastas). Abajo, lo que se puede vender de tus bolsas.
-- Las ideas del precio sugerido y de elegir desde las bolsas son de Auctionator; código propio.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas
local S = DF.Subastas
if not (S and S.Seccion) then return end

local FILAS = 20
local COLUMNAS_BOLSA, FILAS_BOLSA, HUECO = 9, 4, 36
local DURACIONES = { '12 horas', '24 horas', '48 horas' }
local MAXIMO = MAXIMUM_BID_PRICE or 2000000000
local VACIO = 'Interface\\PaperDoll\\UI-Backpack-EmptySlot'

local V = {}
S.Vender = V

local f
local objeto            -- lo que hay en la casilla
local mirado            -- el objeto cuyos precios se ven; sigue ahí tras publicarlo
local subastas = {}     -- sus subastas
local leido             -- ¿se leyeron todas?
local sesion            -- la visita al subastador en que se leyeron
local puesto, pujaPuesta -- lo que escribió el addon en los precios; si ya no coincide, lo cambió la persona

local function Sonido() if PlaySound then PlaySound('igMainMenuOptionCheckBoxOn') end end
local function Estado(texto) f.estado:SetText(texto or '') end
local function Rojo(t) return '|cffff2020' .. t .. '|r' end
local function Cobre(caja) return MoneyInputFrame_GetCopper(caja) or 0 end
local function Numero(caja) return tonumber(caja:GetText() or '') or 0 end

-- Los precios que usaste la última vez, por reino
local function Recordados()
    local a, reino = S.Ajustes(), GetRealmName() or '?'
    a.precios[reino] = a.precios[reino] or {}
    return a.precios[reino]
end

-----------------------------------
-- Precio sugerido

-- Por unidad, en cobre, y de dónde sale: 'propio' (la más barata es tuya: se iguala), 'rebaja',
-- 'recordado' (nadie lo vende: el último que usaste) o nil
function V.Sugerido(lista, clave)
    local ajeno, propio
    for _, a in ipairs(lista) do
        if a.compra > 0 then
            local u = a.compra / a.cantidad
            if a.mia then
                if not propio or u < propio then propio = u end
            elseif not ajeno or u < ajeno then
                ajeno = u
            end
        end
    end
    if propio and (not ajeno or propio <= ajeno) then
        local n = math.ceil(propio)
        if ajeno and n > ajeno then n = math.floor(propio) end
        return math.max(1, n), 'propio'
    end
    if ajeno then return math.max(1, math.ceil(ajeno) - 1), 'rebaja' end
    local r = Recordados()[clave]
    if r then return r, 'recordado' end
end

-----------------------------------
-- El formulario

local function Datos()
    local tam, montones = Numero(f.tam), Numero(f.montones)
    local compra, puja = Cobre(f.compra), Cobre(f.puja)
    return tam, montones, compra, puja
end

-- Por qué no se puede publicar todavía; nil si se puede
local function Pega()
    if not objeto then return 'Pon un objeto: clic en tus bolsas o arrástralo aquí.' end
    local tam, montones, compra, puja = Datos()
    if tam < 1 or montones < 1 then return 'Falta la cantidad.' end
    if tam > objeto.maximo then return 'El montón más grande es de ' .. objeto.maximo .. '.' end
    if tam * montones > objeto.total then return 'Solo tienes ' .. objeto.total .. '.' end
    if puja < 1 then return 'Falta el precio.' end
    if compra > 0 and puja > compra then return 'La puja inicial no puede superar el precio de compra.' end
    if math.max(compra, puja) * tam > MAXIMO then return 'El precio es demasiado alto.' end
    if (CalculateAuctionDeposit(S.Ajustes().duracion, tam * montones) or 0) > GetMoney() then
        return 'No te alcanza para el depósito.'
    end
end

local function PintarFormulario()
    if not f then return end
    local tam, montones, compra, puja = Datos()
    local pega = Pega()
    if objeto then
        f.icono:SetTexture(objeto.icono)
        f.nombre:SetText(S.Color(objeto.calidad) .. objeto.nombre .. '|r')
        f.tienes:SetText('Tienes ' .. objeto.total)
        f.deposito:SetText('Depósito: ' .. S.Dinero(CalculateAuctionDeposit(S.Ajustes().duracion, math.max(0, tam * montones)) or 0))
    else
        f.icono:SetTexture(VACIO)
        f.nombre:SetText('|cff909090Ningún objeto|r')
        f.tienes:SetText('')
        f.deposito:SetText('Depósito: ' .. S.Dinero(0))
    end
    local n = tam * montones
    f.total:SetText(compra > 0 and 'Precio total: ' .. S.Dinero(compra * n) or 'Solo puja: ' .. S.Dinero(puja * n))
    -- El vendedor paga más que lo que deja la subasta (se queda al menos un 5 %)
    if not pega and objeto.vendedor and objeto.vendedor > 0 and compra > 0 and compra * 0.95 < objeto.vendedor then
        f.aviso:SetText(Rojo('Un vendedor te da más: ') .. S.Dinero(objeto.vendedor) .. ' por unidad')
    else
        f.aviso:SetText(pega and objeto and Rojo(pega) or pega or '')
    end
    for i, b in ipairs(f.duraciones) do
        if i == S.Ajustes().duracion then b.marca:Show() else b.marca:Hide() end
    end
    if pega or S.Operando() then f.crear:Disable() else f.crear:Enable() end
    if objeto and not S.Operando() then f.maximo:Enable() else f.maximo:Disable() end
    if mirado and not S.Ocupado() and not S.Operando() then f.releer:Enable() else f.releer:Disable() end
end

-- Pone los dos precios por unidad
local function PonerPrecio(n)
    puesto, pujaPuesta = n, n
    MoneyInputFrame_SetCopper(f.compra, n)
    MoneyInputFrame_SetCopper(f.puja, n)
    PintarFormulario()
end

-- Mientras no se toque la puja inicial, sigue al precio de compra
local function AlEscribirPrecio()
    if not objeto then return end
    local compra = Cobre(f.compra)
    if Cobre(f.puja) == pujaPuesta and compra ~= pujaPuesta and compra > 0 then
        pujaPuesta = compra
        MoneyInputFrame_SetCopper(f.puja, compra)
    end
    PintarFormulario()
end

local MOTIVO = {
    propio = 'La más barata ya es tuya: se pone el mismo precio.',
    rebaja = 'Precio sugerido: justo por debajo del más barato.',
    recordado = 'Nadie lo vende con precio de compra: se pone el último que usaste.',
}

-- Con los precios leídos, propone el suyo si la persona no escribió otro
local function Sugerir()
    if not (objeto and mirado and objeto.clave == mirado.clave and leido) then return end
    local n, porque = V.Sugerido(subastas, mirado.clave)
    if Cobre(f.compra) ~= puesto or Cobre(f.puja) ~= pujaPuesta then return end
    if n then PonerPrecio(n) end
    Estado(MOTIVO[porque] or 'Nadie lo vende con precio de compra: elige tú el precio.')
end

-----------------------------------
-- Los precios de los demás

local function PintarPrecios()
    f.lista.datos = S.Agrupar(subastas)
    f.lista.elegido = nil
    f.lista:Ordenar()
    if mirado then
        f.mirado:SetText(S.Color(mirado.calidad) .. mirado.nombre .. '|r')
    else
        f.mirado:SetText('Precios actuales')
    end
    if #subastas > 0 then
        f.lista.vacio:SetText('')
    elseif S.Ocupado() then
        f.lista.vacio:SetText('Buscando...')
    elseif mirado then
        f.lista.vacio:SetText(leido and 'Nadie lo está vendiendo.' or 'No se pudieron leer los precios.')
    else
        f.lista.vacio:SetText('Elige un objeto y aquí verás a cuánto lo venden los demás.')
    end
end

function V.LeerPrecios()
    if not mirado or S.Operando() then return end
    local m, nuevas = mirado, {}
    leido, subastas = false, {}
    Estado('Leyendo los precios...')
    S.Pedir({ nombre = GetItemInfo(m.id or 0) or m.nombre }, 0, nil, function(pagina, info)
        for _, a in ipairs(pagina) do if a.clave == m.clave then nuevas[#nuevas + 1] = a end end
        Estado(('Leyendo página %d de %d...'):format(math.min(info.pagina + 1, info.paginas), info.paginas))
    end, function(motivo)
        if mirado ~= m then return end -- ya se mira otro
        subastas, leido = nuevas, motivo == 'fin'
        Estado(leido and #subastas .. ' subastas de este objeto' or motivo == 'sinrespuesta' and 'El servidor no responde.' or '')
        PintarPrecios()
        if leido then Sugerir() end
        PintarFormulario()
    end)
    PintarPrecios()
    PintarFormulario()
end

-----------------------------------
-- La casilla

-- El juego no dice el enlace de lo que hay en la casilla: es lo que está bloqueado en las bolsas
local function EnlaceDe(nombre)
    local otro
    for bolsa = 0, NUM_BAG_SLOTS or 4 do
        for ranura = 1, GetContainerNumSlots(bolsa) or 0 do
            local enlace = GetContainerItemLink(bolsa, ranura)
            if enlace and enlace:match('%[(.-)%]') == nombre then
                if select(3, GetContainerItemInfo(bolsa, ranura)) then return enlace end
                otro = otro or enlace
            end
        end
    end
    return otro
end

local function LeerCasilla()
    local nombre, icono, cantidad, calidad, _, _, _, maximo, total = GetAuctionSellItemInfo()
    local antes = objeto
    if not nombre then
        objeto = nil
        if f then PintarFormulario(); V.PintarBolsas() end
        return
    end
    local enlace = EnlaceDe(nombre)
    local clave, _, id = nombre, nil, nil
    if enlace then clave, _, id = S.Clave(enlace) end
    objeto = { nombre = nombre, icono = icono, cantidad = cantidad or 1, calidad = calidad, clave = clave, id = id,
        enlace = enlace, maximo = math.max(1, maximo or 1), total = math.max(1, total or cantidad or 1),
        vendedor = enlace and select(11, GetItemInfo(enlace)) }
    if not f then return end
    if not antes or antes.clave ~= clave or antes.cantidad ~= objeto.cantidad then
        f.tam:SetText(tostring(objeto.cantidad)); f.montones:SetText('1')
    end
    if not mirado or mirado.clave ~= clave then
        mirado = objeto
        PonerPrecio(0)
        V.LeerPrecios()
    elseif not antes then
        PonerPrecio(0)
        if leido then Sugerir() elseif not S.Ocupado() then V.LeerPrecios() end
    end
    PintarFormulario()
    V.PintarBolsas()
end

-- Lo pone en la casilla, venga de donde venga; lo que hubiera vuelve a la bolsa
function V.Poner(bolsa, ranura)
    if S.Operando() then return end
    ClearCursor()
    PickupContainerItem(bolsa, ranura)
    if CursorHasItem() then ClickAuctionSellItemButton() end
    ClearCursor()
end

function V.Quitar()
    if S.Operando() or not GetAuctionSellItemInfo() then return end
    ClearCursor()
    ClickAuctionSellItemButton()
    ClearCursor()
end

-- El juego avisa de que cambió. Si llega algo desde las bolsas, se pasa a esta pestaña
function S.AlCambiarCasilla()
    local v = S.Ventana()
    if not (v and v:IsShown()) or S.Operando() then return end
    if S.Actual() ~= 'vender' then
        if GetAuctionSellItemInfo() then S.Elegir('vender') end
        return
    end
    LeerCasilla()
end

-----------------------------------
-- Publicar

function V.Publicar()
    if Pega() or S.Operando() then return end
    S.Parar()
    local tam, montones, compra, puja = Datos()
    local o = objeto
    local bien = S.Publicar(puja * tam, compra * tam, S.Ajustes().duracion, tam, montones, function(i, n)
        Estado(('Publicando %d de %d...'):format(i, n))
    end, function(hecho, texto)
        if hecho then
            if compra > 0 then Recordados()[o.clave] = compra end
            H.Aviso(('A la venta: %s, %d x %d, por %s'):format(o.enlace or o.nombre, montones, tam,
                S.Dinero((compra > 0 and compra or puja) * tam * montones)))
        end
        if not f:IsVisible() then
            if not hecho then H.Aviso(texto) end
            return
        end
        objeto = nil
        LeerCasilla()
        V.LeerPrecios() -- con la tuya ya en la lista
        if not hecho then f.aviso:SetText(Rojo(texto)) end
    end)
    if bien then Estado('Publicando...') end
    PintarFormulario()
end

-----------------------------------
-- Lo vendible de las bolsas

local function SePuedeVender(bolsa, ranura, enlace)
    if GetContainerItemQuestInfo and GetContainerItemQuestInfo(bolsa, ranura) then return false end
    local M = DF.Mochila
    local como = M and M.Ligadura and M.Ligadura(bolsa, ranura, enlace)
    return como ~= 'ligado' and como ~= 'cuenta'
end

local function LeerBolsas()
    local lista, por = {}, {}
    for bolsa = 0, NUM_BAG_SLOTS or 4 do
        for ranura = 1, GetContainerNumSlots(bolsa) or 0 do
            local enlace = GetContainerItemLink(bolsa, ranura)
            if enlace and SePuedeVender(bolsa, ranura, enlace) then
                local icono, cantidad = GetContainerItemInfo(bolsa, ranura)
                local clave = S.Clave(enlace)
                local g = por[clave]
                if not g then
                    local nombre, _, calidad = GetItemInfo(enlace)
                    g = { clave = clave, enlace = enlace, icono = icono, n = 0, mayor = 0, calidad = calidad or 1,
                        nombre = nombre or enlace:match('%[(.-)%]') or '' }
                    por[clave] = g
                    lista[#lista + 1] = g
                end
                cantidad = cantidad or 1
                g.n = g.n + cantidad
                if cantidad > g.mayor then g.mayor, g.bolsa, g.ranura = cantidad, bolsa, ranura end
            end
        end
    end
    table.sort(lista, function(a, b)
        if a.calidad ~= b.calidad then return a.calidad > b.calidad end
        if a.nombre ~= b.nombre then return a.nombre < b.nombre end
        return a.clave < b.clave
    end)
    return lista
end

local vendibles = {}
function V.PintarBolsas()
    local d = f.bolsas.desplazar
    FauxScrollFrame_Update(d, math.ceil(#vendibles / COLUMNAS_BOLSA), FILAS_BOLSA, HUECO)
    local desde = (FauxScrollFrame_GetOffset(d) or 0) * COLUMNAS_BOLSA
    for i, b in ipairs(f.bolsas.huecos) do
        local g = vendibles[desde + i]
        b.dato = g
        if g then
            b.icono:SetTexture(g.icono)
            b.cuenta:SetText(g.n > 1 and g.n or '')
            local c = ITEM_QUALITY_COLORS[g.calidad]
            if c and g.calidad > 1 then b.borde:SetVertexColor(c.r, c.g, c.b); b.borde:Show() else b.borde:Hide() end
            if objeto and objeto.clave == g.clave then b.marca:Show() else b.marca:Hide() end
            b:Show()
        else
            b:Hide()
        end
    end
    if #vendibles == 0 then f.bolsas.vacio:Show() else f.bolsas.vacio:Hide() end
end

function V.RepasarBolsas()
    vendibles = LeerBolsas()
    V.PintarBolsas()
end

-----------------------------------
-- Montar la pestaña

local function Rotulo(texto, y)
    local t = f.panel:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    t:SetPoint('TOPLEFT', 14, y)
    t:SetText(texto)
    return t
end

local function Panel(x, y, ancho, alto)
    local p = CreateFrame('Frame', nil, f)
    p:SetPoint('TOPLEFT', x, y)
    p:SetWidth(ancho); p:SetHeight(alto)
    H.Interior(p)
    p.fondo = S.Poner(p:CreateTexture(nil, 'BORDER'), 'fondoLista')
    p.fondo:SetPoint('TOPLEFT', 2, -2); p.fondo:SetPoint('BOTTOMRIGHT', -2, 2)
    return p
end

local function CajaNumero(nombre, x, y)
    local e = CreateFrame('EditBox', nombre, f.panel, 'InputBoxTemplate')
    e:SetAutoFocus(false)
    e:SetNumeric(true)
    e:SetMaxLetters(4)
    e:SetWidth(40); e:SetHeight(18)
    e:SetPoint('TOPLEFT', x, y)
    e:SetScript('OnTextChanged', function() if f.crear then PintarFormulario() end end)
    e:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)
    e:SetScript('OnEnterPressed', function(self) self:ClearFocus() end)
    return e
end

local function CrearFormulario()
    local p = Panel(8, -73, 356, 256)
    f.panel = p
    local b = CreateFrame('Button', nil, p)
    f.casilla = b
    b:SetWidth(40); b:SetHeight(40)
    b:SetPoint('TOPLEFT', 14, -12)
    f.icono = b:CreateTexture(nil, 'ARTWORK')
    f.icono:SetAllPoints()
    b:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    b:RegisterForDrag('LeftButton')
    local function Tocar(_, boton)
        if S.Operando() then return end
        if boton == 'RightButton' then V.Quitar() else ClickAuctionSellItemButton() end
    end
    b:SetScript('OnClick', Tocar)
    b:SetScript('OnReceiveDrag', Tocar)
    b:SetScript('OnDragStart', Tocar)
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        if objeto then
            GameTooltip:SetAuctionSellItem()
        else
            GameTooltip:SetText('Arrastra aquí un objeto o pulsa uno de tus bolsas', 1, 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    f.nombre = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    f.nombre:SetPoint('TOPLEFT', 64, -16)
    f.nombre:SetWidth(280); f.nombre:SetHeight(16); f.nombre:SetJustifyH('LEFT')
    f.tienes = p:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    f.tienes:SetPoint('TOPLEFT', 64, -36)

    Rotulo('Montones', -68)
    f.montones = CajaNumero('DFSubastasMontones', 134, -65)
    local de = p:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    de:SetPoint('LEFT', f.montones, 'RIGHT', 6, 0)
    de:SetText('de')
    f.tam = CajaNumero('DFSubastasTamano', 206, -65)
    f.maximo = H.BotonTexto(p, 'Máx.', 60, function() Sonido(); V.Maximo() end, 'Todo lo que tienes, en montones llenos')
    f.maximo:SetPoint('TOPLEFT', 260, -63)

    Rotulo('Precio por unidad', -96)
    f.compra = CreateFrame('Frame', 'DFSubastasPrecio', p, 'MoneyInputFrameTemplate')
    f.compra:SetPoint('TOPLEFT', 134, -93)
    Rotulo('Puja inicial', -122)
    f.puja = CreateFrame('Frame', 'DFSubastasPujaInicial', p, 'MoneyInputFrameTemplate')
    f.puja:SetPoint('TOPLEFT', 134, -119)
    MoneyInputFrame_SetOnValueChangedFunc(f.compra, AlEscribirPrecio)
    MoneyInputFrame_SetOnValueChangedFunc(f.puja, PintarFormulario)

    Rotulo('Duración', -149)
    f.duraciones = {}
    for i, texto in ipairs(DURACIONES) do
        local d = CreateFrame('Button', nil, p)
        d:SetWidth(68); d:SetHeight(18)
        d:SetPoint('TOPLEFT', 130 + (i - 1) * 70, -146)
        d.marca = S.Poner(d:CreateTexture(nil, 'BORDER'), 'filaElegida')
        d.marca:SetAllPoints()
        local luz = S.Poner(d:CreateTexture(nil, 'HIGHLIGHT'), 'filaLuz')
        luz:SetBlendMode('ADD'); luz:SetAllPoints()
        local t = d:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
        t:SetPoint('CENTER')
        t:SetText(texto)
        d:SetScript('OnClick', function() Sonido(); S.Ajustes().duracion = i; PintarFormulario() end)
        f.duraciones[i] = d
    end

    f.deposito = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    f.deposito:SetPoint('TOPLEFT', 14, -176)
    f.total = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    f.total:SetPoint('TOPRIGHT', -14, -174)
    f.aviso = p:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    f.aviso:SetPoint('TOP', 0, -196)
    f.aviso:SetWidth(330); f.aviso:SetHeight(24)
    f.crear = S.BotonRojo(p, 'Crear subasta', 160, function() Sonido(); V.Publicar() end)
    f.crear:SetPoint('BOTTOM', 0, 8)
end

-- Montones llenos; si no llega a uno, todo lo que haya
function V.Maximo()
    if not objeto then return end
    local tam = math.min(objeto.maximo, objeto.total)
    f.tam:SetText(tostring(tam))
    f.montones:SetText(tostring(math.floor(objeto.total / tam)))
    PintarFormulario()
end

local function CrearBolsas()
    local p = Panel(8, -354, 356, 152)
    f.bolsas = p
    local t = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    t:SetPoint('BOTTOMLEFT', p, 'TOPLEFT', 6, 5)
    t:SetText('En tus bolsas')
    p.desplazar = CreateFrame('ScrollFrame', 'DFSubastasBolsasDesplazar', p, 'FauxScrollFrameTemplate')
    p.desplazar:SetPoint('TOPLEFT', 0, 0); p.desplazar:SetPoint('BOTTOMRIGHT', -24, 0)
    p.desplazar:SetScript('OnVerticalScroll', function(self, valor)
        FauxScrollFrame_OnVerticalScroll(self, valor, HUECO, V.PintarBolsas)
    end)
    H.FondoBarra(p.desplazar)
    p.vacio = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    p.vacio:SetPoint('CENTER')
    p.vacio:SetText('No llevas nada que se pueda subastar.')
    p.huecos = {}
    for i = 1, COLUMNAS_BOLSA * FILAS_BOLSA do
        local b = CreateFrame('Button', nil, p)
        b:SetWidth(HUECO - 3); b:SetHeight(HUECO - 3)
        b:SetPoint('TOPLEFT', 6 + ((i - 1) % COLUMNAS_BOLSA) * HUECO, -5 - math.floor((i - 1) / COLUMNAS_BOLSA) * HUECO)
        b:SetFrameLevel(p:GetFrameLevel() + 2)
        b.icono = b:CreateTexture(nil, 'ARTWORK')
        b.icono:SetAllPoints()
        b.cuenta = b:CreateFontString(nil, 'OVERLAY', 'NumberFontNormalSmall')
        b.cuenta:SetPoint('BOTTOMRIGHT', -2, 2)
        b.borde = b:CreateTexture(nil, 'OVERLAY')
        b.borde:SetTexture('Interface\\Buttons\\UI-ActionButton-Border')
        b.borde:SetBlendMode('ADD')
        b.borde:SetPoint('CENTER')
        b.borde:SetWidth(HUECO * 1.7); b.borde:SetHeight(HUECO * 1.7)
        b.borde:SetAlpha(0.6)
        b.marca = b:CreateTexture(nil, 'OVERLAY')
        b.marca:SetTexture('Interface\\Buttons\\CheckButtonHilight')
        b.marca:SetBlendMode('ADD')
        b.marca:SetAllPoints()
        b:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
        b:SetScript('OnClick', function(self)
            local g = self.dato
            if not g then return end
            if HandleModifiedItemClick and IsModifiedClick() then HandleModifiedItemClick(g.enlace) return end
            Sonido()
            V.Poner(g.bolsa, g.ranura)
        end)
        b:SetScript('OnEnter', function(self)
            if not self.dato then return end
            GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
            GameTooltip:SetBagItem(self.dato.bolsa, self.dato.ranura)
            GameTooltip:Show()
        end)
        b:SetScript('OnLeave', function() GameTooltip:Hide() end)
        p.huecos[i] = b
    end
end

local function Crear(marco)
    f = marco
    V.Marco = f
    CrearFormulario()
    CrearBolsas()

    f.mirado = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    f.mirado:SetPoint('TOPLEFT', 380, -40)
    f.mirado:SetWidth(280); f.mirado:SetHeight(18); f.mirado:SetJustifyH('LEFT')
    f.releer = H.BotonTexto(f, 'Actualizar', 90, function() Sonido(); V.LeerPrecios() end, 'Volver a leer los precios de este objeto')
    f.releer:SetPoint('TOPRIGHT', -14, -38)
    f.lista = S.CrearLista(f, 'DFSubastasPrecios', {
        { titulo = 'Por unidad', ancho = 120, orden = 'unidad', derecha = true, texto = function(r)
            return r.a.compra > 0 and S.Dinero(r.a.compra / r.a.cantidad) or '|cff909090Solo puja|r'
        end },
        { titulo = 'Montones', ancho = 80, orden = 'cantidad', derecha = true,
            texto = function(r) return #r.iguales .. ' x ' .. r.a.cantidad end },
        { titulo = 'Compra', ancho = 110, orden = 'compra', derecha = true,
            texto = function(r) return r.a.compra > 0 and S.Dinero(r.a.compra) or '' end },
        { titulo = 'Vendedor', ancho = 86, orden = 'dueno', texto = function(r)
            return r.a.mia and '|cff20ff20Tuya|r' or r.a.dueno or ''
        end },
    }, FILAS)
    f.lista:SetPoint('TOPLEFT', 372, -95)
    f.lista.orden, f.lista.comparar = 'unidad', S.CompararFilas
    -- Un clic en una fila pone el precio para quedar por delante de ella
    f.lista.alClic = function(r)
        if not objeto or S.Operando() or r.a.compra <= 0 or not mirado or objeto.clave ~= mirado.clave then return end
        Sonido()
        f.lista.elegido = r
        f.lista:Pintar()
        PonerPrecio(V.Sugerido({ r.a }, mirado.clave))
    end
    f.estado = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    f.estado:SetPoint('BOTTOMLEFT', 376, 11)
    f.estado:SetWidth(400); f.estado:SetHeight(12); f.estado:SetJustifyH('LEFT')

    -- Las bolsas avisan muchas veces seguidas: se repasan una sola, al cuadro siguiente
    local repaso = CreateFrame('Frame', nil, f)
    repaso:Hide()
    repaso:SetScript('OnUpdate', function(self) self:Hide(); V.RepasarBolsas() end)
    f:RegisterEvent('BAG_UPDATE')
    f:SetScript('OnEvent', function() if f:IsVisible() then repaso:Show() end end)
end

S.Seccion('vender', {
    titulo = 'Vender', ventana = 'Crear subastas', Crear = Crear, Botones = PintarFormulario,
    AlMostrar = function()
        -- Otra visita al subastador: los precios de la anterior ya no valen
        if sesion ~= S.sesion then sesion, objeto, mirado, subastas, leido = S.sesion, nil, nil, {}, nil end
        V.RepasarBolsas()
        PintarPrecios()
        LeerCasilla()
    end,
    AlOcultar = function()
        -- Un objeto a medio leer se vuelve a leer al regresar
        if not leido then mirado, subastas = nil, {} end
    end,
})
