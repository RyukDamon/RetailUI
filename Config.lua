local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local moduleOptions = {}

-- Ayudas para las opciones de la mochila y de los textos (pueden no estar si su módulo falló)
local function Mochila()
    return DF.Mochila and DF.Mochila.Ajustes and DF.Mochila.Ajustes()
end

local function DeslizadorMochila(campo, nombre, minimo, maximo, orden)
    return {
        type = 'range',
        name = nombre,
        min = minimo,
        max = maximo,
        step = 1,
        order = orden,
        disabled = function() return not Mochila() end,
        get = function()
            local m = Mochila()
            return m and m[campo] or minimo
        end,
        set = function(_, v) DF.Mochila.Cambiar(campo, v) end,
    }
end

local function Mapa()
    return DF.Mapa and DF.Mapa.Ajustes and DF.Mapa.Ajustes()
end

local function OpcionMapa(tipo, campo, nombre, desc, orden, minimo, maximo)
    local o = {
        type = tipo,
        name = nombre,
        desc = desc,
        order = orden,
        disabled = function() return not Mapa() or (campo ~= 'activado' and DF.Mapa.desactivadoPor ~= nil) end,
        get = function()
            local m = Mapa()
            if not m then return tipo == 'range' and minimo or false end
            return m[campo]
        end,
        set = function(_, v) DF.Mapa.Cambiar(campo, v) end,
    }
    if tipo == 'range' then
        o.min, o.max, o.step = minimo, maximo, 1
    end
    return o
end

-- Aviso para recargar la interfaz tras un cambio
StaticPopupDialogs['RETAILUI_RECARGAR'] = {
    text = 'Este cambio se ve al recargar la interfaz. ¿Recargar ahora?',
    button1 = 'Recargar',
    button2 = 'Después',
    OnAccept = function() ReloadUI() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}
-- Minimapa y barras de acción estilo Retail: el dato se guarda en el addon RetailUI_Partes,
-- que carga antes que Retail UI (ver CargarReloj.lua). Sin ese addon no se pueden apagar.
local function HayPartes()
    return IsAddOnLoaded('RetailUI_Partes') and true or false
end
local function ParteRetail(parte, nombre, desc, orden)
    return {
        type = 'toggle', width = 'full', order = orden,
        name = nombre .. ' (necesita /reload)',
        desc = desc,
        disabled = function() return not HayPartes() end,
        get = function() return not (RetailUI_Apagada and RetailUI_Apagada(parte)) end,
        set = function(_, v)
            if not HayPartes() then return end
            RetailUIPartesDB = type(RetailUIPartesDB) == 'table' and RetailUIPartesDB or {}
            -- Solo se anota el apagado: sin dato, va encendido
            if v then RetailUIPartesDB[parte] = nil else RetailUIPartesDB[parte] = false end
            StaticPopup_Show('RETAILUI_RECARGAR')
        end,
    }
end

