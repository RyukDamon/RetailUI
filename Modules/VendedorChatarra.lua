-- Vender la chatarra con un botón de la ventana del vendedor (idea del addon Scrap, de Jaliborc; el
-- código es propio).
--  * Por defecto solo se venden los objetos grises con precio de venta.
--  * Lo demás, solo si se marca a mano: se arrastra el objeto al botón. Otra vez, se quita la marca.
--    Un gris arrastrado queda protegido. Las marcas son de cada personaje.
--  * Se vende uno a uno, comprobando que cada objeto salga de la bolsa; al cerrar el vendedor se para.
-- Con el addon Scrap activo este botón no sale: vende el suyo.
-- Se puede quitar este archivo: la ventana queda sin el botón.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas
local V = DF.Vendedor
if not V then return end

local C = {}
DF.Chatarra = C

local BOLSAS = 4          -- la mochila (0) y las cuatro bolsas
local RITMO = 0.2         -- segundos entre ventas: el servidor ignora las muy seguidas
local ESPERA = 1.5        -- si en este tiempo no salió de la bolsa, se vuelve a intentar
local INTENTOS = 3
local EN_LISTA = 8        -- objetos marcados a mano que caben en la ayuda

local boton
local venta               -- la venta en marcha
local reloj = CreateFrame('Frame')
C.Reloj = reloj

local function ConScrap() return IsAddOnLoaded and IsAddOnLoaded('Scrap') and true or false end
function C.Activa() return V.Activo('chatarra') and not ConScrap() end

local function Abierto() return MerchantFrame:IsShown() and true or false end
local function Id(enlace) return tonumber(tostring(enlace or ''):match('item:(%d+)')) end
local function Dinero(n) return GetCoinTextureString(n) end

-----------------------------------
-- Qué es chatarra

-- ¿Se vendería? Lo marcado a mano manda; si no, lo gris. (La usa también la mochila, para su moneda)
function C.Es(id, calidad)
    local marca = V.Marcas()[id or 0]
    if marca ~= nil and V.Activo('chatarra') then return marca end
    return calidad == 0
end

-- Lo comprado hace poco que aún se puede devolver: venderlo perdería ese derecho
local function Devolvible(bolsa, ranura)
    if not GetContainerItemPurchaseInfo then return false end
    local segundos = select(5, GetContainerItemPurchaseInfo(bolsa, ranura))
    return (segundos or 0) > 0
end

-- Lo que hay en esa ranura si se puede vender ahora: { bolsa, ranura, id, valor, cantidad, enlace, calidad }
local function Mirar(bolsa, ranura)
    local enlace = GetContainerItemLink(bolsa, ranura)
    local id = Id(enlace)
    if not id then return end
    local _, _, calidad, _, _, _, _, _, _, _, precio = GetItemInfo(enlace)
    -- Sin datos todavía o sin precio de venta: no se toca
    if not calidad or not precio or precio <= 0 or not C.Es(id, calidad) then return end
    local _, cantidad, bloqueado = GetContainerItemInfo(bolsa, ranura)
    if bloqueado or Devolvible(bolsa, ranura) then return end
    cantidad = cantidad or 1
    return { bolsa = bolsa, ranura = ranura, id = id, cantidad = cantidad, valor = precio * cantidad,
        enlace = enlace, calidad = calidad }
end

