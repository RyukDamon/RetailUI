-- Botón «Abrir todos» de la bandeja de entrada, como el de Retail: recoge el dinero y los objetos de las
-- cartas, de una en una.
--   * Nunca toca una carta contra reembolso (pagarla es cosa tuya) ni las de un maestro de juego.
--   * No borra ni devuelve nada. Las cartas con texto se quedan; las que no tienen texto las quita el
--     propio juego al vaciarlas, igual que cuando se recogen a mano.
--   * Pide una cosa, espera a que el servidor conteste y descansa un poco antes de la siguiente.
--   * Para si las bolsas se llenan, si se cierra el correo o si el servidor deja de contestar.
-- Se puede quitar este archivo: el correo se queda sin ese botón.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas

local A = {}
DF.CorreoAbrir = A

local PAUSA = 0.3        -- descanso entre una petición y la siguiente (segundos)
local ESPERA = 8         -- sin respuesta en este tiempo, se para
local REINTENTOS = 6     -- veces que se espera a que el juego conozca un objeto
local RENGLONES = 7
local TEXTO, ABRIENDO = 'Abrir todos', 'Abriendo...'

local boton
local e                  -- lo que se está haciendo (nil: nada)

function A.Abriendo() return e ~= nil end

-- Huecos en las bolsas normales (en una de hierbas o de munición no cabe cualquier cosa)
local function Huecos()
    local n = 0
    for bolsa = 0, NUM_BAG_SLOTS or 4 do
        local libres, familia = GetContainerNumFreeSlots(bolsa)
        if (familia or 0) == 0 then n = n + (libres or 0) end
    end
    return n
end

-- ¿Se puede recoger sola? Ni contra reembolso ni de un maestro de juego
local function Permitida(cod, gm)
    return not gm and (cod or 0) == 0
end

-- Lo siguiente por recoger: { carta, casilla (nil: el dinero), nombre, dinero }. Se busca cada vez
-- desde el principio, porque al vaciarse una carta las demás cambian de número.
-- El segundo valor dice si quedan objetos que el juego todavía no conoce.
local function Siguiente()
    local faltan = false
    for i = 1, (GetInboxNumItems()) or 0 do
        local _, _, _, _, dinero, cod, _, cuantos, _, _, _, _, gm = GetInboxHeaderInfo(i)
        if Permitida(cod, gm) then
            if (dinero or 0) > 0 and not e.sinDinero then return { carta = i, dinero = dinero } end
            local vistos = 0
            for j = 1, cuantos and ATTACHMENTS_MAX_RECEIVE or 0 do
                local nombre = GetInboxItem(i, j)
                if nombre then
                    vistos = vistos + 1
                    if not e.saltar[nombre] then return { carta = i, casilla = j, nombre = nombre } end
                end
            end
            if vistos < (cuantos or 0) then faltan = true end
        end
    end
    return nil, faltan
end

-- Cómo está la bandeja: si cambia, es que el servidor ya contestó
local function Huella()
    local cartas = (GetInboxNumItems()) or 0
    local dinero, objetos = 0, 0
    for i = 1, cartas do
        local _, _, _, _, d, _, _, n = GetInboxHeaderInfo(i)
        dinero, objetos = dinero + (d or 0), objetos + (n or 0)
    end
    return cartas .. ':' .. dinero .. ':' .. objetos
end

local function Reembolsos()
    local n = 0
    for i = 1, (GetInboxNumItems()) or 0 do
        local _, _, _, _, _, cod = GetInboxHeaderInfo(i)
        if (cod or 0) > 0 then n = n + 1 end
    end
    return n
end

-- Mientras se abren todas no se puede abrir otra carta: las cartas cambian de número
local function Renglones(si)
    for i = 1, RENGLONES do
        local b = _G['MailItem' .. i .. 'Button']
        if b then if si then b:Enable() else b:Disable() end end
    end
end