local options = {
    type = 'group',
    args = {
        general = {
            type = 'group',
            inline = true,
            name = 'General',
            order = 1,
            args = {
                escalaAuto = {
                    type = 'toggle',
                    name = 'Escala automática',
                    desc = 'El addon ajusta el tamaño de toda la interfaz según tu pantalla, sin tocar la escala del juego. Si lo quitas, se usa la escala del juego.',
                    order = 0.1,
                    get = function()
                        local e = DF.Escala and DF.Escala.Ajustes()
                        return e and e.auto
                    end,
                    set = function(_, v) DF.Escala.Cambiar('auto', v and true or false) end,
                },
                escalaAjuste = {
                    type = 'execute',
                    name = 'Cambiar tamaño...',
                    desc = 'Abre una ventana para agrandar o achicar toda la interfaz y ver el cambio al momento.'..'\n'..'También con /escala',
                    order = 0.2,
                    disabled = function() return not DF.Escala end,
                    func = function() DF.Escala.AbrirVentana() end,
                },
                tituloPartes = { type = 'header', name = 'Partes estilo Retail', order = 0.25 },
                sinPartes = {
                    type = 'description', order = 0.255,
                    name = '|cffff6060Para apagar el minimapa o las barras hace falta el addon "Retail UI - Partes" activado (viene con Retail UI). Actívalo en la lista de addons y reinicia el juego.|r',
                    hidden = function() return HayPartes() end,
                },
                minimapa = ParteRetail('Minimapa', 'Minimapa estilo Retail',
                    'Borde, botones y reloj del minimapa al estilo Retail. Si lo quitas, queda el minimapa del juego (se sigue moviendo en el modo edición). Vale para todos los personajes de la cuenta.', 0.26),
                barras = ParteRetail('Barras', 'Barras de acción estilo Retail',
                    'Barra principal, de mascota y de posturas, micromenú y bolsas al estilo Retail. Si lo quitas, quedan las barras del juego en su lugar de siempre (útil para usar otro addon de barras) y el modo edición ya no las muestra. Vale para todos los personajes de la cuenta.', 0.27),
                seguimiento = {
                    type = 'toggle',
                    name = 'Seguimiento de misiones estilo Retail (necesita /reload)',
                    desc = 'Cabecera "Todos los objetivos" y barras por sección (Logros, Misiones). Si lo quitas, queda el seguimiento del juego.',
                    width = 'full',
                    order = 0.3,
                    get = function() local s = DF.Seguimiento and DF.Seguimiento.Ajustes(); return s and s.activado end,
                    set = function(_, v)
                        DF.Seguimiento.Cambiar('activado', v and true or false)
                        StaticPopup_Show('RETAILUI_RECARGAR')
                    end,
                },
                tituloEditar = { type = 'header', name = '', order = 0.9 },
                editar = {
                    type = 'execute',
                    name = 'Editar interfaz',
                    desc = 'Abre la pantalla de edición para mover y cambiar el tamaño de los marcos.\nTambién con /editar',
                    func = function()
                        DF.EditMode:Abrir()
                    end,
                    order = 1
                },
                nota = {
                    type = 'description',
                    name = '\nLa posición, el tamaño y el aspecto de cada parte de la interfaz se cambian en el modo edición. Aquí quedan solo las opciones que no están allí.',
                    order = 2
                }
            }
        },
        mochila = {
            type = 'group',
            inline = true,
            name = 'Mochila',
            order = 2,
            args = {
                unica = {
                    type = 'toggle',
                    name = 'Mochila única',
                    desc = 'Todas las bolsas en una sola ventana con buscador, botón de ordenar, oro y monedas. Si la quitas, vuelven las bolsas separadas del juego.\nTambién con /mochila',
                    width = 'full',
                    order = 1,
                    disabled = function() return not Mochila() end,
                    get = function()
                        local m = Mochila()
                        return m and m.activado
                    end,
                    set = function(_, v) DF.Mochila.Activar(v and true or false) end,
                },
                aspecto = {
                    type = 'toggle',
                    name = 'Aspecto de Blizzard',
                    desc = 'Fondo y marcos dorados del juego, con brillo del color de la calidad. Si lo quitas, queda oscuro y plano.',
                    order = 1.1,
                    disabled = function() return not Mochila() end,
                    get = function()
                        local m = Mochila()
                        return m and m.aspecto == 'blizzard'
                    end,
                    set = function(_, v) DF.Mochila.Cambiar('aspecto', v and 'blizzard' or 'oscuro') end,
                },
                nivel = {
                    type = 'toggle',
                    name = 'Nivel de objeto',
                    desc = 'Muestra el nivel de las armas y armaduras sobre su icono.',
                    order = 1.2,
                    disabled = function() return not Mochila() end,
                    get = function()
                        local m = Mochila()
                        return m and m.nivel
                    end,
                    set = function(_, v) DF.Mochila.Cambiar('nivel', v and true or false) end,
                },
                boe = {
                    type = 'toggle',
                    name = 'Marcar BOE',
                    desc = 'Escribe BOE sobre los objetos que se ligan al equiparse y todavía no están ligados: se pueden pasar o vender.',
                    order = 1.21,
                    disabled = function() return not Mochila() end,
                    get = function()
                        local m = Mochila()
                        return m and m.boe
                    end,
                    set = function(_, v) DF.Mochila.Cambiar('boe', v and true or false) end,
                },
                fijar = {
                    type = 'toggle',
                    name = 'Fijar la mochila',
                    desc = 'La mochila no se puede arrastrar.',
                    order = 1.3,
                    disabled = function() return not Mochila() end,
                    get = function()
                        local m = Mochila()
                        return m and m.fijar
                    end,
                    set = function(_, v) DF.Mochila.Cambiar('fijar', v and true or false) end,
                },
                fijarBanco = {
                    type = 'toggle',
                    name = 'Fijar el banco',
                    desc = 'El banco no se puede arrastrar.',
                    order = 1.4,
                    disabled = function() return not Mochila() end,
                    get = function()
                        local m = Mochila()
                        return m and m.fijarBanco
                    end,
                    set = function(_, v) DF.Mochila.Cambiar('fijarBanco', v and true or false) end,
                },
                huecos = {
                    type = 'toggle',
                    name = 'Huecos libres en la bolsa',
                    desc = 'Muestra en amarillo cuántos huecos libres te quedan, sobre el botón de la mochila de la barra.',
                    order = 1.5,
                    disabled = function() return not Mochila() end,
                    get = function()
                        local m = Mochila()
                        return m and m.huecos
                    end,
                    set = function(_, v) DF.Mochila.Cambiar('huecos', v and true or false) end,
                },
                columnas = DeslizadorMochila('columnas', 'Columnas de la mochila', 6, 24, 2),
                columnasBanco = DeslizadorMochila('columnasBanco', 'Columnas del banco', 6, 28, 3),
                tamano = DeslizadorMochila('tamano', 'Tamaño de los iconos', 24, 48, 4),
                espacio = DeslizadorMochila('espacio', 'Espacio entre iconos', 0, 10, 5),
                brillo = DeslizadorMochila('brillo', 'Brillo de la calidad (%)', 0, 100, 5.5),
                textoTitulo = { type = 'header', name = 'Texto de los objetos (cantidad y nivel)', order = 5.6 },
                fuente = {
                    type = 'select',
                    name = 'Fuente',
                    order = 5.61,
                    values = { ARIALN = 'Arial Narrow (la del juego)', FRIZQT = 'Friz Quadrata', MORPHEUS = 'Morpheus', SKURRI = 'Skurri' },
                    disabled = function() return not Mochila() end,
                    get = function() local m = Mochila(); return m and m.fuente end,
                    set = function(_, v) DF.Mochila.Cambiar('fuente', v) end,
                },
                textoTamano = DeslizadorMochila('textoTamano', 'Tamaño del texto', 8, 24, 5.62),
                contorno = {
                    type = 'select',
                    name = 'Contorno (grosor del sombreado)',
                    order = 5.63,
                    values = { [''] = 'Sin contorno', OUTLINE = 'Fino', THICKOUTLINE = 'Grueso' },
                    disabled = function() return not Mochila() end,
                    get = function() local m = Mochila(); return m and m.contorno end,
                    set = function(_, v) DF.Mochila.Cambiar('contorno', v) end,
                },
                sombra = {
                    type = 'toggle',
                    name = 'Sombra',
                    desc = 'Una sombra negra detrás del texto.',
                    order = 5.64,
                    disabled = function() return not Mochila() end,
                    get = function() local m = Mochila(); return m and m.sombra end,
                    set = function(_, v) DF.Mochila.Cambiar('sombra', v and true or false) end,
                },
                colorTexto = {
                    type = 'color',
                    name = 'Color del texto',
                    order = 5.65,
                    disabled = function() return not Mochila() end,
                    get = function()
                        local m = Mochila()
                        local c = m and m.colorTexto or { r = 1, g = 1, b = 1 }
                        return c.r, c.g, c.b
                    end,
                    set = function(_, r, g, b) DF.Mochila.Cambiar('colorTexto', { r = r, g = g, b = b }) end,
                },
                nivelCalidad = {
                    type = 'toggle',
                    name = 'Nivel en color de calidad',
                    desc = 'El nivel de objeto sale en el color de la calidad (azul, morado...). Si lo quitas, usa el color del texto.',
                    order = 5.66,
                    disabled = function() return not Mochila() end,
                    get = function() local m = Mochila(); return m and m.nivelCalidad end,
                    set = function(_, v) DF.Mochila.Cambiar('nivelCalidad', v and true or false) end,
                },
                restablecer = {
                    type = 'execute',
                    name = 'Restablecer',
                    desc = 'Vuelve la mochila y el banco a su tamaño y lugar de siempre.',
                    order = 6,
                    disabled = function() return not Mochila() end,
                    func = function() DF.Mochila.Restablecer() end,
                },
            }
        },
        mapa = {
            type = 'group',
            inline = true,
            name = 'Mapa del mundo',
            order = 2.5,
            args = {
                activado = OpcionMapa('toggle', 'activado', 'Mapa en ventana',
                    'El mapa grande ya no tapa la pantalla ni te impide moverte, y el pequeño se puede arrastrar. Para quitarlo o ponerlo hace falta /reload.', 1),
                objetivos = OpcionMapa('toggle', 'objetivos', 'Lista de misiones',
                    'Muestra los objetivos en el mapa y, en el mapa grande, la lista de misiones de la zona a su lado.', 2),
                coordenadas = OpcionMapa('toggle', 'coordenadas', 'Coordenadas', 'Las tuyas y las del cursor, abajo a la izquierda del mapa.', 3),
                escala = OpcionMapa('range', 'escala', 'Tamaño del mapa grande (%)', nil, 4, 50, 160),
                escalaChica = OpcionMapa('range', 'escalaChica', 'Tamaño del mapa pequeño (%)', 'El mapa minimizado (botón de las flechas, arriba a la derecha).', 4.1, 50, 160),
                tamanoPuntos = {
                    type = 'range',
                    name = 'Tamaño de los iconos del mapa (%)',
                    desc = 'Entradas de mazmorras y bandas, jefes de mundo, transportes y servicios de las ciudades.',
                    order = 4.2, min = 50, max = 250, step = 5,
                    disabled = function() return not Mapa() or DF.Mapa.desactivadoPor ~= nil end,
                    get = function() return Mapa() and math.floor(DF.Mapa.TamanoPuntos() * 100 + 0.5) or 100 end,
                    set = function(_, v)
                        DF.Mapa.Cambiar('tamanoPuntos', v / 100)
                        if DF.Mapa.RefrescarPuntos then DF.Mapa.RefrescarPuntos() end
                    end,
                },
                transparencia = OpcionMapa('toggle', 'transparencia', 'Transparente al moverte', 'El mapa se vuelve medio transparente mientras caminas, para ver lo que tienes delante.', 4.5),
                opacidad = OpcionMapa('range', 'opacidad', 'Opacidad al moverte (%)', 'Qué tan visible queda el mapa mientras caminas (si está activado lo de arriba).', 5, 20, 100),
                texto = OpcionMapa('range', 'texto', 'Tamaño de los textos del mapa (%)', 'Registro de misiones del lado del mapa y coordenadas.', 5.5, 60, 150),
                aviso = {
                    type = 'description',
                    order = 6,
                    name = function()
                        local otro = DF.Mapa and DF.Mapa.desactivadoPor
                        return otro and ('|cffff5555Tienes activado ' .. otro .. ', que ya cambia el mapa: el nuestro queda apagado.|r') or ''
                    end,
                },
            },
        },
        chat = {
            type = 'group',
            inline = true,
            name = 'Chat',
            order = 2.7,
            args = {
                corto = {
                    type = 'toggle',
                    name = 'Chat corto',
                    desc = 'Los canales salen solo con su número ([7.]) o su letra ([H.] hermandad, [G.] grupo, [B.] banda) y los nombres en el color de su clase.',
                    width = 'full',
                    disabled = function() return not (DF.ChatCorto and DF.ChatCorto.Ajustes()) end,
                    get = function()
                        local c = DF.ChatCorto and DF.ChatCorto.Ajustes()
                        return c and c.activado
                    end,
                    set = function(_, v) DF.ChatCorto.Cambiar('activado', v and true or false) end,
                },
                repetidos = {
                    type = 'toggle',
                    name = 'Ocultar mensajes repetidos',
                    desc = 'En canales, decir, gritar y emociones, el mismo mensaje de la misma persona no vuelve a salir durante un rato. Si cambia el texto, sale.',
                    width = 'full',
                    order = 101,
                    disabled = function() return not (DF.ChatCorto and DF.ChatCorto.Ajustes()) end,
                    get = function()
                        local c = DF.ChatCorto and DF.ChatCorto.Ajustes()
                        return c and c.repetidos
                    end,
                    set = function(_, v) DF.ChatCorto.Cambiar('repetidos', v and true or false) end,
                },
                minutos = {
                    type = 'range',
                    name = 'Minutos sin repetir',
                    desc = 'Pasado este tiempo, un mensaje igual vuelve a salir una vez.',
                    min = 1, max = 60, step = 1,
                    order = 102,
                    disabled = function()
                        local c = DF.ChatCorto and DF.ChatCorto.Ajustes()
                        return not (c and c.repetidos)
                    end,
                    get = function()
                        local c = DF.ChatCorto and DF.ChatCorto.Ajustes()
                        return c and c.minutos
                    end,
                    set = function(_, v) DF.ChatCorto.Cambiar('minutos', v) end,
                },
                historial = {
                    type = 'toggle',
                    name = 'Recuperar mensajes con las flechas',
                    desc = 'Con Enter y flecha arriba vuelve lo que enviaste, con su destinatario, para editarlo y enviarlo de nuevo.',
                    width = 'full',
                    order = 103,
                    disabled = function() return not (DF.ChatCorto and DF.ChatCorto.Ajustes()) end,
                    get = function()
                        local c = DF.ChatCorto and DF.ChatCorto.Ajustes()
                        return c and c.historial
                    end,
                    set = function(_, v) DF.ChatCorto.Cambiar('historial', v and true or false) end,
                },
                iconos = {
                    type = 'toggle',
                    name = 'Iconos de Horda y Alianza',
                    desc = 'En los mensajes, [H] y [A] se ven como los logos de cada facción.',
                    width = 'full',
                    order = 104,
                    disabled = function() return not (DF.ChatCorto and DF.ChatCorto.Ajustes()) end,
                    get = function()
                        local c = DF.ChatCorto and DF.ChatCorto.Ajustes()
                        return c and c.iconos
                    end,
                    set = function(_, v) DF.ChatCorto.Cambiar('iconos', v and true or false) end,
                },
                emojis = {
                    type = 'toggle',
                    name = 'Emojis',
                    desc = 'Las caritas escritas sueltas en un mensaje (:) xD :| <3) se ven como emojis. No cambia los nombres.',
                    width = 'full',
                    order = 105,
                    disabled = function() return not (DF.ChatCorto and DF.ChatCorto.Ajustes()) end,
                    get = function()
                        local c = DF.ChatCorto and DF.ChatCorto.Ajustes()
                        return c and c.emojis
                    end,
                    set = function(_, v) DF.ChatCorto.Cambiar('emojis', v and true or false) end,
                },
                contorno = {
                    type = 'toggle',
                    name = 'Letra con contorno',
                    desc = 'Evita las rayas que el juego dibuja entre las letras en las líneas con iconos.',
                    width = 'full',
                    order = 106,
                    disabled = function() return not (DF.ChatCorto and DF.ChatCorto.Ajustes()) end,
                    get = function()
                        local c = DF.ChatCorto and DF.ChatCorto.Ajustes()
                        return c and c.contorno
                    end,
                    set = function(_, v) DF.ChatCorto.Cambiar('contorno', v and true or false) end,
                },
            },
        },
        grupos = {
            type = 'group',
            inline = true,
            name = 'Marcos de grupo y banda',
            order = 2.6,
            args = {
                grupo = {
                    type = 'toggle',
                    name = 'Marco de grupo estilo Retail',
                    desc = 'Si lo quitas, en grupo vuelven los marcos clásicos del juego.',
                    width = 'full',
                    order = 1,
                    disabled = function() return not (DF.Grupos and DF.Grupos.Ajustes()) end,
                    get = function() local c = DF.Grupos and DF.Grupos.Ajustes('grupo'); return c and c.activado end,
                    set = function(_, v) DF.Grupos.Cambiar('grupo', 'activado', v and true or false) end,
                },
                banda = {
                    type = 'toggle',
                    name = 'Marco de banda estilo Retail',
                    desc = 'Si lo quitas, en banda no se muestran los marcos de banda.',
                    width = 'full',
                    order = 2,
                    disabled = function() return not (DF.Grupos and DF.Grupos.Ajustes()) end,
                    get = function() local c = DF.Grupos and DF.Grupos.Ajustes('banda'); return c and c.activado end,
                    set = function(_, v) DF.Grupos.Cambiar('banda', 'activado', v and true or false) end,
                },
                editar = {
                    type = 'execute',
                    name = 'Editar en el modo edición',
                    desc = 'Lugar, tamaño de la ventana, tamaño de los cuadros y todas las opciones: selecciona "Marco de grupo" o "Marco de banda".',
                    order = 3,
                    func = function() DF.EditMode:Abrir() end,
                },
                nota = {
                    type = 'description',
                    name = '\nEl lugar, el tamaño y todas las opciones de cada marco se cambian en el modo edición (/editar), al hacer clic en el marco.',
                    order = 4,
                },
            },
        },
        acerca = {
            type = 'group',
            inline = true,
            name = 'Acerca de Retail UI',
            order = 0.1,
            args = {
                secciones = {
                    type = 'description',
                    name = 'Las opciones están separadas por secciones: pulsa el |cffffd100+|r junto a |cff1784d1Retail UI by Ryuk|r, en la lista de la izquierda. Cada sección tiene su propio Activado y su botón Restablecer.\n',
                    fontSize = 'medium',
                    order = 0.5,
                },
                texto = {
                    type = 'description',
                    name = '|cff1784d1Retail UI|r by Ryuk. Selecciona un enlace y cópialo con Ctrl+C.',
                    fontSize = 'medium',
                    order = 1,
                },
                youtube = {
                    type = 'input',
                    name = 'YouTube',
                    width = 'double',
                    order = 2,
                    get = function() return 'https://www.youtube.com/@Dryuk' end,
                    set = function() end,
                },
                github = {
                    type = 'input',
                    name = 'GitHub (descargas y avisos de errores)',
                    width = 'double',
                    order = 3,
                    get = function() return 'https://github.com/RyukDamon' end,
                    set = function() end,
                },
            },
        },
        apariencia = {
            type = 'group',
            inline = true,
            name = 'Aspecto de las ventanas',
            order = 2.735,
            args = {
                piel = {
                    type = 'select',
                    name = 'Aspecto',
                    desc = 'Negro: el marco de piedra y metal del parche de tu cliente (como personaje o amigos), con retrato redondo e interiores de mármol. Sin ese parche se ve negro liso. Dorado: piedra dorada con interiores café. Necesita /reload.',
                    values = { negro = 'Negro (piedra del juego)', dorado = 'Dorado' },
                    order = 0,
                    get = function() local a = DF.Herramientas.Ajustes(); return a and a.piel or 'negro' end,
                    set = function(_, v) local a = DF.Herramientas.Ajustes(); if a then a.piel = v end; ReloadUI() end,
                },
                interior = {
                    type = 'select',
                    name = 'Interior de los paneles (aspecto dorado)',
                    desc = 'Fondo de las listas y recuadros de las ventanas de Retail UI (profesiones, glifos...). El marco exterior siempre es oscuro y sin transparencia.',
                    values = { cafe = 'Pergamino café', oscuro = 'Oscuro' },
                    order = 1,
                    get = function() local a = DF.Herramientas.Ajustes(); return a and a.interior or 'cafe' end,
                    set = function(_, v) DF.Herramientas.CambiarInterior(v) end,
                },
            },
        },
        centro = {
            type = 'group',
            inline = true,
            name = 'Botón del minimapa',
            order = 2.74,
            args = {
                boton = {
                    type = 'toggle',
                    name = 'Mostrar el botón de Retail UI en el minimapa',
                    desc = 'Clic: menú rápido. Clic derecho: bandas y mazmorras guardadas de todos tus personajes, y accesos al botín, el medidor, el modo edición, la escala y las opciones. También con /bandas.',
                    width = 'full',
                    order = 1,
                    get = function() local c = DF.Centro and DF.Centro.Ajustes(); return c and c.boton end,
                    set = function(_, v) DF.Centro.MostrarBoton(v and true or false) end,
                },
            },
        },
        combate = {
            type = 'group',
            inline = true,
            name = 'Panel de combate',
            order = 2.746,
            args = {
                elegir = {
                    type = 'execute',
                    name = 'Elegir poderes',
                    desc = 'Ventana para poner, quitar y ordenar lo que sale en la barra de poderes de cada especialización.',
                    order = 0.5,
                    func = function() if DF.Combate and DF.Combate.Elegir then DF.Combate.Elegir() end end,
                },
                activado = {
                    type = 'toggle',
                    name = 'Activado',
                    desc = 'Daños en el tiempo, poderes y perjuicios junto a la barra de lanzamiento. Se mueve y cambia de tamaño en el modo edición.',
                    width = 'full',
                    order = 1,
                    get = function() local c = DF.Combate and DF.Combate.Ajustes(); return c and c.activado end,
                    set = function(_, v) DF.Combate.Cambiar('activado', v and true or false) end,
                },
                objetivo = {
                    type = 'toggle',
                    name = 'Mis daños en el objetivo',
                    width = 'full',
                    order = 2,
                    get = function() local c = DF.Combate and DF.Combate.Ajustes(); return c and c.objetivo end,
                    set = function(_, v) DF.Combate.Cambiar('objetivo', v and true or false) end,
                },
                foco = {
                    type = 'toggle',
                    name = 'Mis daños en el foco',
                    width = 'full',
                    order = 3,
                    get = function() local c = DF.Combate and DF.Combate.Ajustes(); return c and c.foco end,
                    set = function(_, v) DF.Combate.Cambiar('foco', v and true or false) end,
                },
                perjuicios = {
                    type = 'toggle',
                    name = 'Perjuicios que tengo',
                    width = 'full',
                    order = 4,
                    get = function() local c = DF.Combate and DF.Combate.Ajustes(); return c and c.perjuicios end,
                    set = function(_, v) DF.Combate.Cambiar('perjuicios', v and true or false) end,
                },
                poderes = {
                    type = 'toggle',
                    name = 'Reutilización de poderes y abalorios',
                    width = 'full',
                    order = 5,
                    get = function() local c = DF.Combate and DF.Combate.Ajustes(); return c and c.poderes end,
                    set = function(_, v) DF.Combate.Cambiar('poderes', v and true or false) end,
                },
                efectos = {
                    type = 'toggle',
                    name = 'Efectos cortos activos (abalorios, talentos)',
                    width = 'full',
                    order = 6,
                    get = function() local c = DF.Combate and DF.Combate.Ajustes(); return c and c.efectos end,
                    set = function(_, v) DF.Combate.Cambiar('efectos', v and true or false) end,
                },
                soloCombate = {
                    type = 'toggle',
                    name = 'Visible solo en combate (desmarcado: siempre)',
                    width = 'full',
                    order = 7,
                    get = function() local c = DF.Combate and DF.Combate.Ajustes(); return c and c.soloCombate end,
                    set = function(_, v) DF.Combate.Cambiar('soloCombate', v and true or false) end,
                },
                clic = {
                    type = 'toggle',
                    name = 'Lanzar con clic sobre los iconos de poderes',
                    width = 'full',
                    order = 8,
                    get = function() local c = DF.Combate and DF.Combate.Ajustes(); return c and c.clic end,
                    set = function(_, v) DF.Combate.Cambiar('clic', v and true or false) end,
                },
            },
        },
        dialogo = {
            type = 'group',
            inline = true,
            name = 'Diálogo y misiones de los NPC',
            order = 2.746,
            args = {
                activado = {
                    type = 'toggle',
                    name = 'Usar la ventana de diálogo de Retail UI',
                    desc = 'Lo que dicen los NPC, sus misiones y las recompensas en una ventana de piedra oscura. Desactívalo para volver a las ventanas originales del juego.',
                    width = 'full',
                    order = 1,
                    get = function() local t = DF.Dialogo and DF.Dialogo.Ajustes(); return t and t.activado end,
                    set = function(_, v) if DF.Dialogo then DF.Dialogo.Cambiar('activado', v and true or false) end end,
                },
                escala = {
                    type = 'range',
                    name = 'Tamaño de la ventana',
                    min = 0.6, max = 1.3, step = 0.05, isPercent = true,
                    order = 2,
                    get = function() local t = DF.Dialogo and DF.Dialogo.Ajustes(); return t and t.escala or 1 end,
                    set = function(_, v) if DF.Dialogo then DF.Dialogo.Cambiar('escala', v) end end,
                },
            },
        },
        profesiones = {
            type = 'group',
            inline = true,
            name = 'Profesiones',
            order = 2.745,
            args = {
                activado = {
                    type = 'toggle',
                    name = 'Usar la ventana de profesiones de Retail UI',
                    desc = 'Lista de recetas con categorías, búsqueda, filtros y detalle con materiales. Desactívalo para volver a la ventana original del juego.',
                    width = 'full',
                    order = 1,
                    get = function() local t = DF.Profesiones and DF.Profesiones.Ajustes(); return t and t.activado end,
                    set = function(_, v) DF.Profesiones.Cambiar('activado', v and true or false) end,
                },
                escala = {
                    type = 'range',
                    name = 'Tamaño de la ventana',
                    min = 0.6, max = 1.3, step = 0.05, isPercent = true,
                    order = 2,
                    get = function() local t = DF.Profesiones and DF.Profesiones.Ajustes(); return t and t.escala or 1 end,
                    set = function(_, v) DF.Profesiones.Cambiar('escala', v) end,
                },
            },
        },
        talentos = {
            type = 'group',
            inline = true,
            name = 'Talentos',
            order = 2.75,
            args = {
                activado = {
                    type = 'toggle',
                    name = 'Usar la ventana de talentos de Retail UI',
                    desc = 'Los tres árboles juntos, glifos, y códigos para importar, exportar, compartir y copiar talentos de otros personajes. Desactívalo para volver a la ventana original del juego. También con /talentos.',
                    width = 'full',
                    order = 1,
                    get = function() local t = DF.Talentos and DF.Talentos.Ajustes(); return t and t.activado end,
                    set = function(_, v) DF.Talentos.Cambiar('activado', v and true or false) end,
                },
                escala = {
                    type = 'range',
                    name = 'Tamaño de la ventana',
                    min = 0.6, max = 1.3, step = 0.05, isPercent = true,
                    order = 2,
                    get = function() local t = DF.Talentos and DF.Talentos.Ajustes(); return t and t.escala or 0.9 end,
                    set = function(_, v) DF.Talentos.Cambiar('escala', v) end,
                },
            },
        },
        personaje = {
            type = 'group',
            inline = true,
            name = 'Personaje',
            order = 2.752,
            args = {
                activado = {
                    type = 'toggle',
                    name = 'Usar la ventana de personaje de Retail UI',
                    desc = 'Equipo por categorías con sus conjuntos, gemas y encantamientos, modelo con el título y estadísticas en una ventana grande, con pestañas para el libro de hechizos, los talentos, las monedas, las habilidades y la reputación. Desactívalo para volver a la ventana original del juego. También con /personaje.',
                    width = 'full',
                    order = 1,
                    get = function() local t = DF.Personaje and DF.Personaje.Ajustes(); return t and t.activado end,
                    set = function(_, v) DF.Personaje.Cambiar('activado', v and true or false) end,
                },
                escala = {
                    type = 'range',
                    name = 'Tamaño de la ventana',
                    min = 0.6, max = 1.3, step = 0.05, isPercent = true,
                    order = 2,
                    get = function() local t = DF.Personaje and DF.Personaje.Ajustes(); return t and t.escala or 0.9 end,
                    set = function(_, v) DF.Personaje.Cambiar('escala', v) end,
                },
                contraida = {
                    type = 'toggle',
                    name = 'Ventanas contraídas',
                    desc = 'Personaje, libro de hechizos, talentos, monedas, habilidades y reputación con el ancho de una página del libro. Se contraen y se expanden todas juntas; también con el botón de cualquiera de ellas, junto a la X.',
                    order = 2.5,
                    get = function() return DF.Contraida and DF.Contraida.Activa() end,
                    set = function(_, v) if DF.Contraida then DF.Contraida.Poner(v) end end,
                },
                orden = {
                    type = 'toggle',
                    name = 'Ordenar las ventanas solas',
                    desc = 'Las ventanas se colocan de izquierda a derecha: las tuyas, la inspección, la profesión y la del NPC. Con el candado de cada ventana (junto a la X) puedes soltarla y moverla libremente; al cerrarlo vuelve a su sitio.',
                    order = 2.6,
                    get = function() return DF.Orden and DF.Orden.Activo() end,
                    set = function(_, v) if DF.Orden then DF.Orden.Activar(v) end end,
                },
                sujetar = {
                    type = 'execute',
                    name = 'Cerrar todos los candados',
                    desc = 'Devuelve a su sitio todas las ventanas que hayas soltado.',
                    order = 2.7,
                    disabled = function() return not (DF.Orden and DF.Orden.Activo()) end,
                    func = function() DF.Orden.Sujetar() end,
                },
                probador = {
                    type = 'toggle',
                    name = 'Probador como en Retail',
                    desc = 'La ventana de probarse equipo (Ctrl+clic) con el aspecto de Retail: se gira y se acerca con el ratón, lista de piezas y monturas y mascotas en la misma ventana. El cambio se aplica al escribir /reload.',
                    order = 2.8,
                    width = 'full',
                    get = function() return DF.Probador and DF.Probador.Encendido() end,
                    set = function(_, v) if DF.Probador then DF.Probador.Activar(v) end end,
                },
                vista = {
                    type = 'select',
                    name = 'Vista del equipo',
                    desc = 'Lista: el equipo por categorías con el nombre de cada pieza. Como el juego: fichas detalladas en dos columnas a los lados del modelo, con las armas abajo y los conjuntos encima de las estadísticas. Modelo a la izquierda: el modelo a un lado y las fichas en dos columnas. En las dos, cada pieza con su nombre, nivel, si es heroica, su encantamiento y sus gemas. También con el botón de arriba de la ventana.',
                    values = { [1] = 'Lista por categorías', [2] = 'Como el juego', [3] = 'Modelo a la izquierda' },
                    order = 3,
                    get = function() local t = DF.Personaje and DF.Personaje.Ajustes(); return t and t.vista or 1 end,
                    set = function(_, v) DF.Personaje.Cambiar('vista', v) end,
                },
            },
        },
        hechizos = {
            type = 'group',
            inline = true,
            name = 'Libro de hechizos',
            order = 2.755,
            args = {
                activado = {
                    type = 'toggle',
                    name = 'Usar el libro de hechizos de Retail UI',
                    desc = 'Libro de dos páginas con los hechizos agrupados por rama, buscador, «Ocultar pasivas» y botón para contraerlo a una página. Desactívalo para volver al libro original del juego. También con /hechizos.',
                    width = 'full',
                    order = 1,
                    get = function() local t = DF.Hechizos and DF.Hechizos.Ajustes(); return t and t.activado end,
                    set = function(_, v) DF.Hechizos.Cambiar('activado', v and true or false) end,
                },
                escala = {
                    type = 'range',
                    name = 'Tamaño del libro',
                    min = 0.6, max = 1.3, step = 0.05, isPercent = true,
                    order = 2,
                    get = function() local t = DF.Hechizos and DF.Hechizos.Ajustes(); return t and t.escala or 0.9 end,
                    set = function(_, v) DF.Hechizos.Cambiar('escala', v) end,
                },
            },
        },
        medidor = {
            type = 'group',
            inline = true,
            name = 'Medidor de combate',
            order = 2.76,
            args = {
                medidor = {
                    type = 'toggle',
                    name = 'Medidor de combate',
                    desc = 'Ventana pequeña con el daño hecho, la sanación, las interrupciones, las disipaciones, el daño recibido y las muertes de tu grupo o banda. Clic en el título para cambiar lo que mide; clic derecho para ver el último combate o el total. También con /medidor.',
                    width = 'full',
                    order = 2.3,
                    get = function() local m = DF.Medidor and DF.Medidor.Ajustes(); return m and m.activado end,
                    set = function(_, v)
                        DF.Medidor.Cambiar('activado', v and true or false)
                        if v then DF.Medidor.Mostrar(true) end
                    end,
                },
                recount = {
                    type = 'execute',
                    name = 'Abrir Recount',
                    desc = 'Recount va integrado en Retail UI, con nuestra piel. Sus opciones propias (colores, barras, qué medir) están en su ventana, en el botón de engranaje. También con /recount.',
                    order = 2.315,
                    disabled = function() return not DF.RecountPiel end,
                    func = function() DF.RecountPiel.Alternar() end,
                },
                historial = {
                    type = 'execute',
                    name = 'Historial de batallas',
                    desc = 'Las últimas 30 batallas: contra quién, dónde, cuánto duraron, y el daño, la sanación, el daño recibido, las interrupciones, las disipaciones y las muertes de cada una. También con /medidor historial.',
                    order = 2.32,
                    disabled = function() return not (DF.Medidor and DF.Medidor.Historial) end,
                    func = function() DF.Medidor.Historial(true) end,
                },
                soloJefes = {
                    type = 'toggle',
                    name = 'Guardar solo combates de jefes',
                    desc = 'Si está activado, el medidor solo guarda (y suma al total) los combates contra jefes.',
                    width = 'full',
                    order = 2.31,
                    get = function() local m = DF.Medidor and DF.Medidor.Ajustes(); return m and m.soloJefes end,
                    set = function(_, v) DF.Medidor.Cambiar('soloJefes', v and true or false) end,
                },
            },
        },
        botin = {
            type = 'group',
            inline = true,
            name = 'Historial de botín',
            order = 2.75,
            args = {
                activado = {
                    type = 'toggle',
                    name = 'Guardar el botín y las tiradas',
                    desc = 'Anota cada objeto que sale, quién eligió necesidad, codicia, desencantar o pasó, los dados (/roll) y quién lo ganó, por jefe.',
                    order = 1,
                    get = function() local b = DF.Botin and DF.Botin.Ajustes(); return b and b.activado end,
                    set = function(_, v) DF.Botin.Cambiar('activado', v and true or false) end,
                },
                abrirAlTirar = {
                    type = 'toggle',
                    name = 'Abrir sola cuando cae un objeto',
                    order = 2,
                    get = function() local b = DF.Botin and DF.Botin.Ajustes(); return b and b.abrirAlTirar end,
                    set = function(_, v) DF.Botin.Cambiar('abrirAlTirar', v and true or false) end,
                },
                alfa = {
                    type = 'range',
                    name = 'Visibilidad sin el ratón encima (%)',
                    desc = 'La ventana de tiradas se vuelve transparente cuando no la estás mirando. 100 = no cambia.',
                    order = 2.05, min = 0, max = 100, step = 5,
                    get = function() local b = DF.Botin and DF.Botin.Ajustes(); return b and b.alfa or 35 end,
                    set = function(_, v) DF.Botin.Cambiar('alfa', v) end,
                },
                cierre = {
                    type = 'range',
                    name = 'Ocultar tras (segundos sin usarla)',
                    desc = 'Cuando se abrió sola. 0 = no se oculta.',
                    order = 2.06, min = 0, max = 120, step = 5,
                    get = function() local b = DF.Botin and DF.Botin.Ajustes(); return b and b.cierre or 30 end,
                    set = function(_, v) DF.Botin.Cambiar('cierre', v) end,
                },
                ventanaDespojo = {
                    type = 'toggle',
                    name = 'Ventana de botín moderna (necesita /reload)',
                    desc = 'Cambia la ventana del juego al despojar por una lista con iconos grandes y nombres en el color de su calidad. Se mueve arrastrándola.',
                    width = 'full',
                    order = 2.1,
                    get = function() local d = DF.Despojo and DF.Despojo.Ajustes(); return d and d.ventana end,
                    set = function(_, v) DF.Despojo.Cambiar('ventana', v and true or false) end,
                },
                barrasTirada = {
                    type = 'toggle',
                    name = 'Barras de tirada modernas (necesita /reload)',
                    desc = 'Necesidad, codicia, desencantar y pasar en una barra con el tiempo y cuántos eligieron cada cosa. Se mueven arrastrándolas.',
                    width = 'full',
                    order = 2.2,
                    get = function() local d = DF.Despojo and DF.Despojo.Ajustes(); return d and d.tiradas end,
                    set = function(_, v) DF.Despojo.Cambiar('tiradas', v and true or false) end,
                },
                abrir = {
                    type = 'execute',
                    name = 'Ver historial',
                    desc = 'También con /loot o /botin',
                    order = 3,
                    disabled = function() return not DF.Botin end,
                    func = function() DF.Botin.Abrir(true) end,
                },
            },
        },
        textos = {
            type = 'group',
            inline = true,
            name = 'Textos de vida y poder',
            order = 3,
            args = {
                abreviar = {
                    type = 'toggle',
                    name = 'Abreviar números (24,5 K en vez de 24512)',
                    width = 'full',
                    order = 1,
                    get = function() return DF.Textos and DF.Textos.Ajustes().abreviar end,
                    set = function(_, v)
                        if not DF.Textos then return end
                        DF.Textos.Ajustes().abreviar = v
                        DF.Textos.ActualizarTodo()
                    end,
                },
                nota = {
                    type = 'description',
                    name = 'Qué se muestra en cada marco (valor, porcentaje o ambos) se elige en el modo edición al seleccionar el marco.',
                    order = 2
                }
            }
        }
    }
}