function C.Buscar()
    local lista, total = {}, 0
    for bolsa = 0, BOLSAS do
        for ranura = 1, GetContainerNumSlots(bolsa) or 0 do
            local o = Mirar(bolsa, ranura)
            if o then
                lista[#lista + 1] = o
                total = total + o.valor
            end
        end
    end
    return lista, total
end

-- Marca o desmarca un objeto
function C.Alternar(id, enlace)
    local nombre, suyo, calidad, _, _, _, _, _, _, _, precio = GetItemInfo(id)
    if not nombre then return end
    enlace = suyo or enlace or nombre
    if not precio or precio <= 0 then
        H.Aviso(enlace .. ' no tiene precio de venta.')
        return
    end
    local marcas = V.Marcas()
    local vender = not C.Es(id, calidad)
    -- Si coincide con lo normal (gris se vende, lo demás no) no hace falta guardar nada
    if vender == (calidad == 0) then marcas[id] = nil else marcas[id] = vender end
    if vender then
        H.Aviso(enlace .. ' se venderá como chatarra.')
    else
        H.Aviso(enlace .. ' ya no se venderá como chatarra.')
    end
    C.Actualizar()
    if DF.Mochila and DF.Mochila.ActualizarTodo then DF.Mochila.ActualizarTodo() end -- su moneda
end

function C.Vaciar()
    local marcas = V.Marcas()
    for id in pairs(marcas) do marcas[id] = nil end
    C.Actualizar()
    if DF.Mochila and DF.Mochila.ActualizarTodo then DF.Mochila.ActualizarTodo() end -- su moneda
end

-----------------------------------
-- Vender

local function Terminar()
    local v = venta
    venta = nil
    reloj:SetScript('OnUpdate', nil)
    if v.cuantos > 0 then
        H.Aviso(('Chatarra vendida: %d %s por %s.'):format(v.cuantos, v.cuantos == 1 and 'objeto' or 'objetos', Dinero(v.total)))
    end
    if v.fallos > 0 and not v.parar then
        H.Aviso(('%d %s sin vender: el vendedor no respondió.'):format(v.fallos, v.fallos == 1 and 'objeto quedó' or 'objetos quedaron'))
    end
    C.Actualizar()
end

-- Los enviados: vendido si ya no está en su ranura; si tarda, vuelve a la lista
local function Revisar(v)
    local quedan = false
    for clave, o in pairs(v.enviados) do
        if Id(GetContainerItemLink(o.bolsa, o.ranura)) ~= o.id then
            v.cuantos = v.cuantos + 1
            v.total = v.total + o.valor
            v.enviados[clave] = nil
        elseif v.hora - o.hora >= ESPERA then
            v.enviados[clave] = nil
            v.intentos[clave] = (v.intentos[clave] or 0) + 1
            if v.intentos[clave] >= INTENTOS then v.fallos = v.fallos + 1 end
        else
            quedan = true
        end
    end
    return quedan
end

local function Paso(v)
    -- Vendedor cerrado: nada más se vende (sin él, «usar» un objeto lo gastaría o lo equiparía)
    if not Abierto() or not C.Activa() then v.parar = true end
    local quedan = Revisar(v)
    if not v.parar then
        for _, o in ipairs((C.Buscar())) do
            local clave = o.bolsa .. ':' .. o.ranura
            if not v.enviados[clave] and (v.intentos[clave] or 0) < INTENTOS then
                o.hora = v.hora
                v.enviados[clave] = o
                UseContainerItem(o.bolsa, o.ranura)
                return
            end
        end
    end
    if not quedan then Terminar() end
end

function C.Vender()
    if venta or not C.Activa() or not Abierto() then return end
    if #(C.Buscar()) == 0 then
        H.Aviso('No tienes chatarra que vender.')
        return
    end
    venta = { enviados = {}, intentos = {}, cuantos = 0, total = 0, fallos = 0, hora = 0 }
    local espera = 0
    reloj:SetScript('OnUpdate', function(_, t)
        venta.hora = venta.hora + t
        espera = espera + t
        if espera < RITMO then return end
        espera = 0
        Paso(venta)
    end)
    Paso(venta)
end
function C.Vendiendo() return venta ~= nil end

-----------------------------------
-- El botón

local function Ayuda(self)
    GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
    local tipo, id = GetCursorInfo()
    if tipo == 'item' then
        local calidad = select(3, GetItemInfo(id))
        GameTooltip:SetText(C.Es(id, calidad) and 'Suéltalo aquí para no venderlo como chatarra'
            or 'Suéltalo aquí para venderlo como chatarra', 1, 1, 1)
        GameTooltip:Show()
        return
    end
    GameTooltip:SetText('Vender la chatarra', 1, 1, 1)
    local lista, total = C.Buscar()
    if #lista == 0 then
        GameTooltip:AddLine('No tienes chatarra que vender.', 0.6, 0.6, 0.6)
    else
        GameTooltip:AddDoubleLine(#lista .. (#lista == 1 and ' objeto' or ' objetos'), Dinero(total), 1, 0.82, 0, 1, 1, 1)
        -- Lo que no es gris se dice por su nombre, para que nada se venda por sorpresa
        local extra = 0
        for _, o in ipairs(lista) do
            if o.calidad ~= 0 then
                extra = extra + 1
                if extra == 1 then GameTooltip:AddLine('Marcados a mano:', 1, 0.82, 0) end
                if extra <= EN_LISTA then
                    GameTooltip:AddLine(o.enlace .. (o.cantidad > 1 and ' x' .. o.cantidad or ''), 1, 1, 1)
                end
            end
        end
        if extra > EN_LISTA then GameTooltip:AddLine('y ' .. (extra - EN_LISTA) .. ' más', 0.6, 0.6, 0.6) end
        if #lista > 12 then GameTooltip:AddLine('Solo se pueden recuperar los 12 últimos.', 1, 0.3, 0.3, true) end
    end
    GameTooltip:AddLine('Se venden los objetos grises. Arrastra aquí otro objeto para marcarlo, o uno marcado o gris para no venderlo.', 0.25, 1, 0.25, true)
    GameTooltip:Show()
end

-- Con un objeto en el cursor: marcarlo o desmarcarlo
local function Soltar()
    local tipo, id, enlace = GetCursorInfo()
    if tipo ~= 'item' then return false end
    ClearCursor()
    C.Alternar(id, enlace)
    return true
end

local function Crear()
    boton = CreateFrame('Button', 'DFVenderChatarra', MerchantFrame)
    boton:SetWidth(36); boton:SetHeight(36)
    boton.icono = boton:CreateTexture(nil, 'BORDER')
    V.VestirBoton(boton, boton.icono, 'chatarra')
    boton:SetPushedTexture('Interface\\Buttons\\UI-Quickslot-Depress')
    boton:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
    boton:SetScript('OnClick', function(self)
        if not Soltar() then C.Vender() end
        if GameTooltip:IsOwned(self) then Ayuda(self) end
    end)
    boton:SetScript('OnReceiveDrag', Soltar)
    boton:SetScript('OnEnter', Ayuda)
    boton:SetScript('OnLeave', function() GameTooltip:Hide() end)
    boton:Hide()
    boton:RegisterEvent('BAG_UPDATE')
    boton:SetScript('OnEvent', function(self)
        if self:IsVisible() then C.Pintar() end
    end)
end

-- Gris si no hay nada que vender
function C.Pintar()
    if boton then SetDesaturation(boton.icono, #(C.Buscar()) == 0 and 1 or nil) end
end

-- El que va en la franja de la ventana: el nuestro o, si está, el de Scrap
function C.BotonVisible()
    if boton and boton:IsShown() then return boton end
    local s = ConScrap() and _G.Scrap
    if type(s) == 'table' and s.UpdateButtonPosition and s.IsShown and s:IsShown() then
        if not C.scrapSujeto then
            -- Scrap recoloca su botón por su cuenta: después, a su sitio de la franja
            C.scrapSujeto = true
            hooksecurefunc(s, 'UpdateButtonPosition', function() V.ColocarBotones() end)
        end
        return s
    end
end

-- Con la ventana clásica (o la de ElvUI): junto a los de reparar o donde irían
local function ColocarClasico()
    boton:ClearAllPoints()
    MerchantRepairText:SetAlpha(boton:IsShown() and 0 or 1)
    if MerchantGuildBankRepairButton:IsShown() then
        boton:SetWidth(32); boton:SetHeight(32)
        boton:SetPoint('LEFT', MerchantGuildBankRepairButton, 'RIGHT', 4, 0)
    elseif MerchantRepairItemButton:IsShown() then
        boton:SetWidth(36); boton:SetHeight(36)
        boton:SetPoint('RIGHT', MerchantRepairItemButton, 'LEFT', -4, 0)
    else
        boton:SetWidth(36); boton:SetHeight(36)
        boton:SetPoint('RIGHT', MerchantBuyBackItem, 'LEFT', -17, 0)
    end
end

function C.Actualizar()
    if not boton then return end
    if C.Activa() and MerchantFrame.selectedTab == 1 then boton:Show() else boton:Hide() end
    if boton:IsShown() then C.Pintar() end
    if V.Vestida() then V.ColocarBotones() else ColocarClasico() end
end

function C.Iniciar()
    if boton then return end
    Crear()
    hooksecurefunc('MerchantFrame_Update', C.Actualizar)
    C.Actualizar()
end
