# Retail UI by Ryuk

Interfaz al estilo del WoW actual (Retail) para el cliente **3.3.5a (Wrath of the Lich King)**, totalmente en español.

- YouTube: [@Dryuk](https://www.youtube.com/@Dryuk)
- GitHub: [RyukDamon](https://github.com/RyukDamon)

> Proyecto en pruebas. Si encuentras un error, avísame (más abajo explico cómo).

---

## Instalación

1. Descarga el archivo `RetailUI-v1.1.zip` (o el de la versión más nueva) desde la sección **Releases** del repositorio.
2. Descomprímelo **dentro de** `World of Warcraft\Interface\AddOns\`.
   Quedan dos carpetas, las dos hacen falta:
   - `Interface\AddOns\RetailUI\RetailUI.toc`
   - `Interface\AddOns\RetailUI_Partes\RetailUI_Partes.toc` (guarda qué partes apagas desde el menú, como el minimapa o las barras de Retail)
3. Entra al juego y, en la pantalla de personajes, revisa en **AddOns** que estén activados **Retail UI by Ryuk** y **Retail UI - Partes**.

Para actualizar: borra las dos carpetas viejas y descomprime el zip nuevo igual que la primera vez. Tus ajustes se guardan aparte (en la carpeta `WTF`), no se pierden.

> Si en vez del zip de Releases usas el botón verde **Code → Download ZIP**, tendrás que armarlo a mano: la carpeta `RetailUI-main` se renombra a `RetailUI`, y la carpeta `RetailUI\Extras\RetailUI_Partes` se copia aparte en `AddOns`. Es más fácil usar el zip de Releases.

Si tenías una versión anterior en una carpeta llamada `DragonflightUI`, bórrala: si quedan las dos, chocan entre sí.

---

## Qué incluye

- **Barras de acción, minimapa, marcos de unidad, barra de lanzamiento, micromenú y bolsas** al estilo Retail.
- **Marcos de grupo y banda** al estilo Retail, cada uno con su lugar, tamaño de ventana, tamaño de cuadros y opciones propias desde el modo edición.
- **Mochila unificada** con buscador (profesiones, casillas del personaje, conjuntos y `,` `&` `!`), monedas, llavero, brillo por calidad y nivel de objeto.
- **Banco de hermandad** con las casillas y el buscador de la mochila, por pestaña o con todas las que puedes ver juntas, y sus permisos, registros, información y dinero. Se apaga en `/df`.
- **Mapa en ventana** como en Retail: lista de misiones integrada, buscador, filtros, zoom con la rueda, puntos de mazmorras, transportes, servicios y NPC de las capitales.
- **Mapas de mazmorras y bandas** con los jefes numerados y sus retratos de la Guía de aventura (incluidas las 50 de Clásico y BC con sus pisos). Cada jefe tiene su página con **botín** por dificultad (con marca BiS para tu clase y rol), **habilidades** por rol e **imagen** del jefe.
- **Monturas y mascotas**: ventana aparte del personaje, como la de Retail, con la lista y su buscador, el modelo 3D y el botón para montar o invocar; los iconos se arrastran a la barra. Se abre con su botón del micromenú, con Mayús+P (también el cazador y el brujo: su mascota de combate está en Personaje y en el botón de esta ventana) o con `/monturas` y `/mascotas`.
- **Ventana social** (tecla **O**) como la de Retail: amigos e ignorados, quién, hermandad (chat, lista con ficha de cada miembro, información y registro), banda (grupos que se cambian arrastrando, comprobar listos y bandas guardadas) y canales de chat. Se apaga en `/df`.
- **Probador** como el de Retail: la ventana de probarse equipo se gira arrastrando y se acerca con la rueda, con el fondo de tu clase y la lista de piezas, que se quitan y se reponen con un clic. Se apaga en `/df`.
- **Vista previa de monturas y mascotas**: Ctrl+clic en su objeto las enseña en el probador, como en Retail. Solo se ven en 3D las criaturas que tu cliente ya conoce; del resto sale el icono.
- **Guía de aventuras** (en construcción): ventana con las mazmorras y bandas de Clásico, BC y Rasganorte en tarjetas, como la de Retail; cada una tiene su página con los jefes, la ilustración, la descripción y «Mostrar mapa». Va en la misma ventana que el mapa: se abre con Mayús+J o con el botón del libro, al costado.
- **Vendedor** con el aspecto de Retail: la rueda del ratón pasa de página y un botón vende la chatarra (los objetos grises y los que marques arrastrándolos al botón) y dice cuánto ganaste.
- **Instructor** (profesiones, clase, montar y armas) con el aspecto de Retail: cada fila con su icono, lo que pide (en rojo lo que falta) y su coste, el siguiente rango de la profesión arriba, la barra de habilidad y los filtros. Se apaga en `/df`.
- **Casa de subastas**: una sola ventana con el aspecto de Retail. En Comprar, los resultados se agrupan por objeto con su precio más bajo por unidad; al comprar o pujar se ve el total y se comprueba que la subasta sigue siendo la misma. En Vender se elige el objeto desde las bolsas (también con clic derecho), se ven los precios de los demás y se propone uno justo por debajo del más barato, sin rebajar tus propias subastas. En Subastas están las tuyas y tus pujas: se cancela o se vuelve a pujar de una en una, y «Comprobar precios» dice dónde vende alguien más barato. Se apaga en `/df`.
- **Seguimiento de misiones** al estilo Retail.
- **Ventana de botín** moderna, **barras de tirada** y **historial de botín** por jefe (con base de datos de jefes y objetos).
- **Medidor de combate** (daño, sanación, interrupciones y disipaciones), con combates guardados, total, detalle por hechizo y compartir en el chat.
- **Chat**: canales reducidos a `[7.] [Nombre]: mensaje`, logos de Horda y Alianza en lugar de `[H]` y `[A]`, emojis en lugar de las caritas, mensajes repetidos ocultos durante los minutos que elijas y **Enter + flecha arriba** para recuperar y editar lo que enviaste.
- **Personaje** (tecla **C**): equipo en fichas con nombre, nivel, encantamiento y gemas en su color, en tres vistas (también una contraída, del ancho de una página); modelo 3D con el fondo de tu raza, el título (clic para cambiarlo), GearScore y nivel de objeto; munición dentro de la ficha del arma a distancia; estadísticas en secciones plegables, con iconos, explicación al pasar el ratón y resistencias; conjuntos de equipo. Pestañas para el **libro de hechizos** (**P**), los **talentos** (**N**), las monedas (repartidas entre los personajes de la cuenta), las habilidades y la reputación, como en Retail.
- **Mascota de combate** (cazador, brujo y quien tenga mascota): pestaña de Personaje, sin la ventana clásica, con su modelo 3D, nombre, nivel y familia, la felicidad y la experiencia del cazador, atributos, daño y resistencias, y los botones para renombrarla o abandonarla cuando el juego lo permite (fuera de combate). La pestaña solo aparece con la mascota fuera.
- **Inspección** en su propia ventana, al lado de la tuya: equipo en fichas, modelo, hermandad, GearScore y sus talentos (con su código para copiarlos).
- **Libro de hechizos** con el arte y el tamaño de Retail.
- **Diálogo y misiones de los NPC** en una ventana de piedra oscura: la charla, la lista de misiones, el detalle, lo que piden y la recompensa. Se apaga en `/df` y vuelven las ventanas del juego.
- **Correo** con el aspecto de Retail, y un botón que abre todas las cartas y recoge el dinero y los objetos. Las cartas contra reembolso no las toca, y se detiene si se llenan las bolsas. Se apaga en `/df`.
- **Buscador de grupo** como en Retail: mazmorras y JcJ en una sola ventana, con el reloj de la espera y del desertor.
- **Talentos** con los fondos de cada especialización, los tres árboles juntos, glifos (un glifo usado desde las bolsas abre esa página), doble especialización y **códigos para importar/exportar** (formato de la calculadora de Wowhead).
- **Profesiones** con lista de recetas, búsqueda, filtros y materiales.
- **Botón en el minimapa** con las **bandas guardadas de todos tus personajes** (como SavedInstances) y accesos rápidos.
- **Modo edición** para mover las piezas de la interfaz y **escala** general.
- Aspecto **negro** o **dorado**. Todo el arte va dentro del addon: no hace falta ningún parche del cliente (si tienes el de los marcos de piedra, el aspecto negro lo usa).

## Comandos

| Comando | Qué hace |
|---|---|
| `/df` o `/retailui` | Abre las opciones (cada sección es una pestaña desplegable, con su Activado y su Restablecer) |
| `/editar` | Modo edición (mover piezas); también desde el menú del juego (**Esc → Modo edición**) |
| `/escala` | Tamaño de la interfaz |
| `/loot` o `/botin` | Historial de botín |
| `/medidor` | Medidor de combate (`/medidor reiniciar` lo borra) |
| `/personaje` | Ventana de personaje (también con la tecla **C**) |
| `/talentos` | Ventana de talentos (también con la tecla **N**) |
| `/hechizos` | Libro de hechizos (también con la tecla **P**) |
| `/monturas` · `/mascotas` | Ventana de monturas y mascotas de compañía |
| `/social` | Ventana social (también con la tecla **O**) |
| **Ctrl+clic** en una montura o mascota | Vista previa de su modelo (bolsas, chat, vendedor, subastas, botín) |
| `/guia` | Guía de aventuras (también con **Mayús+J**; se cambia en **Esc → Teclas → Retail UI**) |
| `/bandas` o `/rui` | Bandas guardadas de todos tus personajes y accesos |
| `/mochila` | Activa o desactiva la mochila unificada |

---

## Para testers: cómo avisar de un error

1. Activa los errores de Lua: escribe en el chat `/console scriptErrors 1` y luego `/reload`.
2. Cuando aparezca el error, **haz una captura** (tecla Impr Pant) o copia el texto.
3. Abre un aviso en GitHub: pestaña **Issues → New issue** del repositorio, y cuenta:
   - Qué estabas haciendo cuando pasó.
   - El texto del error o la captura.
   - Si usas otros addons que cambien lo mismo (por ejemplo ElvUI, Bagnon, Skada). Recount ya viene incluido: no hace falta instalarlo aparte.
   - Si tu cliente tiene parches extra en la carpeta `Data` (por ejemplo `patch-F.mpq`).
4. Si es algo visual (algo que se ve mal o encimado), con la captura basta.

Si algo se rompe del todo, puedes desactivar una parte desde `/df` o, como último recurso, borrar los ajustes:
`WTF\Account\<TU CUENTA>\SavedVariables\RetailUI.lua` (con el juego cerrado).

---

## Créditos

Retail UI by Ryuk parte del trabajo de otras personas. Todo el mérito de esas partes es suyo:

- **DragonflightUI / Chromie Dragonflight**, de [TheLinuxITGuy](https://github.com/TheLinuxITGuy): la base del addon (barras, minimapa, marcos de unidad, barra de lanzamiento, micromenú).
- **[s0h2x](https://github.com/s0h2x)**: código usado por la base original (pretty_actionbar, pretty_minimap y utilidades de marcos).
- **[yuritsuki](https://github.com/yuritsuki/WoW-DragonflightUI)**: código usado por la base original.
- **CompactRaidFrame**, de **RomanSpector**: marcos de grupo y banda estilo Retail (carpeta `Bandas`).
- **Ace3** (equipo de WowAce): AceAddon, AceDB, AceConfig, AceGUI, AceEvent, AceTimer y demás librerías en `Libs` y `Bandas\Libs`, junto con **LibStub** y **CallbackHandler**.
- **LibHealComm-4.0, LibResComm-1.0, LibGroupTalents-1.0, LibTalentQuery-1.0, AbsorbsMonitor-1.0, LibCUFAuras-1.0, LibBetterBlizzOptions-1.0**: librerías incluidas por CompactRaidFrame, de sus respectivos autores.
- **Recount** v4.0.1 (Cryect, Elsia y colaboradores): va integrado en la carpeta `Recount` con sus librerías (LibGraph-2.0, LibBossIDs-1.0, LibSharedMedia-3.0). Retail UI solo le cambia el aspecto (`Modules\RecountPiel.lua`) y le agrega el botón del historial de batallas. Si tienes el Recount suelto instalado, Retail UI lo desactiva para que no choquen.
- **AtlasLoot Enhanced** y **Deadly Boss Mods (DBM)**: de sus datos se generó la base de jefes y objetos del historial de botín (`Modules\BaseBotin.lua`). El botín de cada jefe por dificultad (`Datos\BotinJefes.lua`) también sale de AtlasLoot (GPL v2).
- La forma de saber si el cliente ya conoce una criatura (un tooltip oculto de la unidad) es la de **_NPCScan**, de Saiket.
- Los fondos del probador por clase (`Textures\Probador`) son arte de Blizzard, extraído por **NewEra**.
- Qué criatura enseña cada objeto de montura o mascota (`Datos\ColeccionesObjetos.lua`) sale del `Spell.dbc` del cliente y de los objetos de [AzerothCore](https://github.com/azerothcore/azerothcore-wotlk) (GPL v2); las listas de [AtlasLoot](https://www.curseforge.com/wow/addons/atlasloot-enhanced) sirvieron para comprobar que no falte ninguno.
- **Blizzard Entertainment**: los retratos de los jefes del mapa (`Textures\Mapa\Jefes`) son los de la Guía de aventura de World of Warcraft (Retail), recortados en redondo con aro dorado; los bustos grandes de la pestaña Imagen (`Textures\Mapa\JefesGrandes`) son los mismos, sin recortar.
- **Quartz** (Nymbia y Nevcairiel): la idea de las barras de daños en el tiempo junto a la barra de lanzamiento (`Modules\Combate.lua`, con código propio).
- **LibInternalCooldowns-1.0** (incluida en SexyCooldown): los datos de qué efecto dispara cada abalorio y encantamiento y su reutilización interna (`Datos\Abalorios.lua`).
- **wowsims/wotlk** (licencia MIT): más abalorios, anillos, armas, reliquias y encantamientos con efecto y sus reutilizaciones (`Datos\Abalorios.lua`).
- **Wowhead**: qué beneficio dispara cada uno de los abalorios y reliquias que faltaban (`Datos\Abalorios.lua`).
- **Blizzard Entertainment**: los fondos de los árboles de talentos (`Textures\Talentos\Fondos`) son los de cada especialización de la ventana de talentos de Retail (la franja con el personaje); los marcos de los nodos (`Textures\Talentos\Nodos`) salen de New Era UI. Los del caballero de la Muerte se bajaron de los archivos del juego.
- **Blizzard Entertainment**: el arte del libro de hechizos (`Textures\Libro`: hojas, cinta, franja de madera, marcos de los iconos, placas y separador) es el del libro de Retail, sacado de New Era UI.
- **Blizzard Entertainment**: los iconos redondos de las profesiones (`Textures\Profesiones`) son los de Retail, sacados de New Era UI.
- **Blizzard Entertainment**: la barra de los jefes y la fila de los objetos de la lista de jefes del mapa (`Textures\Mapa\Guia`) son del Diario de encuentros de la Guía de aventura, sacados de New Era UI.
- **Deadly Boss Mods (DBM)**: las habilidades de cada jefe y el tipo de aviso que da cada una (`Datos\HabilidadesJefes.lua`) se sacaron de sus módulos de jefes; con eso la página del jefe del mapa dice qué le toca a cada rol.
- **Filtro de botín** (`Datos\BotinClases.lua`): a qué clase y rama le sirve cada objeto se calculó con las estadísticas de la base de objetos de **AzerothCore** (`item_template`, GPL v2); para abalorios y reliquias, con **ClassLoot** (Pneumatus), que trae la lista de botín por clase de **Kaliban** (wow-loot.com); la marca «BiS» sale de los equipos por fase de **WoWSims** (wowsims/wotlk, MIT).
- **RyukMonedas**, de Ryuk, basado en FrostWatch, TriumphWatch y ShardWatch, de Auz: el reparto de monedas entre los personajes de la cuenta (`Modules\MonedasCuenta.lua`).
- **RetailUI**, de Dmitriy (licencia MIT): la cabecera, las barras y los botones del seguimiento de misiones (`Textures\Seguimiento`), y las runas, los puntos de combo y los iconos de rol (`Textures\Extra`).
- **DialogUI (WotLK)**, de José López (Sxus) y Bset (licencia MIT): las hojas de pergamino del libro de hechizos (`Textures\Libro`), y el aspecto, los botones y los iconos de la ventana de diálogo y misiones de los NPC (`Textures\Dialogo`; el código de `Modules\Dialogo.lua` es propio).
- **New Era UI**, de Ashgaroth: referencia de aspecto del mapa; de allí salen las texturas del registro de misiones de Retail que usa el panel del mapa (`Textures\Mapa`), y el borde de metal y los recuadros interiores de las ventanas (`Textures\Marco`); todo es arte de Blizzard.
- **ModernMapMarkers**, de Drakensangs: las posiciones de las entradas de mazmorras y bandas, los jefes de mundo y los transportes del mapa (`Datos\MapaPuntos.lua`). Los iconos de los puntos del mapa (`Textures\Mapa\Puntos`) son arte de Blizzard sacado de New Era UI.
- **AtlasMajorCities Enhanced** (GPL v2), complemento de Atlas: los nombres, títulos y posiciones de los NPC de las capitales (`Datos\NPCsCiudades.lua`).
- **Atlas** (GPL v2), de Dan Gilbert y su equipo: la lista numerada de jefes de cada mazmorra y banda (`Datos\Jefes.lua`). Las posiciones de los jefes en el mapa son de **wotlkdb.com**.
- **Wowhead**: el formato de los códigos de talentos es el de su calculadora de WotLK.
- **Blizzard Entertainment**: el arte del Buscador de grupo (`Textures\Buscador`: columna azul, botones rojos, pestañas, roles, filas de JcJ y columna de honor) es el de la ventana del Buscador de grupo de Retail, sacado de New Era UI y de los archivos del juego (**wago.tools**); las medidas y la disposición siguen el código de la interfaz de Blizzard publicado en **wow-ui-source** (Gethe).
- **Blizzard Entertainment**: el arte de la casa de subastas (`Textures\Subastas`) es el de Retail, sacado de New Era UI, de Ashgaroth.
- **Auctionator**, de plusmouse y Borjamacare: la idea de leer todas las páginas de un objeto y comparar por precio por unidad en la casa de subastas (`Modules\Subastas*.lua`, con código propio).
- Imágenes de cuerpo entero de los jefes (`Textures\Jefes3D`): miniaturas 3D de Wowhead; los modelos son de Blizzard. Las de la Ciudadela de la Corona de Hielo (la banda y sus tres mazmorras) y la de Zuramat (El Bastión Violeta) son figuras generadas con IA a partir de los personajes de Blizzard, y de ellas salen también sus retratos del mapa, la lista y la Guía. Las de las demás mazmorras de Rasganorte son capturas del visor de modelos 3D de Wowhead, con el fondo quitado. Las alas de Svala Tumbapena salen de una imagen de las Gemelas Val'kyr (arte de Blizzard). El botín y las habilidades que faltaban (`Datos\BotinAzeroth.lua`) salen de la base de datos de [AzerothCore](https://github.com/azerothcore/azerothcore-wotlk) (GPL v2). El fondo de banda (`Textures\Guia\Fondos`) es de Retail, vía wago.tools.
- Retratos, habilidades y botín de jefes que faltaban (`Datos\JefesExtra.lua`): de RetailJournal335.
- **Blizzard Entertainment**: el arte de la Guía de aventuras (`Textures\Guia`: tarjetas, ilustraciones, fondos, el libro y la hoja del diario) es el de Retail, sacado de New Era UI y de los archivos del juego (**wago.tools**), igual que los nombres y descripciones de las mazmorras (`Datos\Guia.lua`).
- **Twemoji** ([jdecked/twemoji](https://github.com/jdecked/twemoji), licencia CC-BY 4.0): los emojis del chat (`Textures\Chat\Emoji`), tomados ya convertidos de New Era UI, de Ashgaroth, del que sale también la idea.
- **Blizzard Entertainment**: los logos de la Horda y la Alianza del chat (`Textures\Chat`) son los de la ventana de JcJ de Retail, sacados de New Era UI.
- **Blizzard Entertainment**: el pergamino de la bandeja de entrada (`Textures\Correo`) es el de Retail, sacado de los archivos del juego (**wago.tools**); las medidas de la ventana y la forma de abrir todas las cartas siguen a las de su interfaz.
- **Scrap**, de Jaliborc (João Cardoso): la idea del botón que vende la chatarra y de marcar objetos arrastrándolos a él (`Modules\VendedorChatarra.lua`, con código propio).
- **Blizzard Entertainment**: el arte de la ventana del vendedor (`Textures\Vendedor`: casillas, placas, flechas, franja e iconos de reparar y vender) es el de Retail, sacado de New Era UI, igual que las medidas.
- **Blizzard Entertainment**: el arte de la ventana del instructor (`Textures\Instructor`: pergamino y filas) es el de Retail, sacado de New Era UI, de Ashgaroth, igual que algunas medidas.
- **Blizzard Entertainment**: el arte de la ventana social (`Textures\Social`: placa y estandarte de la hermandad, icono del chat y botón de invitar) es el de Retail, sacado de New Era UI. El icono de contactos y la barra azul del nombre están dibujados para el addon imitando los de Retail.
- **Baganator**, de plusmouse: la idea de juntar todas las pestañas del banco de hermandad y la disposición de su ventana (`Modules\BancoHermandad*.lua`, con código propio).
- **ElvUI**: la idea de recuperar los mensajes enviados con las flechas sin pulsar Alt (`Modules\ChatCorto.lua`, con código propio).
- **Blizzard Entertainment**: texturas e iconos del juego.

Todo lo demás (ventana de botín, historial, medidor, talentos, profesiones, mochila, mapa, seguimiento, bandas guardadas, aspecto, modo edición, escala y la traducción al español) es trabajo de **Ryuk**.

World of Warcraft y sus texturas son marcas y propiedad de Blizzard Entertainment. Este es un proyecto de fans, sin fines de lucro.

## Jefes colocados a mano: «Unir jefes.bat»

> Esto es solo para quien edita los mapas: «Unir jefes.bat» y la carpeta `Herramientas` están en el repositorio, no en el zip de Releases. Los jefes ya colocados vienen dentro del addon.

WoW guarda lo que se coloca en el mapa (jefes, entradas, salidas y pasos de piso) por cuenta, y un addon no puede leer las otras cuentas. Para que lo vean todas: salir del personaje o hacer `/reload`, doble clic en **Unir jefes.bat** (carpeta del addon) y `/reload` en el juego. Junta todas las cuentas en `Datos\Jefes.lua`; si dos cuentas colocaron lo mismo, gana la más reciente. Otras instalaciones del juego a unir van en `Herramientas\otras_carpetas.txt`. Necesita Python 3.