-----------------------------------
-- Menú ordenado: menos secciones y cada cosa donde se busca.
-- Lo que se mueve o cambia de tamaño (posición, escala, textos de cada marco)
-- queda en el modo edición; aquí, lo que no se puede ver arrastrando.

-- Pasa opciones de una sección a otra (con un título encima) y borra la vacía
local function Juntar(destino, desde, titulo, orden)
    local g, d = options.args[desde], options.args[destino]
    if not g or not d then return end
    if titulo then d.args['titulo_' .. desde] = { type = 'header', name = titulo, order = orden } end
    for clave, opcion in pairs(g.args) do
        opcion.order = orden + (opcion.order or 1) / 100
        d.args[desde .. '_' .. clave] = opcion
    end
    options.args[desde] = nil
end

-- Ajustes de un módulo (marcos de unidad, barra de lanzamiento) y su "aplicar"
local function Modulo(nombre)
    local ok, m = pcall(DF.GetModule, DF, nombre, true)
    if ok and m then return m end
end
local function Perfil(nombre)
    local espacio = DF.db and DF.db:GetNamespace(nombre, true)
    return espacio and espacio.profile
end
local function Aplicar(nombre)
    local m = Modulo(nombre)
    if m and m.ApplySettings then pcall(m.ApplySettings) end
