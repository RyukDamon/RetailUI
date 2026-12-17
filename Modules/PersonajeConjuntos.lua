-- Conjuntos de equipo en la columna de equipo de Personaje (Personaje.lua):
--  * arriba, «Conjunto activo: TANK (19/19)»: al pulsarlo se despliega la lista de tus
--    conjuntos, cada uno con «completo» o cuántas piezas le faltan (con el ratón, sus
--    piezas); clic en uno y te lo pones;
--  * al lado, tres botones: nuevo (guarda lo que llevas puesto con un nombre), guardar
--    (pone lo que llevas puesto en el conjunto activo) y borrar;
-- Así funciona el gestor del juego: un conjunto guarda lo que llevas puesto. Para
-- cambiarle piezas, te pones las nuevas y pulsas guardar.
-- En la vista 2 de Personaje van arriba de la columna de estadísticas; también en la 3.
-- Se puede quitar: Personaje sigue funcionando sin conjuntos.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Personaje = DF.Personaje
if not Personaje then return end

local Conjuntos = {}
DF.PersonajeConjuntos = Conjuntos

local Aviso = Personaje.Aviso
local MAX_CONJUNTOS = 10
local CHECK = '|TInterface\\Buttons\\UI-CheckBox-Check:16:16:0:0|t'

local selector, menu, botones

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

function Conjuntos.Equipar(nombre)
    if not nombre then return end
    if Personaje.Combate() then Aviso('en combate no se puede cambiar de equipo.') return end
    if EquipmentManager_EquipSet then EquipmentManager_EquipSet(nombre)
    elseif UseEquipmentSet then UseEquipmentSet(nombre) end
end

-- Índice del icono para un conjunto nuevo: el arma, o el pecho, o el primero de macros
local function IconoNuevo()
    for _, hueco in ipairs({ 16, 5, 1 }) do
        if GetInventoryItemTexture and GetInventoryItemTexture('player', hueco) then return -hueco end
    end
    return 1
end

-- Índice del icono que ya usa un conjunto (para guardarlo sin cambiarle el icono)
local function IndiceDeIcono(tex)
    if type(tex) ~= 'string' then return IconoNuevo() end
    for hueco = 1, 19 do
        local t = GetInventoryItemTexture and GetInventoryItemTexture('player', hueco)
        if t and t:lower() == tex:lower() then return -hueco end
    end
    for i = 1, (GetNumMacroIcons and GetNumMacroIcons() or 0) do
        local t = GetMacroIconInfo(i)
        if t and t:lower() == tex:lower() then return i end
    end
    return IconoNuevo()
end

local function Grabar(nombre, indice)
    if SaveEquipmentSet then SaveEquipmentSet(nombre, indice) end
    Conjuntos.Dibujar()
end
Conjuntos.Grabar = Grabar

-- Guarda lo que llevas puesto en un conjunto (pregunta si ya existe)
function Conjuntos.Guardar(nombre)
    if not nombre or nombre == '' then return end
    local existe = GetEquipmentSetInfoByName and GetEquipmentSetInfoByName(nombre)
    if existe then
        local d = StaticPopup_Show and StaticPopup_Show('DF_PERSONAJE_GUARDAR_CONJUNTO', nombre)
        if d then d.data = { nombre = nombre, indice = IndiceDeIcono(existe) } end
        return
    end
    if Cuantos() >= MAX_CONJUNTOS then
        Aviso('ya tienes ' .. MAX_CONJUNTOS .. ' conjuntos de equipo, el máximo.')
        return
    end
    Grabar(nombre, IconoNuevo())
    return true
end

local function TextoCaja(self)
    local caja = self.editBox or (self.GetName and _G[self:GetName() .. 'EditBox'])
    return caja and caja:GetText() or ''
end

