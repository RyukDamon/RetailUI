-- Conjuntos de equipo dentro de la columna de equipo de Personaje (Personaje.lua):
--  * arriba, el botón del conjunto activo «DPS (14/18)»; al pulsarlo se despliegan los
--    conjuntos como fichas (clic: ponértelo; «+»: ver sus piezas), con Guardar, Eliminar
--    y Nuevo (nombre e icono, en la misma lista);
--  * en cada pieza de la lista de equipo, los conjuntos en los que está.
-- Usa el gestor de conjuntos del juego (GetEquipmentSetInfo, SaveEquipmentSet...).
-- Se puede quitar: Personaje sigue funcionando sin conjuntos.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Personaje = DF.Personaje
if not Personaje then return end

local Conjuntos = {}
DF.PersonajeConjuntos = Conjuntos

local Aviso = Personaje.Aviso
local MAX_CONJUNTOS = 10
local ALTO_FICHA, LADO_PIEZA = 46, 28
local POR_FILA, FILAS_ICONOS, LADO_ICONO = 7, 8, 34

local panel          -- lo que se despliega (fichas, botones y editor)
local cabecera       -- el botón del conjunto activo
Conjuntos.abiertos = {}

-----------------------------------
-- Datos

local function Cuantos() return GetNumEquipmentSets and GetNumEquipmentSets() or 0 end