end
-- Una sola casilla: color de clase en jugador, objetivo, foco y sus objetivos
local UNIDADES_COLOR = { 'player', 'target', 'focus' }
local colorDeClase = {
    type = 'toggle', width = 'full', order = 1.1,
    name = 'Color de clase en la barra de vida',
    desc = 'La barra de vida de jugador, objetivo, foco, objetivo del objetivo y objetivo del foco toma el color de la clase (solo jugadores).',
    disabled = function() return not Perfil('Unitframe') end,
    get = function()
        local p = Perfil('Unitframe')
        if not p then return false end
        for _, u in ipairs(UNIDADES_COLOR) do
            if p[u] and p[u].classcolor then return true end
        end
        return false
    end,
    set = function(_, v)
        local p = Perfil('Unitframe')
        if not p then return end
        for _, u in ipairs(UNIDADES_COLOR) do
            if p[u] then p[u].classcolor = v and true or false end
        end
        -- Solo se repintan las barras (ApplySettings movería los marcos del modo edición)
        local m = Modulo('Unitframe')
        if m and m.ColorearVida then m.ColorearVida() end
    end,
}

options.args.unidades = {
    type = 'group', inline = true, name = 'Marcos de unidad', order = 2.5,
    args = {
        activar = {
            type = 'toggle', width = 'full', order = 0.01,
            name = 'Marcos de jugador, objetivo y foco estilo Retail (necesita /reload)',
            get = function() return DF:GetModuleEnabled('Unitframe') end,
            set = function(_, v) DF:SetModuleEnabled('Unitframe', v) end,
        },
        editar = {
            type = 'execute', order = 0.5, name = 'Abrir el modo edición',
            desc = 'Lugar, tamaño y qué texto muestra cada marco (valor, porcentaje o ambos): selecciona el marco en el modo edición. También con /editar.',
            func = function() DF.EditMode:Abrir() end,
        },
        colorDeClase = colorDeClase,
        tituloLanzamiento = { type = 'header', name = 'Barra de lanzamiento', order = 3 },
        lanzamiento = {
            type = 'toggle', width = 'full', order = 3.1,
            name = 'Barra de lanzamiento estilo Retail (necesita /reload)',
            get = function() return DF:GetModuleEnabled('Castbar') end,
            set = function(_, v) DF:SetModuleEnabled('Castbar', v) end,
        },
        decimales = {
            type = 'range', order = 3.2, min = 0, max = 3, step = 1,
            name = 'Decimales del tiempo restante',
            disabled = function() return not Perfil('Castbar') end,
            get = function() local p = Perfil('Castbar'); return p and p.preci or 1 end,
            -- La barra lo lee al lanzar (ApplySettings la movería del lugar del modo edición)
            set = function(_, v) local p = Perfil('Castbar'); if p then p.preci = v end end,
        },
        decimalesTotal = {
            type = 'range', order = 3.3, min = 0, max = 3, step = 1,
            name = 'Decimales del tiempo total',
            disabled = function() return not Perfil('Castbar') end,
            get = function() local p = Perfil('Castbar'); return p and p.preciMax or 1 end,
            set = function(_, v) local p = Perfil('Castbar'); if p then p.preciMax = v end end,
        },
    },
}
Juntar('unidades', 'textos', 'Textos de vida y poder', 2)
options.args.unidades.args.textos_nota = nil
Juntar('unidades', 'grupos', 'Marcos de grupo y banda', 4)
options.args.unidades.args.grupos_editar = nil
options.args.unidades.args.grupos_nota = {
    type = 'description', order = 4.9,
    name = 'El lugar, el tamaño de la ventana y de los cuadros y el resto de sus opciones se cambian en el modo edición, al hacer clic en el marco.',
}

