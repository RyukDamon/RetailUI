-- Mochila única de RetailUI (por Ryuk)
-- Junta todas las bolsas en una sola ventana, con buscador, botón de ordenar,
-- oro y monedas, como la mochila combinada del juego actual o la de ElvUI.
-- El banco también se muestra en una sola ventana.
-- Además guarda lo que lleva cada personaje para mostrar en la descripción
-- de cada objeto cuántos tienes en tus otros personajes (como Bagnon).
-- Se puede volver a las bolsas separadas con /mochila.

local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Mochila = {}
DF.Mochila = Mochila

local BOLSAS = { 0, 1, 2, 3, 4 }
local BANCO = { -1, 5, 6, 7, 8, 9, 10, 11 }
local BANCO_GENERAL = -1
local RANURAS_BANCO = NUM_BANKGENERIC_SLOTS or 28

local PREDETERMINADO = {
    activado = true,
    columnas = 10,
    columnasBanco = 14,
    tamano = 36,
    espacio = 4,
    aspecto = 'blizzard', -- 'blizzard' (marcos del juego) u 'oscuro' (plano, como ElvUI)
    nivel = true,         -- nivel de objeto sobre el equipo
    boe = true,           -- la marca BOE en lo que se liga al equiparse y aún no está ligado
    fijar = true,         -- que la mochila no se pueda arrastrar
    fijarBanco = true,    -- lo mismo para el banco
    brillo = 60,          -- intensidad del brillo de calidad (%)
    huecos = true,        -- número de huecos libres sobre el botón de la bolsa
    acomodar = true,      -- llevar lo que llega a la bolsa asignada a su tipo
    -- Texto de los objetos (cantidad y nivel)
    fuente = 'ARIALN',    -- clave de FUENTES
    textoTamano = 14,
    contorno = 'OUTLINE', -- '' (sin contorno), 'OUTLINE' (fino) o 'THICKOUTLINE' (grueso)
    sombra = true,
    colorTexto = { r = 1, g = 1, b = 1 },
    nivelCalidad = true,  -- el nivel de objeto en el color de la calidad
    posicion = nil,
    posicionBanco = nil,
}

local db, global, yo
local ventana, banco
local filtro = {}

local Aviso = DF.Herramientas.Aviso

local function IdDe(enlace)
    return enlace and tonumber(enlace:match('item:(%d+)'))
end

local Redondear = DF.Herramientas.Redondear

-----------------------------------
-- Oro y monedas

local ORO = '|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t'
local PLATA = '|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t'
local COBRE = '|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t'

local function Miles(n)
    local s = tostring(n)
    local r
    repeat
        s, r = s:gsub('^(%d+)(%d%d%d)', '%1.%2')
    until r == 0
    return s
end

local function Dinero(cobre)
    local oro = math.floor(cobre / 10000)
    local plata = math.floor(cobre / 100) % 100
    local resto = cobre % 100
    local s = ''
    if oro > 0 then s = Miles(oro) .. ORO .. ' ' end
    if oro > 0 or plata > 0 then s = s .. plata .. PLATA .. ' ' end
    return s .. resto .. COBRE
end
Mochila.Dinero = Dinero

-- Monedas: en la fila salen solo las que el jugador marca en la pestaña Monedas
-- (hasta 5; con más no se leen). La ayuda emergente las enseña todas. El juego solo
-- deja seguir 3, así que la elección se guarda aquí, por personaje
local MAXIMO_MONEDAS = 5
Mochila.MAXIMO_MONEDAS = MAXIMO_MONEDAS

local function IconoMoneda(tipoExtra, icono)
    if tipoExtra == 1 then return 'Interface\\PVPFrame\\PVP-ArenaPoints-Icon' end
    if tipoExtra == 2 then return 'Interface\\PVPFrame\\PVP-Currency-' .. (UnitFactionGroup('player') or 'Alliance') end
    return icono or ''
end