StaticPopupDialogs['DF_PERSONAJE_NUEVO_CONJUNTO'] = {
    text = 'Nombre del conjunto nuevo.\nSe guarda el equipo que llevas puesto.',
    button1 = 'Guardar', button2 = 'Cancelar',
    hasEditBox = 1, maxLetters = 16,
    OnAccept = function(self)
        local nombre = TextoCaja(self):gsub('^%s+', ''):gsub('%s+$', '')
        if nombre == '' then Aviso('escribe un nombre para el conjunto.') return end
        Conjuntos.Guardar(nombre)
    end,
    EditBoxOnEnterPressed = function(self)
        local d = self:GetParent()
        StaticPopupDialogs['DF_PERSONAJE_NUEVO_CONJUNTO'].OnAccept(d)
        d:Hide()
    end,
    EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
    timeout = 0, whileDead = 1, hideOnEscape = 1,
}
StaticPopupDialogs['DF_PERSONAJE_GUARDAR_CONJUNTO'] = {
    text = '¿Guardar en «%s» el equipo que llevas puesto?',
    button1 = 'Guardar', button2 = 'Cancelar',
    OnAccept = function(self) Grabar(self.data.nombre, self.data.indice) end,
    timeout = 0, whileDead = 1, hideOnEscape = 1,
}
StaticPopupDialogs['DF_PERSONAJE_BORRAR_CONJUNTO'] = {
    text = '¿Borrar el conjunto de equipo «%s»?',
    button1 = 'Borrar', button2 = 'Cancelar',
    OnAccept = function(self)
        if DeleteEquipmentSet then DeleteEquipmentSet(self.data) end
        Conjuntos.Dibujar()
    end,
    timeout = 0, whileDead = 1, hideOnEscape = 1,
}

-----------------------------------
-- La lista desplegable

-- Un renglón por conjunto: icono, nombre y «completo» o cuántas faltan
function Conjuntos.Items()
    local items = {}
    local activo = Conjuntos.Activo()
    for i = 1, Cuantos() do
        local nombre, icono = GetEquipmentSetInfo(i)
        local puestas, total = Contar(Conjuntos.Piezas(nombre))
        local completo = total > 0 and puestas == total
        items[#items + 1] = {
            texto = nombre, icono = icono, marcado = nombre == activo,
            derecha = completo and (CHECK .. '|cff33ff33completo|r') or ('|cffff8020faltan ' .. (total - puestas) .. '|r'),
            alClic = function() Conjuntos.Equipar(nombre) end,
            ayuda = function()
                if GameTooltip.SetEquipmentSet then GameTooltip:SetEquipmentSet(nombre)
                else GameTooltip:SetText(nombre, 1, 1, 1) end
                GameTooltip:AddLine('Clic: ponértelo', 0.6, 0.6, 0.6)
            end,
        }
    end
    if #items == 0 then
        items[1] = { texto = enFila and 'Pulsa «+» para crear uno' or 'No tienes conjuntos: pulsa «+» para crear uno', alClic = function() end }
    end
    return items
end

-----------------------------------
-- Selector y botones

local function BotonIcono(p, textura, ayuda, fn)
    local b = CreateFrame('Button', nil, p)
    b:SetWidth(24); b:SetHeight(24)
    b:SetNormalTexture(textura)
    b:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
    b:SetScript('OnClick', fn)
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(ayuda(), 1, 1, 1, nil, true)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    return b
end