-- General: también el aspecto de las ventanas y el botón del minimapa
Juntar('general', 'apariencia', 'Aspecto de las ventanas', 3)
Juntar('general', 'centro', 'Botón del minimapa', 4)
options.args.general.args.nota = nil

-- Talentos y profesiones en una sola sección
options.args.ventanas = { type = 'group', inline = true, name = 'Personaje, hechizos, talentos y profesiones', order = 2.75, args = {} }
Juntar('ventanas', 'personaje', 'Personaje', 1)
Juntar('ventanas', 'hechizos', 'Libro de hechizos', 2)
Juntar('ventanas', 'talentos', 'Talentos', 3)
Juntar('ventanas', 'profesiones', 'Profesiones', 4)
Juntar('ventanas', 'dialogo', 'Diálogo y misiones de los NPC', 5)

-- Chat: el chat corto y el chat del addon juntos
options.args.chat.args.modulo = {
    type = 'toggle', width = 'full', order = 2,
    name = 'Chat estilo Retail (necesita /reload)',
    desc = 'Pestañas, fuente y botones del chat del addon. El tamaño y el lugar de cada ventana se cambian en el modo edición.',
    get = function() return DF:GetModuleEnabled('Chat') end,
    set = function(_, v) DF:SetModuleEnabled('Chat', v) end,
}