-- Mientras no se haya marcado nada aquí, valen las que ya seguía en el juego
local function Elegidas()
    if yo and yo.monedasElegidas then return yo.monedasElegidas end
    local l = {}
    if GetBackpackCurrencyInfo then
        for i = 1, MAX_WATCHED_TOKENS or 3 do
            local nombre, cantidad, tipoExtra, icono = GetBackpackCurrencyInfo(i)
            if not nombre then break end
            l[#l + 1] = { nombre = nombre, cantidad = cantidad or 0, especial = tipoExtra, icono = icono }
        end
    end
    return l
end

function Mochila.MonedaElegida(nombre)
    for i, m in ipairs(Elegidas()) do
        if m.nombre == nombre then return i end
    end
    return false
end

function Mochila.NumMonedas() return #Elegidas() end

-- Marca o quita una moneda. Devuelve false si ya no cabe (o aún no hay datos)
function Mochila.ElegirMoneda(nombre, si)
    if not yo then return false end
    local l, i = Elegidas(), Mochila.MonedaElegida(nombre)
    if si and not i then
        if #l >= MAXIMO_MONEDAS then return false end
        l[#l + 1] = { nombre = nombre }
    elseif not si and i then
        table.remove(l, i)
    end
    yo.monedasElegidas = l
    Mochila.ActualizarTodo()
    return true
end

-- Cantidad de una elegida que no sale en la lista del juego (su sección está plegada)
local function FueraDeLista(m)
    if m.especial == 1 and GetArenaCurrency then return GetArenaCurrency() end
    if m.especial == 2 and GetHonorCurrency then return GetHonorCurrency() end
    if m.id and m.id > 0 and GetItemCount then return GetItemCount(m.id) end
    return m.cantidad or 0
end

-- Primero las elegidas, en el orden en que se marcaron, y después las demás que
-- tenga (emblemas, honor, arena, sellos...). Devuelve también cuántas son elegidas
local function ListaMonedas()
    local enJuego, orden = {}, {}
    if GetCurrencyListSize and GetCurrencyListInfo then
        for i = 1, GetCurrencyListSize() do
            local nombre, cabecera, _, sinUso, _, cantidad, tipoExtra, icono, id = GetCurrencyListInfo(i)
            if nombre and not cabecera then
                enJuego[nombre] = { cantidad = cantidad or 0, especial = tipoExtra, icono = icono, id = id, sinUso = sinUso }
                orden[#orden + 1] = nombre
            end
        end
    end
    local lista, vistas = {}, {}
    for _, m in ipairs(Elegidas()) do
        local j = enJuego[m.nombre]
        if j then -- se recuerda lo que hace falta para cuando no esté a la vista
            m.cantidad, m.especial, m.icono, m.id = j.cantidad, j.especial, j.icono, j.id
        else
            m.cantidad = FueraDeLista(m)
        end
        vistas[m.nombre] = true
        lista[#lista + 1] = { m.nombre, m.cantidad, IconoMoneda(m.especial, m.icono) }
    end
    local elegidas = #lista
    for _, nombre in ipairs(orden) do
        local j = enJuego[nombre]
        if not vistas[nombre] and not j.sinUso and j.cantidad > 0 then
            vistas[nombre] = true
            lista[#lista + 1] = { nombre, j.cantidad, IconoMoneda(j.especial, j.icono) }
        end
    end
    return lista, elegidas
end
Mochila.ListaMonedas = ListaMonedas

local TAMANO_ICONO = 16

local function TextoMonedas()
    local partes = {}
    local lista, elegidas = ListaMonedas()
    for i = 1, math.min(elegidas, MAXIMO_MONEDAS) do
        local m = lista[i]
        -- El icono de honor del juego trae mucho margen transparente: se recorta
        local recorte = m[3]:find('PVP-Currency', 1, true) and ':64:64:0:40:0:40' or ''
        partes[#partes + 1] = Miles(m[2]) .. ' |T' .. m[3] .. ':' .. TAMANO_ICONO .. ':' .. TAMANO_ICONO .. ':2:0' .. recorte .. '|t'
    end
    return table.concat(partes, '    ')
end

-----------------------------------
-- Conteo de objetos de todos los personajes

local function Contar(lista)
    local t = {}
    for _, bolsa in ipairs(lista) do
        for ranura = 1, GetContainerNumSlots(bolsa) do
            local id = IdDe(GetContainerItemLink(bolsa, ranura))
            if id then
                local _, cantidad = GetContainerItemInfo(bolsa, ranura)
                t[id] = (t[id] or 0) + (cantidad or 1)
            end
        end
    end
    return t
end

local function ContarEquipado()
    local t = {}
    for ranura = 1, 19 do
        local id = IdDe(GetInventoryItemLink('player', ranura))
        if id then t[id] = (t[id] or 0) + 1 end
    end
    return t
end

local bancoAbierto = false

local function GuardarConteo()
    if not yo then return end
    yo.bolsas = Contar({ 0, 1, 2, 3, 4, KEYRING_CONTAINER or -2 })
    yo.equipado = ContarEquipado()
    if bancoAbierto then yo.banco = Contar(BANCO) end
end

-- Si Bagnon_Forever está activo, trae lo que tiene guardado de los demás personajes
local function ImportarBagnon()
    local datos = _G.BagnonForeverDB
    if type(datos) ~= 'table' then return end
    local n = 0
    for reino, personajes in pairs(datos) do
        if type(personajes) == 'table' then
            global.reinos[reino] = global.reinos[reino] or {}
            for nombre, cosas in pairs(personajes) do
                if type(cosas) == 'table' and not global.reinos[reino][nombre] then
                    local p = { bolsas = {}, banco = {}, equipado = {}, bagnon = true }
                    for clave, valor in pairs(cosas) do
                        if type(valor) == 'string' then
                            local id = tonumber(valor:match('^item:(%d+)') or valor:match('^(%d+)'))
                            local cantidad = tonumber(valor:match(',(%d+)$')) or 1
                            local destino
                            if type(clave) == 'string' and clave:match('^e%d+$') then
                                destino = p.equipado
                            elseif type(clave) == 'number' then
                                local bolsa, ranura
                                if clave < 0 then
                                    bolsa, ranura = -math.floor(-clave / 100), (-clave) % 100
                                else
                                    bolsa, ranura = math.floor(clave / 100), clave % 100
                                end
                                if ranura > 0 then
                                    if bolsa == -1 or (bolsa >= 5 and bolsa <= 11) then
                                        destino = p.banco
                                    else
                                        destino = p.bolsas
                                    end
                                end
                            end
                            if destino and id then destino[id] = (destino[id] or 0) + cantidad end
                        end
                    end
                    global.reinos[reino][nombre] = p
                    n = n + 1
                end
            end
        end
    end
    if n > 0 then Aviso('se trajeron los objetos de ' .. n .. ' personajes guardados por Bagnon.') end
end

local function Coloreado(nombre, clase)
    local c = clase and RAID_CLASS_COLORS and RAID_CLASS_COLORS[clase]
    if c then
        return string.format('|cff%02x%02x%02x%s|r', c.r * 255, c.g * 255, c.b * 255, nombre)
    end
    return nombre
end

local function AlMostrarObjeto(tt)
    if tt.dfConteo or not global then return end
    local _, enlace = tt:GetItem()
    local id = IdDe(enlace)
    if not id then return end
    local reino = global.reinos[GetRealmName()]
    if not reino then return end
    tt.dfConteo = true
    local nombres = {}
    for nombre in pairs(reino) do nombres[#nombres + 1] = nombre end
    local mio = UnitName('player')
    table.sort(nombres, function(a, b)
        if a == mio then return true end
        if b == mio then return false end
        return a < b
    end)
    local total, lineas = 0, 0
    for _, nombre in ipairs(nombres) do
        local p = reino[nombre]
        local b = p.bolsas and p.bolsas[id] or 0
        local k = p.banco and p.banco[id] or 0
        local e = p.equipado and p.equipado[id] or 0
        local suma = b + k + e
        if suma > 0 then
            local partes = {}
            if b > 0 then partes[#partes + 1] = 'Bolsas ' .. b end
            if k > 0 then partes[#partes + 1] = 'Banco ' .. k end
            if e > 0 then partes[#partes + 1] = 'Equipado ' .. e end
            tt:AddDoubleLine(Coloreado(nombre, p.clase), suma .. ' (' .. table.concat(partes, ', ') .. ')', 1, 1, 1, 1, 1, 1)
            total = total + suma
            lineas = lineas + 1
        end
    end
    if lineas > 1 then tt:AddDoubleLine('Total', total, 1, 0.82, 0, 1, 0.82, 0) end
    if lineas > 0 then tt:Show() end
end

local function EngancharDescripciones()
    for _, tt in ipairs({ GameTooltip, ItemRefTooltip }) do
        if tt and not tt.dfConteoEnganchado then
            tt.dfConteoEnganchado = true
            tt:HookScript('OnTooltipSetItem', AlMostrarObjeto)
            if tt:HasScript('OnTooltipCleared') then
                tt:HookScript('OnTooltipCleared', function(self) self.dfConteo = nil end)
            end
            tt:HookScript('OnHide', function(self) self.dfConteo = nil end)
        end
    end
end

-----------------------------------
-- Botones de objeto

local FONDO_RANURA = { bgFile = 'Interface\\Buttons\\WHITE8X8', edgeFile = 'Interface\\Buttons\\WHITE8X8', edgeSize = 1 }

-- Colores de las bolsas especiales (munición, almas, profesiones...)
local COLOR_TIPO = {
    [1] = { 0.6, 0.5, 0.2 }, [2] = { 0.6, 0.5, 0.2 }, [4] = { 0.5, 0.2, 0.6 }, [8] = { 0.4, 0.3, 0.1 },
    [32] = { 0.2, 0.5, 0.2 }, [64] = { 0.3, 0.3, 0.6 }, [128] = { 0.5, 0.4, 0.3 }, [256] = { 0.4, 0.3, 0.3 },
    [512] = { 0.6, 0.3, 0.1 }, [1024] = { 0.2, 0.4, 0.5 },
}

-- Aspecto de un botón: 'blizzard' usa el marco y la ranura vacía del juego y un
-- brillo del color de la calidad (como Bagnon); 'oscuro' es plano con borde de color
local function AplicarAspecto(b)
    local clave = db.aspecto .. db.tamano
    if b.dfAspecto == clave then return end
    b.dfAspecto = clave
    local tam = db.tamano
    b.icono:ClearAllPoints()
    if db.aspecto == 'blizzard' then
        b:SetBackdrop(nil)
        if b.normal then
            b.normal:SetAlpha(1)
            b.normal:ClearAllPoints()
            b.normal:SetPoint('CENTER', 0, -1)
            b.normal:SetWidth(tam * 64 / 37)
            b.normal:SetHeight(tam * 64 / 37)
        end
        b.icono:SetAllPoints(b)
        b.icono:SetTexCoord(0, 1, 0, 1)
        b.vacio:Show()
    else
        b:SetBackdrop(FONDO_RANURA)
        b:SetBackdropColor(0.08, 0.08, 0.1, 0.85)
        b:SetBackdropBorderColor(0.25, 0.25, 0.25, 1)
        if b.normal then b.normal:SetAlpha(0) end
        b.icono:SetPoint('TOPLEFT', 1, -1)
        b.icono:SetPoint('BOTTOMRIGHT', -1, 1)
        b.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        b.vacio:Hide()
        b.brillo:Hide()
    end
    b.brillo:SetWidth(tam * 1.8)
    b.brillo:SetHeight(tam * 1.8)
end

-- Fuentes que trae el juego
local FUENTES = {
    ARIALN = 'Fonts\\ARIALN.TTF',
    FRIZQT = 'Fonts\\FRIZQT__.TTF',
    MORPHEUS = 'Fonts\\MORPHEUS.ttf',
    SKURRI = 'Fonts\\skurri.ttf',
}

-- Fuente, tamaño, contorno, sombra y color de la cantidad y del nivel
local function AplicarTexto(b)
    local c = db.colorTexto or PREDETERMINADO.colorTexto
    local clave = table.concat({ db.fuente or '', db.textoTamano or 14, db.contorno or '', tostring(db.sombra), c.r, c.g, c.b }, ',')
    if b.textoClave == clave then return end
    b.textoClave = clave
    local fuente = FUENTES[db.fuente] or FUENTES.ARIALN
    local tam = db.textoTamano or 14
    local cantidad = _G[b:GetName() .. 'Count']
    for _, t in ipairs({ cantidad or false, b.nivel or false, b.boe or false }) do
        if t then
            t:SetFont(fuente, (t == b.nivel or t == b.boe) and math.max(8, tam - 2) or tam, db.contorno or '')
            if db.sombra then
                t:SetShadowColor(0, 0, 0, 1)
                t:SetShadowOffset(1, -1)
            else
                t:SetShadowOffset(0, 0)
            end
        end
    end
    if cantidad then cantidad:SetTextColor(c.r, c.g, c.b) end
end

-- ¿Se liga al equiparse y aún no está ligado? ¿Está ligado, o a la cuenta? Se lee del
-- texto del objeto, con un tooltip oculto; se recuerda por ranura mientras el objeto
-- no cambie. Devuelve 'boe', 'cuenta', 'ligado' o nil.
local escaner
local TEXTO_BOE = ITEM_BIND_ON_EQUIP or 'Binds when equipped'
local TEXTO_LIGADO = ITEM_SOULBOUND or 'Soulbound'
local TEXTO_CUENTA = { [ITEM_BIND_TO_ACCOUNT or 'Binds to account'] = true,
    [ITEM_ACCOUNTBOUND or 'Account Bound'] = true }
local function Ligadura(bolsa, ranura, enlace)
    if not escaner then
        escaner = CreateFrame('GameTooltip', 'DFMochilaEscaner', nil, 'GameTooltipTemplate')
    end
    escaner:SetOwner(WorldFrame or UIParent, 'ANCHOR_NONE')
    escaner:ClearLines()
    if bolsa == BANCO_GENERAL then
        escaner:SetInventoryItem('player', BankButtonIDToInvSlotID(ranura))
    elseif bolsa then
        escaner:SetBagItem(bolsa, ranura)
    else
        escaner:SetHyperlink(enlace:match('item:[%-%d:]+')) -- sin ranura: el objeto en general
    end
    local tipo
    for i = 2, math.min(6, escaner:NumLines() or 0) do
        local linea = _G['DFMochilaEscanerTextLeft' .. i]
        local t = linea and linea:GetText()
        if t == TEXTO_LIGADO then tipo = 'ligado' break end
        if t == TEXTO_BOE then tipo = 'boe' break end
        if t and TEXTO_CUENTA[t] then tipo = 'cuenta' break end
    end
    escaner:Hide()
    return tipo
end
local function EsBOE(bolsa, ranura, enlace) return Ligadura(bolsa, ranura, enlace) == 'boe' end
Mochila.EsBOE = EsBOE
Mochila.Ligadura = Ligadura

local function Estilizar(b)
    local n = b:GetName()
    b.normal = _G[n .. 'NormalTexture'] or b:GetNormalTexture()
    b.icono = _G[n .. 'IconTexture']
    -- Ranura vacía y brillo de calidad para el aspecto de Blizzard
    b.vacio = b:CreateTexture(nil, 'BACKGROUND')
    b.vacio:SetTexture('Interface\\PaperDoll\\UI-Backpack-EmptySlot')
    b.vacio:SetAllPoints(b)
    b.brillo = b:CreateTexture(nil, 'OVERLAY')
    b.brillo:SetTexture('Interface\\Buttons\\UI-ActionButton-Border')
    b.brillo:SetBlendMode('ADD')
    b.brillo:SetPoint('CENTER', b, 'CENTER', 0, 0)
    b.brillo:Hide()
    -- Nivel de objeto (arriba a la izquierda)
    b.nivel = b:CreateFontString(nil, 'OVERLAY', 'NumberFontNormalSmall')
    b.nivel:SetPoint('TOPLEFT', 2, -2)
    -- BOE: se liga al equiparse y todavía se puede pasar (abajo a la izquierda)
    b.boe = b:CreateFontString(nil, 'OVERLAY', 'NumberFontNormalSmall')
    b.boe:SetPoint('BOTTOMLEFT', 2, 2)
    b.boe:SetTextColor(0.3, 1, 0.3)
    local enfriamiento = _G[n .. 'Cooldown']
    if enfriamiento then
        enfriamiento:ClearAllPoints()
        enfriamiento:SetAllPoints(b.icono)
    end
    b.mision = _G[n .. 'IconQuestTexture']
    if b.mision then
        b.mision:ClearAllPoints()
        b.mision:SetAllPoints(b)
    end
    -- Moneda para la chatarra (objetos grises)
    b.chatarra = b:CreateTexture(nil, 'OVERLAY')
    b.chatarra:SetTexture('Interface\\Buttons\\UI-GroupLoot-Coin-Up')
    b.chatarra:SetWidth(14)
    b.chatarra:SetHeight(14)
    b.chatarra:SetPoint('TOPRIGHT', -1, -1)
    b.chatarra:Hide()
    AplicarAspecto(b)
end

local function CrearBoton(v, bolsa, ranura)
    v.contenedores[bolsa] = v.contenedores[bolsa] or {}
    local c = v.contenedores[bolsa]
    if not c.marco then
        c.marco = CreateFrame('Frame', nil, v)
        c.marco:SetID(bolsa)
        c.marco:SetAllPoints(v)
    end
    if c[ranura] then return c[ranura] end
    local nombre = v:GetName() .. 'Bolsa' .. (bolsa + 2) .. 'Ranura' .. ranura
    local plantilla = bolsa == BANCO_GENERAL and 'BankItemButtonGenericTemplate' or 'ContainerFrameItemButtonTemplate'
    local b = CreateFrame('Button', nombre, c.marco, plantilla)
    b:SetID(ranura)
    b.bolsa = bolsa
    if bolsa == BANCO_GENERAL and not b.GetInventorySlot then
        b.GetInventorySlot = function(self) return BankButtonIDToInvSlotID(self:GetID()) end
    end
    Estilizar(b)
    c[ranura] = b
    return b
end

-- Pinta el botón según el buscador
local function Filtrar(b, texto)
    -- b.ligTipo: cómo está ligado lo de esta ranura (lo lee ActualizarBoton)
    if not texto or texto == '' then
        b.icono:SetDesaturated(false)
        b:SetAlpha(1)
        return
    end
    local coincide = false
    if b.enlace and DF.BolsasFiltro then
        coincide = DF.BolsasFiltro.Coincide(b.enlace, texto, b.ligTipo)
    elseif b.enlace then
        local nombre, _, _, _, _, tipo, subtipo = GetItemInfo(b.enlace)
        for _, s in ipairs({ nombre, tipo, subtipo }) do
            if s and s:lower():find(texto, 1, true) then
                coincide = true
                break
            end
        end
        -- Una profesión: sus materiales, recetas, bolsas, herramientas y lo que fabrica
        if not coincide and DF.Oficios then coincide = DF.Oficios.Coincide(b.enlace, texto) end
    end
    b:SetAlpha(coincide and 1 or 0.25)
end

-- Ranuras de equipo en las que el nivel no dice nada
local SIN_NIVEL = { INVTYPE_BAG = true, INVTYPE_AMMO = true, INVTYPE_BODY = true, INVTYPE_TABARD = true }

-- Pinta en la casilla el objeto, su calidad, nivel, BOE y chatarra. La usan la mochila, el
-- banco y el banco de hermandad. ct: color de la ranura vacía de las bolsas especiales
local function Pintar(b, textura, cantidad, bloqueado, enlace, ligadura, mision, ct)
    b.enlace = enlace
    b.hasItem = textura and 1 or nil
    SetItemButtonTexture(b, textura)
    SetItemButtonCount(b, cantidad)
    SetItemButtonDesaturated(b, bloqueado, 0.5, 0.5, 0.5)
    AplicarTexto(b)
    AplicarAspecto(b)

    local calidad = enlace and select(3, GetItemInfo(enlace))
    local r, g, a, resaltar
    local cc = DF.Herramientas.ColorCalidad(calidad, ligadura == 'cuenta')
    if mision then
        r, g, a, resaltar = 1, 0.82, 0, true
    elseif cc and (calidad > 1 or ligadura == 'cuenta') then
        r, g, a, resaltar = cc.r, cc.g, cc.b, true
    end
    if db.aspecto == 'blizzard' then
        if resaltar and (db.brillo or 60) > 0 then
            b.brillo:SetVertexColor(r, g, a)
            b.brillo:SetAlpha((db.brillo or 60) / 100)
            b.brillo:Show()
        else
            b.brillo:Hide()
        end
        -- Las bolsas especiales tiñen su ranura vacía
        if ct then b.vacio:SetVertexColor(ct[1] * 1.6, ct[2] * 1.6, ct[3] * 1.6) else b.vacio:SetVertexColor(1, 1, 1) end
    elseif resaltar then
        b:SetBackdropBorderColor(r, g, a, math.max(0.15, (db.brillo or 60) / 100))
    elseif ct then
        b:SetBackdropBorderColor(ct[1], ct[2], ct[3], 1)
    else
        b:SetBackdropBorderColor(0.25, 0.25, 0.25, 1)
    end

    -- Nivel de objeto sobre armas y armaduras
    local texto = ''
    if db.nivel and enlace then
        local _, _, q, nivel, _, _, _, _, ranuraEquipo = GetItemInfo(enlace)
        if nivel and nivel > 1 and ranuraEquipo and ranuraEquipo ~= '' and not SIN_NIVEL[ranuraEquipo] and q ~= 7 then
            texto = nivel
            local c = db.nivelCalidad and q and ITEM_QUALITY_COLORS[q] or db.colorTexto or PREDETERMINADO.colorTexto
            b.nivel:SetTextColor(c.r, c.g, c.b)
        end
    end
    b.nivel:SetText(texto)
    -- Marca BOE solo en lo que se equipa (armas, armaduras, bolsas)
    local boe = false
    if db.boe and ligadura == 'boe' then
        local ranuraEquipo = select(9, GetItemInfo(enlace))
        boe = ranuraEquipo and ranuraEquipo ~= '' and true or false
    end
    b.boe:SetText(boe and 'BOE' or '')
    -- Lo que vendería el botón del vendedor (VendedorChatarra.lua); sin él, lo gris
    local chatarra = calidad == 0
    if enlace and DF.Chatarra then chatarra = DF.Chatarra.Es(tonumber(enlace:match('item:(%d+)')), calidad) end
    if chatarra then b.chatarra:Show() else b.chatarra:Hide() end
end

local function ActualizarBoton(v, b)
    local bolsa, ranura = b.bolsa, b:GetID()
    local textura, cantidad, bloqueado = GetContainerItemInfo(bolsa, ranura)
    local enlace = GetContainerItemLink(bolsa, ranura)
    local calidad = enlace and select(3, GetItemInfo(enlace))
    local esMision, idMision, activa
    if GetContainerItemQuestInfo then esMision, idMision, activa = GetContainerItemQuestInfo(bolsa, ranura) end
    if b.mision then
        if idMision and not activa then
            b.mision:SetTexture(TEXTURE_ITEM_QUEST_BANG)
            b.mision:Show()
        elseif idMision or esMision then
            b.mision:SetTexture(TEXTURE_ITEM_QUEST_BORDER)
            b.mision:Show()
        else
            b.mision:Hide()
        end
    end
    -- Cómo se liga (se lee una vez por objeto y ranura): BOE o ligado a la cuenta
    local ligadura
    if enlace and calidad then
        if b.ligEnlace == enlace and b.ligRanura == bolsa .. ':' .. ranura then
            ligadura = b.ligTipo
        else
            ligadura = Ligadura(bolsa, ranura, enlace)
            b.ligEnlace, b.ligRanura, b.ligTipo = enlace, bolsa .. ':' .. ranura, ligadura
        end
    end
    local tipo = v.tipos and v.tipos[bolsa]
    Pintar(b, textura, cantidad, bloqueado, enlace, ligadura, esMision or idMision, tipo and COLOR_TIPO[tipo])

    local enfriamiento = _G[b:GetName() .. 'Cooldown']
    if textura then
        if bolsa == BANCO_GENERAL then
            BankFrame_UpdateCooldown(BANCO_GENERAL, b)
        else
            ContainerFrame_UpdateCooldown(bolsa, b)
        end
    elseif enfriamiento then
        enfriamiento:Hide()
    end
    b.readable = select(5, GetContainerItemInfo(bolsa, ranura))
    if GameTooltip:GetOwner() == b and b.UpdateTooltip then b.UpdateTooltip(b) end
    Filtrar(b, filtro[v])
end

-----------------------------------
-- Ordenar

local ordenando
local reloj = CreateFrame('Frame')
reloj:Hide()

-----------------------------------
-- Bolsas asignadas (como en Retail): cada bolsa puede preferir unos tipos de objeto.
-- No es una restricción: el ordenar llena primero esa bolsa con esos objetos y lo que
-- llega nuevo se lleva ahí si hay sitio; lo que no cabe va a las demás bolsas.
-- También se puede excluir una bolsa del ordenar. Se guarda por personaje.

local CATEGORIAS = {
    { 'equipo', 'Equipo' },
    { 'consumible', 'Consumibles' },
    { 'profesion', 'Materiales de profesión' },
    { 'mision', 'Objetos de misión' },
    { 'chatarra', 'Chatarra' },
}
Mochila.CATEGORIAS = CATEGORIAS

local function Asignada(bolsa)
    return yo and yo.asignar and yo.asignar[bolsa]
end
Mochila.Asignada = Asignada

function Mochila.Asignar(bolsa, campo, valor)
    if not yo then return end
    yo.asignar = yo.asignar or {}
    local a = yo.asignar[bolsa] or {}
    a[campo] = valor or nil
    yo.asignar[bolsa] = next(a) and a or nil
end

-- Una sola categoría por objeto (la primera que encaja)
local function Categoria(o, bolsa, ranura)
    if o.calidad == 0 then return 'chatarra' end
    if o.clase == 12 or (GetContainerItemQuestInfo and GetContainerItemQuestInfo(bolsa, ranura)) then return 'mision' end
    if o.clase == 1 or o.clase == 2 or (o.equipo ~= 99 and o.clase ~= 3) then return 'equipo' end
    if o.clase == 4 then return 'consumible' end
    if o.clase == 6 or o.clase == 9 or o.clase == 10 or o.clase == 5 then return 'profesion' end
    return 'otros'
end

local function Lugares(lista)
    -- Solo las bolsas normales; las de profesión o munición quedan como están, y
    -- también las excluidas del ordenar
    local lugares = {}
    for _, bolsa in ipairs(lista) do
        local _, tipo = GetContainerNumFreeSlots(bolsa)
        local a = Asignada(bolsa)
        if (bolsa == BANCO_GENERAL or bolsa == 0 or tipo == 0) and not (a and a.ignorar) then
            for ranura = 1, GetContainerNumSlots(bolsa) do
                lugares[#lugares + 1] = { bolsa, ranura }
            end
        end
    end
    return lugares
end

local ORDEN_CLASE, ORDEN_SUBCLASE
local function Ordenes()
    if ORDEN_CLASE then return end
    ORDEN_CLASE, ORDEN_SUBCLASE = {}, {}
    local clases = { GetAuctionItemClasses() }
    for i, clase in ipairs(clases) do
        ORDEN_CLASE[clase] = i
        ORDEN_SUBCLASE[clase] = {}
        for j, sub in ipairs({ GetAuctionItemSubClasses(i) }) do ORDEN_SUBCLASE[clase][sub] = j end
    end
end

local PIEDRA_HOGAR = 6948

-- Orden de las ranuras de equipo, para que las piezas queden agrupadas
local ORDEN_EQUIPO = {}
for n, ranura in ipairs({ 'INVTYPE_HEAD', 'INVTYPE_NECK', 'INVTYPE_SHOULDER', 'INVTYPE_CLOAK', 'INVTYPE_CHEST',
    'INVTYPE_ROBE', 'INVTYPE_BODY', 'INVTYPE_TABARD', 'INVTYPE_WRIST', 'INVTYPE_HAND', 'INVTYPE_WAIST',
    'INVTYPE_LEGS', 'INVTYPE_FEET', 'INVTYPE_FINGER', 'INVTYPE_TRINKET', 'INVTYPE_2HWEAPON', 'INVTYPE_WEAPON',
    'INVTYPE_WEAPONMAINHAND', 'INVTYPE_WEAPONOFFHAND', 'INVTYPE_SHIELD', 'INVTYPE_HOLDABLE', 'INVTYPE_RANGED',
    'INVTYPE_RANGEDRIGHT', 'INVTYPE_THROWN', 'INVTYPE_RELIC', 'INVTYPE_BAG', 'INVTYPE_QUIVER' }) do
    ORDEN_EQUIPO[ranura] = n
end

-- Clase del juego (Item.dbc) -> lugar en la lista de la casa de subastas, para los
-- objetos que el juego aún no tiene en su caché (se sacan de la base del addon)
local CLASE_A_ORDEN = { [2] = 1, [4] = 2, [1] = 3, [0] = 4, [16] = 5, [7] = 6, [6] = 7, [11] = 8, [9] = 9,
    [3] = 10, [15] = 11, [5] = 11, [13] = 11, [12] = 12 }

local function Leer(lugares)
    Ordenes()
    local c = {}
    for i, l in ipairs(lugares) do
        local enlace = GetContainerItemLink(l[1], l[2])
        if enlace then
            local _, cantidad, bloqueado = GetContainerItemInfo(l[1], l[2])
            local nombre, _, calidad, nivel, _, clase, subclase, maximo, equipo = GetItemInfo(enlace)
            local id = IdDe(enlace)
            local n = cantidad or 1
            local orden, ordenSub
            if clase then
                orden = ORDEN_CLASE[clase] or 99
                ordenSub = ORDEN_SUBCLASE[clase] and ORDEN_SUBCLASE[clase][subclase] or 99
            elseif DF.Datos and DF.Datos.Objeto then
                -- Aún no está en la caché: la base del addon sabe su clase y su ranura
                local c, sc, ranura = DF.Datos.Objeto(id)
                orden, ordenSub = c and CLASE_A_ORDEN[c] or 99, sc and sc + 1 or 99
                equipo = ranura and DF.Datos.RANURAS[ranura] or equipo
            end
            c[i] = {
                id = id, enlace = enlace, n = n, maximo = maximo or 1, bloqueado = bloqueado,
                nombre = nombre or '', calidad = calidad or 1, nivel = nivel or 0,
                prioridad = id == PIEDRA_HOGAR and 0 or 1,
                clase = orden or 99,
                subclase = ordenSub or 99,
                equipo = ORDEN_EQUIPO[equipo or ''] or 99,
                -- Lo que identifica a un objeto al compararlo con su lugar de destino
                clave = enlace .. '#' .. n,
            }
            c[i].categoria = Categoria(c[i], l[1], l[2])
        end
    end
    return c
end

-- Orden por rareza, como en Retail: primero la piedra de hogar; después de mejor a
-- peor calidad y, dentro de cada calidad, por tipo, ranura, nivel y nombre
local function Antes(a, b)
    if a.prioridad ~= b.prioridad then return a.prioridad < b.prioridad end
    if a.calidad ~= b.calidad then return a.calidad > b.calidad end
    if a.clase ~= b.clase then return a.clase < b.clase end
    if a.subclase ~= b.subclase then return a.subclase < b.subclase end
    if a.equipo ~= b.equipo then return a.equipo < b.equipo end
    if a.nivel ~= b.nivel then return a.nivel > b.nivel end
    if a.nombre ~= b.nombre then return a.nombre < b.nombre end
    if a.id ~= b.id then return a.id < b.id end
    if a.n ~= b.n then return a.n > b.n end
    return a.enlace < b.enlace
end

local function Bloqueado(l) return select(3, GetContainerItemInfo(l[1], l[2])) end

-- Mueve (o intercambia) lo de una ranura a otra. Es instantáneo para el juego: el
-- servidor lo confirma después y mientras tanto las dos ranuras quedan bloqueadas.
local function Mover(de, a)
    PickupContainerItem(de[1], de[2])
    PickupContainerItem(a[1], a[2])
    if CursorHasItem() then ClearCursor() end
end

-- Cada vuelta hace de una vez todos los movimientos posibles (los que no tocan una
-- ranura bloqueada ni una ya usada en esta vuelta) y luego espera al servidor. Así se
-- ordena en pocas vueltas en vez de un objeto por vez.
-- Devuelve 'listo', 'movio' (hay que esperar y repetir) o 'espera' (todo bloqueado).
local MAX_POR_VUELTA = 40

local function JuntarPilas(lugares, c, usados)
    local hechos = 0
    for j = #lugares, 2, -1 do
        local b = c[j]
        if b and not usados[j] and b.maximo > 1 and b.n < b.maximo then
            for i = 1, j - 1 do
                local a = c[i]
                if a and not usados[i] and a.id == b.id and a.n < a.maximo then
                    if not a.bloqueado and not b.bloqueado then
                        Mover(lugares[j], lugares[i])
                        hechos = hechos + 1
                    end
                    usados[i], usados[j] = true, true
                    break
                end
            end
        end
        if hechos >= MAX_POR_VUELTA then break end
    end
    return hechos
end

local function Destino(lugares, c)
    -- Ranuras de cada bolsa asignada (en orden) y las del resto
    local asignadas, porBolsa, generales = {}, {}, {}
    for i, l in ipairs(lugares) do
        local a = Asignada(l[1])
        if a and next(a) then
            if not porBolsa[l[1]] then
                porBolsa[l[1]] = { acepta = a, ranuras = {}, usadas = 0 }
                asignadas[#asignadas + 1] = porBolsa[l[1]]
            end
            local t = porBolsa[l[1]].ranuras
            t[#t + 1] = i
        else
            generales[#generales + 1] = i
        end
    end
    local todos = {}
    for i = 1, #lugares do if c[i] then todos[#todos + 1] = c[i] end end
    table.sort(todos, Antes)
    local destino, normales, basura = {}, {}, {}
    for _, o in ipairs(todos) do
        local puesto = false
        for _, b in ipairs(asignadas) do
            if b.acepta[o.categoria] and b.usadas < #b.ranuras then
                b.usadas = b.usadas + 1
                destino[b.ranuras[b.usadas]] = o.clave
                puesto = true
                break
            end
        end
        if not puesto then
            if o.calidad == 0 then basura[#basura + 1] = o else normales[#normales + 1] = o end
        end
    end
    -- En el resto: lo bueno desde la primera ranura y la chatarra (gris) pegada al
    -- final, en la última ranura hacia atrás. Si no cabe todo, lo que sobra entra en
    -- los huecos libres de las bolsas asignadas.
    local extra = {}
    for _, b in ipairs(asignadas) do
        for k = b.usadas + 1, #b.ranuras do extra[#extra + 1] = b.ranuras[k] end
    end
    -- Dos punteros por lista: lo bueno avanza desde el principio y la chatarra desde
    -- el final; cuando se encuentran se pasa a los huecos de las asignadas
    local listas = { generales, extra }
    local function Repartir(objetos, desdeAtras)
        for _, o in ipairs(objetos) do
            for _, l in ipairs(listas) do
                l.a, l.z = l.a or 1, l.z or #l
                if l.a <= l.z then
                    if desdeAtras then destino[l[l.z]] = o.clave; l.z = l.z - 1
                    else destino[l[l.a]] = o.clave; l.a = l.a + 1 end
                    break
                end
            end
        end
    end
    Repartir(normales, false)
    Repartir(basura, true)
    return destino
end
Mochila.Destino = Destino

local function Vuelta(lugares)
    local c = Leer(lugares)
    local usados = {}
    -- 1) Juntar las pilas incompletas
    local juntadas = JuntarPilas(lugares, c, usados)
    if juntadas > 0 then return 'movio' end
    if next(usados) then return 'espera' end
    -- 2) Llevar cada objeto a su lugar
    local destino = Destino(lugares, c)
    local function Clave(i) return c[i] and c[i].clave end
    local movidos, faltan = 0, false
    for k = 1, #lugares do
        local quiero = destino[k]
        if Clave(k) ~= quiero then
            faltan = true
            if quiero and not usados[k] and not (c[k] and c[k].bloqueado) and not Bloqueado(lugares[k]) then
                -- Un objeto igual que esté fuera de su sitio (mejor uno que no esté ya bien)
                local j
                for x = 1, #lugares do
                    if x ~= k and not usados[x] and Clave(x) == quiero and Clave(x) ~= destino[x]
                        and not c[x].bloqueado then
                        j = x
                        break
                    end
                end
                if j then
                    Mover(lugares[j], lugares[k])
                    c[j], c[k] = c[k], c[j]
                    usados[j], usados[k] = true, true
                    movidos = movidos + 1
                    if movidos >= MAX_POR_VUELTA then break end
                end
            end
        end
    end
    if movidos > 0 then return 'movio' end
    return faltan and 'espera' or 'listo'
end
Mochila.Vuelta = Vuelta

local function TerminarOrden(mensaje)
    ordenando = nil
    reloj.lugares = nil
    reloj:Hide()
    if mensaje then Aviso(mensaje) end
    if ventana and ventana:IsShown() then ventana:Actualizar() end
    if banco and banco:IsShown() then banco:Actualizar() end
end

reloj:SetScript('OnUpdate', function(self, dt)
    self.espera = (self.espera or 0) + dt
    self.total = (self.total or 0) + dt
    if self.espera < 0.05 then return end
    if self.total > 30 then TerminarOrden('no se pudo terminar de ordenar.') return end
    -- Espera a que el servidor confirme los movimientos de la vuelta anterior
    for _, l in ipairs(self.lugares) do
        if Bloqueado(l) then
            if self.espera > 5 then TerminarOrden('no se pudo terminar de ordenar.') end
            return
        end
    end
    self.espera = 0
    local bien, estado = pcall(Vuelta, self.lugares)
    if not bien then
        TerminarOrden('error al ordenar: ' .. tostring(estado))
    elseif estado == 'listo' then
        TerminarOrden()
    else
        self.vueltas = self.vueltas + 1
        if self.vueltas > 200 then TerminarOrden('no se pudo terminar de ordenar.') end
    end
end)

function Mochila.Ordenar(lista)
    if ordenando then return end
    if CursorHasItem() then ClearCursor() end
    ordenando = true
    reloj.lugares = Lugares(lista)
    reloj.espera, reloj.total, reloj.vueltas = 0.05, 0, 0
    reloj:Show()
end

-----------------------------------
-- Ventanas

local FONDO_VENTANA = {
    bgFile = 'Interface\\Buttons\\WHITE8X8', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
    tile = false, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 },
}
-- Fondo y marco dorado de las ventanas del juego
-- Borde de esquinas redondeadas (el de las descripciones), como las ventanas de Retail
local FONDO_BLIZZARD = {
    bgFile = 'Interface\\DialogFrame\\UI-DialogBox-Background', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
    tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 },
}

local function AspectoVentana(v)
    if v.dfAspecto == db.aspecto then return end
    v.dfAspecto = db.aspecto
    if db.aspecto == 'blizzard' then
        DF.Herramientas.Material(v)
    else
        DF.Herramientas.SinMaterial(v)
        v:SetBackdrop(FONDO_VENTANA)
        v:SetBackdropColor(0.05, 0.05, 0.07, 0.94)
        v:SetBackdropBorderColor(0.55, 0.45, 0.3, 1)
    end
    if v.ranuras then
        for _, r in ipairs(v.ranuras) do
            local normal = _G[r:GetName() .. 'NormalTexture'] or r:GetNormalTexture()
            if db.aspecto == 'blizzard' then
                r:SetBackdrop(nil)
                if normal then
                    normal:SetAlpha(1)
                    normal:ClearAllPoints()
                    normal:SetPoint('CENTER', 0, -1)
                    normal:SetWidth(r:GetWidth() * 64 / 37)
                    normal:SetHeight(r:GetHeight() * 64 / 37)
                end
            else
                r:SetBackdrop(FONDO_RANURA)
                r:SetBackdropColor(0.08, 0.08, 0.1, 0.85)
                r:SetBackdropBorderColor(0.25, 0.25, 0.25, 1)
                if normal then normal:SetAlpha(0) end
            end
        end
    end
end

local function BotonIcono(padre, icono, ayuda, alClic)
    local b = CreateFrame('Button', nil, padre)
    b:SetWidth(22)
    b:SetHeight(22)
    -- Textura propia: si el icono no existe en este cliente, el botón igual se crea
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetAllPoints()
    b.icono:SetTexture(icono)
    b.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
    b:SetScript('OnClick', alClic)
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_TOP')
        GameTooltip:SetText(ayuda, 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    return b
end

local function GuardarPosicion(v)
    local punto, _, relativo, x, y = v:GetPoint(1)
    db[v.campoPosicion] = { punto, relativo, x, y }
end

local function Colocar(v)
    v:ClearAllPoints()
    local p = db[v.campoPosicion]
    if p then
        v:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else
        v:SetPoint(unpack(v.posicionInicial))
    end
end

local ARRIBA, ABAJO, MARGEN = 56, 28, 10

local function Organizar(v)
    local tam, esp = db.tamano, db.espacio
    local columnas = v.esBanco and db.columnasBanco or db.columnas
    local col, fila = 0, 0
    v.tipos = {}
    for _, bolsa in ipairs(v.lista) do
        local n = GetContainerNumSlots(bolsa)
        local _, tipo = GetContainerNumFreeSlots(bolsa)
        v.tipos[bolsa] = tipo
        local c = v.contenedores[bolsa]
        for ranura = 1, n do
            local b = CrearBoton(v, bolsa, ranura)
            b:SetWidth(tam)
            b:SetHeight(tam)
            b:ClearAllPoints()
            b:SetPoint('TOPLEFT', v, 'TOPLEFT', MARGEN + col * (tam + esp), -ARRIBA - fila * (tam + esp))
            b:Show()
            col = col + 1
            if col >= columnas then
                col = 0
                fila = fila + 1
            end
        end
        c = v.contenedores[bolsa]
        if c then
            for ranura, b in pairs(c) do
                if type(ranura) == 'number' and ranura > n then b:Hide() end
            end
        end
    end
    local filas = fila + (col > 0 and 1 or 0)
    v:SetWidth(MARGEN * 2 + columnas * (tam + esp) - esp)
    v:SetHeight(ARRIBA + math.max(1, filas) * (tam + esp) - esp + ABAJO + (v.extraAbajo or 0))
end

local function Libres(lista)
    local libres, total = 0, 0
    for _, bolsa in ipairs(lista) do
        local n = GetContainerNumSlots(bolsa)
        total = total + n
        libres = libres + (GetContainerNumFreeSlots(bolsa) or 0)
    end
    return libres, total
end

local function Actualizar(v)
    if not v:IsShown() then return end
    AspectoVentana(v)
    if v.ActualizarPie then v:ActualizarPie() end
    Organizar(v)
    for _, bolsa in ipairs(v.lista) do
        local c = v.contenedores[bolsa]
        if c then
            for ranura = 1, GetContainerNumSlots(bolsa) do
                if c[ranura] then ActualizarBoton(v, c[ranura]) end
            end
        end
    end
    local libres, total = Libres(v.lista)
    v.libres:SetText(libres .. '/' .. total)
    if v.llavero and v.llavero:IsShown() then v.llavero:Actualizar() end
end

local function ActualizarBloqueo(v, bolsa, ranura)
    local c = v.contenedores[bolsa]
    local b = c and c[ranura]
    if b and b:IsShown() then
        local _, _, bloqueado = GetContainerItemInfo(bolsa, ranura)
        SetItemButtonDesaturated(b, bloqueado, 0.5, 0.5, 0.5)
    end
end

-- Las ventanas con buscador: mochila, banco y banco de hermandad
local conBuscador = {}

-- Buscador de una ventana. derecha: sitio que deja libre al final para otros botones.
-- La ventana trae AplicarFiltro(texto en minúsculas), que atenúa lo que no coincide
local function CrearBuscador(v, nombre, derecha)
    local buscar = CreateFrame('EditBox', nombre .. 'Buscar', v, 'InputBoxTemplate')
    buscar:SetAutoFocus(false)
    buscar:SetHeight(18)
    buscar:SetPoint('TOPLEFT', MARGEN + 6, -28)
    buscar:SetPoint('RIGHT', v, 'RIGHT', -derecha, 0)
    buscar.ayuda = buscar:CreateFontString(nil, 'ARTWORK', 'GameFontDisableSmall')
    buscar.ayuda:SetPoint('LEFT', 2, 0)
    buscar.ayuda:SetText('Buscar: nombre, profesión, casilla...')
    buscar:SetScript('OnEscapePressed', function(self)
        self:SetText('')
        self:ClearFocus()
    end)
    buscar:SetScript('OnEnterPressed', function(self) self:ClearFocus() end)
    -- La ayuda sale hacia arriba, para no tapar lo filtrado, y solo si el ratón
    -- se queda un par de segundos encima
    local function Ayuda(self, pasado)
        self.espera = self.espera + (pasado or 0)
        if self.espera < 2 then return end
        self:SetScript('OnUpdate', nil)
        GameTooltip:SetOwner(self, 'ANCHOR_TOP')
        DF.BolsasFiltro.Ayuda(GameTooltip)
        GameTooltip:Show()
    end
    buscar:SetScript('OnEnter', function(self)
        if not DF.BolsasFiltro then return end
        self.espera = 0
        self:SetScript('OnUpdate', Ayuda)
    end)
    buscar:SetScript('OnLeave', function(self)
        self:SetScript('OnUpdate', nil)
        GameTooltip:Hide()
    end)
    buscar:SetScript('OnEditFocusGained', function(self) self.ayuda:Hide() end)
    buscar:SetScript('OnEditFocusLost', function(self)
        if self:GetText() == '' then self.ayuda:Show() end
    end)
    -- Lo escrito vale para todas las ventanas con buscador a la vez
    buscar:SetScript('OnTextChanged', function(self)
        local t = self:GetText()
        if t ~= '' then self.ayuda:Hide() end
        local function Aplicar(w)
            if t == '' then w.buscar.borrar:Hide() else w.buscar.borrar:Show() end
            w:AplicarFiltro(t:lower())
        end
        Aplicar(v)
        for _, otra in ipairs(conBuscador) do
            if otra ~= v and otra.buscar:GetText() ~= t then
                otra.buscar:SetText(t)
                if t == '' then otra.buscar.ayuda:Show() else otra.buscar.ayuda:Hide() end
                Aplicar(otra)
            end
        end
    end)
    v.buscar = buscar

    -- La x al final del buscador (como en Retail): borra lo escrito de una vez
    local borrar = CreateFrame('Button', nil, buscar)
    borrar:SetWidth(14)
    borrar:SetHeight(14)
    borrar:SetPoint('RIGHT', -3, 0)
    borrar:SetNormalTexture('Interface\\FriendsFrame\\ClearBroadcastIcon')
    borrar:SetHighlightTexture('Interface\\FriendsFrame\\ClearBroadcastIcon', 'ADD')
    borrar:SetScript('OnClick', function()
        PlaySound('igMainMenuOptionCheckBoxOn')
        buscar:SetText('')
        buscar:ClearFocus()
        buscar.ayuda:Show()
    end)
    borrar:Hide()
    buscar.borrar = borrar
    buscar:SetTextInsets(0, 18, 0, 0)
    conBuscador[#conBuscador + 1] = v
    return buscar
end

-- Filtro de la mochila y del banco: sus casillas van por bolsa y ranura
local function FiltrarBolsas(v, texto)
    filtro[v] = texto
    for _, c in pairs(v.contenedores) do
        for ranura, b in pairs(c) do
            if type(ranura) == 'number' and b:IsShown() then Filtrar(b, texto) end
        end
    end
end

local function CrearVentana(nombre, titulo, lista, esBanco, posicionInicial, campoPosicion)
    local v = CreateFrame('Frame', nombre, UIParent)
    v:Hide()
    v.lista = lista
    v.esBanco = esBanco
    v.contenedores = {}
    v.AplicarFiltro = FiltrarBolsas
    v.posicionInicial = posicionInicial
    v.campoPosicion = campoPosicion
    v:SetFrameStrata('HIGH')
    v:SetToplevel(true)
    v:SetClampedToScreen(true)
    v:EnableMouse(true)
    v:SetMovable(true)
    v:RegisterForDrag('LeftButton')
    v:SetBackdrop(FONDO_VENTANA)
    v:SetBackdropColor(0.05, 0.05, 0.07, 0.94)
    v:SetBackdropBorderColor(0.55, 0.45, 0.3, 1)
    v:SetScript('OnDragStart', function(self)
        local fija = self.esBanco and db.fijarBanco or (not self.esBanco and db.fijar)
        -- El banco va en el orden de ventanas: con su candado abierto se arrastra
        if self.esBanco and DF.Orden and DF.Orden.Activo() and DF.Orden.Libre('banco') then fija = false end
        if not fija then self:StartMoving() end
    end)
    v:SetScript('OnDragStop', function(self)
        self:StopMovingOrSizing()
        GuardarPosicion(self)
    end)
    tinsert(UISpecialFrames, nombre)

    v.titulo = v:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    v.titulo:SetPoint('TOP', 0, -9)
    v.titulo:SetText(titulo)

    v.cerrar = CreateFrame('Button', nil, v, 'UIPanelCloseButton')
    v.cerrar:SetPoint('TOPRIGHT', 2, 2)

    local buscar = CrearBuscador(v, nombre, 64)

    -- La escobita de Retail: en la textura, a la izquierda normal y a la derecha pulsada
    v.ordenar = BotonIcono(v, 'Interface\\AddOns\\RetailUI\\Textures\\Bolsas\\Ordenar', 'Ordenar', function()
        Mochila.Ordenar(v.lista)
    end)
    local function Escoba(pulsada)
        v.ordenar.icono:SetTexCoord(pulsada and 65 / 128 or 1 / 128, pulsada and 127 / 128 or 63 / 128, 1 / 64, 63 / 64)
    end
    Escoba(false)
    v.ordenar:SetWidth(24); v.ordenar:SetHeight(24)
    v.ordenar:SetScript('OnMouseDown', function() Escoba(true) end)
    v.ordenar:SetScript('OnMouseUp', function() Escoba(false) end)
    v.ordenar:SetPoint('LEFT', buscar, 'RIGHT', 6, 0)

    -- Pie: ranuras libres, monedas y oro
    v.libres = v:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    v.libres:SetPoint('BOTTOMLEFT', MARGEN, 10)
    v.dinero = v:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    v.dinero:SetPoint('BOTTOMRIGHT', -MARGEN, 10)

    v.Actualizar = Actualizar
    v:SetScript('OnShow', function(self)
        PlaySound('igBackPackOpen')
        Colocar(self)
        self:Actualizar()
    end)
    return v
end

-- Lo que comparte con el banco de hermandad (BancoHermandad.lua)
Mochila.Piezas = {
    Estilizar = Estilizar, Pintar = Pintar, Filtrar = Filtrar, CrearBuscador = CrearBuscador,
    BotonIcono = BotonIcono, AspectoVentana = AspectoVentana, Dinero = Dinero,
}

-- Panel de ajustes de la mochila
local function Deslizador(nombre, padre, texto, minimo, maximo, campo)
    local s = CreateFrame('Slider', nombre, padre, 'OptionsSliderTemplate')
    s:SetWidth(170)
    s:SetMinMaxValues(minimo, maximo)
    s:SetValueStep(1)
    _G[nombre .. 'Low']:SetText(minimo)
    _G[nombre .. 'High']:SetText(maximo)
    -- El valor se puede escribir con el teclado en la cajita junto al título
    local titulo = _G[nombre .. 'Text']
    if DF.CajaNumero then
        titulo:ClearAllPoints()
        titulo:SetPoint('BOTTOM', s, 'TOP', -26, 3)
        s.caja = DF.CajaNumero(s, 44, function(n) s:SetValue(n) end)
        s.caja:SetPoint('LEFT', titulo, 'RIGHT', 6, 0)
    end
    s:SetScript('OnValueChanged', function(self, valor)
        valor = Redondear(valor)
        if self.caja then
            titulo:SetText(texto .. ':')
            self.caja:Poner(valor)
        else
            titulo:SetText(texto .. ': ' .. valor)
        end
        if padre.cargando then return end
        db[campo] = valor
        Mochila.ActualizarTodo()
    end)
    s.campo = campo
    return s
end

local function CrearAjustes(v)
    -- Ventana suelta en el centro: si fuera pegada a la mochila, se movería al
    -- cambiar las columnas y el deslizador se escaparía del ratón
    local p = CreateFrame('Frame', 'DFMochilaAjustes', UIParent)
    p:SetWidth(230)
    p:SetHeight(522)
    p:SetPoint('CENTER', UIParent, 'CENTER', 0, 60)
    p:SetFrameStrata('DIALOG')
    p:SetToplevel(true)
    p:SetClampedToScreen(true)
    DF.Herramientas.Material(p)
    p:EnableMouse(true)
    p:SetMovable(true)
    p:RegisterForDrag('LeftButton')
    p:SetScript('OnDragStart', p.StartMoving)
    p:SetScript('OnDragStop', p.StopMovingOrSizing)
    p.cerrar = CreateFrame('Button', nil, p, 'UIPanelCloseButton')
    p.cerrar:SetPoint('TOPRIGHT', 2, 2)
    tinsert(UISpecialFrames, 'DFMochilaAjustes')
    p:Hide()
    local t = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    t:SetPoint('TOP', 0, -10)
    t:SetText('Ajustes de la mochila')

    local unica = CreateFrame('CheckButton', 'DFMochilaUnica', p, 'UICheckButtonTemplate')
    unica:SetWidth(24)
    unica:SetHeight(24)
    unica:SetPoint('TOPLEFT', 12, -28)
    _G['DFMochilaUnicaText']:SetText('Mochila única')
    unica:SetScript('OnClick', function(self)
        Mochila.Activar(self:GetChecked() and true or false)
    end)
    p.unica = unica

    -- Casillas: aspecto, nivel de objeto y fijar posición
    local function Casilla(nombre, texto, y, alCambiar)
        local c = CreateFrame('CheckButton', nombre, p, 'UICheckButtonTemplate')
        c:SetWidth(24)
        c:SetHeight(24)
        c:SetPoint('TOPLEFT', 12, y)
        _G[nombre .. 'Text']:SetText(texto)
        c:SetScript('OnClick', function(self)
            alCambiar(self:GetChecked() and true or false)
            Mochila.ActualizarTodo()
        end)
        return c
    end
    p.aspecto = Casilla('DFMochilaAspecto', 'Aspecto de Blizzard', -52, function(si) db.aspecto = si and 'blizzard' or 'oscuro' end)
    p.nivel = Casilla('DFMochilaNivel', 'Nivel de objeto en el equipo', -76, function(si) db.nivel = si end)
    p.boe = Casilla('DFMochilaBOE', 'Marcar BOE (aún sin ligar)', -100, function(si) db.boe = si end)
    p.fijar = Casilla('DFMochilaFijar', 'Fijar la mochila (no se arrastra)', -124, function(si) db.fijar = si end)
    p.fijarBanco = Casilla('DFMochilaFijarBanco', 'Fijar el banco (no se arrastra)', -148, function(si) db.fijarBanco = si end)
    p.acomodar = Casilla('DFMochilaAcomodar', 'Llevar lo nuevo a su bolsa asignada', -172,
        function(si) db.acomodar = si end)
    p.acomodar:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText('Bolsas asignadas', 1, 0.82, 0)
        GameTooltip:AddLine('Clic derecho en el botón de una bolsa para elegir qué prefiere (equipo, consumibles, materiales, misión o chatarra). Lo que llega nuevo se lleva ahí si hay sitio.', 1, 1, 1, true)
        GameTooltip:Show()
    end)
    p.acomodar:SetScript('OnLeave', function() GameTooltip:Hide() end)

    p.deslizadores = {
        Deslizador('DFMochilaColumnas', p, 'Columnas', 6, 24, 'columnas'),
        Deslizador('DFMochilaColumnasBanco', p, 'Columnas del banco', 6, 28, 'columnasBanco'),
        Deslizador('DFMochilaTamano', p, 'Tamaño de los iconos', 24, 48, 'tamano'),
        Deslizador('DFMochilaEspacio', p, 'Espacio', 0, 10, 'espacio'),
        Deslizador('DFMochilaBrillo', p, 'Brillo de la calidad (%)', 0, 100, 'brillo'),
    }
    -- 54 de separación: título y caja arriba, mínimo y máximo abajo, sin encimarse
    for i, s in ipairs(p.deslizadores) do s:SetPoint('TOP', 0, -162 - i * 54) end

    local restablecer = CreateFrame('Button', nil, p, 'UIPanelButtonTemplate')
    restablecer:SetWidth(120)
    restablecer:SetHeight(22)
    restablecer:SetPoint('BOTTOM', 0, 12)
    restablecer:SetText('Restablecer')
    restablecer:SetScript('OnClick', function()
        for clave, valor in pairs(PREDETERMINADO) do
            if clave ~= 'activado' then db[clave] = valor end
        end
        db.posicion, db.posicionBanco = nil, nil
        Colocar(ventana)
        if banco then Colocar(banco) end
        p:Cargar()
        Mochila.ActualizarTodo()
    end)

    function p:Cargar()
        self.cargando = true
        self.unica:SetChecked(db.activado)
        self.aspecto:SetChecked(db.aspecto == 'blizzard')
        self.nivel:SetChecked(db.nivel)
        self.boe:SetChecked(db.boe)
        self.fijar:SetChecked(db.fijar)
        self.fijarBanco:SetChecked(db.fijarBanco)
        self.acomodar:SetChecked(db.acomodar ~= false)
        for _, s in ipairs(self.deslizadores) do s:SetValue(db[s.campo]) end
        self.cargando = false
    end
    p:SetScript('OnShow', p.Cargar)
    return p
end

-- Con el ratón sobre una bolsa, sus objetos se iluminan y el resto se apaga
local function ResaltarBolsa(v, elegida)
    for bolsa, c in pairs(v.contenedores) do
        for ranura, b in pairs(c) do
            if type(ranura) == 'number' then
                if elegida == nil then
                    b:UnlockHighlight()
                    Filtrar(b, filtro[v])
                elseif bolsa == elegida then
                    b:LockHighlight()
                    b:SetAlpha(1)
                else
                    b:UnlockHighlight()
                    b:SetAlpha(0.3)
                end
            end
        end
    end
end

local function EngancharResaltado(v, b)
    b:HookScript('OnEnter', function(self) ResaltarBolsa(v, self.dfBolsa or self:GetID()) end)
    b:HookScript('OnLeave', function() ResaltarBolsa(v, nil) end)
end

-- Llavero: a la izquierda de la mochila, arriba, con las llaves en fila
local LLAVERO = KEYRING_CONTAINER or -2
local POR_FILA_LLAVES = 8

local function CrearLlavero(v)
    local k = CreateFrame('Frame', 'DFLlavero', v)
    k.contenedores, k.tipos, k.lista = {}, {}, { LLAVERO }
    k:EnableMouse(true)
    k:SetFrameLevel((v:GetFrameLevel() or 1) + 5)
    k.titulo = k:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    k.titulo:SetPoint('TOPLEFT', MARGEN, -9)
    k.titulo:SetText('|TInterface\\ContainerFrame\\KeyRing-Bag-Icon:16:16:0:0|t ' .. (KEYRING or 'Llavero'))
    k.cerrar = CreateFrame('Button', nil, k, 'UIPanelCloseButton')
    k.cerrar:SetPoint('TOPRIGHT', 2, 2)
    k.cerrar:SetScript('OnClick', function() k:Hide() end)
    function k:Actualizar()
        AspectoVentana(self)
        local tam, esp = db.tamano, db.espacio
        local n = GetContainerNumSlots(LLAVERO) or 0
        -- Se ven las ranuras hasta la última llave, más una libre (mínimo 4)
        local ultima = 0
        for ranura = 1, n do
            if GetContainerItemLink(LLAVERO, ranura) then ultima = ranura end
        end
        local mostrar = math.min(n, math.max(4, ultima + 1))
        for ranura = 1, mostrar do
            local b = CrearBoton(self, LLAVERO, ranura)
            local col, fila = (ranura - 1) % POR_FILA_LLAVES, math.floor((ranura - 1) / POR_FILA_LLAVES)
            b:SetWidth(tam)
            b:SetHeight(tam)
            b:ClearAllPoints()
            b:SetPoint('TOPLEFT', self, 'TOPLEFT', MARGEN + col * (tam + esp), -30 - fila * (tam + esp))
            b:Show()
            ActualizarBoton(self, b)
        end
        local c = self.contenedores[LLAVERO]
        if c then
            for ranura, b in pairs(c) do
                if type(ranura) == 'number' and ranura > mostrar then b:Hide() end
            end
        end
        local columnas = math.max(1, math.min(mostrar, POR_FILA_LLAVES))
        local filas = math.max(1, math.ceil(mostrar / POR_FILA_LLAVES))
        -- Ancho mínimo para el título y la X
        self:SetWidth(math.max(150, MARGEN * 2 + columnas * (tam + esp) - esp))
        self:SetHeight(30 + filas * (tam + esp) - esp + MARGEN)
        -- Si no cabe a la izquierda de la mochila, va a la derecha
        self:ClearAllPoints()
        local izquierda = v:GetLeft() or 1000
        if izquierda > self:GetWidth() + 8 then
            self:SetPoint('TOPRIGHT', v, 'TOPLEFT', -4, 0)
        else
            self:SetPoint('TOPLEFT', v, 'TOPRIGHT', 4, 0)
        end
    end
    k:SetScript('OnShow', function(self)
        PlaySound('KeyRingOpen')
        self:Actualizar()
    end)
    k:SetScript('OnHide', function() PlaySound('KeyRingClose') end)
    -- Al cerrar la mochila se cierra también (no vuelve a salir sola al abrirla)
    v:HookScript('OnHide', function() k:Hide() end)
    k:Hide()
    return k
end

-- Abre o cierra el llavero (con la mochila, que es donde va pegado)
function Mochila.Llavero(abrir)
    if not ventana or not ventana.llavero then return false end
    local k = ventana.llavero
    if abrir == nil then abrir = not (k:IsShown() and ventana:IsShown()) end
    if abrir then
        if not ventana:IsShown() then ventana:Show() end
        k:Show()
        k:Actualizar()
    else
        k:Hide()
    end
    return true
end

local function CrearMochila()
    local v = CrearVentana('DFMochila', 'Mochila', BOLSAS, false,
        { 'BOTTOMRIGHT', UIParent, 'BOTTOMRIGHT', -101, 80 }, 'posicion')
    v.ajustes = CrearAjustes(v)
    v.engranaje = BotonIcono(v, 'Interface\\Icons\\Trade_Engineering', 'Ajustes', function()
        if v.ajustes:IsShown() then v.ajustes:Hide() else v.ajustes:Show() end
    end)
    v.engranaje:SetPoint('LEFT', v.ordenar, 'RIGHT', 4, 0)
    v.llavero = CrearLlavero(v)
    -- Monedas en su propia fila, sobre el pie (se reparten en varias líneas si no
    -- caben). Con el ratón encima se ven todas con su nombre; un clic abre la pestaña
    v.monedas = CreateFrame('Button', nil, v)
    v.monedas:SetPoint('BOTTOMLEFT', MARGEN, 26)
    v.monedas:SetPoint('BOTTOMRIGHT', -MARGEN, 26)
    v.monedas:SetHeight(16)
    v.monedas.texto = v.monedas:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    v.monedas.texto:SetPoint('TOPLEFT')
    v.monedas.texto:SetPoint('TOPRIGHT')
    v.monedas.texto:SetJustifyH('CENTER')
    v.monedas:SetScript('OnClick', function() ToggleCharacter('TokenFrame') end)
    v.monedas:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_TOP')
        GameTooltip:SetText('Monedas', 1, 0.82, 0)
        for _, m in ipairs(ListaMonedas()) do
            GameTooltip:AddDoubleLine('|T' .. m[3] .. ':0|t ' .. m[1], Miles(m[2]), 1, 1, 1, 1, 1, 1)
        end
        GameTooltip:AddLine('Clic: abrir la pestaña de monedas', 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    v.monedas:SetScript('OnLeave', function() GameTooltip:Hide() end)

    function v:ActualizarPie()
        self.dinero:SetText(Dinero(GetMoney()))
        local texto = TextoMonedas()
        self.monedas.texto:SetText(texto)
        if texto == '' then
            self.monedas:Hide()
            self.extraAbajo = 0
        else
            -- El ancho es el de la ventana, para saber cuántas líneas ocupa
            local columnas = db.columnas
            self.monedas.texto:SetWidth(columnas * (db.tamano + db.espacio) - db.espacio)
            local alto = math.max(TAMANO_ICONO, self.monedas.texto:GetStringHeight() or TAMANO_ICONO)
            self.monedas:SetHeight(alto)
            self.monedas:Show()
            self.extraAbajo = alto + 6
        end
    end
    v:HookScript('OnHide', function(self)
        PlaySound('igBackPackClose')
        self.ajustes:Hide()
    end)
    return v
end

-- Ranuras de bolsa del banco y botón para comprar más
local function CrearBanco()
    local v = CrearVentana('DFBanco', 'Banco', BANCO, true, { 'TOPLEFT', UIParent, 'TOPLEFT', 30, -110 }, 'posicionBanco')
    v.ranuras = {}
    local num = NUM_BANKBAGSLOTS or 7
    for i = 1, num do
        local b = CreateFrame('Button', 'DFBancoRanuraBolsa' .. i, v, 'BankItemButtonBagTemplate')
        b:SetID(4 + i)
        b:SetWidth(28)
        b:SetHeight(28)
        b:SetPoint('BOTTOMLEFT', MARGEN + (i - 1) * 32, 30)
        local normal = _G[b:GetName() .. 'NormalTexture'] or b:GetNormalTexture()
        if normal then normal:SetAlpha(0) end
        local icono = _G[b:GetName() .. 'IconTexture']
        icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        b:SetBackdrop(FONDO_RANURA)
        b:SetBackdropColor(0.08, 0.08, 0.1, 0.85)
        b:SetBackdropBorderColor(0.25, 0.25, 0.25, 1)
        EngancharResaltado(v, b)
        Mochila.EngancharAsignar(b)
        v.ranuras[i] = b
    end
    v.extraAbajo = 36
    v.comprar = CreateFrame('Button', nil, v, 'UIPanelButtonTemplate')
    v.comprar:SetHeight(22)
    v.comprar:SetWidth(170)
    v.comprar:SetPoint('BOTTOMRIGHT', -MARGEN, 32)
    v.comprar:SetScript('OnClick', function()
        PlaySound('igMainMenuOption')
        BankFrame.nextSlotCost = GetBankSlotCost(GetNumBankSlots())
        StaticPopup_Show('CONFIRM_BUY_BANK_SLOT')
    end)

    function v:ActualizarPie()
        local compradas, lleno = GetNumBankSlots()
        for i, b in ipairs(self.ranuras) do
            local ranura = b:GetInventorySlot()
            local textura = GetInventoryItemTexture('player', ranura)
            local icono = _G[b:GetName() .. 'IconTexture']
            icono:SetTexture(textura or 'Interface\\PaperDoll\\UI-PaperDoll-Slot-Bag')
            icono:Show()
            b.hasItem = textura and 1 or nil
            if i <= compradas then
                icono:SetVertexColor(1, 1, 1)
                b.tooltipText = BANK_BAG
            else
                icono:SetVertexColor(1, 0.1, 0.1)
                b.tooltipText = 'Ranura sin comprar'
            end
        end
        if lleno then
            self.comprar:Hide()
        else
            local costo = GetBankSlotCost(compradas)
            self.comprar:SetText('Comprar ranura: ' .. Dinero(costo))
            self.comprar:Show()
        end
        self.dinero:SetText(Dinero(GetMoney()))
    end
    v:HookScript('OnHide', function()
        PlaySound('igBackPackClose')
        StaticPopup_Hide('CONFIRM_BUY_BANK_SLOT')
        if bancoAbierto then CloseBankFrame() end
    end)
    return v
end

-----------------------------------
-- Reemplazo de las funciones de bolsas de Blizzard

local originales = {}
local NOMBRES = { 'ToggleBackpack', 'ToggleBag', 'OpenBag', 'CloseBag', 'OpenBackpack', 'CloseBackpack',
    'OpenAllBags', 'CloseAllBags', 'ToggleAllBags', 'ToggleKeyRing' }

local function Mostrar()
    if not ventana:IsShown() then ventana:Show() end
end

local function Ocultar()
    if ventana:IsShown() then ventana:Hide() end
end

local function Alternar()
    if ventana:IsShown() then ventana:Hide() else ventana:Show() end
end

local reemplazos = {
    ToggleBackpack = Alternar,
    ToggleBag = function(id)
        if id == KEYRING_CONTAINER then
            if Mochila.Llavero() then return end
            return originales.ToggleBag(id)
        end
        if id and id > 4 then return end -- las bolsas del banco ya están en la ventana del banco
        Alternar()
    end,
    OpenBag = function(id)
        if id and (id > 4 or id < 0) then return end
        Mostrar()
    end,
    CloseBag = function(id)
        if id == KEYRING_CONTAINER then
            if Mochila.Llavero(false) then return end
            return originales.CloseBag(id)
        end
        if id and id > 4 then return end
        Ocultar()
    end,
    OpenBackpack = Mostrar,
    CloseBackpack = Ocultar,
    OpenAllBags = function(forzar)
        if forzar then Mostrar() else Alternar() end
    end,
    CloseAllBags = Ocultar,
    ToggleAllBags = Alternar,
    -- El botón del llavero llama a esta (no a ToggleBag): abre la ventana vieja del juego
    ToggleKeyRing = function()
        if Mochila.Llavero() then
            if SetButtonPulse and KeyRingButton then SetButtonPulse(KeyRingButton, 0, 1) end
            return
        end
        return originales.ToggleKeyRing()
    end,
}

local function Reemplazar(activar)
    for _, nombre in ipairs(NOMBRES) do
        if _G[nombre] and not originales[nombre] then originales[nombre] = _G[nombre] end
        if originales[nombre] then
            _G[nombre] = activar and reemplazos[nombre] or originales[nombre]
        end
    end
    if BankFrame then
        if activar then
            BankFrame:UnregisterEvent('BANKFRAME_OPENED')
        else
            BankFrame:RegisterEvent('BANKFRAME_OPENED')
        end
    end
end

function Mochila.ActualizarTodo()
    if DF.BancoHermandad then DF.BancoHermandad.Actualizar() end
    if ventana and ventana:IsShown() then ventana:Actualizar() end
    if banco and banco:IsShown() then banco:Actualizar() end
end

function Mochila.Activar(si)
    db.activado = si
    if not si then
        if ventana then ventana:Hide() end
        if banco then banco:Hide() end
        Reemplazar(false)
        Aviso('mochila única desactivada: vuelven las bolsas separadas. Escribe /mochila para activarla de nuevo.')
    else
        if not ventana then
            Aviso('|cffff5555la mochila única no se pudo crear;|r mira el error que salió al entrar al juego.')
            db.activado = false
            return
        end
        Reemplazar(true)
        for i = 1, NUM_CONTAINER_FRAMES or 13 do
            local f = _G['ContainerFrame' .. i]
            if f and f:IsShown() then f:Hide() end
        end
        Aviso('mochila única activada.')
    end
end

-----------------------------------
-- Eventos

local sucio, sucioConteo = false, 0
local eventos = CreateFrame('Frame')

-- Ejecuta un paso del arranque; si falla, avisa en el chat qué pasó en vez de quedarse callado
local function Paso(que, f)
    local ok, resultado = pcall(f)
    if not ok then
        Aviso('|cffff5555no se pudo ' .. que .. ':|r ' .. tostring(resultado))
        return nil
    end
    return resultado or true
end

local function Iniciar()
    if db then return true end
    if not DF.db then return false end
    local espacio = DF.db:RegisterNamespace('Bolsas', { profile = PREDETERMINADO, global = { reinos = {} } })
    db = espacio.profile
    global = espacio.global
    local reino, nombre = GetRealmName(), UnitName('player')
    global.reinos[reino] = global.reinos[reino] or {}
    global.reinos[reino][nombre] = global.reinos[reino][nombre] or {}
    yo = global.reinos[reino][nombre]
    yo.bagnon = nil
    yo.clase = select(2, UnitClass('player'))
    yo.faccion = UnitFactionGroup('player')
    Paso('traer los datos de Bagnon', ImportarBagnon)
    Paso('agregar el conteo a las descripciones', EngancharDescripciones)

    ventana = Paso('crear la mochila', CrearMochila)
    banco = Paso('crear la ventana del banco', CrearBanco)
    if ventana == true then ventana = nil end
    if banco == true then banco = nil end
    Mochila.ventana, Mochila.banco = ventana, banco
    -- Al pasar el ratón por una bolsa de la barra se iluminan sus objetos en la mochila
    if ventana then
        local barra = { MainMenuBarBackpackButton = 0, CharacterBag0Slot = 1, CharacterBag1Slot = 2,
            CharacterBag2Slot = 3, CharacterBag3Slot = 4 }
        for nombre, bolsa in pairs(barra) do
            local b = _G[nombre]
            Mochila.EngancharAsignar(b, bolsa)
            if b and b.HookScript then
                b:HookScript('OnEnter', function() if ventana:IsShown() then ResaltarBolsa(ventana, bolsa) end end)
                b:HookScript('OnLeave', function() if ventana:IsShown() then ResaltarBolsa(ventana, nil) end end)
            end
        end
    end
    -- Solo se toman las bolsas del juego si nuestra mochila se pudo crear
    if db.activado and ventana then Reemplazar(true) end
    Paso('contar los objetos', GuardarConteo)
    return true
end

eventos:SetScript('OnUpdate', function(self, dt)
    if sucio then
        sucio = false
        Mochila.ActualizarTodo()
    end
    if sucioConteo > 0 then
        sucioConteo = sucioConteo - dt
        if sucioConteo <= 0 then GuardarConteo() end
    end
end)

eventos:RegisterEvent('PLAYER_LOGIN')
eventos:RegisterEvent('PLAYER_ENTERING_WORLD')
eventos:RegisterEvent('BAG_UPDATE')
eventos:RegisterEvent('BAG_UPDATE_COOLDOWN')
eventos:RegisterEvent('ITEM_LOCK_CHANGED')
eventos:RegisterEvent('PLAYERBANKSLOTS_CHANGED')
eventos:RegisterEvent('PLAYERBANKBAGSLOTS_CHANGED')
eventos:RegisterEvent('BANKFRAME_OPENED')
eventos:RegisterEvent('BANKFRAME_CLOSED')
eventos:RegisterEvent('PLAYER_MONEY')
eventos:RegisterEvent('CURRENCY_DISPLAY_UPDATE')
eventos:RegisterEvent('UNIT_INVENTORY_CHANGED')
eventos:RegisterEvent('QUEST_LOG_UPDATE')
eventos:SetScript('OnEvent', function(_, evento, a1, a2)
    if evento == 'PLAYER_LOGIN' or evento == 'PLAYER_ENTERING_WORLD' then
        Iniciar()
        return
    end
    if not db then return end
    if evento == 'ITEM_LOCK_CHANGED' then
        if a2 then
            if a1 == BANCO_GENERAL and a2 > RANURAS_BANCO then return end
            if ventana then ActualizarBloqueo(ventana, a1, a2) end
            if banco then ActualizarBloqueo(banco, a1, a2) end
        end
    elseif evento == 'BANKFRAME_OPENED' then
        bancoAbierto = true
        sucioConteo = 0.3
        if db.activado and banco and ventana then
            banco:Show()
            Mostrar()
        end
    elseif evento == 'BANKFRAME_CLOSED' then
        GuardarConteo()
        bancoAbierto = false
        if banco and banco:IsShown() then banco:Hide() end
    elseif evento == 'UNIT_INVENTORY_CHANGED' then
        if a1 == 'player' then sucioConteo = 1 end
    else
        sucio = true
        if evento == 'BAG_UPDATE' or evento == 'PLAYERBANKSLOTS_CHANGED' then
            sucioConteo = 1
        end
    end
end)

-----------------------------------
-- Asignar bolsas: clic derecho en el botón de una bolsa (barra o banco)

local menuAsignar
function Mochila.MenuAsignar(bolsa)
    if not yo then return end
    menuAsignar = menuAsignar or CreateFrame('Frame', 'DFMenuAsignarBolsa', UIParent, 'UIDropDownMenuTemplate')
    local nombre = bolsa == 0 and 'Mochila' or (GetBagName and GetBagName(bolsa)) or ('Bolsa ' .. bolsa)
    local a = Asignada(bolsa) or {}
    local items = { { text = nombre .. ': preferir', isTitle = true, notCheckable = true } }
    for _, c in ipairs(CATEGORIAS) do
        local campo = c[1]
        items[#items + 1] = { text = c[2], checked = a[campo] and true or false, keepShownOnClick = true,
            func = function() Mochila.Asignar(bolsa, campo, not (Asignada(bolsa) or {})[campo]) end }
    end
    items[#items + 1] = { text = 'Excluir del ordenar', checked = a.ignorar and true or false, keepShownOnClick = true,
        func = function() Mochila.Asignar(bolsa, 'ignorar', not (Asignada(bolsa) or {}).ignorar) end }
    items[#items + 1] = { text = 'Quitar todo', notCheckable = true,
        func = function() if yo.asignar then yo.asignar[bolsa] = nil end end }
    EasyMenu(items, menuAsignar, 'cursor', 0, 0, 'MENU')
end

-- Texto de lo asignado, para la descripción del botón de la bolsa
function Mochila.TextoAsignada(bolsa)
    local a = Asignada(bolsa)
    if not a then return end
    local r = {}
    for _, c in ipairs(CATEGORIAS) do if a[c[1]] then r[#r + 1] = c[2] end end
    if a.ignorar then r[#r + 1] = 'excluida del ordenar' end
    if #r > 0 then return table.concat(r, ', ') end
end

local function EngancharAsignar(b, bolsa)
    if not b or b.dfAsignar or not b.GetScript then return end
    b.dfAsignar = true
    if b.RegisterForClicks then b:RegisterForClicks('LeftButtonUp', 'RightButtonUp') end
    local original = b:GetScript('OnClick')
    b:SetScript('OnClick', function(self, boton, ...)
        local id = bolsa or self:GetID()
        if boton == 'RightButton' and not CursorHasItem() and db and db.activado
            and (id == 0 or (GetContainerNumSlots(id) or 0) > 0) then
            Mochila.MenuAsignar(id)
            return
        end
        if original then return original(self, boton, ...) end
    end)
    b:HookScript('OnEnter', function(self)
        if not GameTooltip:IsOwned(self) then return end
        local id = bolsa or self:GetID()
        local texto = Mochila.TextoAsignada(id)
        if texto then GameTooltip:AddLine('Prefiere: ' .. texto, 0.4, 0.8, 1, true) end
        if id == 0 or (GetContainerNumSlots(id) or 0) > 0 then
            GameTooltip:AddLine('Clic derecho: asignar tipos de objeto', 0.6, 0.6, 0.6)
        end
        GameTooltip:Show()
    end)
end
Mochila.EngancharAsignar = EngancharAsignar

-- Lo que llega nuevo (botín, compras, correo) se lleva a la bolsa asignada a su tipo,
-- si tiene sitio. Solo lo nuevo: lo que mueves tú a mano se queda donde lo pones.
local foto
function Mochila.Acomodar()
    if not db or db.acomodar == false or not yo or not yo.asignar or not next(yo.asignar) then
        foto = nil
        return
    end
    if ordenando or CursorHasItem() then return true end
    local lugares = Lugares(BOLSAS)
    local c = Leer(lugares)
    local totales, ranuras = {}, {}
    for i, l in ipairs(lugares) do
        local o = c[i]
        if o then
            if o.bloqueado then return true end
            totales[o.id] = (totales[o.id] or 0) + o.n
            ranuras[l[1] .. ':' .. l[2]] = o.clave
        end
    end
    if foto then
        for i, l in ipairs(lugares) do
            local o = c[i]
            local a = Asignada(l[1])
            if o and not (a and a[o.categoria]) and foto.ranuras[l[1] .. ':' .. l[2]] ~= o.clave
                and totales[o.id] > (foto.totales[o.id] or 0) then
                for j, m in ipairs(lugares) do
                    local am = Asignada(m[1])
                    if not c[j] and am and am[o.categoria] then
                        Mover(l, m)
                        c[j], c[i] = o, nil
                        ranuras[m[1] .. ':' .. m[2]], ranuras[l[1] .. ':' .. l[2]] = o.clave, nil
                        break
                    end
                end
            end
        end
    end
    foto = { ranuras = ranuras, totales = totales }
end

local acomodo = CreateFrame('Frame')
acomodo:Hide()
acomodo:SetScript('OnUpdate', function(self, dt)
    self.espera = self.espera - dt
    if self.espera > 0 then return end
    local ok, repetir = pcall(Mochila.Acomodar)
    if ok and repetir then self.espera = 0.3 else self:Hide() end
end)
acomodo:RegisterEvent('BAG_UPDATE')
acomodo:RegisterEvent('PLAYER_ENTERING_WORLD')
acomodo:SetScript('OnEvent', function(self)
    self.espera = 0.4
    self:Show()
end)

-----------------------------------
-- Huecos libres sobre el botón de la mochila de la barra

local huecos = CreateFrame('Frame')
huecos:RegisterEvent('PLAYER_ENTERING_WORLD')
huecos:RegisterEvent('BAG_UPDATE')
huecos:SetScript('OnEvent', function()
    local boton = MainMenuBarBackpackButton
    if not boton then return end
    if not huecos.texto then
        -- Número grande y amarillo, encima de casi todo el icono de la mochila
        local capa = CreateFrame('Frame', nil, boton)
        capa:SetAllPoints(boton)
        capa:SetFrameLevel((boton:GetFrameLevel() or 1) + 5)
        huecos.texto = capa:CreateFontString(nil, 'OVERLAY')
        huecos.texto:SetPoint('CENTER', boton, 'CENTER', 0, -2)
        huecos.texto:SetTextColor(1, 0.85, 0.1)
        huecos.texto:SetShadowColor(0, 0, 0, 1)
        huecos.texto:SetShadowOffset(1, -1)
        -- El contador del juego (si está activo) se tapa para que no salgan dos números
        local propio = _G['MainMenuBarBackpackButtonCount']
        if propio then propio:SetAlpha(0) end
    end
    if db and db.huecos == false then
        huecos.texto:SetText('')
        return
    end
    local libres = 0
    for bolsa = 0, NUM_BAG_SLOTS or 4 do libres = libres + (GetContainerNumFreeSlots(bolsa) or 0) end
    -- El tamaño sigue al del botón (que se puede escalar en el modo edición)
    local alto = boton:GetHeight() or 50
    if alto < 20 then alto = 50 end
    huecos.texto:SetFont('Fonts\\FRIZQT__.TTF', math.floor(alto * (libres >= 100 and 0.38 or 0.5)), 'THICKOUTLINE')
    huecos.texto:SetText(libres)
end)
Mochila.huecos = huecos

-- Para el menú de opciones del addon (Interfaz > AddOns > RetailUI)
function Mochila.Ajustes()
    if not Iniciar() then return end
    return db
end

function Mochila.Cambiar(campo, valor)
    if not Iniciar() then return end
    db[campo] = valor
    Mochila.ActualizarTodo()
    huecos:GetScript('OnEvent')(huecos)
end

function Mochila.Restablecer()
    if not Iniciar() then return end
    for clave, valor in pairs(PREDETERMINADO) do
        if clave ~= 'activado' then db[clave] = valor end
    end
    db.posicion, db.posicionBanco = nil, nil
    if ventana then Colocar(ventana) end
    if banco then Colocar(banco) end
    Mochila.ActualizarTodo()
end

SLASH_DFMOCHILA1 = '/mochila'
SlashCmdList['DFMOCHILA'] = function()
    if not Iniciar() then return end
    Mochila.Activar(not db.activado)
end
