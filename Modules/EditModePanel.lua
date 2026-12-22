-- Modo edición de RetailUI: pantalla de edición (grilla, cuadros, arrastre, botones de arriba, abrir y cerrar).
-- Es parte de EditMode.lua (que se partió en varios archivos): lo que se comparte entre
-- archivos está en Editor.S (estado que cambia) y Editor.I (funciones y tablas).
local addon = select(2, ...)
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Editor = DF.EditMode
local S, I = Editor.S, Editor.I
local ESCALA_MIN, ESCALA_MAX, DISTANCIA_IMAN, TAMANOS_GRILLA, ELEMENTOS, PorClave = I.ESCALA_MIN, I.ESCALA_MAX, I.DISTANCIA_IMAN, I.TAMANOS_GRILLA, I.ELEMENTOS, I.PorClave
local Copiar, AURAS_PRED, PREDETERMINADO, Aviso, Iniciar = I.Copiar, I.AURAS_PRED, I.PREDETERMINADO, I.Aviso, I.Iniciar
local copia -- posiciones al entrar al modo edición, para Cancelar
local Redondear, Real, Marco, Disponible, RectRegion, Colocar = I.Redondear, I.Real, I.Marco, I.Disponible, I.RectRegion, I.Colocar
local Anclaje, PadreDe, EstaPegado, EsDescendiente, Encima, Bloqueado = I.Anclaje, I.PadreDe, I.EstaPegado, I.EsDescendiente, I.Encima, I.Bloqueado
local CapturarOriginal, PonerEscala, EscalaActual, FuenteMisiones, RestaurarMisiones, RestaurarChat = I.CapturarOriginal, I.PonerEscala, I.EscalaActual, I.FuenteMisiones, I.RestaurarMisiones, I.RestaurarChat
local RestaurarEstado, Aplicar, AplicarHijos, AplicarTodo, Guardar, Despegar = I.RestaurarEstado, I.Aplicar, I.AplicarHijos, I.AplicarTodo, I.Guardar, I.Despegar
local RestaurarOriginal, Enganchar, AjustesAuras, ActualizarAuras, RestaurarBotones, BarraActiva = I.RestaurarOriginal, I.Enganchar, I.AjustesAuras, I.ActualizarAuras, I.RestaurarBotones, I.BarraActiva
local EstadoBarrasBlizzard, PonerBarrasBlizzard, PonerGargolas = I.EstadoBarrasBlizzard, I.PonerBarrasBlizzard, I.PonerGargolas
local AplicarEstado, PartesEstado = I.AplicarEstado, I.PartesEstado

-- Evitar que los elementos queden uno encima de otro

-- Si el elemento quedó encima de otro, lo corre al lugar libre más cercano
-- (no cuenta los que van pegados entre sí, como el objetivo y su objetivo).
-- Con Mayús apretada al soltar, se deja encima a propósito.
-- "Sin encimar" vale solo para las barras (de acción, posturas y mascota): entre ellas
-- no se tapan. Todo lo demás se puede poner encima de lo que sea.
function Editor.EsBarra(e)
    return e.botones or e.clave == 'pet' or e.clave == 'stance'
end