-- Casa de subastas (Modules\Subastas*.lua)
options.args.subastas = {
    type = 'group', inline = true, name = 'Casa de subastas', order = 2.765,
    args = {
        activado = {
            type = 'toggle', width = 'full', order = 1,
            name = 'Usar la casa de subastas de Retail UI',
            desc = 'Comprar, vender y seguir tus subastas y pujas con el aspecto de Retail: resultados por objeto, precio por unidad y precio sugerido. Desactívalo para volver a la ventana original del juego.',
            disabled = function() return not DF.Subastas end,
            get = function() local a = DF.Subastas and DF.Subastas.Ajustes(); return a and a.activado or false end,
            set = function(_, v) DF.Subastas.Cambiar('activado', v and true or false) end,
        },
        escala = {
            type = 'range', order = 2, name = 'Tamaño de la ventana',
            min = 0.6, max = 1.3, step = 0.05, isPercent = true,
            disabled = function() return not DF.Subastas end,
            get = function() local a = DF.Subastas and DF.Subastas.Ajustes(); return a and a.escala or 1 end,
            set = function(_, v) DF.Subastas.Cambiar('escala', v) end,
        },
    },
}

-- Ventana social (Modules\Social*.lua)
options.args.social = {
    type = 'group', inline = true, name = 'Ventana social', order = 2.755,
    args = {
        activado = {
            type = 'toggle', width = 'full', order = 1,
            name = 'Amigos, quién, hermandad, banda y canales como en Retail',
            desc = 'La ventana de la tecla O. Desactívalo para volver a la ventana clásica.',
            disabled = function() return not DF.Social end,
            get = function() return DF.Social and DF.Social.Activo() or false end,
            set = function(_, v) DF.Social.Cambiar(v) end,
        },
    },
}