-- Pone el selector y sus botones arriba de esa columna (equipo o estadísticas). estrecha: en la
-- ventana contraída van en una sola fila, debajo del personaje
local enFila = false
local function Colocar(p, estrecha)
    selector:SetParent(p)
    selector:ClearAllPoints()
    enFila = estrecha and true or false
    local lado, entre = estrecha and 20 or 24, estrecha and -1 or -4
    if estrecha then
        selector:SetPoint('LEFT', p, 'LEFT', 0, 0)
        selector:SetPoint('RIGHT', p, 'RIGHT', -64, 0)
    else
        selector:SetPoint('TOPLEFT', p, 'TOPLEFT', 6, -28)
        selector:SetPoint('TOPRIGHT', p, 'TOPRIGHT', -90, -28)
    end
    -- El nombre, cortado a lo que cabe
    selector.nombre:SetFontObject(estrecha and GameFontHighlightSmall or GameFontHighlight)
    selector.nombre:SetJustifyH('LEFT')
    selector.nombre:SetWidth(estrecha and DF.PersonajeContraida.AnchoCentro() - 64 - 34 or 0)
    selector.nombre:SetHeight(estrecha and 12 or 0)
    selector:SetFrameLevel(p:GetFrameLevel() + 2)
    for _, x in pairs(botones) do x:SetWidth(lado); x:SetHeight(lado); x:SetParent(p); x:SetFrameLevel(p:GetFrameLevel() + 2) end
    botones.borrar:ClearAllPoints()
    if estrecha then
        botones.borrar:SetPoint('RIGHT', p, 'RIGHT', 0, 0)
    else
        botones.borrar:SetPoint('TOPRIGHT', p, 'TOPRIGHT', -6, -30)
    end
    botones.guardar:ClearAllPoints(); botones.guardar:SetPoint('RIGHT', botones.borrar, 'LEFT', entre, 0)
    botones.nuevo:ClearAllPoints(); botones.nuevo:SetPoint('RIGHT', botones.guardar, 'LEFT', entre, 0)
    if menu then menu:Hide() end
end

local function Crear(e)
    local b = CreateFrame('Button', nil, e)
    selector = b
    b:SetHeight(28)
    b:SetPoint('TOPLEFT', 6, -28)
    b:SetPoint('TOPRIGHT', -90, -28)
    b:SetFrameLevel(e:GetFrameLevel() + 2)
    b.fondo = b:CreateTexture(nil, 'BACKGROUND')
    b.fondo:SetAllPoints()
    b.fondo:SetTexture(0.25, 0.18, 0.05, 0.6)
    b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetWidth(24); b.icono:SetHeight(24)
    b.icono:SetPoint('LEFT', 2, 0)
    b.etiqueta = b:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    b.etiqueta:SetPoint('TOPLEFT', b.icono, 'TOPRIGHT', 6, 1)
    b.etiqueta:SetText('CONJUNTO ACTIVO:')
    b.nombre = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    b.nombre:SetPoint('BOTTOMLEFT', b.icono, 'BOTTOMRIGHT', 6, -1)
    menu = Personaje.CrearMenu(e, 320, 10)
    Conjuntos.menu = menu
    b:SetScript('OnClick', function(self)
        menu:Alternar(self, Conjuntos.Items())
        if menu:IsShown() then
            -- Del ancho de toda la sección: el selector y sus botones
            local ancho = enFila and DF.PersonajeContraida.AnchoCentro()
                or (tonumber((self:GetParent():GetWidth())) or 332) - 12
            menu:SetWidth(math.max(200, ancho))
            menu:ClearAllPoints()
            if enFila then menu:SetPoint('BOTTOMLEFT', self, 'TOPLEFT', 0, 2)
            else menu:SetPoint('TOPLEFT', self, 'BOTTOMLEFT', 0, -2) end
        end
    end)
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText('Conjuntos de equipo', 1, 1, 1)
        GameTooltip:AddLine('Clic: ver tus conjuntos y ponerte uno.', nil, nil, nil, true)
        GameTooltip:AddLine('Un conjunto guarda lo que llevas puesto: para cambiarle piezas, póntelas y pulsa el botón de guardar.', 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)

    botones = {}
    Conjuntos.botones = botones
    botones.nuevo = BotonIcono(e, 'Interface\\Buttons\\UI-PlusButton-Up',
        function() return 'Nuevo conjunto con lo que llevas puesto' end,
        function()
            menu:Hide()
            if Cuantos() >= MAX_CONJUNTOS then Aviso('ya tienes ' .. MAX_CONJUNTOS .. ' conjuntos de equipo, el máximo.') return end
            if StaticPopup_Show then StaticPopup_Show('DF_PERSONAJE_NUEVO_CONJUNTO') end
        end)
    botones.guardar = BotonIcono(e, 'Interface\\Buttons\\UI-GuildButton-PublicNote-Up',
        function()
            local activo = Conjuntos.Activo()
            return activo and ('Guardar en «' .. activo .. '» lo que llevas puesto') or 'Ponte un conjunto para poder guardarlo'
        end,
        function()
            menu:Hide()
            local activo = Conjuntos.Activo()
            if activo then Conjuntos.Guardar(activo) end
        end)
    botones.borrar = BotonIcono(e, 'Interface\\Buttons\\UI-GroupLoot-Pass-Up',
        function()
            local activo = Conjuntos.Activo()
            return activo and ('Borrar el conjunto «' .. activo .. '»') or 'Ponte un conjunto para poder borrarlo'
        end,
        function()
            menu:Hide()
            local activo = Conjuntos.Activo()
            if not activo then return end
            local d = StaticPopup_Show and StaticPopup_Show('DF_PERSONAJE_BORRAR_CONJUNTO', activo)
            if d then d.data = activo end
        end)
    botones.borrar:SetPoint('TOPRIGHT', e, 'TOPRIGHT', -6, -30)
    botones.guardar:SetPoint('RIGHT', botones.borrar, 'LEFT', -4, 0)
    botones.nuevo:SetPoint('RIGHT', botones.guardar, 'LEFT', -4, 0)
    for _, x in pairs(botones) do x:SetFrameLevel(e:GetFrameLevel() + 2) end