local function Separar(e)
    if not Editor.EsBarra(e) then return end
    local l, b, w, h = RectRegion(e)
    if not l then return end
    local otros = {}
    for _, o in ipairs(ELEMENTOS) do
        if o ~= e and Editor.EsBarra(o) and o.padre ~= e.clave and e.padre ~= o.clave and Disponible(o)
            and not EsDescendiente(o, e) and not EsDescendiente(e, o) then
            local ol, ob, ow, oh = RectRegion(o)
            if ol then otros[#otros + 1] = { ol, ob, ow, oh } end
        end
    end
    local function Libre(x, y)
        local r = { x, y, w, h }
        for _, o in ipairs(otros) do
            if Encima(r, o) then return false end
        end
        return true
    end
    if Libre(l, b) then return end
    local W, H = UIParent:GetWidth(), UIParent:GetHeight()
    local xs, ys = { l }, { b }
    for _, o in ipairs(otros) do
        xs[#xs + 1], xs[#xs + 2] = o[1] - w, o[1] + o[3]
        ys[#ys + 1], ys[#ys + 2] = o[2] - h, o[2] + o[4]
    end
    local mejor, mx, my
    for _, x in ipairs(xs) do
        if x >= 0 and x + w <= W then
            for _, y in ipairs(ys) do
                if y >= 0 and y + h <= H then
                    local d = (x - l) ^ 2 + (y - b) ^ 2
                    if (not mejor or d < mejor) and Libre(x, y) then mejor, mx, my = d, x, y end
                end
            end
        end
    end
    if mejor then Colocar(e, Redondear(mx), Redondear(my)) end
end

-----------------------------------
-- Pantalla de edición

local fondo, guias, controlador
local info, textoGrilla, casillaIman, casillaGrilla
local coordenadas, cajaX, cajaY, cajaTam, cajaGrilla
local copiaMisiones, copiaChats
local copiaEstado, copiaTextos
local copiaGrupos
local copiaAuras, copiaBarras, copiaBlizzard, copiaGargolas, casillaEncimar
local seleccionado, arrastre, redimension
local lineas, etiquetas = {}, {}

local function Cursor()
    local x, y = GetCursorPosition()
    local s = UIParent:GetEffectiveScale()
    return x / s, y / s
end

-- Tamaño de un píxel real de la pantalla, para dibujar líneas nítidas
local function Pixel()
    local resolucion = GetCVar and GetCVar('gxResolution')
    local alto = resolucion and tonumber(resolucion:match('%d+x(%d+)'))
    if not alto or alto == 0 then return 1 end
    return 768 / alto / UIParent:GetEffectiveScale()
end

local function Borde(f, grosor)
    local bordes = {}
    for i, lado in ipairs({ 'TOP', 'BOTTOM', 'LEFT', 'RIGHT' }) do
        local t = f:CreateTexture(nil, 'BORDER')
        if lado == 'TOP' or lado == 'BOTTOM' then
            t:SetPoint(lado .. 'LEFT', f, lado .. 'LEFT')
            t:SetPoint(lado .. 'RIGHT', f, lado .. 'RIGHT')
            t:SetHeight(grosor)
        else
            t:SetPoint('TOP' .. lado, f, 'TOP' .. lado)
            t:SetPoint('BOTTOM' .. lado, f, 'BOTTOM' .. lado)
            t:SetWidth(grosor)
        end
        bordes[i] = t
    end
    function f:ColorBorde(r, g, b, a)
        for _, t in ipairs(bordes) do t:SetTexture(r, g, b, a) end
    end
end

local function DibujarGrilla()
    for _, t in ipairs(lineas) do t:Hide() end
    for _, t in ipairs(etiquetas) do t:Hide() end
    if not S.db.verGrilla then return end

    local W, H, g = UIParent:GetWidth(), UIParent:GetHeight(), S.db.grilla
    local p = Pixel()
    local usadasL, usadasE = 0, 0

    -- Cada línea cae justo sobre un píxel y mide un píxel: así todas se ven iguales
    local function AlPixel(v) return Redondear(v / p) * p end

    local function Linea(i)
        usadasL = usadasL + 1
        local t = lineas[usadasL] or fondo:CreateTexture(nil, 'ARTWORK')
        lineas[usadasL] = t
        t:ClearAllPoints()
        if i == 0 then
            t:SetTexture(1, 0.2, 0.2, 0.8)       -- centro de la pantalla
        elseif i % 4 == 0 then
            t:SetTexture(1, 1, 1, 0.3)
        else
            t:SetTexture(1, 1, 1, 0.13)
        end
        t:Show()
        return t
    end

    -- La regla marca la distancia al centro, cada dos celdas
    local function Etiqueta(i)
        if i % 2 ~= 0 then return end
        usadasE = usadasE + 1
        local t = etiquetas[usadasE] or fondo:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
        etiquetas[usadasE] = t
        t:ClearAllPoints()
        t:SetText(i * g)
        t:Show()
        return t
    end

    local n = math.ceil(W / 2 / g)
    for i = -n, n do
        local x = AlPixel(W / 2 + i * g)
        if x >= 0 and x <= W then
            local t = Linea(i)
            t:SetPoint('TOPLEFT', fondo, 'TOPLEFT', x, 0)
            t:SetPoint('BOTTOMRIGHT', fondo, 'BOTTOMLEFT', x + p, 0)
            local e = Etiqueta(i)
            if e then e:SetPoint('BOTTOM', fondo, 'BOTTOMLEFT', x, 4) end
        end
    end
    n = math.ceil(H / 2 / g)
    for i = -n, n do
        local y = AlPixel(H / 2 + i * g)
        if y >= 0 and y <= H then
            local t = Linea(i)
            t:SetPoint('BOTTOMLEFT', fondo, 'BOTTOMLEFT', 0, y)
            t:SetPoint('TOPRIGHT', fondo, 'BOTTOMRIGHT', 0, y + p)
            local e = Etiqueta(i)
            if e then e:SetPoint('LEFT', fondo, 'BOTTOMLEFT', 4, y) end
        end
    end
end

local function MostrarGuias(x, y)
    local p = Pixel()
    if x then
        guias.v:ClearAllPoints()
        guias.v:SetPoint('TOPLEFT', UIParent, 'TOPLEFT', x, 0)
        guias.v:SetPoint('BOTTOMRIGHT', UIParent, 'BOTTOMLEFT', x + p, 0)
        guias.v:Show()
    else
        guias.v:Hide()
    end
    if y then
        guias.h:ClearAllPoints()
        guias.h:SetPoint('BOTTOMLEFT', UIParent, 'BOTTOMLEFT', 0, y)
        guias.h:SetPoint('TOPRIGHT', UIParent, 'BOTTOMRIGHT', 0, y + p)
        guias.h:Show()
    else
        guias.h:Hide()
    end
end

local function PintarMover(e)
    local m = e.mover
    if not m then return end
    -- Naranja: pegado a su marco. Azul: libre.
    if EstaPegado(e) then
        m.fondo:SetTexture(1, 0.5, 0, m.encima and 0.45 or 0.3)
    else
        m.fondo:SetTexture(0.1, 0.45, 0.9, m.encima and 0.45 or 0.3)
    end
    if e == seleccionado then
        m:ColorBorde(1, 0.82, 0, 1)
    elseif EstaPegado(e) then
        m:ColorBorde(1, 0.6, 0.1, 0.9)
    else
        m:ColorBorde(0.3, 0.65, 1, 0.9)
    end
end

local function ActualizarTextos()
    for _, e in ipairs(ELEMENTOS) do
        if e.mover then
            local apagada = e.barra and not BarraActiva(e.barra)
            if e.grupos and DF.Grupos and DF.Grupos.Ajustes(e.grupos) then
                apagada = not DF.Grupos.Ajustes(e.grupos).activado
            end
            local medida = Redondear(EscalaActual(e) * 100) .. '%'
            if e.grupos then
                local f = Marco(e)
                medida = Redondear(f:GetWidth()) .. ' x ' .. Redondear(f:GetHeight())
            end
            e.mover.nombre:SetText(e.nombre .. '  |cffffffff' .. medida .. '|r'
                .. (apagada and '  |cff999999(desactivada)|r' or ''))
            e.mover:SetAlpha(apagada and 0.5 or 1)
            e.mover.cartel:SetWidth(e.mover.nombre:GetStringWidth() + 8)
            e.mover.grande:SetText(e.nombre)
            e.mover.porc:SetText(medida .. (apagada and ' (desactivada)' or ''))
            e.mover.lugar = nil
            PintarMover(e)
        end
    end
    for _, p in ipairs({ S.panelAuras, S.panelBarras, S.panelMisiones, S.panelChat, S.panelEstado, S.panelUnidad, S.panelGeneral, S.panelGrupos }) do
        if p and p:IsShown() and p.RefrescarAcciones then p:RefrescarAcciones() end
    end
    if not seleccionado then
        info:SetText('Haz clic en un elemento para seleccionarlo.')
        coordenadas:Hide()
        return
    end
    local l, b, w, h = RectRegion(seleccionado)
    if not l then
        coordenadas:Hide()
        return
    end
    -- Igual que la regla: distancia del centro del elemento al centro de la pantalla
    local x = Redondear(l + w / 2 - UIParent:GetWidth() / 2)
    local y = Redondear(b + h / 2 - UIParent:GetHeight() / 2)
    local estado = ''
    local padre = PadreDe(seleccionado)
    if padre and PorClave[padre] then
        estado = '   |cffff9900pegado a ' .. PorClave[padre].nombre .. '|r'
    else
        estado = '   |cff66aafflibre|r'
    end
    info:SetText(string.format('|cffffd100%s|r%s', seleccionado.nombre, estado))
    cajaX:Poner(x)
    cajaY:Poner(y)
    cajaTam:Poner(Redondear(EscalaActual(seleccionado) * 100))
    coordenadas:Show()
end

local function Cruzan(l1, b1, w1, h1, r)
    return l1 < r[1] + r[3] and r[1] < l1 + w1 and b1 < r[2] + r[4] and r[2] < b1 + h1
end

-- Dónde va el nombre: grande en el centro si cabe; si no, chico arriba a la
-- izquierda; y si ni así cabe, fuera del recuadro: arriba, o abajo si arriba
-- hay otro elemento
local function UbicarNombre(e, visibles)
    local m = e.mover
    local l, b, w, h = m.rect[1], m.rect[2], m.rect[3], m.rect[4]
    local anchoGrande = m.grande:GetStringWidth() + m.porc:GetStringWidth() + 5
    local anchoChico = m.nombre:GetStringWidth() + 8
    local lugar
    if w >= anchoGrande + 20 and h >= 26 then
        lugar = 'centro'
    elseif w >= anchoChico + 4 and h >= 20 then
        lugar = 'dentro'
    else
        local arriba = b + h + 17 <= UIParent:GetHeight()
        if arriba then
            for _, o in ipairs(visibles) do
                if o ~= m and Cruzan(l, b + h + 1, anchoChico, 15, o.rect) then
                    arriba = false
                    break
                end
            end
        end
        lugar = arriba and 'arriba' or 'abajo'
    end
    if m.lugar == lugar then return end
    m.lugar = lugar
    local c = m.cartel
    c:ClearAllPoints()
    if lugar == 'centro' then
        c:Hide()
        m.grande:ClearAllPoints()
        m.grande:SetPoint('CENTER', m, 'CENTER', -(m.porc:GetStringWidth() + 5) / 2, 0)
        m.grande:Show()
        m.porc:Show()
        return
    end
    m.grande:Hide()
    m.porc:Hide()
    c:Show()
    if lugar == 'dentro' then
        c:SetPoint('TOPLEFT', m, 'TOPLEFT', 2, -2)
    elseif lugar == 'arriba' then
        c:SetPoint('BOTTOMLEFT', m, 'TOPLEFT', 0, 1)
    else
        c:SetPoint('TOPLEFT', m, 'BOTTOMLEFT', 0, -1)
    end
end

-- Los recuadros siguen a los elementos mientras el editor está abierto
local function Sincronizar()
    local visibles = {}
    for _, e in ipairs(ELEMENTOS) do
        local m = e.mover
        if m then
            local l, b, w, h
            if Disponible(e) then l, b, w, h = RectRegion(e) end
            if l then
                w = math.max(w, e.minimo and e.minimo[1] or 24)
                h = math.max(h, e.minimo and e.minimo[2] or 24)
                m:ClearAllPoints()
                m:SetPoint('BOTTOMLEFT', UIParent, 'BOTTOMLEFT', l, b)
                m:SetWidth(w)
                m:SetHeight(h)
                m:Show()
                m.rect = { l, b, w, h }
                visibles[#visibles + 1] = m
            else
                m:Hide()
                m.rect = nil
            end
        end
    end
    for _, e in ipairs(ELEMENTOS) do
        if e.mover and e.mover.rect then UbicarNombre(e, visibles) end
    end
end

-- Marcos de unidad a los que se les elige el texto de vida y poder
local function EsUnidad(e)
    return e.grupo == 'unidades' or e.clave == 'tot' or e.clave == 'tof'
end

local function Seleccionar(e)
    seleccionado = e
    -- Solo el seleccionado muestra su cruz para moverlo
    for _, o in ipairs(ELEMENTOS) do
        local c = o.mover and o.mover.cruz
        if c then if o == e then c:Show() else c:Hide() end end
    end
    -- Con algo seleccionado, las flechas lo mueven de a 1 píxel
    controlador:EnableKeyboard(e ~= nil)
    if e and e.auras then S.panelAuras:Cargar(e) else S.panelAuras:Hide() end
    if e and e.botones then S.panelBarras:Cargar(e) else S.panelBarras:Hide() end
    if e and e.clave == 'quests' then S.panelMisiones:Cargar(e) else S.panelMisiones:Hide() end
    if e and e.chat then S.panelChat:Cargar(e) else S.panelChat:Hide() end
    if e and e.estado then S.panelEstado:Cargar(e) else S.panelEstado:Hide() end
    if e and EsUnidad(e) then S.panelUnidad:Cargar(e) else S.panelUnidad:Hide() end
    if e and e.grupos then S.panelGrupos:Cargar(e) else S.panelGrupos:Hide() end
    if e and not e.auras and not e.botones and not e.chat and not e.estado and not EsUnidad(e)
        and not e.grupos and e.clave ~= 'quests' then S.panelGeneral:Cargar(e) else S.panelGeneral:Hide() end
    ActualizarTextos()
end

-- Líneas a las que se puede pegar: primero los bordes de pantalla y de otros
-- elementos; la grilla solo si no hay ninguno cerca
local function Candidatos(excluir)
    local W, H = UIParent:GetWidth(), UIParent:GetHeight()
    local xs, ys = { 0, W / 2, W }, { 0, H / 2, H }
    local gx, gy = {}, {}
    if S.db.verGrilla then
        local g = S.db.grilla
        for i = -math.ceil(W / 2 / g), math.ceil(W / 2 / g) do gx[#gx + 1] = W / 2 + i * g end
        for i = -math.ceil(H / 2 / g), math.ceil(H / 2 / g) do gy[#gy + 1] = H / 2 + i * g end
    end
    for _, e in ipairs(ELEMENTOS) do
        -- Los que van pegados al que se arrastra se mueven con él: no sirven de guía
        if e ~= excluir and Disponible(e) and not EsDescendiente(e, excluir) then
            local l, b, w, h = RectRegion(e)
            if l then
                xs[#xs + 1], xs[#xs + 2], xs[#xs + 3] = l, l + w / 2, l + w
                ys[#ys + 1], ys[#ys + 2], ys[#ys + 3] = b, b + h / 2, b + h
            end
        end
    end
    return { xs, gx }, { ys, gy }
end

-- Si un borde o el centro del elemento queda cerca de una línea, lo pega a ella
local function Iman(pos, tam, grupos)
    for _, candidatos in ipairs(grupos) do
        local mejor, linea
        for _, c in ipairs(candidatos) do
            for _, borde in ipairs({ 0, tam / 2, tam }) do
                local d = c - (pos + borde)
                if math.abs(d) <= DISTANCIA_IMAN and (not mejor or math.abs(d) < math.abs(mejor)) then
                    mejor, linea = d, c
                end
            end
        end
        if mejor then return pos + mejor, linea end
    end
    return pos
end

-----------------------------------
-- Experiencia y reputación van juntas: lo que se cambia en una pasa a la otra

local function Gemela(e)
    if e.estado then return PorClave[e.estado == 'xp' and 'rep' or 'xp'] end
end

-- La otra barra se coloca con la que se acaba de tocar y queda pegada a ella. Con las
-- dos a la vista (antes del nivel máximo) la reputación va justo encima.
local function JuntarEstado(e)
    local otra = Gemela(e)
    if not otra or not Marco(e) or not Marco(otra) or Bloqueado(otra) then return end
    local l, b, w, h = RectRegion(e)
    if not l then return end
    local escala = Redondear(EscalaActual(e), 2)
    -- La tocada no puede ir a la vez colgando de la otra
    if EsDescendiente(e, otra) then
        local punto, x, y = Anclaje(l, b, w, h)
        S.db.marcos[e.clave] = { punto = punto, x = x, y = y, escala = escala }
    end
    local dy = 0
    local maximo = (UnitLevel and UnitLevel('player') or 0) >= (MAX_PLAYER_LEVEL or 80)
    if not maximo and MainMenuExpBar and MainMenuExpBar:IsShown() then
        dy = e.estado == 'xp' and h + 3 or -(h + 3)
    end
    S.db.marcos[otra.clave] = { pegadoA = e.clave, dx = 0, dy = Redondear(dy), escala = escala }
    Aplicar(otra)
end

-- Largo, alto, letra, texto y «solo al pasar el ratón»: la otra queda igual
local function IgualarEstado(e)
    local otra = Gemela(e)
    if not otra then return end
    local c, raton = S.db.estado[e.clave], S.db.barras[e.clave]
    S.db.barras[otra.clave] = raton and Copiar(raton) or nil
    if c and Marco(otra) then
        S.db.estado[otra.clave] = Copiar(c)
        AplicarEstado(otra)
        local _, texto = PartesEstado(otra)
        if texto and c.texto == 'raton' then texto:Hide() end
    end
end
Editor.JuntarEstado, Editor.IgualarEstado = JuntarEstado, IgualarEstado

-- inicio: al arrastrar la esquina, el cuadro como estaba al empezar. Se coloca
-- siempre desde ahí y se guarda al soltar: así no se va corriendo mientras crece
-- (antes se medía y se guardaba, redondeado, en cada paso).
local function CambiarEscala(e, nueva, fijarEsquina, inicio)
    if e.grupos then return end -- su tamaño es el de la ventana (esquina y panel)
    local l, b, w, h = RectRegion(e)
    if not l then return end
    if inicio then l, b, w, h = inicio.l, inicio.b, inicio.w, inicio.h end
    nueva = Redondear(math.max(ESCALA_MIN, math.min(ESCALA_MAX, nueva)), 2)
    PonerEscala(e, nueva)
    local _, _, nw, nh = RectRegion(e)
    if fijarEsquina then
        Colocar(e, l, b + h - nh)                          -- queda fija la esquina superior izquierda
    else
        Colocar(e, l + (w - nw) / 2, b + (h - nh) / 2)     -- queda fijo el centro
    end
    if inicio then
        AplicarHijos(e)
        ActualizarTextos()
        return
    end
    Guardar(e)
    JuntarEstado(e)
    ActualizarTextos()
    if S.panelBarras and S.panelBarras:IsShown() and S.panelBarras.elemento == e then S.panelBarras:Cargar(e) end
end

local function Mover(e, dx, dy)
    local l, b = RectRegion(e)
    if not l then return end
    Colocar(e, Redondear(l + dx), Redondear(b + dy))
    Guardar(e, true)
    JuntarEstado(e)
    ActualizarTextos()
end

local function AlActualizar()
    if arrastre then
        local cx, cy = Cursor()
        local l = arrastre.l + cx - arrastre.cx
        local b = arrastre.b + cy - arrastre.cy
        local gx, gy
        if S.db.iman and not IsShiftKeyDown() then
            l, gx = Iman(l, arrastre.w, arrastre.xs)
            b, gy = Iman(b, arrastre.h, arrastre.ys)
        end
        MostrarGuias(gx, gy)
        Colocar(arrastre.e, Redondear(l), Redondear(b))
        AplicarHijos(arrastre.e) -- los pegados lo acompañan mientras se arrastra
        ActualizarTextos()
    elseif redimension and redimension.e.grupos then
        local cx, cy = Cursor()
        local e = redimension.e
        DF.Grupos.Medir(e.grupos, redimension.w + cx - redimension.cx, redimension.h - (cy - redimension.cy))
        -- Queda fija la esquina superior izquierda
        Colocar(e, redimension.l, redimension.b + redimension.h - Marco(e):GetHeight())
        if S.panelGrupos:IsShown() and S.panelGrupos.elemento == e then S.panelGrupos:Cargar(e) end
        ActualizarTextos()
    elseif redimension then
        local cx = Cursor()
        local ancho = math.max(10, redimension.w + cx - redimension.cx)
        CambiarEscala(redimension.e, redimension.escala * ancho / redimension.w, true, redimension)
    end
    Sincronizar()
end

local function TerminarArrastre()
    if arrastre then
        local cx, cy = Cursor()
        if math.abs(cx - arrastre.cx) < 1 and math.abs(cy - arrastre.cy) < 1 then
            -- Solo un clic para seleccionarlo: queda donde estaba
            arrastre = nil
            MostrarGuias()
            redimension = nil
            return
        end
        if S.db.sinEncimar and not IsShiftKeyDown() then Separar(arrastre.e) end
        Guardar(arrastre.e, true)
        JuntarEstado(arrastre.e)
        arrastre = nil
        MostrarGuias()
        ActualizarTextos()
    end
    if redimension then
        Guardar(redimension.e)
        JuntarEstado(redimension.e)
    end
    redimension = nil
end

-- Dónde está cada uno de los demás elementos antes de restablecer uno
local function FotoDeLosDemas(e)
    local foto = {}
    for _, o in ipairs(ELEMENTOS) do
        if o ~= e and Marco(o) and Disponible(o) and not Bloqueado(o) then
            local l, b, w, h = RectRegion(o)
            if l then foto[o] = { l, b, w, h, Redondear(EscalaActual(o), 2) } end
        end
    end
    return foto
end

-- Los que se movieron sin que se tocaran vuelven a donde estaban (quedan libres ahí)
local function DevolverLosDemas(foto)
    local movidos = false
    for o, r in pairs(foto) do
        local l, b = RectRegion(o)
        if l and (math.abs(l - r[1]) > 1 or math.abs(b - r[2]) > 1) then
            local punto, x, y = Anclaje(r[1], r[2], r[3], r[4])
            S.db.marcos[o.clave] = { punto = punto, x = x, y = y, escala = r[5] }
            movidos = true
        end
    end
    if movidos then AplicarTodo() end
end

local function RestablecerUno(e, sinGemela)
    -- Vuelve al diseño predeterminado; si no tiene uno, a como lo deja RetailUI.
    -- Solo se mueve este: los demás se quedan donde estaban.
    local foto = FotoDeLosDemas(e)
    local pred = PREDETERMINADO.marcos[e.clave]
    S.db.marcos[e.clave] = pred and Copiar(pred) or nil
    if e.clave == 'quests' then
        S.db.misiones = Copiar(PREDETERMINADO.misiones)
        FuenteMisiones()
    end
    if e.chat then RestaurarChat(e) end
    if e.estado then RestaurarEstado(e) end
    if EsUnidad(e) and DF.Textos then
        DF.Textos.Poner(e.clave, 'vida', DF.Textos.DEFECTO)
        DF.Textos.Poner(e.clave, 'poder', DF.Textos.DEFECTO)
    end
    if e.botones then
        S.db.barras[e.clave] = nil
        RestaurarBotones(e)
    end
    if e.soloRaton or e.estado then S.db.barras[e.clave] = nil end
    if e.grupos and DF.Grupos then DF.Grupos.Restablecer(e.grupos) end
    if e.auras then
        for k, v in pairs(AURAS_PRED[e.auras]) do S.db.auras[e.auras][k] = v end
        ActualizarAuras()
    end
    RestaurarOriginal(e)
    if pred then Editor.ConvertirUno(e) end
    AplicarTodo()
    DevolverLosDemas(foto)
    ActualizarTextos()
    local otra = not sinGemela and Gemela(e)
    if otra then RestablecerUno(otra, true) end
end

-- Fondo de la barra del juego visible otra vez: lo que va sobre el fondo (barras 2 y 3,
-- micromenú, bolsas, experiencia y reputación) vuelve a su lugar del juego y a su
-- tamaño normal. Después se puede mover igual que siempre.
function Editor.VolverAlFondo()
    if not S.db then return end
    for _, clave in ipairs({ 'bar2', 'bar3', 'micro', 'bags', 'xp', 'rep' }) do
        local e = PorClave[clave]
        if e and not Bloqueado(e) then
            S.db.marcos[clave] = nil
            if e.botones then S.db.barras[clave] = nil end
            if Marco(e) then
                if e.estado then RestaurarEstado(e) end
                if e.botones then RestaurarBotones(e) end
                RestaurarOriginal(e)
            end
        end
    end
    Editor.PosturaYMascota() -- ya vuelve a colocar todo
    ActualizarTextos()
end

-- Posturas y mascota vuelven a su lugar automático: encima de las barras de abajo,
-- primero las posturas y a su derecha la mascota
function Editor.PosturaYMascota()
    for _, clave in ipairs({ 'stance', 'pet' }) do
        local e = PorClave[clave]
        if e and not Bloqueado(e) then S.db.marcos[clave] = Copiar(PREDETERMINADO.marcos[clave]) end
    end
    AplicarTodo()
end

-- Las posturas, la de poderes (tótems del chamán o control de un enemigo) y la de
-- mascota nunca quedan una encima de otra. Con las barras del juego, la de poderes va
-- en el lugar de las posturas; si la mascota toca a alguna, sube justo por encima.
function Editor.SeVe(nombre)
    local f = _G[nombre]
    return f and f:IsShown()
end

-- Al mostrar u ocultar las barras de abajo, posturas y mascota suben o bajan con ellas
function Editor.SeguirBarras()
    -- Con el editor abierto no se toca nada: lo que el jugador arrastra no vuelve atrás
    if not S.db or InCombatLockdown() or S.activo then return end
    for _, clave in ipairs({ 'stance', 'pet' }) do
        local e, conf = PorClave[clave], S.db.marcos[clave]
        if e and conf and conf.sobreBarras then Aplicar(e) end
    end
    Editor.SinEncimar()
end

function Editor.SinEncimar()
    if not S.db or InCombatLockdown() then return end
    local postura, mascota = PorClave.stance, PorClave.pet
    if not postura or not mascota or not Marco(postura) or not Marco(mascota) then return end
    -- Una sola vez: también cuando el juego acomoda sus barras o aparece o se oculta alguna
    if not Editor.sinEncimarEnganchado then
        Editor.sinEncimarEnganchado = true
        if UIParent_ManageFramePositions then hooksecurefunc('UIParent_ManageFramePositions', Editor.SeguirBarras) end
        -- Al aprender o perder una postura (forma de las Sombras, presencias...) la barra
        -- cambia de largo y la mascota se corre para seguir a su derecha
        if ShapeshiftBar_Update then hooksecurefunc('ShapeshiftBar_Update', Editor.SeguirBarras) end
        for _, nombre in ipairs({ 'PetActionBarFrame', 'ShapeshiftBarFrame', 'MultiCastActionBarFrame', 'PossessBarFrame',
            'MultiBarBottomLeft', 'MultiBarBottomRight' }) do
            local f = _G[nombre]
            if f and f.HookScript then
                f:HookScript('OnShow', Editor.SeguirBarras)
                f:HookScript('OnHide', Editor.SeguirBarras)
            end
        end
    end
    local juego = RetailUI_Apagada and RetailUI_Apagada('Barras')
    -- Solo se miden botones que se ven; si no, la esquina del marco
    local sl, sb, sw, sh
    local veoPostura = Editor.SeVeRegion(postura)
    if veoPostura then sl, sb, sw, sh = RectRegion(postura) else sl, sb = Editor.RectMarco(postura) end
    local ocupado = {}
    local formas = not GetNumShapeshiftForms or GetNumShapeshiftForms() > 0
    if sl and veoPostura and formas and (not juego or Editor.SeVe('ShapeshiftBarFrame')) then
        ocupado[#ocupado + 1] = { sl, sb, sw, sh }
    end
    if juego then
        for _, nombre in ipairs({ 'MultiCastActionBarFrame', 'PossessBarFrame' }) do
            local f = _G[nombre]
            if f and sl then
                local k = UIParent:GetEffectiveScale() / f:GetEffectiveScale()
                S.aplicando = true
                Real(f, 'ClearAllPoints')
                Real(f, 'SetPoint', 'BOTTOMLEFT', UIParent, 'BOTTOMLEFT', sl * k, sb * k)
                S.aplicando = false
                if f:IsShown() then
                    local e = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
                    ocupado[#ocupado + 1] = { sl, sb, f:GetWidth() * e, f:GetHeight() * e }
                end
            end
        end
    end
    if _G.PetActionBarFrame and not PetActionBarFrame:IsShown() then return end
    if not Editor.SeVeRegion(mascota) then return end
    local pl, pb, pw, ph = RectRegion(mascota)
    if not pl then return end
    local subir
    for _, o in ipairs(ocupado) do
        local l, b, w, h = o[1], o[2], o[3], o[4]
        if pl < l + w and l < pl + pw and pb < b + h and b < pb + ph then
            subir = math.max(subir or 0, b + h + 6)
        end
    end
    if subir then
        local fl, fb = Editor.RectMarco(mascota)
        if fl then Editor.PonerMarco(Marco(mascota), fl, fb + subir - pb) end
    end
end

local function CrearMover(e)
    local m = CreateFrame('Button', nil, UIParent)
    m:SetFrameStrata('FULLSCREEN_DIALOG')
    m:EnableMouse(true)
    m:EnableMouseWheel(true)
    m.fondo = m:CreateTexture(nil, 'BACKGROUND')
    m.fondo:SetAllPoints()
    Borde(m, 2)

    -- Nombre arriba a la izquierda, sobre una franja oscura para que se lea
    m.cartel = CreateFrame('Frame', nil, m)
    m.cartel:SetPoint('TOPLEFT', 2, -2)
    m.cartel:SetHeight(14)
    local franja = m.cartel:CreateTexture(nil, 'BACKGROUND')
    franja:SetAllPoints()
    franja:SetTexture(0, 0, 0, 0.7)
    m.nombre = m.cartel:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    m.nombre:SetPoint('LEFT', 4, 0)
    m.cartel:SetFrameLevel((m:GetFrameLevel() or 1) + 10)

    -- Nombre grande y amarillo en el centro, para los recuadros donde cabe (como en Retail)
    m.grande = m:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    m.grande:SetFont(STANDARD_TEXT_FONT or 'Fonts\\FRIZQT__.TTF', 17, 'OUTLINE')
    m.grande:SetTextColor(1, 0.82, 0)
    m.porc = m:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    m.porc:SetPoint('LEFT', m.grande, 'RIGHT', 5, -1)

    m:SetScript('OnEnter', function() m.encima = true; PintarMover(e) end)
    m:SetScript('OnLeave', function() m.encima = false; PintarMover(e) end)
    m:SetScript('OnMouseDown', function(_, boton)
        if boton == 'RightButton' then
            RestablecerUno(e)
            return
        end
        -- El clic solo lo selecciona: para moverlo se arrastra la cruz del centro
        -- (así nada se mueve por accidente)
        Seleccionar(e)
    end)
    m:SetScript('OnMouseUp', TerminarArrastre)
    m:SetScript('OnMouseWheel', function(_, delta)
        -- La rueda cambia el tamaño solo del que está seleccionado
        if seleccionado ~= e then Seleccionar(e) return end
        local paso = IsShiftKeyDown() and 0.01 or 0.05
        CambiarEscala(e, EscalaActual(e) + delta * paso)
    end)

    -- Esquina para cambiar el tamaño arrastrando
    local esquina = CreateFrame('Button', nil, m)
    esquina:SetWidth(14)
    esquina:SetHeight(14)
    esquina:SetPoint('BOTTOMRIGHT', -1, 1)
    esquina:SetNormalTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up')
    esquina:SetHighlightTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight')
    esquina:SetScript('OnMouseDown', function()
        if seleccionado ~= e then Seleccionar(e) return end
        local l, b, w, h = RectRegion(e)
        if not l then return end
        local cx, cy = Cursor()
        redimension = { e = e, cx = cx, cy = cy, l = l, b = b, w = w, h = h, escala = EscalaActual(e) }
    end)
    esquina:SetScript('OnMouseUp', TerminarArrastre)

    -- Cruz para mover: aparece en el centro del seleccionado
    local cruz = CreateFrame('Button', nil, m)
    cruz:SetWidth(26)
    cruz:SetHeight(26)
    cruz:SetPoint('CENTER')
    cruz:SetFrameLevel((m:GetFrameLevel() or 1) + 12)
    -- El cliente 3.3.5 no trae esta textura: va incluida en el addon
    cruz:SetNormalTexture('Interface\\AddOns\\RetailUI\\Textures\\UI-Cursor-Move')
    cruz:SetHighlightTexture('Interface\\AddOns\\RetailUI\\Textures\\UI-Cursor-Move', 'ADD')
    cruz:Hide()
    -- Encima de la cruz el puntero cambia a la cruz de mover
    cruz:SetScript('OnEnter', function(self)
        self.puntero = pcall(SetCursor, 'Interface\\AddOns\\RetailUI\\Textures\\UI-Cursor-Move')
    end)
    local function Devolver(self)
        if self.puntero then self.puntero = nil; pcall(ResetCursor) end
    end
    cruz:SetScript('OnLeave', Devolver)
    cruz:SetScript('OnHide', Devolver)
    cruz:SetScript('OnMouseDown', function(_, boton)
        if boton ~= 'LeftButton' then return end
        local l, b, w, h = RectRegion(e)
        if not l then return end
        local cx, cy = Cursor()
        local xs, ys = Candidatos(e)
        arrastre = { e = e, cx = cx, cy = cy, l = l, b = b, w = w, h = h, xs = xs, ys = ys }
    end)
    cruz:SetScript('OnMouseUp', TerminarArrastre)
    m.cruz = cruz

    e.mover = m
end

local function Boton(padre, texto, ancho, alClic)
    local b = CreateFrame('Button', nil, padre, 'UIPanelButtonTemplate')
    b:SetWidth(ancho)
    b:SetHeight(22)
    b:SetText(texto)
    b:SetScript('OnClick', alClic)
    return b
end

local function Casilla(nombre, padre, texto, alCambiar)
    local c = CreateFrame('CheckButton', nombre, padre, 'UICheckButtonTemplate')
    c:SetWidth(24)
    c:SetHeight(24)
    _G[nombre .. 'Text']:SetText(texto)
    c:SetScript('OnClick', function(self) alCambiar(self:GetChecked() and true or false) end)
    return c
end

local function CambiarGrilla(direccion)
    local actual = 1
    for i, g in ipairs(TAMANOS_GRILLA) do
        if g <= S.db.grilla then actual = i end
    end
    if TAMANOS_GRILLA[actual] < S.db.grilla and direccion < 0 then actual = actual + 1 end
    local nuevo = math.max(1, math.min(#TAMANOS_GRILLA, actual + direccion))
    S.db.grilla = TAMANOS_GRILLA[nuevo]
    cajaGrilla:Poner(S.db.grilla)
    DibujarGrilla()
end

StaticPopupDialogs['DFUI_EDITMODE_RESET'] = {
    text = '¿Volver todos los elementos al diseño predeterminado?\n(Puedes deshacerlo con Cancelar antes de salir.)',
    button1 = 'Sí',
    button2 = 'No',
    OnAccept = function() Editor:RestablecerTodo() end,
    OnShow = function(self)
        self.dfEstrata = self:GetFrameStrata()
        self:ClearAllPoints()
        self:SetPoint('CENTER', UIParent, 'CENTER', 0, 0)
        self:SetFrameStrata('FULLSCREEN_DIALOG')
    end,
    OnHide = function(self)
        if self.dfEstrata then self:SetFrameStrata(self.dfEstrata) end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

local FONDO_DIALOGO = {
    bgFile = 'Interface\\DialogFrame\\UI-DialogBox-Background',
    edgeFile = 'Interface\\DialogFrame\\UI-DialogBox-Border',
    tile = true, tileSize = 32, edgeSize = 24,
    insets = { left = 6, right = 6, top = 6, bottom = 6 },
}

-- Cajita para escribir un número con el teclado: Intro lo aplica, Esc lo deja como estaba
local function CajaNumero(padre, ancho, alAceptar)
    local c = CreateFrame('EditBox', nil, padre, 'InputBoxTemplate')
    c:SetWidth(ancho)
    c:SetHeight(18)
    c:SetAutoFocus(false)
    c:SetJustifyH('CENTER')
    c:SetMaxLetters(7)
    c:SetFontObject(GameFontHighlightSmall)
    c:SetScript('OnEditFocusGained', function(self)
        self.escribiendo = true
        self:HighlightText()
    end)
    c:SetScript('OnEditFocusLost', function(self)
        self.escribiendo = false
        self:HighlightText(0, 0)
        if self.valor then self:SetText(self.valor) end
    end)
    c:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)
    c:SetScript('OnEnterPressed', function(self)
        local texto = (self:GetText() or ''):gsub(',', '.'):gsub('[%%%s]', '')
        local n = tonumber(texto)
        self:ClearFocus()
        if n then alAceptar(n) end
    end)
    function c:Poner(v)
        self.valor = tostring(v)
        if not self.escribiendo then self:SetText(self.valor) end
    end
    return c
end
DF.CajaNumero = CajaNumero

local function Deslizador(nombre, padre, texto, minimo, maximo, campo)
    local s = CreateFrame('Slider', nombre, padre, 'OptionsSliderTemplate')
    s:SetWidth(140)
    s:SetMinMaxValues(minimo, maximo)
    s:SetValueStep(1)
    _G[nombre .. 'Low']:SetText(minimo)
    _G[nombre .. 'High']:SetText(maximo)
    s.texto = texto
    -- El título queda a la izquierda y el valor en una cajita que se puede escribir
    local titulo = _G[nombre .. 'Text']
    titulo:ClearAllPoints()
    titulo:SetPoint('BOTTOM', s, 'TOP', -26, 3)
    s.caja = CajaNumero(s, 48, function(n)
        s:SetValue(n)
        s:Mostrar(Redondear(s:GetValue()))
    end)
    s.caja:SetPoint('LEFT', titulo, 'RIGHT', 6, 0)
    s.Mostrar = function(self, v)
        titulo:SetText(self.texto .. ':')
        self.caja:Poner(v)
    end
    s:SetScript('OnValueChanged', function(self, v)
        v = Redondear(v)
        self:Mostrar(v)
        if padre.cargando or not padre.tipo then return end
        if type(campo) == 'function' then
            campo(v)
        else
            AjustesAuras(padre.tipo)[campo] = v
            ActualizarAuras()
        end
    end)
    s.campo = campo
    return s
end

-- Agrega arriba a la derecha del panel los botones Despegar y Restablecer
local function AgregarAcciones(p)
    p.restablecer = Boton(p, 'Restablecer', 110, function()
        local e = p.elemento
        if not e then return end
        RestablecerUno(e)
        Seleccionar(e) -- vuelve a cargar el panel con los valores de nuevo
    end)
    p.restablecer:SetPoint('TOPRIGHT', -14, -10)
    p.despegar = Boton(p, 'Despegar', 90, function()
        local e = p.elemento
        if not e then return end
        Despegar(e)
        Seleccionar(e)
    end)
    p.despegar:SetPoint('RIGHT', p.restablecer, 'LEFT', -4, 0)
    function p:RefrescarAcciones()
        if self.elemento and EstaPegado(self.elemento) then self.despegar:Show() else self.despegar:Hide() end
    end
end

local function CopiarAuras()
    local c = {}
    for tipo, pred in pairs(AURAS_PRED) do
        c[tipo] = {}
        for k in pairs(pred) do c[tipo][k] = S.db.auras[tipo][k] end
    end
    return c
end

local function PonerAuras(c)
    for tipo, valores in pairs(c) do
        for k, v in pairs(valores) do S.db.auras[tipo][k] = v end
    end
    ActualizarAuras()
end

local function CrearPantalla()
    fondo = CreateFrame('Frame', 'DFEditModeFondo', UIParent)
    fondo:SetAllPoints(UIParent)
    fondo:SetFrameStrata('BACKGROUND')
    fondo:EnableMouse(true) -- clic en un espacio vacío: quita la selección
    fondo:SetScript('OnMouseDown', function() Seleccionar(nil) end)
    local oscuro = fondo:CreateTexture(nil, 'BACKGROUND')
    oscuro:SetAllPoints()
    oscuro:SetTexture(0, 0, 0, 0.35)

    guias = CreateFrame('Frame', nil, UIParent)
    guias:SetAllPoints(UIParent)
    guias:SetFrameStrata('FULLSCREEN_DIALOG')
    guias:SetFrameLevel(50)
    guias.v = guias:CreateTexture(nil, 'OVERLAY')
    guias.v:SetTexture(0, 1, 1, 0.9)
    guias.h = guias:CreateTexture(nil, 'OVERLAY')
    guias.h:SetTexture(0, 1, 1, 0.9)

    controlador = CreateFrame('Frame', 'DFEditModeControlador', UIParent)
    controlador:SetScript('OnUpdate', AlActualizar)
    controlador:SetScript('OnKeyDown', function(_, tecla)
        if not seleccionado then return end
        local paso = IsShiftKeyDown() and 10 or 1
        if tecla == 'UP' then Mover(seleccionado, 0, paso)
        elseif tecla == 'DOWN' then Mover(seleccionado, 0, -paso)
        elseif tecla == 'LEFT' then Mover(seleccionado, -paso, 0)
        elseif tecla == 'RIGHT' then Mover(seleccionado, paso, 0)
        elseif tecla == 'ESCAPE' then Seleccionar(nil)
        end
    end)

    S.barra = CreateFrame('Frame', 'DFEditModeBarra', UIParent)
    S.barra:SetWidth(760)
    S.barra:SetHeight(96)
    S.barra:SetPoint('TOP', 0, -60)
    S.barra:SetFrameStrata('FULLSCREEN_DIALOG')
    S.barra:SetFrameLevel(100)
    S.barra:SetBackdrop(FONDO_DIALOGO)
    S.barra:EnableMouse(true)
    S.barra:SetMovable(true)
    S.barra:SetClampedToScreen(true)
    S.barra:RegisterForDrag('LeftButton')
    S.barra:SetScript('OnDragStart', S.barra.StartMoving)
    S.barra:SetScript('OnDragStop', S.barra.StopMovingOrSizing)

    local titulo = S.barra:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    titulo:SetPoint('TOPLEFT', 16, -14)
    titulo:SetText('Modo edición')

    info = S.barra:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    info:SetPoint('TOPRIGHT', -16, -16)

    -- Posición y tamaño del elemento elegido, para escribirlos con el teclado
    coordenadas = CreateFrame('Frame', 'DFEditModeCoordenadas', S.barra)
    coordenadas:SetAllPoints(S.barra)
    local function Etiqueta(texto, ancla, x)
        local t = coordenadas:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
        t:SetText(texto)
        t:SetPoint('RIGHT', ancla, 'LEFT', x, 0)
        return t
    end
    local function Centro()
        local l, b, w, h = RectRegion(seleccionado)
        return l + w / 2 - UIParent:GetWidth() / 2, b + h / 2 - UIParent:GetHeight() / 2
    end
    local signo = Etiqueta('%', info, -12)
    cajaTam = CajaNumero(coordenadas, 44, function(n)
        if seleccionado then CambiarEscala(seleccionado, n / 100) end
    end)
    cajaTam:SetPoint('RIGHT', signo, 'LEFT', -2, 0)
    local tTam = Etiqueta('Tamaño:', cajaTam, -8)
    cajaY = CajaNumero(coordenadas, 48, function(n)
        if not seleccionado or not RectRegion(seleccionado) then return end
        local _, y = Centro()
        Mover(seleccionado, 0, n - y)
    end)
    cajaY:SetPoint('RIGHT', tTam, 'LEFT', -12, 0)
    local tY = Etiqueta('Y:', cajaY, -8)
    cajaX = CajaNumero(coordenadas, 48, function(n)
        if not seleccionado or not RectRegion(seleccionado) then return end
        local x = Centro()
        Mover(seleccionado, n - x, 0)
    end)
    cajaX:SetPoint('RIGHT', tY, 'LEFT', -12, 0)
    Etiqueta('X:', cajaX, -8)
    coordenadas.x, coordenadas.y, coordenadas.tam = cajaX, cajaY, cajaTam
    coordenadas:Hide()

    local guardar = Boton(S.barra, 'Guardar', 90, function() Editor:Cerrar(true) end)
    guardar:SetPoint('TOPLEFT', 14, -38)
    local cancelar = Boton(S.barra, 'Cancelar', 90, function() Editor:Cerrar(false) end)
    cancelar:SetPoint('LEFT', guardar, 'RIGHT', 4, 0)
    local reset = Boton(S.barra, 'Restablecer todo', 120, function() StaticPopup_Show('DFUI_EDITMODE_RESET') end)
    reset:SetPoint('LEFT', cancelar, 'RIGHT', 4, 0)

    casillaIman = Casilla('DFEditModeIman', S.barra, 'Imán', function(v) S.db.iman = v end)
    casillaIman:SetPoint('LEFT', reset, 'RIGHT', 12, 0)
    casillaGrilla = Casilla('DFEditModeGrilla', S.barra, 'Grilla', function(v)
        S.db.verGrilla = v
        DibujarGrilla()
    end)
    casillaGrilla:SetPoint('LEFT', casillaIman, 'RIGHT', 50, 0)

    local menos = Boton(S.barra, '-', 24, function() CambiarGrilla(-1) end)
    menos:SetPoint('LEFT', casillaGrilla, 'RIGHT', 50, 0)
    textoGrilla = S.barra:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    textoGrilla:SetPoint('LEFT', menos, 'RIGHT', 6, 0)
    textoGrilla:SetText('Grilla:')
    cajaGrilla = CajaNumero(S.barra, 34, function(n)
        S.db.grilla = math.max(4, math.min(200, Redondear(n)))
        cajaGrilla:Poner(S.db.grilla)
        DibujarGrilla()
    end)
    cajaGrilla:SetPoint('LEFT', textoGrilla, 'RIGHT', 6, 0)
    S.barra.cajaGrilla = cajaGrilla
    local mas = Boton(S.barra, '+', 24, function() CambiarGrilla(1) end)
    mas:SetPoint('LEFT', cajaGrilla, 'RIGHT', 4, 0)
    casillaEncimar = Casilla('DFEditModeEncimar', S.barra, 'Barras sin encimar', function(v) S.db.sinEncimar = v end)
    casillaEncimar:SetPoint('LEFT', mas, 'RIGHT', 12, 0)

    local ayuda = S.barra:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    ayuda:SetPoint('BOTTOM', 0, 12)
    ayuda:SetText('Clic: seleccionar · Arrastra la cruz del centro para mover · Rueda o esquina: tamaño · Mayús: sin imán y deja encimar · Flechas: 1 px · Clic derecho: restablecer\nPegados (naranja) se mueven juntos solo mientras editas: al guardar todo queda libre (azul), menos los beneficios con el minimapa')

    I.CrearPanelAuras()
    I.CrearPanelBarras()
    I.CrearPanelMisiones()
    I.CrearPanelChat()
    I.CrearPanelEstado()
    I.CrearPanelUnidad()
    I.CrearPanelGeneral()
    I.CrearPanelGrupos()
end

local function MostrarPantalla(mostrar)
    for _, f in ipairs({ fondo, guias, S.barra, controlador }) do
        if mostrar then f:Show() else f:Hide() end
    end
    for _, e in ipairs(ELEMENTOS) do
        if e.mover and not mostrar then e.mover:Hide() end
    end
    if mostrar then
        Sincronizar()
        MostrarGuias()
    end
end

function Editor:Abrir()
    if S.activo then return end
    if not Iniciar() then return end
    if InCombatLockdown() then
        Aviso('no se puede editar la interfaz en combate.')
        return
    end
    if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then InterfaceOptionsFrame:Hide() end
    if GameMenuFrame and GameMenuFrame:IsShown() then HideUIPanel(GameMenuFrame) end

    -- Los marcos de arena solo se cargan al entrar a una; se cargan para poder ubicarlos
    if not IsAddOnLoaded('Blizzard_ArenaUI') then LoadAddOn('Blizzard_ArenaUI') end
    Enganchar()
    -- Se recuerda dónde estaba cada elemento antes de tocarlo, para poder volver
    for _, e in ipairs(ELEMENTOS) do
        if Marco(e) then CapturarOriginal(e) end
    end
    if not fondo then CrearPantalla() end
    for _, e in ipairs(ELEMENTOS) do
        if Marco(e) and not e.mover then CrearMover(e) end
    end
    copia = Copiar(S.db.marcos)
    copiaAuras = CopiarAuras()
    copiaBarras = Copiar(S.db.barras)
    copiaBlizzard = EstadoBarrasBlizzard()
    copiaGargolas = S.db.gargolas
    copiaMisiones = Copiar(S.db.misiones)
    copiaChats = Copiar(S.db.chats)
    copiaEstado = Copiar(S.db.estado)
    copiaTextos = DF.Textos and DF.Textos.Copiar()
    copiaGrupos = DF.Grupos and DF.Grupos.Copia()
    if DF.Grupos then DF.Grupos.Editando(true) end
    casillaEncimar:SetChecked(S.db.sinEncimar)
    S.activo = true
    casillaIman:SetChecked(S.db.iman)
    casillaGrilla:SetChecked(S.db.verGrilla)
    cajaGrilla:Poner(S.db.grilla)
    DibujarGrilla()
    MostrarPantalla(true)
    Seleccionar(nil)
end

-- Pegar un cuadro a otro sirve solo mientras se edita. Al guardar, todo queda libre
-- donde está (así, si uno cambia o se oculta, los demás no se mueven), menos los
-- beneficios con el minimapa y los perjuicios con los beneficios.
Editor.PEGADOS_OK = { buffs = 'minimap', debuffs = 'buffs' }
function Editor.Liberar()
    if not S.db or InCombatLockdown() then return end
    local nuevos = {}
    for _, e in ipairs(ELEMENTOS) do
        local conf = S.db.marcos[e.clave]
        local ok = Editor.PEGADOS_OK[e.clave]
        local pegado
        if conf then
            pegado = (conf.pegadoA and conf.pegadoA ~= ok) or (conf.pegado and e.padre ~= ok)
        else
            pegado = e.padre and e.padre ~= ok -- sin posición propia sigue solo a su padre
        end
        if pegado and Marco(e) and Disponible(e) and not Bloqueado(e) then
            local l, b, w, h = RectRegion(e)
            if l then
                local punto, x, y = Anclaje(l, b, w, h)
                nuevos[e.clave] = { punto = punto, x = x, y = y, escala = Redondear(EscalaActual(e), 2) }
            end
        end
    end
    if next(nuevos) then
        for clave, conf in pairs(nuevos) do S.db.marcos[clave] = conf end
        AplicarTodo()
    end
end

function Editor:Cerrar(guardar)
    if not S.activo then return end
    TerminarArrastre()
    Seleccionar(nil)
    if not guardar then
        S.db.marcos = copia
        PonerAuras(copiaAuras)
        S.db.barras = copiaBarras
        for _, e in ipairs(ELEMENTOS) do
            if e.botones and not S.db.barras[e.clave] then RestaurarBotones(e) end
        end
        PonerBarrasBlizzard(copiaBlizzard)
        S.db.gargolas = copiaGargolas
        S.db.misiones = copiaMisiones
        if not S.db.misiones.ancho then RestaurarMisiones() end
        FuenteMisiones()
        for _, e in ipairs(ELEMENTOS) do
            if e.chat and not copiaChats[e.clave] then RestaurarChat(e) end
        end
        S.db.chats = copiaChats
        for _, e in ipairs(ELEMENTOS) do
            if e.estado and not copiaEstado[e.clave] then RestaurarEstado(e) end
        end
        S.db.estado = copiaEstado
        if DF.Textos then DF.Textos.Restaurar(copiaTextos) end
        if DF.Grupos then DF.Grupos.Restaurar(copiaGrupos) end
        PonerGargolas()
        for _, e in ipairs(ELEMENTOS) do
            if not S.db.marcos[e.clave] then RestaurarOriginal(e) end
        end
        AplicarTodo()
    end
    if guardar then Editor.Liberar() end
    copia = nil
    S.activo = false
    if DF.Grupos then DF.Grupos.Editando(false) end
    MostrarPantalla(false)
    Aviso(guardar and 'posiciones guardadas.' or 'cambios descartados.')
end

function Editor:RestablecerTodo()
    S.db.marcos = Copiar(PREDETERMINADO.marcos)
    S.db.versionRegiones = nil -- los predeterminados van con la medida vieja: se convierten
    S.db.todoLibre = nil -- al rato, todo queda libre donde cayó
    S.db.barras = {}
    S.db.gargolas = nil
    S.db.misiones = Copiar(PREDETERMINADO.misiones)
    FuenteMisiones()
    for _, e in ipairs(ELEMENTOS) do
        if e.chat then RestaurarChat(e) end
        if e.estado then RestaurarEstado(e) end
        if EsUnidad(e) and DF.Textos then
            DF.Textos.Poner(e.clave, 'vida', DF.Textos.DEFECTO)
            DF.Textos.Poner(e.clave, 'poder', DF.Textos.DEFECTO)
        end
    end
    PonerGargolas()
    for _, e in ipairs(ELEMENTOS) do
        if e.botones then RestaurarBotones(e) end
    end
    PonerAuras(AURAS_PRED)
    if DF.Grupos then DF.Grupos.Restablecer() end
    -- Con las barras del juego, cada barra vuelve a su lugar sobre el fondo; posturas y
    -- mascota van encima de las barras (en los dos modos)
    local juego = RetailUI_Apagada and RetailUI_Apagada('Barras')
    if juego then
        for _, clave in ipairs(PREDETERMINADO.clavesBarras) do
            if clave ~= 'stance' and clave ~= 'pet' then S.db.marcos[clave] = nil end
        end
    end
    -- Solo vuelve a su lugar de fábrica lo que no tiene uno predeterminado; lo demás va
    -- directo a su sitio (antes todo saltaba a la fábrica y volvía un instante después)
    for _, e in ipairs(ELEMENTOS) do
        if not S.db.marcos[e.clave] then RestaurarOriginal(e) end
    end
    Editor.MigrarRegiones()
    if juego then Editor.VolverAlFondo() else AplicarTodo() end
    ActualizarTextos()
end

function Editor:Alternar()
    if S.activo then self:Cerrar(true) else self:Abrir() end
end

SLASH_DFUIEDITAR1 = '/editar'
SLASH_DFUIEDITAR2 = '/dfeditar'
SlashCmdList['DFUIEDITAR'] = function() Editor:Alternar() end

-- Botón «Modo edición» en el menú del juego (Esc), justo antes de «Desconectarse»
local botonMenu = CreateFrame('Button', 'GameMenuButtonDFEditar', GameMenuFrame, 'GameMenuButtonTemplate')
botonMenu:SetText('Modo edición')
botonMenu:SetScript('OnClick', function()
    PlaySound('igMainMenuOption')
    HideUIPanel(GameMenuFrame)
    Editor:Abrir()
end)
local function UbicarBotonMenu()
    local _, relativo = GameMenuButtonLogout:GetPoint(1)
    if relativo == botonMenu then return end
    botonMenu:ClearAllPoints()
    botonMenu:SetPoint('TOP', relativo, 'BOTTOM', 0, -1)
    GameMenuButtonLogout:ClearAllPoints()
    GameMenuButtonLogout:SetPoint('TOP', botonMenu, 'BOTTOM', 0, -1)
    if not botonMenu.agrandado then
        botonMenu.agrandado = true
        GameMenuFrame:SetHeight(GameMenuFrame:GetHeight() + botonMenu:GetHeight() + 1)
    end
end
-- Se ubica después del propio OnShow del botón de desconectarse, que lo vuelve a anclar
GameMenuButtonLogout:HookScript('OnShow', UbicarBotonMenu)

-- Para los otros archivos del modo edición
I.Cursor = Cursor
I.ActualizarTextos = ActualizarTextos
I.CambiarEscala = CambiarEscala
I.Boton = Boton
I.Casilla = Casilla
I.FONDO_DIALOGO = FONDO_DIALOGO
I.Deslizador = Deslizador
I.AgregarAcciones = AgregarAcciones
