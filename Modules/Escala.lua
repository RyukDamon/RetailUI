-- Escala automática de la interfaz: el addon calcula el tamaño según la
-- resolución de la pantalla, sin depender de la opción "Escala de la interfaz"
-- del juego. A 1920x1080 da 0,74 (800 / 1080), que es como se ve bien.
local DF = LibStub('AceAddon-3.0'):GetAddon('DragonflightUI')

local Escala = {}
DF.Escala = Escala

local PREDETERMINADO = { auto = true, ajuste = 100 }
local REFERENCIA = 800 -- alto "virtual" de la interfaz
local db
local pendiente = false

-- Alto real de la pantalla (o de la ventana del juego)
local function AltoPantalla()
    local res = GetCVar and GetCVar('gxResolution')
    local alto = res and tonumber(res:match('%d+x(%d+)'))
    if not alto and GetScreenResolutions and GetCurrentResolution then
        local lista = { GetScreenResolutions() }
        local actual = lista[GetCurrentResolution()]
        alto = actual and tonumber(actual:match('%d+x(%d+)'))
    end
    return alto or 768
end

function Escala.Calcular()
    local ajuste = (db and db.ajuste or 100) / 100
    local valor = REFERENCIA / AltoPantalla() * ajuste
    return math.max(0.4, math.min(1.2, valor))
end

-- La escala que usaría el juego por su cuenta
local function EscalaDelJuego()
    if GetCVar('useUiScale') == '1' then return tonumber(GetCVar('uiScale')) or 1 end
    return 1
end

function Escala.Aplicar()
    if not db then return end
    -- En combate no se toca la interfaz: se espera a salir
    if InCombatLockdown() then
        pendiente = true
        return
    end
    pendiente = false
    local valor = db.auto and Escala.Calcular() or EscalaDelJuego()
    if math.abs(UIParent:GetScale() - valor) > 0.001 then
        UIParent:SetScale(valor)
        -- Los marcos movidos en el modo edición se vuelven a pegar a su borde
        if DF.EditMode and DF.EditMode.Recolocar then DF.EditMode.Recolocar() end
    end
end

local function Iniciar()
    if db or not DF.db then return end
    db = DF.db:RegisterNamespace('Escala', { profile = PREDETERMINADO }).profile
end

function Escala.Ajustes()
    Iniciar()
    return db
end

function Escala.Cambiar(campo, valor)
    Iniciar()
    if not db then return end
    db[campo] = valor
    Escala.Aplicar()
end

local eventos = CreateFrame('Frame')
for _, e in ipairs({ 'PLAYER_LOGIN', 'PLAYER_ENTERING_WORLD', 'DISPLAY_SIZE_CHANGED', 'UI_SCALE_CHANGED', 'PLAYER_REGEN_ENABLED' }) do
    eventos:RegisterEvent(e)
end
eventos:SetScript('OnEvent', function(_, evento)
    Iniciar()
    if evento == 'PLAYER_REGEN_ENABLED' and not pendiente then return end
    Escala.Aplicar()
end)

-----------------------------------
-- Ventana para cambiar el tamaño de la interfaz. No está dentro de la interfaz
-- (no tiene padre), así que no cambia de tamaño mientras mueves el deslizador

local ventana

-- Tamaño fijo de la ventana: el recomendado para la pantalla, sin el ajuste del usuario
local function EscalaVentana()
    return math.max(0.4, math.min(1.2, REFERENCIA / AltoPantalla()))
end

local function CrearVentana()
    local v = CreateFrame('Frame', 'DFVentanaEscala', nil)
    v:SetWidth(340)
    v:SetHeight(190)
    v:SetPoint('CENTER')
    v:SetFrameStrata('FULLSCREEN_DIALOG')
    v:SetBackdrop({
        bgFile = 'Interface\\DialogFrame\\UI-DialogBox-Background', edgeFile = 'Interface\\DialogFrame\\UI-DialogBox-Border',
        tile = true, tileSize = 32, edgeSize = 32, insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
    v:EnableMouse(true)
    v:SetMovable(true)
    v:SetClampedToScreen(true)
    v:RegisterForDrag('LeftButton')
    v:SetScript('OnDragStart', v.StartMoving)
    v:SetScript('OnDragStop', v.StopMovingOrSizing)
    tinsert(UISpecialFrames, 'DFVentanaEscala')

    local titulo = v:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    titulo:SetPoint('TOP', 0, -18)
    titulo:SetText('Tamaño de la interfaz')

    local cerrar = CreateFrame('Button', nil, v, 'UIPanelCloseButton')
    cerrar:SetPoint('TOPRIGHT', -6, -6)

    v.auto = CreateFrame('CheckButton', 'DFVentanaEscalaAuto', v, 'UICheckButtonTemplate')
    v.auto:SetPoint('TOPLEFT', 20, -42)
    _G['DFVentanaEscalaAutoText']:SetText('Escala automática según la pantalla')
    v.auto:SetScript('OnClick', function(self)
        Escala.Cambiar('auto', self:GetChecked() and true or false)
        v:Refrescar()
    end)

    v.deslizador = CreateFrame('Slider', 'DFVentanaEscalaDeslizador', v, 'OptionsSliderTemplate')
    v.deslizador:SetPoint('TOP', 0, -100)
    v.deslizador:SetWidth(260)
    v.deslizador:SetMinMaxValues(60, 140)
    v.deslizador:SetValueStep(1)
    _G['DFVentanaEscalaDeslizadorLow']:SetText('60%')
    _G['DFVentanaEscalaDeslizadorHigh']:SetText('140%')
    v.deslizador:SetScript('OnValueChanged', function(self, valor)
        valor = math.floor(valor + 0.5)
        _G['DFVentanaEscalaDeslizadorText']:SetText(valor .. '%')
        if v.refrescando then return end
        Escala.Cambiar('ajuste', valor)
    end)

    local function Boton(texto, x, fn)
        local b = CreateFrame('Button', nil, v, 'UIPanelButtonTemplate')
        b:SetWidth(texto:len() > 3 and 110 or 30)
        b:SetHeight(22)
        b:SetPoint('BOTTOM', x, 18)
        b:SetText(texto)
        b:SetScript('OnClick', fn)
        return b
    end
    v.menos = Boton('-', -130, function() v.deslizador:SetValue(v.deslizador:GetValue() - 1) end)
    v.mas = Boton('+', 130, function() v.deslizador:SetValue(v.deslizador:GetValue() + 1) end)
    v.recomendado = Boton('Recomendado', -55, function() v.deslizador:SetValue(100) end)
    v.listo = Boton('Listo', 60, function() v:Hide() end)

    function v:Refrescar()
        self.refrescando = true
        self.auto:SetChecked(db.auto)
        self.deslizador:SetValue(db.ajuste or 100)
        _G['DFVentanaEscalaDeslizadorText']:SetText((db.ajuste or 100) .. '%')
        self.refrescando = false
        -- Sin escala automática manda la del juego, y el deslizador no sirve
        for _, c in ipairs({ self.deslizador, self.menos, self.mas, self.recomendado }) do
            if db.auto then c:Enable() else c:Disable() end
        end
    end
    v:SetScript('OnShow', function(self)
        self:SetScale(EscalaVentana())
        self:Refrescar()
    end)
    v:Hide()
    return v
end

function Escala.AbrirVentana()
    Iniciar()
    if not db then return end
    ventana = ventana or CrearVentana()
    if ventana:IsShown() then ventana:Hide() else ventana:Show() end
end

SLASH_DFESCALA1 = '/escala'
SlashCmdList['DFESCALA'] = Escala.AbrirVentana