-- Vendedor (Modules\Vendedor.lua y VendedorChatarra.lua)
local function OpcionVendedor(campo, orden, nombre, desc)
    return {
        type = 'toggle', width = 'full', order = orden, name = nombre, desc = desc,
        disabled = function() return not DF.Vendedor or (campo ~= 'activado' and not DF.Vendedor.Activo()) end,
        get = function() local a = DF.Vendedor and DF.Vendedor.Ajustes(); return a and a[campo] or false end,
        set = function(_, v) DF.Vendedor.Cambiar(campo, v) end,
    }
end
options.args.vendedor = {
    type = 'group', inline = true, name = 'Vendedor', order = 2.76,
    args = {
        activado = OpcionVendedor('activado', 1, 'Mejorar la ventana del vendedor (necesita /reload)',
            'Desactívalo para dejar la ventana del vendedor como la trae el juego.'),
        aspecto = OpcionVendedor('aspecto', 2, 'Aspecto de Retail (necesita /reload)',
            'Marco, casillas y botones como en Retail. Sin esto quedan la ventana clásica, la rueda y el botón de la chatarra.'),
        rueda = OpcionVendedor('rueda', 3, 'Pasar de página con la rueda del ratón'),
        chatarra = OpcionVendedor('chatarra', 4, 'Botón para vender la chatarra',
            'Vende los objetos grises y los que hayas marcado arrastrándolos al botón. Si usas el addon Scrap, sale el suyo.'),
        vaciar = {
            type = 'execute', order = 5, name = 'Olvidar lo marcado a mano',
            desc = 'Quita todas las marcas de chatarra de este personaje: vuelve a venderse solo lo gris.',
            disabled = function() return not DF.Chatarra or next(DF.Vendedor.Marcas()) == nil end,
            confirm = true, confirmText = '¿Quitar todas las marcas de chatarra de este personaje?',
            func = function() DF.Chatarra.Vaciar() end,
        },
    },
}

-- El menú principal (el parámetro "options" de RegisterModuleOptions es otra tabla)
local principal = options

-- Las opciones de los módulos traían posición y tamaño, que ahora se manejan en el
-- modo edición: se quitan para no tener dos lugares que se pisan. El resto, en español.
local QUITAR = {
    scale = true, x = true, y = true, sizeX = true, sizeY = true,
    override = true, anchor = true, anchorParent = true, configSize = true, configPos = true,
}
local TRADUCIR = {
    ['Enable'] = 'Activar',
    ['Defaults'] = 'Valores predeterminados',
    ['class color'] = 'Color de clase',
    ['Player'] = 'Jugador',
    ['Target'] = 'Objetivo',
    ['Focus'] = 'Foco',
    ['Config - Player'] = 'Barra del jugador',
    ['Precision (time left)'] = 'Decimales del tiempo restante',
    ['Precision (time max)'] = 'Decimales del tiempo total',
    ['reloads UI'] = 'Recarga la interfaz',
    ['Sets Config to default values'] = 'Vuelve todo a los valores predeterminados',
    ['Enable classcolors for the healthbar'] = 'Pinta la barra de vida del color de la clase',
    ['PlayerframeDesc'] = 'Marco del jugador',
}
local NOMBRES = { Castbar = 'Barra de lanzamiento', Unitframe = 'Marcos de unidad', Chat = 'Chat' }