local function Resumen(motivo)
    local partes = {}
    if e.dinero > 0 then partes[#partes + 1] = GetCoinTextureString(e.dinero) end
    if e.objetos > 0 then partes[#partes + 1] = e.objetos .. (e.objetos == 1 and ' objeto' or ' objetos') end
    local t = #partes > 0 and 'Correo: recogiste ' .. table.concat(partes, ' y ') .. '.'
        or (not motivo and 'Correo: no hay nada que recoger.') or 'Correo:'
    if motivo then t = t .. ' ' .. motivo end
    local cod = Reembolsos()
    if cod > 0 then
        t = t .. (cod == 1 and ' Queda 1 carta contra reembolso sin tocar.'
            or ' Quedan ' .. cod .. ' cartas contra reembolso sin tocar.')
    end
    H.Aviso(t)
end

-- callado: al cerrar el correo o cambiar de pestaña no hace falta aviso
function A.Parar(motivo, callado)
    if not e then return end
    if not callado then Resumen(motivo) end
    e = nil
    boton:SetScript('OnUpdate', nil)
    boton:SetText(TEXTO)
    boton:Enable()
    Renglones(true)
end

local function Paso()
    local que, faltan = Siguiente()
    if not que then
        if faltan and e.reintentos < REINTENTOS then
            e.reintentos = e.reintentos + 1
            e.pausa = 0.5
            return
        end
        return A.Parar(faltan and 'Quedan objetos que el juego aún no reconoce: prueba otra vez.' or nil)
    end
    if que.casilla and Huecos() == 0 then return A.Parar('Las bolsas están llenas.') end
    e.que, e.huella, e.tiempo, e.fallo = que, Huella(), 0, nil
    e.pausa = PAUSA
    if que.casilla then
        TakeInboxItem(que.carta, que.casilla)
    else
        TakeInboxMoney(que.carta)
    end
end

local function Reloj(_, t)
    if not e then return end
    t = t or 0
    if e.que then e.tiempo = e.tiempo + t end
    e.pausa = e.pausa - t
    if e.pausa > 0 then return end
    local que = e.que
    if not que then return Paso() end
    if Huella() ~= e.huella then
        if que.casilla then e.objetos = e.objetos + 1 else e.dinero = e.dinero + que.dinero end
        e.que, e.reintentos, e.pausa = nil, 0, PAUSA
    elseif e.fallo then
        -- No se pudo (un objeto único que ya tienes, el tope de oro): se salta y se sigue
        if que.casilla then e.saltar[que.nombre] = true else e.sinDinero = true end
        e.que, e.pausa = nil, PAUSA
    elseif e.tiempo >= ESPERA then
        A.Parar('El servidor no contesta: prueba otra vez en un momento.')
    end
end

function A.Empezar()
    if e then return end
    -- La carta abierta se cierra sin que el juego la borre (lo hace al cerrar una vacía), y con ella
    -- los avisos que esperaban respuesta sobre esa carta
    for _, n in ipairs({ 'COD_CONFIRMATION', 'DELETE_MAIL', 'DELETE_MONEY' }) do StaticPopup_Hide(n) end
    if OpenMailFrame:IsShown() then
        InboxFrame.openMailID = nil
        HideUIPanel(OpenMailFrame)
    end
    e = { saltar = {}, dinero = 0, objetos = 0, reintentos = 0, pausa = 0 }
    InboxFrame.pageNum = 1
    InboxFrame_Update()
    boton:SetText(ABRIENDO)
    boton:Disable()
    Renglones(false)
    boton:SetScript('OnUpdate', Reloj)
    Paso()
end

local function Aviso(_, evento, texto)
    if not (e and e.que) then return end
    if evento == 'MAIL_FAILED' then
        e.fallo = true
    elseif texto == ERR_INV_FULL then
        A.Parar('Las bolsas están llenas.')
    elseif texto == ERR_ITEM_MAX_COUNT then
        e.fallo = true
    end
end

-- Crea el botón la primera vez; lo muestra o lo esconde según las opciones
function A.Actualizar()
    local C = DF.Correo
    if not (C and C.Vestida()) then return end
    if not C.Activo('abrirTodo') then
        if boton then boton:Hide() end
        return
    end
    if not boton then
        boton = CreateFrame('Button', 'DFCorreoAbrirTodos', InboxFrame, 'UIPanelButtonTemplate')
        boton:SetWidth(120); boton:SetHeight(24)
        boton:SetPoint('CENTER', InboxFrame, 'BOTTOM', 0, 26)
        boton:SetText(TEXTO)
        C.BotonRojo(boton)
        boton:SetScript('OnClick', A.Empezar)
        boton:SetScript('OnHide', function() A.Parar(nil, true) end)
        boton:SetScript('OnEnter', function(self)
            GameTooltip:SetOwner(self, 'ANCHOR_TOP')
            GameTooltip:SetText('Abrir todos', 1, 1, 1)
            GameTooltip:AddLine('Recoge el dinero y los objetos de tus cartas. Las cartas contra reembolso no se tocan.', nil, nil, nil, true)
            GameTooltip:Show()
        end)
        boton:SetScript('OnLeave', function() GameTooltip:Hide() end)
        boton:SetScript('OnEvent', Aviso)
        boton:RegisterEvent('MAIL_FAILED')
        boton:RegisterEvent('UI_ERROR_MESSAGE')
    end
    boton:Show()
end
A.Boton = function() return boton end
