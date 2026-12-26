-- Casa de subastas: la confirmación de comprar, pujar y cancelar, con el total a la vista. La usan
-- las pestañas Comprar y Subastas. Cada operación pide su propio clic.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas
local S = DF.Subastas
if not S then return end

local PAUSA = 0.7 -- segundos entre compras: un doble clic no compra dos veces
local FALLOS = {
    noesta = 'Ya no está: se vendió, terminó o cambió su precio.',
    cambio = 'La subasta cambió. Se busca otra vez...',
    dinero = 'No te alcanza el dinero.',
    importe = 'Esa puja no vale: tiene que llegar a la mínima y quedar por debajo del precio de compra.',
    sinrespuesta = 'El servidor no responde.',
    ocupado = 'Espera a que termine la operación anterior.',
}
local MODOS = {
    compra = { 'Confirmar compra', 'Comprar' },
    puja = { 'Confirmar puja', 'Pujar' },
    cancelar = { 'Cancelar subasta', 'Sí, cancelarla' },
}
local d

local function Rojo(t) return '|cffff2020' .. t .. '|r' end

-- Lo que sale del bolsillo
local function Importe()
    if d.modo == 'compra' then return d.a.compra end
    if d.modo == 'cancelar' then return S.CostoCancelar(d.a) end
    return MoneyInputFrame_GetCopper(d.puja) or 0
end

local function Pintar()
    local n, a = Importe(), d.a
    local queda = GetMoney() - n
    if d.modo == 'cancelar' then
        d.total:SetText(a.compra > 0 and 'Precio total: ' .. S.Dinero(a.compra) or 'Puja: ' .. S.Dinero(math.max(a.puja, a.minima)))
        d.unidad:SetText('El objeto vuelve por correo y pierdes el depósito.')
        d.queda:SetText(n > 0 and Rojo('Tiene pujas: cancelarla cuesta ') .. S.Dinero(n) or '')
    else
        d.total:SetText('Total: ' .. S.Dinero(n))
        d.unidad:SetText(a.cantidad > 1 and S.Dinero(n / a.cantidad) .. ' por unidad' or '')
        d.queda:SetText(queda >= 0 and 'Te quedarán ' .. S.Dinero(queda) or Rojo(FALLOS.dinero))
    end
    local vale = d.lista and d.pausa <= 0 and queda >= 0 and (n > 0 or d.modo == 'cancelar') and not S.Operando()
    if vale then d.si:Enable() else d.si:Disable() end
end

local function Preparar()
    local vez = {}
    d.vez, d.lista = vez, false
    d.estado:SetText('Comprobando que sigue a la venta...')
    Pintar()
    S.Preparar(d.a, d.modo, function(bien, motivo)
        if d.vez ~= vez or not d:IsShown() then return end -- el diálogo ya es de otra
        d.lista = bien
        d.estado:SetText(bien and (d.aviso or '') or Rojo(FALLOS[motivo] or 'No se pudo comprobar.'))
        Pintar()
        S.Botones()
    end)
end

local HECHO = { compra = 'Comprado: %s x%d por %s', puja = 'Puja hecha: %s x%d por %s', cancelar = 'Subasta cancelada: %s x%d' }

local function Confirmar()
    if not d.lista or d.pausa > 0 then return end
    local a, modo, importe, alHecho = d.a, d.modo, Importe(), d.alHecho
    local function AlFin(bien, texto)
        d.pausa = PAUSA
        if bien then
            H.Aviso(HECHO[modo]:format(a.enlace, a.cantidad, S.Dinero(importe)))
            -- Si queda otra igual, se ofrece: hace falta otro clic
            local otra, aviso = alHecho(a, modo, importe)
            if otra and d:IsShown() then
                d.a, d.aviso = otra, aviso
                Preparar()
            else
                d:Hide()
            end
            return
        end
        d.lista = false
        if d:IsShown() then
            d.estado:SetText(Rojo(texto or ''))
            Pintar()
        else
            H.Aviso(texto or 'No se pudo completar.')
        end
        S.Botones()
    end
    local mandada, motivo
    if modo == 'cancelar' then
        mandada, motivo = S.Cancelar(a, AlFin)
    else
        mandada, motivo = S.Confirmar(a, modo, importe, AlFin)
    end
    if mandada then
        d.estado:SetText('Esperando al servidor...')
        d.si:Disable()
        S.Botones()
    elseif motivo == 'cambio' then
        Preparar()
    else
        d.estado:SetText(Rojo(FALLOS[motivo] or ''))
    end
end

local function Crear()
    local f = S.Ventana()
    -- Un velo sobre la ventana: mientras se confirma no se toca nada más
    local velo = CreateFrame('Frame', nil, f)
    velo:SetAllPoints()
    velo:SetFrameLevel(f:GetFrameLevel() + 25)
    velo:EnableMouse(true)
    velo.t = velo:CreateTexture(nil, 'BACKGROUND')
    velo.t:SetTexture(0, 0, 0, 0.55)
    velo.t:SetPoint('TOPLEFT', 2, -21); velo.t:SetPoint('BOTTOMRIGHT', -2, 2)
    velo:Hide()

    d = CreateFrame('Frame', nil, velo)
    d.velo = velo
    d:SetWidth(360); d:SetHeight(230)
    d:SetPoint('CENTER', 0, 10)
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
    d.si = S.BotonRojo(d, '', 130, Confirmar)
    d.si:SetPoint('BOTTOMRIGHT', d, 'BOTTOM', -6, 12)
    d.no = S.BotonRojo(d, 'Volver', 130, function() d:Hide() end)
    d.no:SetPoint('BOTTOMLEFT', d, 'BOTTOM', 6, 12)
    MoneyInputFrame_SetOnValueChangedFunc(d.puja, function() if d:IsShown() and d.a and d.modo == 'puja' then Pintar() end end)
    d.pausa = 0
    d:SetScript('OnUpdate', function(self, pasado)
        if self.pausa <= 0 then return end
        self.pausa = self.pausa - pasado
        if self.pausa <= 0 then Pintar() end
    end)
    d:SetScript('OnHide', function(self)
        self.vez, self.lista = nil, false
        velo:Hide()
        if not S.Operando() then S.Parar() end
        S.Botones()
    end)
    d:Hide()
end

function S.Dialogo() return d end
function S.CerrarDialogo() if d then d:Hide() end end
function S.RepasarDialogo() if d and d:IsShown() then Pintar() end end

-- modo: 'compra', 'puja' o 'cancelar'. alHecho(subasta, modo, importe) corre cuando el servidor lo
-- acepta; si devuelve otra subasta (y un aviso), el diálogo sigue con ella
function S.AbrirDialogo(a, modo, alHecho)
    if S.Ocupado() or S.Operando() then return end
    if not d then Crear() end
    d.a, d.modo, d.alHecho, d.aviso, d.pausa = a, modo, alHecho, nil, 0
    d.titulo:SetText(MODOS[modo][1])
    d.si:SetText(MODOS[modo][2])
    d.icono:SetTexture(a.icono)
    d.nombre:SetText(a.cantidad .. ' x ' .. S.Color(a.calidad) .. a.nombre .. '|r')
    if modo == 'puja' then
        d.puja:Show()
        MoneyInputFrame_SetCopper(d.puja, S.SiguientePuja(a))
    else
        d.puja:Hide()
    end
    d.velo:Show(); d:Show()
    Preparar()
end