-- Piezas de un conjunto: { hueco, idObjeto, puesta }
function Conjuntos.Piezas(nombre)
    local r = {}
    local ids = GetEquipmentSetItemIDs and GetEquipmentSetItemIDs(nombre)
    if not ids then return r end
    for hueco = 1, 19 do
        local id = ids[hueco]
        if id and id > 1 then -- 0 vacío, 1 ignorado
            local puesto = GetInventoryItemID and GetInventoryItemID('player', hueco)
            r[#r + 1] = { hueco, id, puesto == id }
        end
    end
    return r
end

local function Contar(piezas)
    local puestas = 0
    for _, p in ipairs(piezas) do if p[3] then puestas = puestas + 1 end end
    return puestas, #piezas
end

-- El conjunto que más se parece a lo que llevas puesto: nombre, icono, puestas, total
function Conjuntos.Activo()
    local mejor
    for i = 1, Cuantos() do
        local nombre, icono = GetEquipmentSetInfo(i)
        local puestas, total = Contar(Conjuntos.Piezas(nombre))
        if total > 0 and puestas > 0 then
            local parte = puestas / total
            if not mejor or parte > mejor[5] or (parte == mejor[5] and puestas > mejor[3]) then
                mejor = { nombre, icono, puestas, total, parte }
            end
        end
    end
    if mejor then return mejor[1], mejor[2], mejor[3], mejor[4] end
end

-- Conjuntos que llevan la pieza puesta en ese hueco (para la lista de equipo)
function Personaje.EtiquetaConjuntos(hueco)
    if not hueco or Cuantos() == 0 then return '' end
    local puesto = GetInventoryItemID and GetInventoryItemID('player', hueco)
    if not puesto then return '' end
    local nombres = {}
    for i = 1, Cuantos() do
        local nombre = GetEquipmentSetInfo(i)
        local ids = GetEquipmentSetItemIDs and GetEquipmentSetItemIDs(nombre)
        if ids and ids[hueco] == puesto then nombres[#nombres + 1] = nombre end
    end
    if #nombres == 0 then return '' end
    local texto = nombres[1] .. (nombres[2] and (', ' .. nombres[2]) or '')
    if #nombres > 2 then texto = texto .. ' +' .. (#nombres - 2) end
    return texto
end

function Conjuntos.Equipar(nombre)
    if not nombre then return end
    if Personaje.Combate() then Aviso('en combate no se puede cambiar de equipo.') return end
    if EquipmentManager_EquipSet then EquipmentManager_EquipSet(nombre)
    elseif UseEquipmentSet then UseEquipmentSet(nombre) end
end

-- Iconos para un conjunto: lo que llevas puesto (índice negativo) y los de macros
function Conjuntos.Iconos()
    local t = {}
    for hueco = 1, 19 do
        local tex = GetInventoryItemTexture and GetInventoryItemTexture('player', hueco)
        if tex then t[#t + 1] = { tex, -hueco } end
    end
    for i = 1, (GetNumMacroIcons and GetNumMacroIcons() or 0) do
        t[#t + 1] = { GetMacroIconInfo(i), i }
    end
    return t
end

-- Índice del icono que ya usa un conjunto (para guardarlo sin cambiarle el icono)
local function IndiceDeIcono(tex)
    for _, ic in ipairs(Conjuntos.Iconos()) do
        if ic[1] and type(tex) == 'string' and ic[1]:lower() == tex:lower() then return ic[2] end
    end
    return 1
end

local function Grabar(nombre, indice)
    if SaveEquipmentSet then SaveEquipmentSet(nombre, indice) end
    Conjuntos.elegido = nombre
    Conjuntos.Dibujar()
end
Conjuntos.Grabar = Grabar

StaticPopupDialogs['DF_PERSONAJE_BORRAR_CONJUNTO'] = {
    text = '¿Borrar el conjunto de equipo «%s»?',
    button1 = 'Borrar', button2 = 'Cancelar',
    OnAccept = function(self)
        if DeleteEquipmentSet then DeleteEquipmentSet(self.data) end
        Conjuntos.elegido = nil
        Conjuntos.Dibujar()
    end,
    timeout = 0, whileDead = 1, hideOnEscape = 1,
}
StaticPopupDialogs['DF_PERSONAJE_GUARDAR_CONJUNTO'] = {
    text = '¿Guardar en «%s» el equipo que llevas puesto?',
    button1 = 'Guardar', button2 = 'Cancelar',
    OnAccept = function(self) Grabar(self.data.nombre, self.data.indice) end,
    timeout = 0, whileDead = 1, hideOnEscape = 1,
}

local function Confirmar(clave, nombre, datos)
    local d = StaticPopup_Show and StaticPopup_Show(clave, nombre)
    if d then d.data = datos end
    return d
end

-- Guarda el equipo puesto en un conjunto (pregunta si ya existe)
function Conjuntos.Guardar(nombre, indice)
    if not nombre or nombre == '' then return end
    local existe = GetEquipmentSetInfoByName and GetEquipmentSetInfoByName(nombre)
    if existe then
        Confirmar('DF_PERSONAJE_GUARDAR_CONJUNTO', nombre, { nombre = nombre, indice = indice or IndiceDeIcono(existe) })
        return
    end
    if Cuantos() >= MAX_CONJUNTOS then
        Aviso('ya tienes ' .. MAX_CONJUNTOS .. ' conjuntos de equipo, el máximo.')
        return
    end
    Grabar(nombre, indice or 1)
    return true
end

-----------------------------------
-- Botón del conjunto activo

local function Boton(p, texto, ancho, fn)
    local b = CreateFrame('Button', nil, p, 'UIPanelButtonTemplate')
    b:SetWidth(ancho); b:SetHeight(22)
    b:SetText(texto)
    b:SetScript('OnClick', fn)
    return b
end

local function CrearCabecera(e)
    local b = CreateFrame('Button', nil, e)
    cabecera = b
    b:SetHeight(32)
    b:SetPoint('TOPLEFT', 6, -28)
    b:SetPoint('TOPRIGHT', -6, -28)
    b:SetFrameLevel(e:GetFrameLevel() + 2)
    b.fondo = b:CreateTexture(nil, 'BACKGROUND')
    b.fondo:SetAllPoints()
    b.fondo:SetTexture(0.25, 0.18, 0.05, 0.6)
    b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetWidth(28); b.icono:SetHeight(28)
    b.icono:SetPoint('LEFT', 2, 0)
    b.etiqueta = b:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    b.etiqueta:SetPoint('TOPLEFT', b.icono, 'TOPRIGHT', 6, -1)
    b.etiqueta:SetText('CONJUNTO ACTIVO:')
    b.nombre = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    b.nombre:SetPoint('BOTTOMLEFT', b.icono, 'BOTTOMRIGHT', 6, 1)
    b.flecha = b:CreateTexture(nil, 'ARTWORK')
    b.flecha:SetWidth(16); b.flecha:SetHeight(16)
    b.flecha:SetPoint('RIGHT', -6, 0)
    b.flecha:SetTexture('Interface\\ChatFrame\\ChatFrameExpandArrow')
    b:SetScript('OnClick', function() Conjuntos.Desplegar(not panel:IsShown()) end)
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText('Conjuntos de equipo', 1, 1, 1)
        GameTooltip:AddLine('Clic: ver tus conjuntos, ponerte uno, guardarlo o crear otro.', nil, nil, nil, true)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
end

function Conjuntos.DibujarCabecera()
    if not cabecera then return end
    local nombre, icono, puestas, total = Conjuntos.Activo()
    if nombre then
        cabecera.icono:SetTexture(icono)
        cabecera.nombre:SetText(nombre .. ' (' .. puestas .. '/' .. total .. ')')
    else
        cabecera.icono:SetTexture('Interface\\Icons\\INV_Misc_QuestionMark')
        cabecera.nombre:SetText(Cuantos() == 0 and 'Ninguno (crea uno)' or 'Ninguno puesto')
    end
end

-----------------------------------
-- Fichas de los conjuntos

local fichas = {}

local function CrearPieza(f, i)
    local p = CreateFrame('Button', nil, f)
    p:SetWidth(LADO_PIEZA); p:SetHeight(LADO_PIEZA)
    p.marco = p:CreateTexture(nil, 'BACKGROUND')
    p.marco:SetAllPoints()
    p.tex = p:CreateTexture(nil, 'ARTWORK')
    p.tex:SetPoint('TOPLEFT', 2, -2); p.tex:SetPoint('BOTTOMRIGHT', -2, 2)
    p:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
    p:SetScript('OnEnter', function(self)
        if not self.id then return end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetHyperlink('item:' .. self.id)
        if self.puesta then GameTooltip:AddLine('Lo llevas puesto', 0.2, 1, 0.2)
        else GameTooltip:AddLine('No lo llevas puesto', 1, 0.5, 0.2) end
        GameTooltip:Show()
    end)
    p:SetScript('OnLeave', function() GameTooltip:Hide() end)
    f.piezas[i] = p
    return p
end

local function CrearFicha(k)
    local f = CreateFrame('Button', nil, panel)
    f:SetHeight(ALTO_FICHA)
    f:RegisterForClicks('LeftButtonUp')
    f.fondo = f:CreateTexture(nil, 'BACKGROUND')
    f.fondo:SetAllPoints()
    f.elegida = f:CreateTexture(nil, 'BORDER')
    f.elegida:SetAllPoints()
    f.elegida:SetTexture(1, 0.82, 0, 0.16)
    f.raya = f:CreateTexture(nil, 'ARTWORK')
    f.raya:SetHeight(1)
    f.raya:SetPoint('BOTTOMLEFT'); f.raya:SetPoint('BOTTOMRIGHT')
    f.raya:SetTexture(1, 0.82, 0, 0.25)
    f.brillo = f:CreateTexture(nil, 'HIGHLIGHT')
    f.brillo:SetPoint('TOPLEFT'); f.brillo:SetPoint('RIGHT')
    f.brillo:SetHeight(ALTO_FICHA)
    f.brillo:SetTexture(1, 0.82, 0, 0.1)
    f.icono = f:CreateTexture(nil, 'ARTWORK')
    f.icono:SetWidth(38); f.icono:SetHeight(38)
    f.icono:SetPoint('TOPLEFT', 4, -4)
    f.nombre = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    f.nombre:SetPoint('TOPLEFT', f.icono, 'TOPRIGHT', 8, -2)
    f.nombre:SetJustifyH('LEFT')
    f.detalle = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    f.detalle:SetPoint('TOPLEFT', f.nombre, 'BOTTOMLEFT', 0, -3)
    f.detalle:SetJustifyH('LEFT')
    f.puesto = f:CreateTexture(nil, 'OVERLAY')
    f.puesto:SetWidth(22); f.puesto:SetHeight(22)
    f.puesto:SetPoint('TOPRIGHT', -30, -12)
    f.puesto:SetTexture('Interface\\Buttons\\UI-CheckBox-Check')
    f.flecha = CreateFrame('Button', nil, f)
    f.flecha:SetWidth(20); f.flecha:SetHeight(20)
    f.flecha:SetPoint('TOPRIGHT', -6, -13)
    f.flecha:SetScript('OnClick', function(self)
        local n = self:GetParent().conjunto
        Conjuntos.abiertos[n] = not Conjuntos.abiertos[n] or nil
        Conjuntos.Dibujar()
    end)
    f.piezas = {}
    -- Clic: ponerse el conjunto (y queda elegido para Guardar o Eliminar)
    f:SetScript('OnClick', function(self)
        Conjuntos.elegido = self.conjunto
        Conjuntos.Equipar(self.conjunto)
        Conjuntos.Dibujar()
    end)
    f:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        if GameTooltip.SetEquipmentSet then GameTooltip:SetEquipmentSet(self.conjunto)
        else GameTooltip:SetText(self.conjunto or '', 1, 1, 1) end
        GameTooltip:AddLine('Clic: ponértelo. «+»: ver sus piezas', 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    f:SetScript('OnLeave', function() GameTooltip:Hide() end)
    fichas[k] = f
    return f
end

function Conjuntos.DibujarFichas()
    local total = Cuantos()
    local desde = FauxScrollFrame_GetOffset(panel.desplazar) or 0
    local ancho = panel.anchoUtil
    local porFila = math.max(1, math.floor((ancho - 12) / (LADO_PIEZA + 2)))
    local y, k = -6, 0
    for i = desde + 1, total do
        local nombre, icono = GetEquipmentSetInfo(i)
        local piezas = Conjuntos.Piezas(nombre)
        local abierta = Conjuntos.abiertos[nombre]
        local filasPiezas = abierta and math.max(1, math.ceil(#piezas / porFila)) or 0
        local alto = ALTO_FICHA + (abierta and filasPiezas * (LADO_PIEZA + 2) + 6 or 0)
        if k > 0 and -y + alto > panel.altoUtil then break end
        k = k + 1
        local f = fichas[k] or CrearFicha(k)
        f.conjunto = nombre
        f:ClearAllPoints()
        f:SetPoint('TOPLEFT', 6, y)
        f:SetWidth(ancho)
        f:SetHeight(alto)
        f.icono:SetTexture(icono)
        f.nombre:SetText(nombre)
        local puestas = Contar(piezas)
        local completo = #piezas > 0 and puestas == #piezas
        f.detalle:SetText(#piezas .. ' objetos · puestos: ' .. puestas .. (completo and '' or (' · faltan: ' .. (#piezas - puestas))))
        if completo then f.puesto:Show() else f.puesto:Hide() end
        f.fondo:SetTexture(0, 0, 0, completo and 0.65 or 0.45)
        if nombre == Conjuntos.elegido then f.elegida:Show() else f.elegida:Hide() end
        f.flecha:SetNormalTexture(abierta and 'Interface\\Buttons\\UI-MinusButton-Up' or 'Interface\\Buttons\\UI-PlusButton-Up')
        for j, p in ipairs(abierta and piezas or {}) do
            local b = f.piezas[j] or CrearPieza(f, j)
            local fila, col = math.floor((j - 1) / porFila), (j - 1) % porFila
            b:ClearAllPoints()
            b:SetPoint('TOPLEFT', 6 + col * (LADO_PIEZA + 2), -(ALTO_FICHA + fila * (LADO_PIEZA + 2)))
            b.id, b.puesta = p[2], p[3]
            b.tex:SetTexture(GetItemIcon and GetItemIcon(p[2]) or nil)
            if p[3] then b.marco:SetTexture(0.2, 0.8, 0.2, 0.8) else b.marco:SetTexture(0.4, 0.4, 0.4, 0.8) end
            b:Show()
        end
        for j = (abierta and #piezas or 0) + 1, #f.piezas do f.piezas[j]:Hide() end
        f:Show()
        y = y - alto - 4
    end
    for j = k + 1, #fichas do fichas[j]:Hide() end
    FauxScrollFrame_Update(panel.desplazar, total, math.max(1, k), ALTO_FICHA)
    if total == 0 then panel.vacio:Show() else panel.vacio:Hide() end
end

-----------------------------------
-- Panel que se despliega: fichas, botones y el editor de uno nuevo

local function CrearEditor()
    local e = CreateFrame('Frame', nil, panel)
    panel.editor = e
    e:SetPoint('TOPLEFT', 2, -2)
    e:SetPoint('BOTTOMRIGHT', -2, 2)
    e:SetFrameLevel(panel:GetFrameLevel() + 10)
    e:EnableMouse(true)
    e.fondo = e:CreateTexture(nil, 'BACKGROUND')
    e.fondo:SetAllPoints()
    e.fondo:SetTexture(0.03, 0.03, 0.035, 0.98)
    e.etiqueta = e:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    e.etiqueta:SetPoint('TOPLEFT', 10, -10)
    e.etiqueta:SetPoint('RIGHT', -10, 0)
    e.etiqueta:SetJustifyH('LEFT')
    e.etiqueta:SetText('Nombre del conjunto (se guarda el equipo que llevas puesto)')
    e.nombre = CreateFrame('EditBox', 'DFPersonajeNombreConjunto', e, 'InputBoxTemplate')
    e.nombre:SetWidth(220); e.nombre:SetHeight(20)
    e.nombre:SetPoint('TOPLEFT', 16, -44)
    e.nombre:SetAutoFocus(false)
    e.nombre:SetMaxLetters(16)
    e.nombre:SetScript('OnEscapePressed', function() Conjuntos.Editor(false) end)
    e.nombre:SetScript('OnEnterPressed', function() Conjuntos.AceptarEditor() end)
    e.iconoTexto = e:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    e.iconoTexto:SetPoint('TOPLEFT', 10, -74)
    e.iconoTexto:SetText('Icono')
    e.iconos = {}
    for i = 1, POR_FILA * FILAS_ICONOS do
        local b = CreateFrame('CheckButton', nil, e)
        b:SetWidth(LADO_ICONO); b:SetHeight(LADO_ICONO)
        local f, c = math.floor((i - 1) / POR_FILA), (i - 1) % POR_FILA
        b:SetPoint('TOPLEFT', 12 + c * (LADO_ICONO + 6), -94 - f * (LADO_ICONO + 6))
        b.tex = b:CreateTexture(nil, 'ARTWORK')
        b.tex:SetAllPoints()
        b:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
        b:SetCheckedTexture('Interface\\Buttons\\CheckButtonHilight', 'ADD')
        b:SetScript('OnClick', function(self)
            e.elegido = self.indice
            Conjuntos.DibujarIconos()
        end)
        e.iconos[i] = b
    end
    e.desplazar = CreateFrame('ScrollFrame', 'DFPersonajeIconos', e, 'FauxScrollFrameTemplate')
    e.desplazar:SetPoint('TOPLEFT', e.iconos[1], 'TOPLEFT', 0, 0)
    e.desplazar:SetPoint('BOTTOMRIGHT', e.iconos[#e.iconos], 'BOTTOMRIGHT', 0, 0)
    e.desplazar:SetScript('OnVerticalScroll', function(self, d)
        FauxScrollFrame_OnVerticalScroll(self, d, LADO_ICONO + 6, Conjuntos.DibujarIconos)
    end)
    -- Los iconos por encima del marco que desplaza, para que reciban los clics
    for _, b in ipairs(e.iconos) do b:SetFrameLevel(e.desplazar:GetFrameLevel() + 2) end
    e.aceptar = Boton(e, 'Aceptar', 90, function() Conjuntos.AceptarEditor() end)
    e.cancelar = Boton(e, 'Cancelar', 90, function() Conjuntos.Editor(false) end)
    e.cancelar:SetPoint('BOTTOMRIGHT', -6, 6)
    e.aceptar:SetPoint('RIGHT', e.cancelar, 'LEFT', -4, 0)
    e:Hide()
end

local function CrearPanel(e)
    panel = CreateFrame('Frame', nil, e)
    Conjuntos.panel = panel
    panel:SetPoint('TOPLEFT', cabecera, 'BOTTOMLEFT', 0, -2)
    panel:SetPoint('BOTTOMRIGHT', e, 'BOTTOMRIGHT', -4, 4)
    -- Por encima de la lista de equipo (y de los huecos del juego que van en ella)
    panel:SetFrameLevel(e:GetFrameLevel() + 20)
    panel:EnableMouse(true)
    panel.fondo = panel:CreateTexture(nil, 'BACKGROUND')
    panel.fondo:SetAllPoints()
    panel.fondo:SetTexture(0.02, 0.02, 0.025, 0.97)
    panel.desplazar = CreateFrame('ScrollFrame', 'DFPersonajeConjuntosDesplazar', panel, 'FauxScrollFrameTemplate')
    panel.desplazar:SetPoint('TOPLEFT', 6, -6)
    panel.desplazar:SetPoint('BOTTOMRIGHT', -26, 36)
    panel.desplazar:SetScript('OnVerticalScroll', function(self, d)
        FauxScrollFrame_OnVerticalScroll(self, d, ALTO_FICHA, Conjuntos.Dibujar)
    end)
    local _, alto = Personaje.Medida()
    panel.altoUtil = alto - Personaje.ARRIBA - 12 - 62 - 6 - 40
    panel.anchoUtil = 340 - 8 - 6 - 30
    panel.vacio = panel:CreateFontString(nil, 'OVERLAY', 'GameFontDisable')
    panel.vacio:SetPoint('TOPLEFT', 12, -14)
    panel.vacio:SetPoint('RIGHT', -12, 0)
    panel.vacio:SetJustifyH('LEFT')
    panel.vacio:SetText('No tienes conjuntos de equipo. Con «Nuevo» guardas el equipo que llevas puesto.')
    local b = {}
    panel.botones = b
    b.guardar = Boton(panel, 'Guardar', 90, function()
        if Conjuntos.elegido then Conjuntos.Guardar(Conjuntos.elegido) end
    end)
    b.eliminar = Boton(panel, 'Eliminar', 90, function()
        if Conjuntos.elegido then Confirmar('DF_PERSONAJE_BORRAR_CONJUNTO', Conjuntos.elegido, Conjuntos.elegido) end
    end)
    b.nuevo = Boton(panel, 'Nuevo', 90, function() Conjuntos.Editor(true) end)
    b.guardar:SetPoint('BOTTOMLEFT', 6, 8)
    b.eliminar:SetPoint('LEFT', b.guardar, 'RIGHT', 4, 0)
    b.nuevo:SetPoint('BOTTOMRIGHT', -6, 8)
    CrearEditor()
    panel:Hide()
end

function Conjuntos.Desplegar(si)
    if not panel then return end
    if si then
        Conjuntos.elegido = Conjuntos.elegido or Conjuntos.Activo()
        panel:Show()
        Conjuntos.Dibujar()
    else
        Conjuntos.Editor(false)
        panel:Hide()
    end
end

function Conjuntos.Dibujar()
    Conjuntos.DibujarCabecera()
    if Personaje.DibujarEquipo then Personaje.DibujarEquipo() end
    if not panel or not panel:IsShown() then return end
    if Conjuntos.elegido and not (GetEquipmentSetInfoByName and GetEquipmentSetInfoByName(Conjuntos.elegido)) then
        Conjuntos.elegido = nil
    end
    for clave, b in pairs(panel.botones) do
        if clave == 'nuevo' or Conjuntos.elegido then b:Enable() else b:Disable() end
    end
    Conjuntos.DibujarFichas()
end

function Conjuntos.DibujarIconos()
    local e = panel.editor
    local lista = e.lista or {}
    FauxScrollFrame_Update(e.desplazar, math.ceil(#lista / POR_FILA), FILAS_ICONOS, LADO_ICONO + 6)
    local desde = (FauxScrollFrame_GetOffset(e.desplazar) or 0) * POR_FILA
    for i, b in ipairs(e.iconos) do
        local ic = lista[desde + i]
        if ic then
            b.indice = ic[2]
            b.tex:SetTexture(ic[1])
            b:SetChecked(ic[2] == e.elegido)
            b:Show()
        else
            b.indice = nil
            b:Hide()
        end
    end
end

function Conjuntos.Editor(abrir)
    local e = panel and panel.editor
    if not e then return end
    if not abrir then
        e.nombre:ClearFocus()
        e:Hide()
        return
    end
    e.lista = Conjuntos.Iconos()
    e.elegido = e.lista[1] and e.lista[1][2] or 1
    e.nombre:SetText('')
    e:Show()
    e.nombre:SetFocus()
    Conjuntos.DibujarIconos()
end

function Conjuntos.AceptarEditor()
    local e = panel.editor
    local nombre = (e.nombre:GetText() or ''):gsub('^%s+', ''):gsub('%s+$', '')
    if nombre == '' then Aviso('escribe un nombre para el conjunto.') return end
    Conjuntos.Guardar(nombre, e.elegido)
    Conjuntos.Editor(false)
end

-----------------------------------
-- Enganche con Personaje

Personaje.Enganchar({
    AlCrear = function(v)
        v.equipo.titulo:SetText('EQUIPO Y CONJUNTOS')
        CrearCabecera(v.equipo)
        CrearPanel(v.equipo)
    end,
    AlMostrar = function() Conjuntos.Dibujar() end,
    AlOcultar = function() Conjuntos.Desplegar(false) end,
    AlActualizar = function(_, evento)
        if evento == 'EQUIPMENT_SETS_CHANGED' or evento == 'PLAYER_EQUIPMENT_CHANGED' or evento == 'UNIT_INVENTORY_CHANGED' then
            Conjuntos.Dibujar()
        end
    end,
})