local function Traducir(texto)
    if type(texto) ~= 'string' then return texto end
    local modulo = texto:match('^RetailUI %- (.+)$')
    if modulo then return 'RetailUI - ' .. (NOMBRES[modulo] or modulo) end
    if TRADUCIR[texto] then return TRADUCIR[texto] end
    -- Descripciones con el valor predeterminado agregado al final
    for ingles, espanol in pairs(TRADUCIR) do
        if texto:sub(1, #ingles) == ingles then return espanol .. texto:sub(#ingles + 1) end
    end
    return texto
end

local function Limpiar(t)
    t.name = Traducir(t.name)
    t.desc = Traducir(t.desc)
    if not t.args then return end
    local quitados = false
    for clave, opcion in pairs(t.args) do
        if QUITAR[clave] then
            t.args[clave] = nil
            quitados = true
        elseif type(opcion) == 'table' then
            Limpiar(opcion)
        end
    end
    -- Un título sin nada debajo sobra
    local hayOpciones = false
    for _, opcion in pairs(t.args) do
        if opcion.type ~= 'header' and opcion.type ~= 'execute' and opcion.type ~= 'description'
            and (opcion.order or 0) >= 100 then
            hayOpciones = true
        end
    end
    if not hayOpciones and t.args.config and t.args.config.type == 'header' then t.args.config = nil end
    if quitados then
        t.args.notaEdicion = {
            type = 'description',
            name = '\nLa posición y el tamaño se cambian en el modo edición (/editar).',
            order = 99
        }
    end
end

-----------------------------------
-- Correo (Modules\Correo.lua y CorreoAbrir.lua)
local function OpcionCorreo(campo, orden, nombre, desc)
    return {
        type = 'toggle', width = 'full', order = orden, name = nombre, desc = desc,
        disabled = function() return not DF.Correo or (campo ~= 'activado' and not DF.Correo.Activo()) end,
        get = function() local a = DF.Correo and DF.Correo.Ajustes(); return a and a[campo] or false end,
        set = function(_, v) DF.Correo.Cambiar(campo, v) end,
    }
end
options.args.correo = {
    type = 'group', inline = true, name = 'Correo', order = 2.77,
    args = {
        activado = OpcionCorreo('activado', 1, 'Usar el correo de Retail UI (necesita /reload)',
            'La bandeja de entrada, enviar y la carta abierta con el aspecto de Retail. Desactívalo para volver a la ventana original del juego.'),
        abrirTodo = OpcionCorreo('abrirTodo', 2, 'Botón para abrir todas las cartas',
            'Recoge el dinero y los objetos de una en una. Nunca toca las cartas contra reembolso, y se detiene si se llenan las bolsas.'),
    },
}

-----------------------------------
-- Banco de hermandad (Modules\BancoHermandad.lua)
options.args.bancoHermandad = {
    type = 'group', inline = true, name = 'Banco de hermandad', order = 2.78,
    args = {
        activado = {
            type = 'toggle', width = 'full', order = 1, name = 'Usar el banco de hermandad de Retail UI',
            desc = 'Con las casillas y el buscador de la mochila, por pestaña o todas juntas. Desactívalo para volver a la ventana original del juego.',
            disabled = function() return not DF.BancoHermandad end,
            get = function() return DF.BancoHermandad and DF.BancoHermandad.Activo() or false end,
            set = function(_, v) DF.BancoHermandad.Cambiar('activado', v and true or false) end,
        },
        columnasTodas = {
            type = 'range', order = 2, name = 'Columnas con todas las pestañas', min = 14, max = 28, step = 1,
            desc = 'Cuántas columnas usar al juntar todas las pestañas. Si no caben junto a la mochila, se ponen menos.',
            disabled = function() return not (DF.BancoHermandad and DF.BancoHermandad.Activo()) end,
            get = function() local a = DF.BancoHermandad and DF.BancoHermandad.Ajustes(); return a and a.columnasTodas or 28 end,
            set = function(_, v) DF.BancoHermandad.Cambiar('columnasTodas', v) end,
        },
    },
}

-----------------------------------
-- Instructor (Modules\Instructor.lua)
options.args.instructor = {
    type = 'group', inline = true, name = 'Instructor', order = 2.79,
    args = {
        activado = {
            type = 'toggle', width = 'full', order = 1, name = 'Usar la ventana del instructor de Retail UI (necesita /reload)',
            desc = 'Lista con icono, requisitos y coste, el siguiente rango arriba y la barra de la profesión. Desactívalo para volver a la ventana original del juego; los filtros quedan como los tenías.',
            disabled = function() return not DF.Instructor end,
            get = function() return DF.Instructor and DF.Instructor.Activo() or false end,
            set = function(_, v) DF.Instructor.Cambiar(v) end,
        },
    },
}

-----------------------------------
-- Pestañas desplegables: cada sección va en su propia página del menú (bajo
-- "Retail UI by Ryuk"), con su Activado arriba y su propio Restablecer.

-- espacios: los ajustes guardados que borra Restablecer; activar: su opción de encender o apagar
local SECCIONES = {
    { clave = 'general', espacios = { 'Escala', 'Seguimiento', 'Apariencia', 'Centro' } },
    { clave = 'unidades', espacios = { 'Unitframe', 'Castbar', 'Textos' }, activar = 'activar',
        restablecer = function() if DF.Grupos then DF.Grupos.Restablecer() end end },
    { clave = 'mochila', espacios = { 'Bolsas' }, activar = 'unica' },
    { clave = 'mapa', espacios = { 'Mapa' }, activar = 'activado' },
    { clave = 'chat', espacios = { 'ChatCorto', 'Chat' }, activar = 'corto' },
    { clave = 'ventanas', espacios = { 'Personaje', 'Talentos', 'Hechizos', 'Contraida', 'Profesiones', 'Dialogo', 'OrdenVentanas', 'Probador' } },
    { clave = 'social', espacios = { 'Social' }, activar = 'activado' },
    { clave = 'subastas', espacios = { 'Subastas' }, activar = 'activado' },
    { clave = 'vendedor', espacios = { 'Vendedor' }, activar = 'activado' },
    { clave = 'correo', espacios = { 'Correo' }, activar = 'activado' },
    { clave = 'bancoHermandad', espacios = { 'BancoHermandad' }, activar = 'activado' },
    { clave = 'instructor', espacios = { 'Instructor' }, activar = 'activado' },
    { clave = 'medidor', espacios = { 'Medidor' }, activar = 'medidor' },
    { clave = 'botin', espacios = { 'Botin', 'Despojo' }, activar = 'activado' },
}

StaticPopupDialogs['DF_SECCION_RECARGAR'] = {
    text = 'Se restableció "%s".\nPara que todo quede como al principio hay que recargar la interfaz. ¿Recargar ahora?',
    button1 = 'Recargar',
    button2 = 'Después',
    OnAccept = function() ReloadUI() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

local function Restablecer(sec, nombre)
    if sec.restablecer then
        sec.restablecer()
        print('|cff1784d1Retail UI|r: ' .. nombre .. ' volvió a como viene.')
    end
    if sec.espacios then
        for _, n in ipairs(sec.espacios) do
            local espacio = DF.db and DF.db:GetNamespace(n, true)
            if espacio then espacio:ResetProfile() end
        end
        StaticPopup_Show('DF_SECCION_RECARGAR', nombre)
    end
    local registro = LibStub('AceConfigRegistry-3.0')
    if registro.NotifyChange then registro:NotifyChange('RetailUI') end
end

-- Prepara una sección: deja de ir en línea, su Activado arriba y su botón Restablecer.
-- (Se anota aparte: la librería de opciones rechaza claves que no conoce y deja la página en blanco)
local preparadas = {}
local function PrepararSeccion(sec)
    local g = options.args[sec.clave]
    if not g or preparadas[g] then return g end
    preparadas[g] = true
    g.inline = nil
    local activar = sec.activar and g.args[sec.activar]
    if activar then
        activar.order = 0.01
        activar.width = 'full'
    end
    if sec.espacios or sec.restablecer then
        g.args.dfRestablecer = {
            type = 'execute',
            name = 'Restablecer',
            desc = 'Vuelve todas las opciones de esta sección a como vienen.',
            order = 0.02,
            confirm = true,
            confirmText = '¿Volver "' .. g.name .. '" a como viene?',
            func = function() Restablecer(sec, g.name) end,
        }
        g.args.dfSeparador = { type = 'header', name = '', order = 0.03 }
    end
    return g
end

local registradas = {}
local function RegistrarSecciones()
    local dialogo = LibStub('AceConfigDialog-3.0')
    for _, sec in ipairs(SECCIONES) do
        local g = PrepararSeccion(sec)
        if g and not registradas[sec.clave] then
            registradas[sec.clave] = true
            DF.optFrames[sec.clave] = dialogo:AddToBlizOptions('RetailUI', g.name, 'Retail UI by Ryuk', sec.clave)
        end
    end
    if not registradas.perfiles then
        registradas.perfiles = true
        dialogo:AddToBlizOptions('RetailUI_Profiles', 'Perfiles', 'Retail UI by Ryuk')
    end
end
DF.RegistrarSecciones = RegistrarSecciones

-- Lo que se elige en Perfiles vale para todo Retail UI: los marcos de grupo y banda
-- y el medidor (Recount) guardan aparte, así que siguen el mismo perfil.
-- Los módulos leen su perfil al cargar: después de cambiarlo se pide recargar.
function DF.EnlazarPerfiles()
    local base = DF.db
    if not base or not base.RegisterCallback or DF.perfilesEnlazados then return end
    DF.perfilesEnlazados = true
    local function Otras()
        local lista = {}
        local cr = _G.CompactRaidFrame
        if cr and cr.db then lista[#lista + 1] = cr.db end
        local rc = _G.Recount
        if rc and rc.db and rc.db ~= base then lista[#lista + 1] = rc.db end
        return lista
    end
    local function Recargar() StaticPopup_Show('RETAILUI_RECARGAR') end
    local avisos = {}
    function avisos.OnProfileChanged(_, _, nombre)
        for _, d in ipairs(Otras()) do pcall(d.SetProfile, d, nombre) end
        Recargar()
    end
    function avisos.OnProfileCopied(_, _, desde)
        for _, d in ipairs(Otras()) do pcall(d.CopyProfile, d, desde, true) end
        Recargar()
    end
    function avisos.OnProfileReset()
        for _, d in ipairs(Otras()) do pcall(d.ResetProfile, d) end
        Recargar()
    end
    function avisos.OnProfileDeleted(_, _, nombre)
        for _, d in ipairs(Otras()) do pcall(d.DeleteProfile, d, nombre, true) end
    end
    for evento, fn in pairs(avisos) do base.RegisterCallback(avisos, evento, fn) end
end

function DF:SetupOptions()
    self.optFrames = {}
    LibStub('AceConfigRegistry-3.0'):RegisterOptionsTable('RetailUI', options)
    options.args.acerca.inline = nil
    -- La página principal: presentación y enlaces; las secciones van debajo, desplegables
    self.optFrames['RetailUI'] =
        LibStub('AceConfigDialog-3.0'):AddToBlizOptions('RetailUI', 'Retail UI by Ryuk', nil, 'acerca')

    local profiles = LibStub('AceDBOptions-3.0'):GetOptionsTable(self.db)
    profiles.order = 666
    LibStub('AceConfig-3.0'):RegisterOptionsTable('RetailUI_Profiles', profiles)
    DF.EnlazarPerfiles()
    -- Las secciones se registran al entrar, cuando ya están las de todos los módulos
    local f = CreateFrame('Frame')
    f:RegisterEvent('PLAYER_LOGIN')
    f:SetScript('OnEvent', function(yo)
        yo:UnregisterAllEvents()
        RegistrarSecciones()
    end)
end

function DF:RegisterModuleOptions(name, options)
    --self:Print('RegisterModuleOptions()', name, options)
    Limpiar(options)
    moduleOptions[name] = options
    -- function AceConfigDialog:AddToBlizOptions(appName, name, parent, ...)
    -- Todo en un solo menú: las opciones del módulo van dentro del menú principal
    local opciones = principal
    local ACTIVAR = { Castbar = 'Usar la barra de lanzamiento del addon', Unitframe = 'Usar los marcos de unidad del addon', Chat = 'Usar el chat del addon' }
    local ORDEN = { Unitframe = 2.8, Castbar = 2.9 }
    local propias = moduleOptions[name]
    if propias.args.toggle then
        propias.args.toggle.name = (ACTIVAR[name] or 'Activar') .. ' (necesita /reload)'
        propias.args.toggle.width = 'full'
    end
    -- Marcos de unidad, barra de lanzamiento y chat ya tienen sus opciones en el menú
    -- (secciones Marcos de unidad y Chat); las de otros módulos van en su propia sección
    local YA = { Unitframe = true, Castbar = true, Chat = true }
    if not YA[name] then
        opciones.args['modulo' .. name] = {
            type = 'group', inline = true, name = NOMBRES[name] or name,
            order = ORDEN[name] or 3.5, args = propias.args,
        }
    end
    local registro = LibStub('AceConfigRegistry-3.0')
    if registro.NotifyChange then registro:NotifyChange('RetailUI') end
end

function DF:RegisterSlashCommands()
    self:RegisterChatCommand('df', 'SlashCommand')
    self:RegisterChatCommand('retailui', 'SlashCommand')
end

function DF:SlashCommand(msg)
    --self:Print('Slash: ' .. msg)
    InterfaceOptionsFrame_OpenToCategory(self.optFrames['RetailUI'])
    InterfaceOptionsFrame_OpenToCategory(self.optFrames['RetailUI'])
end