end

local function DibujarSelector()
    if selector then
        local nombre, icono, puestas, total = Conjuntos.Activo()
        if nombre then
            selector.icono:SetTexture(icono)
            selector.etiqueta:SetText(enFila and ('Conjunto ' .. puestas .. '/' .. total) or 'CONJUNTO ACTIVO:')
            selector.nombre:SetText(enFila and nombre or nombre .. ' (' .. puestas .. '/' .. total .. ')')
        else
            selector.etiqueta:SetText(enFila and 'Conjunto' or 'CONJUNTO ACTIVO:')
            selector.icono:SetTexture('Interface\\Icons\\INV_Misc_QuestionMark')
            selector.nombre:SetText(Cuantos() == 0 and (enFila and 'Crear: «+»' or 'Ninguno (pulsa «+»)') or 'Ninguno puesto')
        end
        local hay = nombre ~= nil
        for clave, x in pairs(botones) do
            if clave == 'nuevo' or hay then x:Enable() else x:Disable() end
        end
        if menu:IsShown() then menu.items = Conjuntos.Items(); menu:Dibujar() end
    end
end

function Conjuntos.Dibujar()
    DibujarSelector()
    if Personaje.DibujarEquipo then Personaje.DibujarEquipo() end
end

-----------------------------------
-- Enganche con Personaje

Personaje.Enganchar({
    AlCrear = function(v)
        v.equipo.titulo:SetText('EQUIPO Y CONJUNTOS')
        Crear(v.equipo)
    end,
    AlVista = function(v, vista)
        if not selector then return end
        -- Vistas 2 y 3: encima de las estadísticas
        Colocar(vista == 4 and v.pie or vista >= 2 and v.estad or v.equipo, vista == 4)
        DibujarSelector()
        Personaje.ConjuntosEnEstadisticas(vista >= 2 or nil)
    end,
    AlMostrar = function() Conjuntos.Dibujar() end,
    AlOcultar = function() if menu then menu:Hide() end end,
    AlActualizar = function(_, evento)
        if evento == 'EQUIPMENT_SETS_CHANGED' or evento == 'PLAYER_EQUIPMENT_CHANGED' or evento == 'UNIT_INVENTORY_CHANGED' then
            Conjuntos.Dibujar()
        end
    end,
})
