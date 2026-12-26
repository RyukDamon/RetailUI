-- Editor del mapa: ventana para elegir el icono de un jefe que no tiene retrato
-- (clic derecho en el jefe, modo Colocar > «Elegir icono...»).
-- Iconos: los retratos que trae el addon y los iconos del juego de jefes, personajes y
-- criaturas (los de logros del cliente y la lista de iconos de macros, filtrados por nombre), con buscador.
-- Se guarda en Mapa.global.iconos y «Unir jefes.bat» lo pasa a Datos\Jefes.lua (icono = ...).
-- Herramienta de edición: si se quita este archivo, el mapa sigue mostrando los iconos elegidos.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Mapa = DF.Mapa
if not (Mapa and Mapa.RetratoJefe) then return end

local COLUMNAS, FILAS, LADO = 8, 5, 58

-- Iconos del cliente que la lista de macros no trae (jefes, mazmorras, cabezas y criaturas);
-- nombres sacados de los MPQ de idioma del juego 3.3.5, así que existen sin parches
-- (algunos llevan espacios en el nombre, así se llaman los archivos)
local DEL_CLIENTE = {
    'Ability_Hunter_Pet_Bat', 'Ability_Hunter_Pet_Bear', 'Ability_Hunter_Pet_Boar', 'Ability_Hunter_Pet_Cat',
    'Ability_Hunter_Pet_Chimera', 'Ability_Hunter_Pet_CoreHound', 'Ability_Hunter_Pet_Crab',
    'Ability_Hunter_Pet_Crocolisk', 'Ability_Hunter_Pet_Devilsaur', 'Ability_Hunter_Pet_DragonHawk',
    'Ability_Hunter_Pet_Gorilla', 'Ability_Hunter_Pet_Hyena', 'Ability_Hunter_Pet_Moth',
    'Ability_Hunter_Pet_NetherRay', 'Ability_Hunter_Pet_Owl', 'Ability_Hunter_Pet_Raptor',
    'Ability_Hunter_Pet_Ravager', 'Ability_Hunter_Pet_Rhino', 'Ability_Hunter_Pet_Scorpid',
    'Ability_Hunter_Pet_Silithid', 'Ability_Hunter_Pet_Spider', 'Ability_Hunter_Pet_Sporebat',
    'Ability_Hunter_Pet_TallStrider', 'Ability_Hunter_Pet_Turtle', 'Ability_Hunter_Pet_Vulture',
    'Ability_Hunter_Pet_WarpStalker', 'Ability_Hunter_Pet_Wasp', 'Ability_Hunter_Pet_WindSerpent',
    'Ability_Hunter_Pet_Wolf', 'Ability_Hunter_Pet_Worm', 'Achievement_Boss_Aeonus_01',
    'Achievement_Boss_Algalon_01', 'Achievement_Boss_Amnennar_the_Coldbringer', 'Achievement_Boss_Anomalus',
    'Achievement_Boss_Anubarak', 'Achievement_Boss_Archaedas', 'Achievement_Boss_Archimonde ',
    'Achievement_Boss_ArchmageArugal', 'Achievement_Boss_Auriaya_01', 'Achievement_Boss_Bazil_Akumai',
    'Achievement_Boss_Bazil_Thredd', 'Achievement_Boss_Bronjahm', 'Achievement_Boss_CharlgaRazorflank',
    'Achievement_Boss_ChiefUkorzSandscalp', 'Achievement_Boss_CThun', 'Achievement_Boss_cyanigosa',
    'Achievement_Boss_DevourerofSouls', 'Achievement_Boss_Drakkisath', 'Achievement_Boss_EdwinVancleef',
    'Achievement_Boss_ElderNadox', 'Achievement_Boss_EmperorDagranThaurissan', 'Achievement_Boss_EpochHunter',
    'Achievement_Boss_Eregos', 'Achievement_Boss_Exarch_Maladaar', 'Achievement_Boss_FestergutRotface',
    'Achievement_Boss_Forgemaster', 'Achievement_Boss_FourHorsemen', 'Achievement_Boss_Freya_01',
    'Achievement_Boss_Galdarah', 'Achievement_Boss_GeneralBjarngrim', 'Achievement_Boss_GeneralDrakkisath',
    'Achievement_Boss_GeneralVezax_01', 'Achievement_Boss_GrandMagusTelestra',
    'Achievement_Boss_GrandWidowFaerlina', 'Achievement_Boss_GruulTheDragonkiller', 'Achievement_Boss_Hadronox',
    'Achievement_Boss_Hakkar', 'Achievement_Boss_Harbinger_Skyriss', 'Achievement_Boss_HeigantheUnclean',
    'Achievement_Boss_HeraldVolazj', 'Achievement_Boss_Hodir_01', 'Achievement_Boss_Ichoron',
    'Achievement_Boss_Ignis_01', 'Achievement_Boss_Illidan', 'Achievement_Boss_InfiniteCorruptor',
    'Achievement_Boss_JedogaShadowseeker', 'Achievement_Boss_Kael\'thasSunstrider_01',
    'Achievement_Boss_KargathBladefist_01', 'Achievement_Boss_KelidanTheBreaker',
    'Achievement_Boss_KelThuzad_01', 'Achievement_Boss_Keristrasza', 'Achievement_Boss_KickandTrick',
    'ACHIEVEMENT_BOSS_KILJAEDAN', 'Achievement_Boss_kingdred', 'Achievement_Boss_KingYmiron',
    'ACHIEVEMENT_BOSS_KINGYMIRON_01', 'ACHIEVEMENT_BOSS_KINGYMIRON_02', 'ACHIEVEMENT_BOSS_KINGYMIRON_03',
    'Achievement_Boss_Kologarn_01', 'Achievement_Boss_Krikthir', 'Achievement_Boss_LadyDeathwhisper',
    'ACHIEVEMENT_BOSS_LADYVASHJ', 'Achievement_Boss_Lanathel', 'Achievement_Boss_LichKing',
    'Achievement_Boss_Loatheb', 'Achievement_Boss_LordMarrowgar', 'Achievement_Boss_maexxna',
    'Achievement_Boss_Magtheridon', 'Achievement_Boss_MaidenofGrief', 'Achievement_Boss_Malygos_01',
    'Achievement_Boss_Mekgineer_Thermaplugg ', 'Achievement_Boss_Mimiron_01', 'Achievement_Boss_Moorabi',
    'Achievement_Boss_Murmur', 'Achievement_Boss_Murmur_01', 'Achievement_Boss_Mutanus_the_Devourer',
    'Achievement_Boss_Nefarion', 'Achievement_Boss_Nexus_Prince_Shaffar', 'Achievement_Boss_novos',
    'Achievement_Boss_OmarTheUnscarred_01', 'Achievement_Boss_Onyxia', 'Achievement_Boss_OssirianTheUnscarred',
    'Achievement_Boss_Overlord_Wyrmthalak', 'Achievement_Boss_patchwerk',
    'Achievement_Boss_PathaleonTheCalculator', 'Achievement_Boss_PrinceKeleseth',
    'Achievement_Boss_PrinceMalchezaar_02', 'Achievement_Boss_PrincessTheradras',
    'Achievement_Boss_PrinceTaldaram', 'Achievement_Boss_Prince_Malchezaar', 'Achievement_Boss_ProfPutricide',
    'Achievement_Boss_Quagmirran', 'Achievement_Boss_Ragnaros', 'Achievement_Boss_Razorscale',
    'Achievement_Boss_Razorscale_01', 'Achievement_Boss_Sapphiron_01', 'Achievement_Boss_Sartharion_01',
    'Achievement_Boss_Saurfang', 'Achievement_Boss_ScourgelordTyrannus', 'Achievement_Boss_ShadeOfEranikus',
    'Achievement_Boss_Sindragosa', 'Achievement_Boss_Sjonnir', 'Achievement_Boss_Skadi',
    'Achievement_Boss_Skybreaker', 'Achievement_Boss_Sladran', 'Achievement_Boss_SvalaSorrowgrave',
    'Achievement_Boss_TalonKingIkiss', 'Achievement_Boss_thaddius', 'Achievement_Boss_theBlackStalker',
    'Achievement_Boss_TheFlameLeviathan_01', 'Achievement_Boss_TheIronCouncil_01', 'Achievement_Boss_Thorim',
    'Achievement_Boss_TribunalofAges', 'Achievement_Boss_trollgore', 'Achievement_Boss_Valanar',
    'Achievement_Boss_ValithraDreamwalker', 'Achievement_Boss_Volkhan', 'Achievement_Boss_Warlord_Kalithresh',
    'Achievement_Boss_WarpSplinter', 'Achievement_Boss_XT002Deconstructor_01', 'Achievement_Boss_YoggSaron_01',
    'Achievement_Boss_Zuljin', 'Achievement_Boss_Zuramat', 'Achievement_Character_Bloodelf_Female',
    'Achievement_Character_Bloodelf_Male', 'Achievement_Character_Draenei_Female',
    'Achievement_Character_Draenei_Male', 'Achievement_Character_Dwarf_Female',
    'Achievement_Character_Dwarf_Male', 'Achievement_Character_Gnome_Female', 'Achievement_Character_Gnome_Male',
    'Achievement_Character_Human_Female', 'Achievement_Character_Human_Male',
    'Achievement_Character_Nightelf_Female', 'Achievement_Character_Nightelf_Male',
    'Achievement_Character_Orc_Female', 'Achievement_Character_Orc_Male', 'Achievement_Character_Tauren_Female',
    'Achievement_Character_Tauren_Male', 'Achievement_Character_Troll_Female',
    'Achievement_Character_Troll_Male', 'Achievement_Character_Undead_Female',
    'Achievement_Character_Undead_Male', 'Achievement_Dungeon_AzjolLowercity',
    'Achievement_Dungeon_AzjolLowercity_10man', 'Achievement_Dungeon_AzjolLowercity_25man',
    'Achievement_Dungeon_AzjolLowercity_Heroic', 'Achievement_Dungeon_AzjolLowercity_Normal',
    'Achievement_Dungeon_AzjolUppercity', 'Achievement_Dungeon_AzjolUppercity_10man',
    'Achievement_Dungeon_AzjolUppercity_25man', 'Achievement_Dungeon_AzjolUppercity_Heroic',
    'Achievement_Dungeon_AzjolUppercity_Normal', 'Achievement_Dungeon_ClassicDungeonMaster',
    'Achievement_Dungeon_ClassicRaider', 'Achievement_Dungeon_CoABlackDragonflight',
    'Achievement_Dungeon_CoABlackDragonflight_10man', 'Achievement_Dungeon_CoABlackDragonflight_25man',
    'Achievement_Dungeon_CoABlackDragonflight_Heroic', 'Achievement_Dungeon_CoABlackDragonflight_Normal',
    'Achievement_Dungeon_CoTStratholme', 'Achievement_Dungeon_CoTStratholme_10man',
    'Achievement_Dungeon_CoTStratholme_25man', 'Achievement_Dungeon_CoTStratholme_Heroic',
    'Achievement_Dungeon_CoTStratholme_Normal', 'Achievement_Dungeon_CrimsonHall',
    'Achievement_Dungeon_Drak\'Tharon', 'Achievement_Dungeon_Drak\'Tharon_10man',
    'Achievement_Dungeon_Drak\'Tharon_25man', 'Achievement_Dungeon_Drak\'Tharon_Heroic',
    'Achievement_Dungeon_Drak\'Tharon_Normal', 'Achievement_Dungeon_FrozenThrone',
    'Achievement_Dungeon_GloryoftheHERO', 'Achievement_Dungeon_GloryoftheRaider', 'Achievement_Dungeon_Gundrak',
    'Achievement_Dungeon_Gundrak_10man', 'Achievement_Dungeon_Gundrak_25man',
    'Achievement_Dungeon_Gundrak_Heroic', 'Achievement_Dungeon_Gundrak_Normal',
    'Achievement_Dungeon_HEROIC_GloryoftheRaider', 'Achievement_Dungeon_HordeAirship',
    'Achievement_Dungeon_Icecrown_ForgeofSouls', 'Achievement_Dungeon_Icecrown_Frostmourne',
    'Achievement_Dungeon_Icecrown_FrostwingHalls', 'Achievement_Dungeon_Icecrown_HallsofReflection',
    'Achievement_Dungeon_Icecrown_IcecrownEntrance', 'Achievement_Dungeon_Icecrown_PitofSaron',
    'Achievement_Dungeon_Naxxramas', 'Achievement_Dungeon_Naxxramas_10man',
    'Achievement_Dungeon_Naxxramas_25man', 'Achievement_Dungeon_Naxxramas_Heroic',
    'Achievement_Dungeon_Naxxramas_Normal', 'Achievement_Dungeon_Nexus70', 'Achievement_Dungeon_Nexus70_10man',
    'Achievement_Dungeon_Nexus70_25man', 'Achievement_Dungeon_Nexus70_Heroic',
    'Achievement_Dungeon_Nexus70_Normal', 'Achievement_Dungeon_Nexus80', 'Achievement_Dungeon_Nexus80_10man',
    'Achievement_Dungeon_Nexus80_25man', 'Achievement_Dungeon_Nexus80_Heroic',
    'Achievement_Dungeon_Nexus80_Normal', 'Achievement_Dungeon_NexusRaid', 'Achievement_Dungeon_NexusRaid_10man',
    'Achievement_Dungeon_NexusRaid_25man', 'Achievement_Dungeon_NexusRaid_Heroic',
    'Achievement_Dungeon_NexusRaid_Normal', 'Achievement_Dungeon_Outland_DungeonMaster',
    'Achievement_Dungeon_Outland_Dungeon_Hero', 'Achievement_Dungeon_PlagueWing',
    'Achievement_Dungeon_TheVioletHold', 'Achievement_Dungeon_TheVioletHold_10man',
    'Achievement_Dungeon_TheVioletHold_25man', 'Achievement_Dungeon_TheVioletHold_Heroic',
    'Achievement_Dungeon_TheVioletHold_Normal', 'Achievement_Dungeon_Ulduar77',
    'Achievement_Dungeon_Ulduar77_10man', 'Achievement_Dungeon_Ulduar77_25man',
    'Achievement_Dungeon_Ulduar77_Heroic', 'Achievement_Dungeon_Ulduar77_Normal', 'Achievement_Dungeon_Ulduar80',
    'Achievement_Dungeon_Ulduar80_10man', 'Achievement_Dungeon_Ulduar80_25man',
    'Achievement_Dungeon_Ulduar80_Heroic', 'Achievement_Dungeon_Ulduar80_Normal',
    'Achievement_Dungeon_UlduarRaid_Archway_01', 'Achievement_Dungeon_UlduarRaid_IceGiant_01',
    'Achievement_Dungeon_UlduarRaid_IronDwarf_01', 'Achievement_Dungeon_UlduarRaid_IronGolem_01',
    'Achievement_Dungeon_UlduarRaid_IronSentinel_01', 'Achievement_Dungeon_UlduarRaid_Misc_01',
    'Achievement_Dungeon_UlduarRaid_Misc_02', 'Achievement_Dungeon_UlduarRaid_Misc_03',
    'Achievement_Dungeon_UlduarRaid_Misc_04', 'Achievement_Dungeon_UlduarRaid_Misc_05',
    'Achievement_Dungeon_UlduarRaid_Misc_06', 'Achievement_Dungeon_UlduarRaid_Titan_01',
    'Achievement_Dungeon_UtgardeKeep', 'Achievement_Dungeon_UtgardeKeep_10man',
    'Achievement_Dungeon_UtgardeKeep_25man', 'Achievement_Dungeon_UtgardeKeep_Heroic',
    'Achievement_Dungeon_UtgardeKeep_Normal', 'Achievement_Dungeon_UtgardePinnacle',
    'Achievement_Dungeon_UtgardePinnacle_10man', 'Achievement_Dungeon_UtgardePinnacle_25man',
    'Achievement_Dungeon_UtgardePinnacle_Heroic', 'Achievement_Dungeon_UtgardePinnacle_Normal',
    'Achievement_Leader_ Thrall', 'Achievement_Leader_Cairne Bloodhoof',
    'Achievement_Leader_King_Magni_Bronzebeard', 'Achievement_Leader_King_Varian_Wrynn',
    'Achievement_Leader_Lorthemar_Theron ', 'Achievement_Leader_Prophet_Velen', 'Achievement_Leader_Sylvanas',
    'Achievement_Leader_Tyrande_Whisperwind', 'INV_Misc_Head_02', 'INV_Misc_Head_Centaur_01',
    'INV_Misc_Head_ClockworkGnome_01', 'INV_Misc_Head_Dragon_01', 'INV_Misc_Head_Dragon_Black',
    'INV_Misc_Head_Dragon_Blue', 'INV_Misc_Head_Dragon_Bronze', 'INV_Misc_Head_Dragon_Green',
    'INV_Misc_Head_Dragon_Red', 'INV_Misc_Head_Dwarf_01', 'INV_Misc_Head_Dwarf_02', 'INV_Misc_Head_Elf_01',
    'INV_Misc_Head_Elf_02', 'INV_Misc_Head_Gnoll_01', 'INV_Misc_Head_Gnome_01', 'INV_Misc_Head_Gnome_02',
    'INV_Misc_Head_Human_01', 'INV_Misc_Head_Human_02', 'INV_Misc_Head_Kobold_01', 'INV_Misc_Head_Murloc_01',
    'INV_Misc_Head_Nerubian_01', 'INV_Misc_Head_Orc_01', 'INV_Misc_Head_Orc_02', 'INV_Misc_Head_Quillboar_01',
    'INV_Misc_Head_Scourge_01', 'INV_Misc_Head_Tauren_01', 'INV_Misc_Head_Tauren_02', 'INV_Misc_Head_Tiger_01',
    'INV_Misc_Head_Troll_01', 'INV_Misc_Head_Troll_02', 'INV_Misc_Head_Tuskarr', 'INV_Misc_Head_Undead_01',
    'INV_Misc_Head_Undead_02', 'INV_Misc_Head_Vrykul', 'INV_Misc_MonsterClaw_01', 'INV_Misc_MonsterClaw_02',
    'INV_Misc_MonsterClaw_03', 'INV_Misc_MonsterClaw_04', 'INV_Misc_MonsterClaw_05', 'INV_Misc_MonsterClaw_06',
    'INV_Misc_MonsterClaw_07', 'INV_Misc_MonsterClaw_08', 'INV_Misc_MonsterClaw_09', 'INV_Misc_MonsterClaw_10',
    'INV_Misc_MonsterFang_01', 'INV_Misc_MonsterFang_02', 'INV_Misc_MonsterHead_01', 'INV_Misc_MonsterHead_02',
    'INV_Misc_MonsterHead_03', 'INV_Misc_MonsterHead_04', 'INV_Misc_MonsterHorn_01', 'INV_Misc_MonsterHorn_02',
    'INV_Misc_MonsterHorn_03', 'INV_Misc_MonsterHorn_04', 'INV_Misc_MonsterHorn_05', 'INV_Misc_MonsterHorn_06',
    'INV_Misc_MonsterHorn_07', 'INV_Misc_MonsterHorn_08', 'INV_Misc_MonsterScales_01',
    'INV_Misc_MonsterScales_02', 'INV_Misc_MonsterScales_03', 'INV_Misc_MonsterScales_04',
    'INV_Misc_MonsterScales_05', 'INV_Misc_MonsterScales_06', 'INV_Misc_MonsterScales_07',
    'INV_Misc_MonsterScales_08', 'INV_Misc_MonsterScales_09', 'INV_Misc_MonsterScales_10',
    'INV_Misc_MonsterScales_11', 'INV_Misc_MonsterScales_12', 'INV_Misc_MonsterScales_13',
    'INV_Misc_MonsterScales_14', 'INV_Misc_MonsterScales_15', 'INV_Misc_MonsterScales_16',
    'INV_Misc_MonsterScales_17', 'INV_Misc_MonsterScales_18', 'INV_Misc_MonsterScales_19',
    'INV_Misc_MonsterScales_20', 'INV_Misc_MonsterSpiderCarapace_01', 'INV_Misc_MonsterTail_01',
    'INV_Misc_MonsterTail_02', 'INV_Misc_MonsterTail_03', 'INV_Misc_MonsterTail_04', 'INV_Misc_MonsterTail_05',
    'INV_Misc_MonsterTail_06', 'INV_Misc_MonsterTail_07',
}

-- Retratos de la Guía de aventura que trae el addon (Textures\Mapa\Jefes): todos los de
-- Datos\RetratosJefes.lua, cada uno con el nombre del jefe que lo lleva (para el buscador)
local retratos, nombreRetrato
local function Retratos()
    if retratos then return retratos end
    retratos, nombreRetrato = {}, {}
    local nombres = {}
    for id, jefes in pairs(DF.RetratosJefes or {}) do
        local datos = Mapa.JefesDe and Mapa.JefesDe(id)
        for n, archivo in pairs(jefes) do
            local nombre
            for _, e in ipairs(datos and datos[3] or {}) do
                if e.n == n then nombre = e.nombre end
            end
            if not nombres[archivo] then retratos[#retratos + 1] = archivo end
            nombres[archivo] = nombres[archivo] or nombre
        end
    end
    for _, archivo in ipairs(retratos) do nombreRetrato[Mapa.RUTA_RETRATOS .. archivo .. '.blp'] = nombres[archivo] or tostring(archivo) end
    table.sort(retratos, function(a, b) return (nombres[a] or '') < (nombres[b] or '') end)
    return retratos
end
local function NombreRetrato(ruta) Retratos(); return nombreRetrato[ruta] end

-- Categorías: { nombre, partes del nombre del icono del juego } (retratos: los del addon)
local CATEGORIAS = {
    { 'Retratos' },
    { 'Jefes', { 'achievement_boss', 'achievement_dungeon', 'head_dragon', 'achievement_leader' } },
    { 'Personajes', { 'achievement_character', 'inv_misc_head_', 'achievement_leader' } },
    { 'Criaturas', { 'ability_hunter_pet', 'ability_creature', 'inv_misc_monster', 'ability_mount',
        'inv_pet_', 'spell_shadow_raisedead', 'spell_shadow_summon', 'ability_racial_bearform' } },
    { 'Todos', {} },
}

local Iconos = {}
Mapa.IconosJefe = Iconos

-----------------------------------
-- Guardar

local function Guardados()
    local g = Mapa.global
    if g then g.iconos = g.iconos or {} end
    return g and g.iconos
end

local function Refrescar()
    if Mapa.panel and Mapa.modo == 'jefes' then Mapa.panel:Refrescar() end
    if Mapa.RefrescarPuntos then Mapa.RefrescarPuntos() end
end

function Mapa.PonerIconoJefe(id, e, icono)
    local g = Guardados()
    if not g then return end
    g[Mapa.ClaveJefe(id, e)] = icono and { mapa = id, icono = icono, cuando = time() } or nil
    Refrescar()
end

-----------------------------------
-- Lista de iconos

local juego -- iconos del juego (rutas), leídos una vez
local function IconosJuego()
    if juego then return juego end
    juego = {}
    local visto = {}
    local function Agregar(t)
        if not t:find('\\') then t = 'Interface\\Icons\\' .. t end
        if not visto[t:lower()] then visto[t:lower()] = true; juego[#juego + 1] = t end
    end
    -- Primero los del cliente (los de jefes salen al principio), luego los de macros
    for _, t in ipairs(DEL_CLIENTE) do Agregar(t) end
    local n = GetNumMacroIcons and GetNumMacroIcons() or 0
    for i = 1, n do
        local t = GetMacroIconInfo(i)
        if t then Agregar(t) end
    end
    return juego
end

-- Lista de la categoría k filtrada por el texto buscado
function Iconos.Lista(k, buscar)
    local cat = CATEGORIAS[k]
    buscar = buscar and buscar ~= '' and buscar:lower() or nil
    local r = {}
    if not cat[2] then
        for _, n in ipairs(Retratos()) do
            local ruta = Mapa.RUTA_RETRATOS .. n .. '.blp'
            local nombre = (nombreRetrato[ruta] or ''):lower()
            if not buscar or nombre:find(buscar, 1, true) then r[#r + 1] = ruta end
        end
        return r
    end
    for _, t in ipairs(IconosJuego()) do
        local nombre = t:lower()
        local entra = #cat[2] == 0
        for _, parte in ipairs(cat[2]) do
            if nombre:find(parte, 1, true) then entra = true break end
        end
        if entra and (not buscar or nombre:find(buscar, 1, true)) then r[#r + 1] = t end
    end
    return r
end

-----------------------------------
-- Ventana

local ventana

local function NombreCorto(ruta)
    return (ruta:match('([^\\]+)$') or ruta):gsub('%.blp$', '')
end

local function Dibujar()
    local v = ventana
    v.lista = Iconos.Lista(v.categoria, v.buscar:GetText())
    local porPagina = COLUMNAS * FILAS
    local paginas = math.max(1, math.ceil(#v.lista / porPagina))
    v.pagina = math.max(1, math.min(v.pagina, paginas))
    for i, b in ipairs(v.botones) do
        local ruta = v.lista[(v.pagina - 1) * porPagina + i]
        b.ruta = ruta
        if ruta then
            Mapa.PonerRetratoEn(b.tex, ruta, ruta:find('^Interface\\Icons\\') ~= nil)
            b:Show()
        else
            b:Hide()
        end
    end
    v.paginas:SetText(v.pagina .. ' / ' .. paginas .. '   (' .. #v.lista .. ')')
    for k, c in ipairs(v.cats) do
        if k == v.categoria then c:LockHighlight() else c:UnlockHighlight() end
    end
    local actual, cuadrado = Mapa.RetratoJefe(v.mapa, v.e)
    if actual then Mapa.PonerRetratoEn(v.actual, actual, cuadrado)
    else
        local textura, recorte = Mapa.IconoTipo('jefe')
        v.actual:SetTexture(textura); v.actual:SetTexCoord(unpack(recorte))
    end
end
Iconos.Dibujar = Dibujar

local function Crear()
    local v = CreateFrame('Frame', 'RetailUIIconosJefe', UIParent)
    ventana = v
    v:SetWidth(COLUMNAS * (LADO + 4) + 36); v:SetHeight(FILAS * (LADO + 4) + 176)
    v:SetPoint('CENTER')
    v:SetFrameStrata('DIALOG')
    v:SetToplevel(true)
    v:EnableMouse(true); v:SetMovable(true); v:RegisterForDrag('LeftButton')
    v:SetScript('OnDragStart', v.StartMoving); v:SetScript('OnDragStop', v.StopMovingOrSizing)
    v:SetBackdrop({ bgFile = 'Interface\\DialogFrame\\UI-DialogBox-Background-Dark',
        edgeFile = 'Interface\\DialogFrame\\UI-DialogBox-Border', tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 } })
    tinsert(UISpecialFrames, 'RetailUIIconosJefe')
    local cerrar = CreateFrame('Button', nil, v, 'UIPanelCloseButton')
    cerrar:SetPoint('TOPRIGHT', -4, -4)
    -- Icono que tiene ahora y nombre del jefe
    v.actual = v:CreateTexture(nil, 'ARTWORK')
    v.actual:SetWidth(44); v.actual:SetHeight(44)
    v.actual:SetPoint('TOPLEFT', 20, -18)
    v.titulo = v:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    v.titulo:SetPoint('TOPLEFT', v.actual, 'TOPRIGHT', 10, -4)
    v.titulo:SetPoint('RIGHT', -34, 0)
    v.titulo:SetJustifyH('LEFT')
    v.sub = v:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    v.sub:SetPoint('TOPLEFT', v.titulo, 'BOTTOMLEFT', 0, -4)
    v.sub:SetText('Elige un icono parecido al jefe')
    -- Categorías
    v.cats = {}
    local anterior
    for k, cat in ipairs(CATEGORIAS) do
        local b = CreateFrame('Button', 'RetailUIIconosJefeCat' .. k, v, 'UIPanelButtonTemplate')
        b:SetHeight(20)
        b:SetText(cat[1])
        b:SetWidth(math.max(56, (b:GetFontString() and b:GetFontString():GetStringWidth() or 50) + 18))
        if anterior then b:SetPoint('LEFT', anterior, 'RIGHT', 2, 0) else b:SetPoint('TOPLEFT', 18, -72) end
        b:SetScript('OnClick', function() v.categoria, v.pagina = k, 1; Dibujar() end)
        v.cats[k] = b
        anterior = b
    end
    -- Buscador (en los iconos del juego)
    v.buscar = CreateFrame('EditBox', 'RetailUIIconosJefeBuscar', v, 'InputBoxTemplate')
    v.buscar:SetWidth(180); v.buscar:SetHeight(20)
    v.buscar:SetPoint('TOPLEFT', 26, -98)
    v.buscar:SetAutoFocus(false)
    v.buscar:SetScript('OnTextChanged', function() v.pagina = 1; Dibujar() end)
    v.buscar:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)
    if DF.Herramientas.Borrador then DF.Herramientas.Borrador(v.buscar) end
    local lupa = v:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    lupa:SetPoint('LEFT', v.buscar, 'RIGHT', 8, 0)
    lupa:SetText('Buscar (retratos: nombre del jefe; iconos: en inglés)')
    -- Cuadrícula
    v.botones = {}
    for i = 1, COLUMNAS * FILAS do
        local b = CreateFrame('Button', nil, v)
        b:SetWidth(LADO); b:SetHeight(LADO)
        local c, f = (i - 1) % COLUMNAS, math.floor((i - 1) / COLUMNAS)
        b:SetPoint('TOPLEFT', 18 + c * (LADO + 4), -126 - f * (LADO + 4))
        b.tex = b:CreateTexture(nil, 'ARTWORK')
        b.tex:SetAllPoints()
        b:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
        b:SetScript('OnClick', function(self)
            if not self.ruta then return end
            Mapa.PonerIconoJefe(v.mapa, v.e, self.ruta)
            Dibujar()
        end)
        b:SetScript('OnEnter', function(self)
            if not self.ruta then return end
            GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
            GameTooltip:SetText(NombreRetrato(self.ruta) or NombreCorto(self.ruta), 1, 1, 1)
            GameTooltip:AddLine('Clic: usarlo para este jefe', 0, 1, 0)
            GameTooltip:Show()
        end)
        b:SetScript('OnLeave', function() GameTooltip:Hide() end)
        v.botones[i] = b
    end
    -- Páginas (también con la rueda)
    local abajo = -126 - FILAS * (LADO + 4) - 6
    v.anterior = CreateFrame('Button', 'RetailUIIconosJefeAnterior', v, 'UIPanelButtonTemplate')
    v.anterior:SetWidth(30); v.anterior:SetHeight(20); v.anterior:SetText('‹')
    v.anterior:SetPoint('TOPLEFT', 18, abajo)
    v.anterior:SetScript('OnClick', function() v.pagina = v.pagina - 1; Dibujar() end)
    v.siguiente = CreateFrame('Button', 'RetailUIIconosJefeSiguiente', v, 'UIPanelButtonTemplate')
    v.siguiente:SetWidth(30); v.siguiente:SetHeight(20); v.siguiente:SetText('›')
    v.siguiente:SetPoint('LEFT', v.anterior, 'RIGHT', 4, 0)
    v.siguiente:SetScript('OnClick', function() v.pagina = v.pagina + 1; Dibujar() end)
    v.paginas = v:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    v.paginas:SetPoint('LEFT', v.siguiente, 'RIGHT', 8, 0)
    v:EnableMouseWheel(true)
    v:SetScript('OnMouseWheel', function(_, d) v.pagina = v.pagina - d; Dibujar() end)
    -- Volver al icono de los datos (o a la calavera)
    v.quitar = CreateFrame('Button', 'RetailUIIconosJefeQuitar', v, 'UIPanelButtonTemplate')
    v.quitar:SetWidth(110); v.quitar:SetHeight(20); v.quitar:SetText('Quitar icono')
    v.quitar:SetPoint('TOPRIGHT', -18, abajo)
    v.quitar:SetScript('OnClick', function()
        Mapa.PonerIconoJefe(v.mapa, v.e, nil)
        Dibujar()
    end)
    v.categoria, v.pagina = 1, 1
    v:Hide()
end

-- Abre la ventana para el jefe e del mapa id
function Mapa.ElegirIconoJefe(id, e)
    if not ventana then Crear() end
    ventana.mapa, ventana.e = id, e
    ventana.titulo:SetText(e.nombre)
    ventana:Show()
    Dibujar()
end
function Iconos.Ventana() return ventana end
