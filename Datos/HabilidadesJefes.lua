-- Habilidades de cada jefe, sacadas de Deadly Boss Mods (DBM): el hechizo y el tipo de aviso
-- que da DBM (provocar, disipar, interrumpir, salir del suelo...). Lo genera
-- gen/dbm_jefes.py; no editar a mano. [i] = { fases, { hechizo, tipo }..., modelo = archivo
-- de modelo con el que DBM enseña al jefe }; por[NPC] = i
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = {}
DF.HabilidadesJefes = H
H.lista = {
    { 1, { 25725, "habilidad" }, { 8269, "habilidad" } }, -- DBM-AQ20/Ayamiss.lua
    { 0, { 25646, "provocar" }, { 25656, "aviso" }, { 26527, "habilidad" } }, -- DBM-AQ20/Kurinnaxx.lua
    { 0, { 25685, "habilidad" } }, -- DBM-AQ20/Moam.lua
    { 0, { 25176, "habilidad" }, { 25189, "habilidad" } }, -- DBM-AQ20/Ossirian.lua
    { 0, { 25471, "aviso" }, { 26550, "habilidad" }, { 25599, "habilidad" } }, -- DBM-AQ20/Rajaxx.lua
    { 1, { 26029, "esquivar" }, { 26134, "aviso" } }, -- DBM-AQ40/CThun.lua
    { 0, { 1121, "habilidad" }, { 25646, "provocar" }, { 25831, "habilidad" } }, -- DBM-AQ40/Fankriss.lua
    { 0, { 26180, "habilidad" }, { 26050, "provocar" }, { 26053, "habilidad" }, { 26051, "disipar" }, { 26068, "habilidad" } }, -- DBM-AQ40/Huhuran.lua
    { 0, { 26103, "habilidad" }, { 26615, "habilidad" }, { 26102, "aviso" }, { 184, "habilidad" } }, -- DBM-AQ40/Ouro.lua
    { 0, { 8269, "habilidad" }, { 26083, "correr" } }, -- DBM-AQ40/Sartura.lua
    { 0, { 785, "habilidad" }, { 20449, "habilidad" }, { 747, "habilidad" } }, -- DBM-AQ40/Skeram.lua
    { 0, { 26580, "habilidad" }, { 25812, "habilidad" }, { 25807, "interrumpir" }, { 25786, "suelo" } }, -- DBM-AQ40/ThreeBugs.lua
    { 0, { 26613, "defensivo" }, { 800, "habilidad" }, { 802, "habilidad" }, { 804, "apartarse" }, { 26607, "suelo" } }, -- DBM-AQ40/TwinEmps.lua
    { 0, { 25991, "habilidad" }, { 25989, "suelo" } }, -- DBM-AQ40/Viscidus.lua
    { 0, { 21099, "habilidad" }, { 21147, "aviso" }, { 22067, "aviso" } }, -- DBM-Azeroth/Azuregos.lua
    { 0, { 24818, "habilidad" }, { 24814, "esquivar" }, { 243451, "aviso" } }, -- DBM-Azeroth/Emeriss.lua
    { 0, { 21056, "aviso" }, { 21341, "habilidad" } }, -- DBM-Azeroth/KazzakClassic.lua
    { 0, { 24818, "habilidad" }, { 24814, "esquivar" }, { 243468, "esquivar" } }, -- DBM-Azeroth/Lethon.lua
    { 0, { 24818, "habilidad" }, { 243661, "habilidad" }, { 24814, "esquivar" } }, -- DBM-Azeroth/Taerar.lua
    { 0, { 24818, "habilidad" }, { 24819, "habilidad" }, { 24814, "esquivar" } }, -- DBM-Azeroth/Ysondre.lua
    { 0, { 23331, "habilidad" }, { 18670, "habilidad" }, { 24573, "habilidad" } }, -- DBM-BWL/Broodlord.lua
    { 1, { 23155, "habilidad" }, { 23169, "habilidad" }, { 23153, "habilidad" }, { 23154, "habilidad" }, { 23128, "disipar" }, { 23174, "habilidad" }, { 23170, "aviso" }, { 17087, "aviso" } }, -- DBM-BWL/Chromaggus.lua
    { 0, { 23339, "habilidad" }, { 22539, "habilidad" }, { 23340, "provocar" } }, -- DBM-BWL/Ebonroc.lua
    { 0, { 23339, "habilidad" }, { 22539, "habilidad" }, { 23341, "habilidad" } }, -- DBM-BWL/Firemaw.lua
    { 0, { 23339, "habilidad" }, { 22539, "habilidad" }, { 23342, "disipar" } }, -- DBM-BWL/Flamegor.lua
    { 0, { 22539, "habilidad" }, { 22686, "habilidad" }, { 22667, "aviso" }, { 22687, "disipar" } }, -- DBM-BWL/Nefarian.lua
    { 1, { 22425, "apartarse" }, { 23023, "habilidad" }, { 19873, "habilidad" } }, -- DBM-BWL/Razorgore.lua
    { 0, { 23461, "habilidad" }, { 18173, "apartarse" } }, -- DBM-BWL/Vaelastrasz.lua
    { 0, { 42005, "acumulaciones" }, { 40481, "habilidad" }, { 40491, "habilidad" }, { 40604, "aviso" }, { 40508, "habilidad" } }, -- DBM-BlackTemple/Bloodboil.lua
    { 2, { 41294, "habilidad" }, { 41303, "habilidad" }, { 41305, "habilidad" }, { 41410, "habilidad" }, { 41426, "interrumpir" }, { 41545, "habilidad" }, { 41376, "aviso" }, { 41431, "disipar" }, { 160, "habilidad" } }, -- DBM-BlackTemple/EssenceOfSouls.lua
    { 3, { 41032, "provocar" }, { 40904, "habilidad" }, { 41917, "aviso" }, { 40832, "suelo" }, { 40585, "apartarse" }, { 40018, "habilidad" }, { 39869, "defensivo" }, { 40611, "suelo" }, { 40932, "habilidad" }, { 40506, "habilidad" }, { 41131, "habilidad" }, { 41117, "cambiar" }, { 40683, "habilidad" }, { 40695, "habilidad" } }, -- DBM-BlackTemple/Illidan.lua
    { 0, { 41485, "habilidad" }, { 41476, "habilidad" }, { 41452, "habilidad" }, { 41453, "habilidad" }, { 41475, "reflejo" }, { 41481, "apartarse" }, { 41482, "apartarse" }, { 41541, "apartarse" }, { 41455, "interrumpir" }, { 41450, "habilidad" }, { 41451, "habilidad" } }, -- DBM-BlackTemple/IllidariCouncil.lua
    { 0, { 39872, "habilidad" }, { 39837, "provocar" } }, -- DBM-BlackTemple/Najentus.lua
    { 1, { 42035, "esbirros" } }, -- DBM-BlackTemple/ShadeOfAkama.lua
    { 0, { 41001, "apartarse" }, { 40823, "habilidad" }, { 21340, "habilidad" } }, -- DBM-BlackTemple/Shahraz.lua
    { 0, { 40265, "apartarse" }, { 41295, "correr" }, { 42052, "apartarse" } }, -- DBM-BlackTemple/Supremus.lua
    { 0, { 40243, "habilidad" }, { 40239, "habilidad" }, { 40251, "apartarse" } }, -- DBM-BlackTemple/TeronGorefiend.lua
    { 0, { 59127, "habilidad" }, { 58956, "habilidad" }, { 59128, "habilidad" }, { 120, "habilidad" }, { 139, "habilidad" }, { 199, "habilidad" } }, -- DBM-ChamberOfAspects/Obsidian/Sartharion.lua
    { 0, { 59127, "habilidad" }, { 59128, "habilidad" } }, -- DBM-ChamberOfAspects/Obsidian/Shadron.lua
    { 0, { 59127, "habilidad" }, { 59128, "habilidad" } }, -- DBM-ChamberOfAspects/Obsidian/Tenebron.lua
    { 0, { 59127, "habilidad" }, { 59128, "habilidad" } }, -- DBM-ChamberOfAspects/Obsidian/Vesperon.lua
    { 0, { 75125, "habilidad" }, { 74505, "aviso" }, { 74509, "aviso" } }, -- DBM-ChamberOfAspects/Ruby/Baltharus.lua
    { 2, { 74562, "correr" }, { 74648, "apartarse" }, { 74525, "habilidad" }, { 74531, "habilidad" }, { 74792, "correr" }, { 74806, "habilidad" }, { 74769, "aviso" }, { 74826, "aviso" } }, -- DBM-ChamberOfAspects/Ruby/Halion.lua
    { 0, { 74453, "aviso" }, { 74403, "habilidad" }, { 78722, "disipar" }, { 74456, "habilidad" }, { 74452, "habilidad" } }, -- DBM-ChamberOfAspects/Ruby/Saviana.lua
    { 0, { 74367, "acumulaciones" }, { 74384, "aviso" } }, -- DBM-ChamberOfAspects/Ruby/Zarithrian.lua
    { 1, { 66134, "aviso" }, { 66012, "habilidad" }, { 66013, "aviso" }, { 67574, "correr" }, { 10278, "habilidad" } }, -- DBM-Coliseum/Anub'arak.lua
    { 0, { 66020, "habilidad" }, { 66017, "habilidad" }, { 66115, "disipar" }, { 66009, "disipar" }, { 66613, "habilidad" }, { 66008, "habilidad" }, { 66010, "disipar" }, { 66011, "disipar" }, { 65802, "disipar" }, { 65801, "habilidad" }, { 65793, "habilidad" }, { 65790, "habilidad" }, { 65816, "suelo" }, { 65809, "habilidad" }, { 65820, "habilidad" }, { 65947, "habilidad" }, { 65927, "habilidad" }, { 65932, "habilidad" }, { 65931, "habilidad" }, { 65983, "disipar" }, { 65980, "disipar" }, { 66063, "disipar" }, { 66054, "habilidad" }, { 65544, "habilidad" }, { 65543, "habilidad" }, { 65545, "habilidad" }, { 65542, "habilidad" }, { 65860, "habilidad" }, { 66086, "interrumpir" }, { 65857, "habilidad" }, { 65859, "habilidad" }, { 66178, "habilidad" }, { 65960, "habilidad" }, { 65961, "habilidad" }, { 65871, "habilidad" }, { 66207, "habilidad" }, { 65878, "habilidad" }, { 65880, "habilidad" }, { 65869, "habilidad" } }, -- DBM-Coliseum/Champions.lua
    { 0, { 66269, "habilidad" }, { 66258, "habilidad" }, { 66197, "habilidad" }, { 66237, "aviso" }, { 67031, "habilidad" }, { 66877, "suelo" }, { 66334, "aviso" }, { 67009, "disipar" }, { 66496, "apartarse" }, { 66532, "disipar" } }, -- DBM-Coliseum/Jaraxxus.lua
    { 0, { 150, "habilidad" }, { 66331, "acumulaciones" }, { 66317, "suelo" }, { 66636, "acumulaciones" }, { 66330, "aviso" }, { 66883, "habilidad" }, { 66823, "apartarse" }, { 66869, "aviso" }, { 68335, "habilidad" }, { 66948, "habilidad" }, { 66947, "habilidad" }, { 66794, "habilidad" }, { 66819, "habilidad" }, { 66820, "habilidad" }, { 66901, "habilidad" }, { 66902, "habilidad" }, { 66824, "habilidad" }, { 66879, "habilidad" }, { 66689, "habilidad" }, { 66759, "disipar" }, { 52311, "correr" }, { 66758, "habilidad" }, { 66683, "habilidad" } }, -- DBM-Coliseum/NorthrendBeasts.lua
    { 0, { 65916, "defensivo" }, { 65724, "aviso" }, { 65748, "aviso" }, { 65875, "habilidad" }, { 65950, "habilidad" }, { 66001, "habilidad" } }, -- DBM-Coliseum/Twins.lua
    { 2, { 56140, "habilidad" }, { 56105, "habilidad" }, { 56505, "aviso" }, { 60936, "defensivo" }, { 57430, "apartarse" } }, -- DBM-EyeOfEternity/Malygos.lua
    { 0, { 36300, "habilidad" }, { 33525, "habilidad" }, { 33654, "apartarse" }, { 36297, "habilidad" }, { 36240, "suelo" } }, -- DBM-Gruul/Gruul.lua
    { 0, { 33238, "correr" }, { 33131, "habilidad" }, { 33054, "habilidad" }, { 33147, "habilidad" }, { 33152, "interrumpir" }, { 33144, "interrumpir" } }, -- DBM-Gruul/Maulgar.lua
    { 0, { 31306, "habilidad" }, { 31298, "habilidad" }, { 31299, "aviso" } }, -- DBM-Hyjal/Anetheron.lua
    { 0, { 31972, "habilidad" }, { 32014, "aviso" }, { 31970, "habilidad" } }, -- DBM-Hyjal/Archimonde.lua
    { 0, { 31344, "habilidad" }, { 31347, "aviso" }, { 31340, "apartarse" } }, -- DBM-Hyjal/Azgalor.lua
    { 0, { 31447, "habilidad" }, { 31480, "habilidad" } }, -- DBM-Hyjal/Kazrogal.lua
    { 0, { 31249, "aviso" }, { 31258, "suelo" }, modelo = "creature\\lich\\lich.m2" }, -- DBM-Hyjal/RageWinterchill.lua
    { 1, { 69766, "acumulaciones" }, { 70106, "acumulaciones" }, { 70126, "apartarse" }, { 69649, "habilidad" }, { 69762, "aviso" }, { 70123, "correr" }, { 110, "habilidad" }, { 71077, "habilidad" }, { 70128, "acumulaciones" } }, -- DBM-Icecrown/FrostwingHalls/Sindragosa.lua
    { 0, { 70751, "habilidad" }, { 70633, "defensivo" }, { 71179, "suelo" }, { 70588, "habilidad" }, { 72483, "habilidad" }, { 69325, "aviso" }, { 70935, "aviso" }, { 70873, "habilidad" }, { 70922, "habilidad" } }, -- DBM-Icecrown/FrostwingHalls/Valithria.lua
    { 0, { 72999, "acumulaciones" }, { 72053, "aviso" }, { 72037, "apartarse" }, { 72039, "apartarse" }, { 71718, "habilidad" }, { 72040, "correr" }, { 71807, "habilidad" }, { 71943, "habilidad" } }, -- DBM-Icecrown/TheCrimsonHall/BPCouncil.lua
    { 0, { 71340, "aviso" }, { 71510, "habilidad" }, { 71266, "suelo" }, { 73070, "habilidad" }, { 70946, "habilidad" }, { 70877, "aviso" }, { 70867, "aviso" }, { 71772, "aviso" }, { 70923, "aviso" }, modelo = "creature\\bloodqueen\\bloodqueen.m2" }, -- DBM-Icecrown/TheCrimsonHall/Lanathel.lua
    { 2, { 70372, "habilidad" }, { 70358, "habilidad" }, { 72143, "aviso" }, { 70337, "apartarse" }, { 70541, "aviso" }, { 73539, "apartarse" }, { 28747, "aviso" }, { 72762, "apartarse" }, { 69409, "provocar" }, { 69037, "habilidad" }, { 70498, "habilidad" }, { 68980, "aviso" }, { 73650, "habilidad" }, { 73654, "aviso" }, { 162, "habilidad" }, { 68981, "habilidad" }, { 72262, "habilidad" }, { 69200, "aviso" }, { 69103, "apartarse" }, { 68983, "suelo" }, { 69242, "habilidad" } }, -- DBM-Icecrown/TheFrozenThrone/LichKing.lua
    { 0, { 72737, "habilidad" }, { 72378, "habilidad" }, { 72293, "habilidad" }, { 72385, "habilidad" }, { 72410, "provocar" }, { 72444, "aviso" }, { 72173, "habilidad" }, { 72769, "aviso" } }, -- DBM-Icecrown/TheLowerSpire/Deathbringer.lua
    { 1, { 70900, "habilidad" }, { 70901, "habilidad" }, { 70674, "disipar" }, { 71236, "correr" }, { 71289, "habilidad" }, { 71001, "suelo" }, { 71426, "correr" }, { 71204, "acumulaciones" }, { 71237, "aviso" }, { 72007, "interrumpir" }, { 72905, "habilidad" } }, -- DBM-Icecrown/TheLowerSpire/Deathwhisper.lua
    { 0, { 69705, "habilidad" }, { 71188, "habilidad" }, { 71193, "habilidad" }, { 71195, "habilidad" }, { 69638, "habilidad" }, { 69652, "habilidad" }, { 69651, "habilidad" } }, -- DBM-Icecrown/TheLowerSpire/GunshipBattle.lua
    { 0, { 69076, "correr" }, { 69057, "habilidad" }, { 72669, "habilidad" }, { 69146, "suelo" } }, -- DBM-Icecrown/TheLowerSpire/LordMarrowgar.lua
    { 0, { 69166, "acumulaciones" }, { 72219, "acumulaciones" }, { 69279, "aviso" }, { 69240, "aviso" }, { 69195, "aviso" }, { 72297, "esquivar" } }, -- DBM-Icecrown/ThePlagueworks/Festergut.lua
    { 2, { 70542, "habilidad" }, { 70539, "habilidad" }, { 70341, "habilidad" }, { 70351, "habilidad" }, { 70447, "apartarse" }, { 70672, "correr" }, { 70911, "aviso" }, { 72833, "apartarse" }, { 71255, "apartarse" }, { 72295, "apartarse" }, { 71279, "habilidad" }, { 72451, "habilidad" }, { 71617, "habilidad" }, { 72843, "habilidad" }, { 70352, "aviso" }, { 70353, "aviso" }, { 71621, "habilidad" } }, -- DBM-Icecrown/ThePlagueworks/Putricide.lua
    { 0, { 69508, "aviso" }, { 69674, "aviso" }, { 69760, "aviso" }, { 69774, "apartarse" }, { 69558, "habilidad" }, { 72272, "aviso" }, { 69839, "esquivar" } }, -- DBM-Icecrown/ThePlagueworks/Rotface.lua
    { 1, { 29711, "habilidad" }, { 29833, "habilidad" }, { 43127, "habilidad" } }, -- DBM-Karazhan/Attumen.lua
    { 0, { 30752, "habilidad" }, { 30753, "correr" } }, -- DBM-Karazhan/BigBadWolf.lua
    { 0, { 37471, "habilidad" }, { 37472, "habilidad" }, { 30529, "habilidad" }, { 108, "habilidad" } }, -- DBM-Karazhan/Chess.lua
    { 0, { 30254, "habilidad" }, { 30403, "habilidad" } }, -- DBM-Karazhan/Curator.lua
    { 0, { 29511, "habilidad" }, { 29522, "apartarse" } }, -- DBM-Karazhan/MaidenOfVirtue.lua
    { 0, { 29448, "habilidad" }, { 37066, "habilidad" }, { 29425, "habilidad" }, { 34694, "habilidad" }, { 29572, "habilidad" }, { 37023, "habilidad" }, { 29405, "habilidad" }, { 35096, "interrumpir" }, { 29562, "interrumpir" } }, -- DBM-Karazhan/Moroes.lua
    { 0, { 38523, "habilidad" }, { 37063, "habilidad" }, { 30533, "suelo" } }, -- DBM-Karazhan/Netherspite.lua
    { 0, { 36922, "habilidad" }, { 30130, "habilidad" }, { 37098, "habilidad" }, { 30129, "suelo" }, { 30128, "aviso" } }, -- DBM-Karazhan/Nightbane.lua
    { 2, { 30852, "correr" }, { 37277, "habilidad" }, { 30859, "habilidad" }, { 30843, "aviso" }, { 39095, "habilidad" }, { 30898, "habilidad" } }, -- DBM-Karazhan/PrinceMalchezaar.lua
    { 2, { 30878, "habilidad" }, { 30841, "habilidad" }, { 30887, "habilidad" }, { 30830, "habilidad" } }, -- DBM-Karazhan/RomuloAndJulianne.lua
    { 0, { 30004, "habilidad" }, { 29946, "habilidad" }, { 29969, "habilidad" }, { 37053, "habilidad" }, { 29991, "habilidad" }, { 29973, "correr" }, { 29951, "suelo" } }, -- DBM-Karazhan/ShadeOfAran.lua
    { 0, { 30065, "habilidad" }, { 30066, "habilidad" }, { 30115, "aviso" } }, -- DBM-Karazhan/TerestianIllhoof.lua
    { 0, { 31013, "habilidad" }, { 31046, "habilidad" }, { 32337, "habilidad" } }, -- DBM-Karazhan/WizardOfOz.lua
    { 0, { 19492, "habilidad" }, { 15732, "habilidad" } }, -- DBM-MC/Garr.lua
    { 0, { 19695, "correr" }, { 20475, "aviso" }, { 20478, "habilidad" }, { 19659, "disipar" } }, -- DBM-MC/Geddon.lua
    { 0, { 19717, "suelo" }, { 19716, "habilidad" }, { 20277, "habilidad" } }, -- DBM-MC/Gehennas.lua
    { 0, { 20553, "habilidad" } }, -- DBM-MC/Golemagg.lua
    { 0, { 19702, "habilidad" }, { 19703, "habilidad" }, { 20604, "aviso" } }, -- DBM-MC/Lucifron.lua
    { 0, { 19408, "habilidad" }, { 19451, "disipar" }, { 19428, "habilidad" } }, -- DBM-MC/Magmadar.lua
    { 0, { 20534, "habilidad" }, { 21075, "reflejo" }, { 20619, "reflejo" } }, -- DBM-MC/Majordomo.lua
    { 0, { 20566, "habilidad" }, { 21107, "habilidad" }, { 20568, "habilidad" }, { 19629, "habilidad" } }, -- DBM-MC/Ragnaros.lua
    { 0, { 19713, "habilidad" }, { 19714, "disipar" }, { 19715, "habilidad" }, { 23138, "provocar" } }, -- DBM-MC/Shazzrah.lua
    { 0, { 19779, "habilidad" }, { 19780, "habilidad" }, { 19776, "habilidad" }, { 20294, "habilidad" }, { 19775, "interrumpir" } }, -- DBM-MC/Sulfuron.lua
    { 2, { 30528, "interrumpir" }, { 30511, "habilidad" }, { 30757, "habilidad" }, { 30657, "habilidad" }, { 30616, "interrumpir" }, { 120, "habilidad" } }, -- DBM-Magtheridon/Magtheridon.lua
    { 0, { 28785, "aviso" }, { 28783, "habilidad" }, { 56090, "habilidad" } }, -- DBM-Naxx/ArachnidQuarter/Anub'Rekhan.lua
    { 0, { 28732, "habilidad" }, { 28131, "defensivo" }, { 28794, "suelo" }, { 54098, "habilidad" } }, -- DBM-Naxx/ArachnidQuarter/Faerlina.lua
    { 0, { 28622, "cambiar" }, { 29484, "habilidad" } }, -- DBM-Naxx/ArachnidQuarter/Maexxna.lua
    { 0, { 19451, "disipar" }, { 28374, "habilidad" } }, -- DBM-Naxx/ConstructQuarter/Gluth.lua
    { 0, { 28169, "aviso" }, { 28240, "habilidad" }, { 54364, "habilidad" } }, -- DBM-Naxx/ConstructQuarter/Grobbulus.lua
    { 0, { 28089, "habilidad" }, { 28338, "habilidad" } }, -- DBM-Naxx/ConstructQuarter/Thaddius.lua
    { 2, { 27808, "aviso" }, { 27810, "apartarse" }, { 27819, "apartarse" }, { 28410, "habilidad" }, { 29897, "esbirros" }, { 228, "habilidad" }, modelo = "creature\\lich\\lich.m2" }, -- DBM-Naxx/FrostwyrmLair/Kel'Thuzad.lua
    { 0, { 28542, "habilidad" }, { 28560, "habilidad" }, { 28547, "suelo" }, { 28522, "habilidad" }, { 28524, "aviso" } }, -- DBM-Naxx/FrostwyrmLair/Sapphiron.lua
    { 1, { 277, "habilidad" }, { 155, "habilidad" } }, -- DBM-Naxx/MilitaryQuarter/Gothik.lua
    { 0, { 57467, "habilidad" }, { 28863, "aviso" }, { 28883, "habilidad" }, { 29061, "habilidad" } }, -- DBM-Naxx/MilitaryQuarter/Horsemen.lua
    { 0, { 29107, "habilidad" }, { 29060, "habilidad" }, { 29061, "habilidad" }, { 605, "habilidad" } }, -- DBM-Naxx/MilitaryQuarter/Razuvious.lua
    { 0, { 30122, "habilidad" } }, -- DBM-Naxx/PlagueQuarter/Heigan.lua
    { 0, { 32329, "habilidad" }, { 29204, "habilidad" }, { 30281, "habilidad" }, { 55593, "habilidad" } }, -- DBM-Naxx/PlagueQuarter/Loatheb.lua
    { 0, { 29213, "habilidad" }, { 29208, "habilidad" }, { 29247, "esbirros" } }, -- DBM-Naxx/PlagueQuarter/Noth.lua
    { 2, { 18500, "habilidad" }, { 18435, "habilidad" }, { 18392, "habilidad" }, { 17646, "habilidad" }, { 17086, "habilidad" }, { 18584, "aviso" }, { 68959, "esbirros" }, { 68958, "correr" }, { 18431, "aviso" } }, -- DBM-Onyxia/Onyxia.lua
    { 0, { 32637, "habilidad" }, { 32686, "habilidad" } }, -- DBM-Outland/Doomwalker.lua
    { 0, { 32964, "habilidad" }, { 32960, "aviso" }, { 21063, "disipar" } }, -- DBM-Outland/Kazzak.lua
    { 0, { 32346, "habilidad" }, { 32424, "habilidad" } }, -- DBM-Party-BC/Auct_Crypts/Maladaar.lua
    { 0, { 32300, "esquivar" } }, -- DBM-Party-BC/Auct_Crypts/Shirrak.lua
    { 0, { 40321, "habilidad" }, { 40303, "habilidad" }, { 40184, "aviso" } }, -- DBM-Party-BC/Auct_SethekkHalls/Anzu.lua
    { 0, { 38245, "habilidad" }, { 38197, "aviso" } }, -- DBM-Party-BC/Auct_SethekkHalls/Ikiss.lua
    { 0, { 33547, "habilidad" } }, -- DBM-Party-BC/Auct_ShadowLabyrinth/Hellmaw.lua
    { 0, { 33676, "habilidad" } }, -- DBM-Party-BC/Auct_ShadowLabyrinth/Inciter.lua
    { 0, { 33711, "apartarse" }, { 33923, "correr" } }, -- DBM-Party-BC/Auct_ShadowLabyrinth/Murmur.lua
    { 0, { 33563, "habilidad" } }, -- DBM-Party-BC/Auct_ShadowLabyrinth/Vorpil.lua
    { 0, { 32358, "reflejo" } }, -- DBM-Party-BC/Auct_Tombs/Pandemonius.lua
    { 0, { 32371, "esbirros" } }, -- DBM-Party-BC/Auct_Tombs/Shaffar.lua
    { 0, { 32361, "habilidad" }, { 33919, "aviso" } }, -- DBM-Party-BC/Auct_Tombs/Tavarok.lua
    { 0, { 36405, "habilidad" } }, -- DBM-Party-BC/Auct_Tombs/Yor.lua
    { 0, { 37605, "habilidad" }, { 31422, "habilidad" } }, -- DBM-Party-BC/CoT_BlackMorass/Aeonus.lua
    { 0, { 38539, "habilidad" }, { 31467, "disipar" } }, -- DBM-Party-BC/CoT_BlackMorass/Deja.lua
    { 0, { 38592, "reflejo" }, { 31458, "disipar" } }, -- DBM-Party-BC/CoT_BlackMorass/Temporus.lua
    { 0, { 33792, "habilidad" }, { 31911, "habilidad" }, { 31909, "correr" } }, -- DBM-Party-BC/CoT_OldHillsbrad/Drake.lua
    { 0, { 31914, "habilidad" }, { 33834, "habilidad" } }, -- DBM-Party-BC/CoT_OldHillsbrad/EpochHunter.lua
    { 0, { 13005, "habilidad" }, { 29427, "interrumpir" }, { 38385, "apartarse" } }, -- DBM-Party-BC/CoT_OldHillsbrad/Skarloc.lua
    { 0, { 31985, "habilidad" }, { 34980, "habilidad" }, { 31991, "apartarse" } }, -- DBM-Party-BC/Coil_Slavepens/Mennu.lua
    { 0, { 34970, "habilidad" }, { 38801, "aviso" } }, -- DBM-Party-BC/Coil_Slavepens/Rokmar.lua
    { 0, { 31543, "habilidad" }, { 31534, "reflejo" } }, -- DBM-Party-BC/Coil_Steamvault/Kalithresh.lua
    { 0, { 35107, "habilidad" } }, -- DBM-Party-BC/Coil_Steamvault/Steamrigger.lua
    { 0, { 25033, "habilidad" }, { 31718, "habilidad" }, { 31481, "habilidad" } }, -- DBM-Party-BC/Coil_Steamvault/Thespia.lua
    { 0, { 15716, "habilidad" } }, -- DBM-Party-BC/Coil_Underbog/Ghazan.lua
    { 0, { 31673, "habilidad" } }, -- DBM-Party-BC/Coil_Underbog/Hungarfen.lua
    { 0, { 31429, "habilidad" }, { 34971, "habilidad" } }, -- DBM-Party-BC/Coil_Underbog/Muselek.lua
    { 0, { 31715, "apartarse" }, { 31704, "habilidad" } }, -- DBM-Party-BC/Coil_Underbog/Stalker.lua
    { 0, { 30923, "habilidad" } }, -- DBM-Party-BC/Hellfire_BloodFurnace/Maker.lua
    { 0, { 37566, "apartarse" } }, -- DBM-Party-BC/Hellfire_Ramp/Omor.lua
    { 0, { 30689, "aviso" } }, -- DBM-Party-BC/Hellfire_Ramp/Vazruden.lua
    { 0, { 30739, "aviso" }, { 35429, "aviso" } }, -- DBM-Party-BC/Hellfire_ShatteredHalls/Kargath.lua
    { 0, { 30496, "habilidad" } }, -- DBM-Party-BC/Hellfire_ShatteredHalls/Nethekurse.lua
    { 0, { 27621, "habilidad" }, { 46195, "habilidad" }, { 46192, "habilidad" }, { 44141, "habilidad" }, { 13323, "habilidad" }, { 17843, "interrumpir" }, { 46181, "interrumpir" }, { 44175, "disipar" } }, -- DBM-Party-BC/MagistersTerrace/Delrissa.lua
    { 0, { 46165, "habilidad" }, { 44224, "habilidad" }, { 36819, "interrumpir" }, { 44194, "cambiar" } }, -- DBM-Party-BC/MagistersTerrace/Kael'thas.lua
    { 0, { 39009, "habilidad" }, { 36175, "correr" }, { 39013, "interrumpir" } }, -- DBM-Party-BC/TK_Arcatraz/Dalliah.lua
    { 0, { 39019, "habilidad" }, { 39017, "habilidad" } }, -- DBM-Party-BC/TK_Arcatraz/Skyriss.lua
    { 0, { 36512, "habilidad" }, { 35759, "disipar" } }, -- DBM-Party-BC/TK_Arcatraz/Soccothrates.lua
    { 0, { 36119, "habilidad" }, { 39005, "aviso" }, { 39367, "disipar" }, { 36121, "suelo" } }, -- DBM-Party-BC/TK_Arcatraz/Zereketh.lua
    { 0, { 34752, "disipar" }, { 34557, "esbirros" } }, -- DBM-Party-BC/TK_Botanica/Freywinn.lua
    { 0, { 34697, "habilidad" } }, -- DBM-Party-BC/TK_Botanica/Laj.lua
    { 0, { 34803, "habilidad" } }, -- DBM-Party-BC/TK_Botanica/Sarannis.lua
    { 0, { 34661, "habilidad" }, { 34670, "habilidad" }, { 34660, "suelo" } }, -- DBM-Party-BC/TK_Botanica/Thorngrin.lua
    { 0, { 34727, "habilidad" }, { 34716, "habilidad" } }, -- DBM-Party-BC/TK_Botanica/WarpSplinter.lua
    { 0, { 39096, "habilidad" }, { 35158, "habilidad" }, { 35159, "habilidad" } }, -- DBM-Party-BC/TK_Mechanar/Capacitus.lua
    { 0, { 35322, "disipar" } }, -- DBM-Party-BC/TK_Mechanar/Gyrokill.lua
    { 0, { 35322, "disipar" }, { 39194, "correr" } }, -- DBM-Party-BC/TK_Mechanar/Ironhand.lua
    { 0, { 35280, "habilidad" } }, -- DBM-Party-BC/TK_Mechanar/Pathaleon.lua
    { 0, { 3815, "habilidad" }, { 3490, "habilidad" } }, -- DBM-Party-Classic/BlackfathomDeeps/Akumai.lua
    { 0, { 6533, "habilidad" } }, -- DBM-Party-Classic/BlackfathomDeeps/Gelihast.lua
    { 0, { 5568, "habilidad" } }, -- DBM-Party-Classic/BlackfathomDeeps/GhamooRa.lua
    { 0, { 246, "habilidad" } }, -- DBM-Party-Classic/BlackfathomDeeps/LadySerevess.lua
    { 0, { 8399, "habilidad" } }, -- DBM-Party-Classic/BlackfathomDeeps/TwilightLordKelris.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/AmbassadorFlamelash.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/BaelGar.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/EmperorDagranThaurissan.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/FineousDarkvire.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/GeneralAngerforge.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/Gerstahn.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/GolemLordArgelmach.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/HoundmasterGrebmar.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/HurleyBlackbreath.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/LordIncendius.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/LordRoccor.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/Magmus.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/Phalanx.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/PluggerSpazzring.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/PyromancerLoregrain.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/TheSeven.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/WardenStilgiss.lua
    { 0, { 5208, "habilidad" } }, -- DBM-Party-Classic/Deadmines/CaptainGreenskin.lua
    { 0, { 5174, "interrumpir" } }, -- DBM-Party-Classic/Deadmines/Cookie.lua
    { 0, { 3391, "habilidad" }, { 5200, "habilidad" } }, -- DBM-Party-Classic/Deadmines/EdwinVanCleef.lua
    { 0, { 5213, "habilidad" } }, -- DBM-Party-Classic/Deadmines/Gilnid.lua
    { 0, { 12097, "habilidad" } }, -- DBM-Party-Classic/Deadmines/MinerJohnson.lua
    { 0, { 6435, "habilidad" }, { 6264, "habilidad" }, { 6432, "habilidad" } }, -- DBM-Party-Classic/Deadmines/MrSmite.lua
    { 0, { 6304, "habilidad" } }, -- DBM-Party-Classic/Deadmines/RhahkZor.lua
    { 0, { 7399, "habilidad" }, { 6713, "habilidad" }, { 5141, "habilidad" } }, -- DBM-Party-Classic/Deadmines/SneedsShredder.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/Alzzin.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/CaptainKromcrush.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/ChoRush.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/GuardFengus.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/GuardMoldar.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/GuardSlipkik.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/Hydrospawn.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/IllyannaRavenoak.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/Immolthar.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/KingGordok.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/Lethtendris.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/MagisterKelendris.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/PrinceTortheldrin.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/StomperKreeg.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/TendrisWarpwood.lua
    { 0, { 22651, "habilidad" } }, -- DBM-Party-Classic/DireMaul/ZevrimThornhoof.lua
    { 0, { 10887, "aviso" }, { 8374, "habilidad" } }, -- DBM-Party-Classic/Gnomeregan/CrowdPummeler.lua
    { 0, { 11084, "habilidad" }, { 11082, "interrumpir" }, { 11085, "interrumpir" } }, -- DBM-Party-Classic/Gnomeregan/Electrocutioner6000.lua
    { 0, { 10101, "habilidad" }, { 11511, "habilidad" } }, -- DBM-Party-Classic/Gnomeregan/MekgineerThermaplugg.lua
    { 0, { 21687, "habilidad" } }, -- DBM-Party-Classic/Gnomeregan/ViscousFallout.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/LowerBlackrockSpire/Gizrul.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/LowerBlackrockSpire/Halycon.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/LowerBlackrockSpire/HighlordOmokk.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/LowerBlackrockSpire/MotherSmolderweb.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/LowerBlackrockSpire/OverlordWyrmthalak.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/LowerBlackrockSpire/QuartermasterZigris.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/LowerBlackrockSpire/ShadowHunterVoshgajin.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/LowerBlackrockSpire/UrokDoomhowl.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/LowerBlackrockSpire/WarMasterVoone.lua
    { 0, { 12747, "habilidad" }, { 21968, "habilidad" }, { 21807, "interrumpir" } }, -- DBM-Party-Classic/Maraudon/CelebrastheCursed.lua
    { 0, { 21808, "habilidad" }, { 11130, "habilidad" }, { 5568, "habilidad" }, { 21807, "interrumpir" } }, -- DBM-Party-Classic/Maraudon/Landslide.lua
    { 0, { 7964, "habilidad" } }, -- DBM-Party-Classic/Maraudon/LordVyletongue.lua
    { 0, { 21707, "habilidad" }, { 10966, "habilidad" } }, -- DBM-Party-Classic/Maraudon/Noxxion.lua
    { 0, { 21869, "habilidad" }, { 21832, "habilidad" }, { 21909, "correr" } }, -- DBM-Party-Classic/Maraudon/PrincessTheradras.lua
    { 0, { 16495, "habilidad" } }, -- DBM-Party-Classic/Maraudon/Rotgrip.lua
    { 0, { 21833, "habilidad" } }, -- DBM-Party-Classic/Maraudon/TinkererGizlock.lua
    { 0, { 744, "habilidad" } }, -- DBM-Party-Classic/RagefireChasm/Bazzalan.lua
    { 0, { 18267, "habilidad" }, { 20800, "habilidad" } }, -- DBM-Party-Classic/RagefireChasm/Jergosh.lua
    { 0, { 18072, "habilidad" }, { 11970, "habilidad" } }, -- DBM-Party-Classic/RagefireChasm/Taragaman.lua
    { 0, { 13009, "habilidad" }, { 12675, "interrumpir" }, { 13322, "cambiar" } }, -- DBM-Party-Classic/RazorfenDowns/AmnennartheColdbringer.lua
    { 0, { 12795, "habilidad" } }, -- DBM-Party-Classic/RazorfenDowns/Glutton.lua
    { 0, { 12470, "habilidad" }, { 12466, "interrumpir" } }, -- DBM-Party-Classic/RazorfenDowns/MordreshFireEye.lua
    { 0, { 11442, "habilidad" }, { 12946, "disipar" } }, -- DBM-Party-Classic/RazorfenDowns/PlaguemawtheRotting.lua
    { 0, { 7645, "habilidad" }, { 12039, "interrumpir" } }, -- DBM-Party-Classic/RazorfenDowns/Ragglesnout.lua
    { 0, { 12255, "habilidad" }, { 12252, "habilidad" } }, -- DBM-Party-Classic/RazorfenDowns/Tutenkash.lua
    { 0, { 8269, "habilidad" } }, -- DBM-Party-Classic/RazorfenKraul/AgathelostheRaging.lua
    { 0, { 8286, "habilidad" }, { 14900, "interrumpir" } }, -- DBM-Party-Classic/RazorfenKraul/AggemThorncurse.lua
    { 0, { 8361, "habilidad" }, { 8358, "habilidad" }, { 8292, "interrumpir" } }, -- DBM-Party-Classic/RazorfenKraul/CharlgaRazorflank.lua
    { 0, { 14515, "habilidad" } }, -- DBM-Party-Classic/RazorfenKraul/DeathSpeakerJargba.lua
    { 0, { 8270, "habilidad" } }, -- DBM-Party-Classic/RazorfenKraul/EarthcallerHalmgar.lua
    { 0, { 8259, "habilidad" } }, -- DBM-Party-Classic/RazorfenKraul/OverlordRamtusk.lua
    { 0, { 8270, "habilidad" } }, -- DBM-Party-Classic/RazorfenKraul/Roogug.lua
    { 0, { 13323, "habilidad" }, { 8988, "habilidad" }, { 9433, "habilidad" }, { 9435, "correr" } }, -- DBM-Party-Classic/ScarletMonastery/ArcanistDoan.lua
    { 0, { 8814, "habilidad" }, { 12470, "habilidad" } }, -- DBM-Party-Classic/ScarletMonastery/BloodmageThalnos.lua
    { 0, { 8269, "habilidad" }, { 8989, "correr" } }, -- DBM-Party-Classic/ScarletMonastery/Herod.lua
    { 0, { 8282, "habilidad" } }, -- DBM-Party-Classic/ScarletMonastery/HighInquisitorFairbanks.lua
    { 0, { 6742, "habilidad" } }, -- DBM-Party-Classic/ScarletMonastery/HoundmasterLoksey.lua
    { 0, { 9034, "habilidad" } }, -- DBM-Party-Classic/ScarletMonastery/InterrogatorVishas.lua
    { 0, { 9256, "habilidad" }, { 12039, "interrumpir" } }, -- DBM-Party-Classic/ScarletMonastery/Mograine_and_Whitemane.lua
    { 0, { 17950, "habilidad" } }, -- DBM-Party-Classic/Scholomance/DarkmasterGandling.lua
    { 0, { 17820, "habilidad" } }, -- DBM-Party-Classic/Scholomance/LordAlexeiBarov.lua
    { 0, { 7621, "habilidad" }, { 7587, "habilidad" } }, -- DBM-Party-Classic/Shadowfangkeep/ArchmageArugal.lua
    { 0, { 7068, "habilidad" } }, -- DBM-Party-Classic/Shadowfangkeep/BaronSilverlaine.lua
    { 0, { 7125, "habilidad" } }, -- DBM-Party-Classic/Shadowfangkeep/FenrustheDevourer.lua
    { 0, { 7487, "habilidad" }, { 7489, "habilidad" }, { 7488, "habilidad" } }, -- DBM-Party-Classic/Shadowfangkeep/WolfMasterNandos.lua
    { 0, { 7964, "habilidad" } }, -- DBM-Party-Classic/StormwindStockaid/BazilThredd.lua
    { 0, { 6742, "habilidad" } }, -- DBM-Party-Classic/StormwindStockaid/Hamhock.lua
    { 0, { 17405, "habilidad" }, { 66290, "habilidad" }, { 13704, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/Stratholme/Balnazzar.lua
    { 0, { 16867, "habilidad" }, { 18327, "habilidad" }, { 17244, "cambiar" } }, -- DBM-Party-Classic/Stratholme/BaronessAnastari.lua
    { 0, { 12734, "habilidad" }, { 15245, "interrumpir" } }, -- DBM-Party-Classic/Stratholme/CommanderMalor.lua
    { 0, { 16798, "interrumpir" } }, -- DBM-Party-Classic/Stratholme/HearthsingerForresten.lua
    { 0, { 17293, "habilidad" }, { 17366, "habilidad" } }, -- DBM-Party-Classic/Stratholme/InstructorGalford.lua
    { 0, { 17473, "habilidad" } }, -- DBM-Party-Classic/Stratholme/LordAuriusRivendare.lua
    { 0, { 10887, "habilidad" }, { 14099, "habilidad" } }, -- DBM-Party-Classic/Stratholme/MagistrateBarthilas.lua
    { 0, { 16869, "habilidad" } }, -- DBM-Party-Classic/Stratholme/MalekithePallid.lua
    { 0, { 17235, "habilidad" }, { 6016, "habilidad" } }, -- DBM-Party-Classic/Stratholme/Narubenkan.lua
    { 0, { 17307, "habilidad" }, { 5568, "habilidad" } }, -- DBM-Party-Classic/Stratholme/RamsteintheGorger.lua
    { 0, { 8599, "habilidad" } }, -- DBM-Party-Classic/Stratholme/TimmytheCruel.lua
    { 0, { 17279, "habilidad" } }, -- DBM-Party-Classic/Stratholme/WilleyHopebreaker.lua
    { 0, { 12889, "habilidad" }, { 12888, "habilidad" } }, -- DBM-Party-Classic/SunkenTemple/AvatarofHakkar.lua
    { 0, { 12882, "habilidad" }, { 12884, "habilidad" } }, -- DBM-Party-Classic/SunkenTemple/Dreamscythe.lua
    { 0, { 12882, "habilidad" }, { 12884, "habilidad" } }, -- DBM-Party-Classic/SunkenTemple/Hazzas.lua
    { 0, { 12492, "habilidad" }, { 8376, "habilidad" }, { 12468, "habilidad" }, { 12479, "aviso" }, { 12493, "habilidad" }, { 11639, "habilidad" }, { 12471, "interrumpir" } }, -- DBM-Party-Classic/SunkenTemple/JammalantheProphet.lua
    { 0, { 12882, "habilidad" }, { 12884, "habilidad" } }, -- DBM-Party-Classic/SunkenTemple/Morphaz.lua
    { 0, { 12890, "habilidad" }, { 12533, "habilidad" }, { 24375, "habilidad" } }, -- DBM-Party-Classic/SunkenTemple/ShadeofEranikus.lua
    { 0, { 12882, "habilidad" }, { 12884, "habilidad" } }, -- DBM-Party-Classic/SunkenTemple/Weaver.lua
    { 0, { 10132, "habilidad" } }, -- DBM-Party-Classic/Uldaman/AncientStoneKeeper.lua
    { 0, { 10252, "habilidad" }, { 10258, "habilidad" }, { 6524, "habilidad" } }, -- DBM-Party-Classic/Uldaman/Archaedas.lua
    { 0, { 11969, "habilidad" }, { 6725, "interrumpir" }, { 3356, "interrumpir" } }, -- DBM-Party-Classic/Uldaman/GalgannFirehammer.lua
    { 0, { 6742, "habilidad" }, { 9906, "habilidad" }, { 3636, "habilidad" }, { 8292, "interrumpir" }, { 12167, "interrumpir" } }, -- DBM-Party-Classic/Uldaman/Grimlok.lua
    { 0, { 8374, "habilidad" }, { 11876, "habilidad" } }, -- DBM-Party-Classic/Uldaman/Ironaya.lua
    { 0, { 9941, "habilidad" }, { 10072, "habilidad" } }, -- DBM-Party-Classic/Uldaman/ObsidianSentinel.lua
    { 0, { 16006, "interrumpir" }, { 15801, "interrumpir" } }, -- DBM-Party-Classic/Uldaman/Revelosh.lua
    { 0, { 16805, "habilidad" } }, -- DBM-Party-Classic/UpperBlackrockSpire/GeneralDrakkisath.lua
    { 0, { 8040, "interrumpir" } }, -- DBM-Party-Classic/WailingCaverns/DeviateFaerieDragon.lua
    { 0, { 8040, "interrumpir" }, { 23381, "habilidad" } }, -- DBM-Party-Classic/WailingCaverns/LadyAnacondra.lua
    { 0, { 8040, "interrumpir" }, { 23381, "habilidad" }, { 17330, "habilidad" } }, -- DBM-Party-Classic/WailingCaverns/LordCobrahn.lua
    { 0, { 8040, "interrumpir" }, { 23381, "habilidad" } }, -- DBM-Party-Classic/WailingCaverns/LordPythas.lua
    { 0, { 8040, "interrumpir" }, { 23381, "habilidad" } }, -- DBM-Party-Classic/WailingCaverns/LordSerpentis.lua
    { 0, { 7967, "interrumpir" }, { 7399, "habilidad" }, { 8150, "habilidad" } }, -- DBM-Party-Classic/WailingCaverns/MutanustheDevourer.lua
    { 0, { 6254, "habilidad" } }, -- DBM-Party-Classic/WailingCaverns/Skum.lua
    { 0, { 8142, "habilidad" } }, -- DBM-Party-Classic/WailingCaverns/VerantheEverliving.lua
    { 0, { 8376, "habilidad" }, { 4971, "habilidad" }, { 11895, "interrumpir" }, { 15982, "interrumpir" }, { 11894, "cambiar" } }, -- DBM-Party-Classic/ZulFarrak/Antusul.lua
    { 0, { 8269, "habilidad" } }, -- DBM-Party-Classic/ZulFarrak/ChiefUkorzSandscalp.lua
    { 0, { 11836, "habilidad" }, { 11902, "habilidad" } }, -- DBM-Party-Classic/ZulFarrak/Gahzrilla.lua
    { 0, { 12491, "interrumpir" } }, -- DBM-Party-Classic/ZulFarrak/HydromancerVelrath.lua
    { 0, { 8600, "habilidad" }, { 8362, "interrumpir" }, { 12039, "interrumpir" }, { 13704, "habilidad" } }, -- DBM-Party-Classic/ZulFarrak/Nekrum_Sezzziz.lua
    { 0, { 8600, "habilidad" }, { 11089, "habilidad" } }, -- DBM-Party-Classic/ZulFarrak/ThekatheMartyr.lua
    { 0, { 11086, "habilidad" }, { 12491, "interrumpir" }, { 15245, "interrumpir" } }, -- DBM-Party-Classic/ZulFarrak/WitchDoctorZumrah.lua
    { 0, { 57055, "habilidad" } }, -- DBM-Party-WotLK/AhnKahet/Amanitar.lua
    { 0, { 56926, "habilidad" }, { 56855, "habilidad" } }, -- DBM-Party-WotLK/AhnKahet/JedogaShadowseeker.lua
    { 0, { 56130, "habilidad" } }, -- DBM-Party-WotLK/AhnKahet/Nadox.lua
    { 0, { 55959, "habilidad" }, { 55931, "habilidad" } }, -- DBM-Party-WotLK/AhnKahet/Taldaram.lua
    { 0, { 62660, "esquivar" }, { 57496, "habilidad" } }, -- DBM-Party-WotLK/AhnKahet/Volazj.lua
    { 0, { 53472, "habilidad" } }, -- DBM-Party-WotLK/AzjolNerub/Anubarak.lua
    { 0, { 53030, "habilidad" }, { 53400, "suelo" } }, -- DBM-Party-WotLK/AzjolNerub/Hadronox.lua
    { 0, { 52592, "aviso" } }, -- DBM-Party-WotLK/AzjolNerub/Krikthir.lua
    { 0, { 48873, "habilidad" }, { 48920, "habilidad" }, { 22686, "habilidad" } }, -- DBM-Party-WotLK/DrakTharon/Dred.lua
    { 1, { 49179, "habilidad" }, { 59856, "disipar" }, { 59854, "apartarse" } }, -- DBM-Party-WotLK/DrakTharon/NovosTheSummoner.lua
    { 0, { 49356, "habilidad" }, { 49548, "habilidad" } }, -- DBM-Party-WotLK/DrakTharon/ProphetTharonja.lua
    { 0, { 59803, "habilidad" }, { 49555, "habilidad" } }, -- DBM-Party-WotLK/DrakTharon/Trollgore.lua
    { 0, { 68872, "aviso" }, { 68839, "apartarse" } }, -- DBM-Party-WotLK/ForgeofSouls/Bronjahm.lua
    { 0, { 68939, "habilidad" }, { 68820, "habilidad" }, { 69051, "reflejo" }, { 68899, "aviso" }, { 68982, "interrumpir" } }, -- DBM-Party-WotLK/ForgeofSouls/DevourerofSouls.lua
    { 0, { 54878, "habilidad" }, { 54850, "habilidad" }, { 59451, "suelo" } }, -- DBM-Party-WotLK/Gundrak/BloodstoneAnnihilator.lua
    { 0, { 59824, "apartarse" }, { 59829, "habilidad" }, { 59827, "habilidad" } }, -- DBM-Party-WotLK/Gundrak/Galdarah.lua
    { 0, { 55101, "habilidad" }, { 55098, "interrumpir" } }, -- DBM-Party-WotLK/Gundrak/Moorabi.lua
    { 0, { 55081, "habilidad" } }, -- DBM-Party-WotLK/Gundrak/Sladran.lua
    { 0, { 52027, "correr" } }, -- DBM-Party-WotLK/HallsOfLightning/Bjarngrin.lua
    { 0, { 52770, "habilidad" }, { 52658, "apartarse" } }, -- DBM-Party-WotLK/HallsOfLightning/Ionar.lua
    { 0, { 52960, "correr" } }, -- DBM-Party-WotLK/HallsOfLightning/Loken.lua
    { 0, { 52237, "habilidad" } }, -- DBM-Party-WotLK/HallsOfLightning/Volkhan.lua
    { 0, { 247, "habilidad" } }, -- DBM-Party-WotLK/HallsOfStone/BrannBronzebeard.lua
    { 0, { 50810, "habilidad" } }, -- DBM-Party-WotLK/HallsOfStone/Krystallus.lua
    { 0, { 50761, "habilidad" }, { 50752, "habilidad" }, { 50760, "apartarse" } }, -- DBM-Party-WotLK/HallsOfStone/MaidenOfGrief.lua
    { 0, { 50834, "apartarse" }, { 50840, "habilidad" } }, -- DBM-Party-WotLK/HallsOfStone/SjonnirTheIronshaper.lua
    { 0, { 72435, "habilidad" }, { 72426, "habilidad" }, { 72422, "habilidad" }, { 72452, "habilidad" } }, -- DBM-Party-WotLK/HallsofReflection/Falric.lua
    { 0, { 72362, "apartarse" }, { 72363, "habilidad" } }, -- DBM-Party-WotLK/HallsofReflection/Marwyn.lua
    { 0, { 150, "habilidad" } }, -- DBM-Party-WotLK/HallsofReflection/WaveTimers.lua
    { 0, { 58848, "habilidad" }, { 52772, "habilidad" } }, -- DBM-Party-WotLK/OldStratholme/ChronoLordEpoch.lua
    { 0, { 52721, "habilidad" } }, -- DBM-Party-WotLK/OldStratholme/MalGanis.lua
    { 0, { 52696, "habilidad" } }, -- DBM-Party-WotLK/OldStratholme/Meathook.lua
    { 0, { 58845, "habilidad" }, { 52709, "habilidad" }, { 52451, "habilidad" } }, -- DBM-Party-WotLK/OldStratholme/SalrammTheFleshCrafter.lua
    { 0, { 68785, "habilidad" }, { 70381, "habilidad" }, { 68789, "apartarse" }, { 68786, "acumulaciones" } }, -- DBM-Party-WotLK/PitofSaron/ForgemasterGarfrost.lua
    { 0, { 68987, "correr" }, { 69024, "apartarse" }, { 69015, "aviso" }, { 68989, "correr" }, { 69029, "habilidad" } }, -- DBM-Party-WotLK/PitofSaron/Ick.lua
    { 0, { 69155, "habilidad" }, { 69172, "reflejo" }, { 69246, "apartarse" }, { 69238, "apartarse" }, { 69167, "aviso" } }, -- DBM-Party-WotLK/PitofSaron/ScourgelordTyrannus.lua
    { 0, { 47743, "habilidad" } }, -- DBM-Party-WotLK/TheNexus/Anomalus.lua
    { 0, { 19134, "habilidad" }, { 38619, "correr" } }, -- DBM-Party-WotLK/TheNexus/Commander.lua
    { 0, { 50997, "habilidad" }, { 48179, "habilidad" }, { 8599, "habilidad" } }, -- DBM-Party-WotLK/TheNexus/Keristrasza.lua
    { 0, { 48017, "habilidad" }, { 61564, "habilidad" }, { 47981, "reflejo" }, { 47958, "esquivar" } }, -- DBM-Party-WotLK/TheNexus/OrmorokTheTreeShaper.lua
    { 0, { 51162, "habilidad" }, { 51170, "habilidad" } }, -- DBM-Party-WotLK/TheOculus/LeyGuardianEregos.lua
    { 0, { 51121, "aviso" }, { 51110, "apartarse" } }, -- DBM-Party-WotLK/TheOculus/MageLordUrom.lua
    { 0, { 51054, "habilidad" } }, -- DBM-Party-WotLK/TheOculus/VarosCloudstrider.lua
    { 0, { 67823, "habilidad" }, { 67781, "apartarse" }, { 67751, "correr" }, { 67729, "habilidad" } }, -- DBM-Party-WotLK/TrialoftheChampion/Black_Knight.lua
    { 0, { 67528, "habilidad" }, { 66043, "habilidad" }, { 67594, "apartarse" }, { 66045, "disipar" }, { 67534, "disipar" } }, -- DBM-Party-WotLK/TrialoftheChampion/Champions.lua
    { 0, { 66515, "habilidad" }, { 66620, "habilidad" }, { 66537, "disipar" }, { 66538, "disipar" }, { 66619, "disipar" }, { 67679, "habilidad" } }, -- DBM-Party-WotLK/TrialoftheChampion/Confessor.lua
    { 0, { 66867, "habilidad" }, { 66889, "habilidad" }, { 66935, "mirar" }, { 66940, "disipar" }, { 66905, "aviso" } }, -- DBM-Party-WotLK/TrialoftheChampion/Eadric_the_Pure.lua
    { 0, { 43650, "habilidad" }, { 52611, "habilidad" } }, -- DBM-Party-WotLK/UtgardeKeep/ConstructorAndController.lua
    { 0, { 42730, "habilidad" }, { 42729, "aviso" }, { 42723, "esquivar" } }, -- DBM-Party-WotLK/UtgardeKeep/IngvarThePlunderer.lua
    { 0, { 48400, "habilidad" } }, -- DBM-Party-WotLK/UtgardeKeep/Keleseth.lua
    { 0, { 48261, "habilidad" } }, -- DBM-Party-WotLK/UtgardePinnacle/GortokPalehoof.lua
    { 1, { 50258, "habilidad" }, { 59322, "correr" }, { 59331, "habilidad" } }, -- DBM-Party-WotLK/UtgardePinnacle/SkadiTheRuthless.lua
    { 0, { 48267, "habilidad" }, { 48276, "habilidad" } }, -- DBM-Party-WotLK/UtgardePinnacle/SvalaSorrowgrave.lua
    { 0, { 48294, "habilidad" }, { 51750, "habilidad" } }, -- DBM-Party-WotLK/UtgardePinnacle/Ymiron.lua
    { 0, { 58694, "habilidad" }, { 58693, "habilidad" }, { 59374, "disipar" } }, -- DBM-Party-WotLK/VioletHold/Cyanigosa.lua
    { 0, { 54479, "habilidad" } }, -- DBM-Party-WotLK/VioletHold/Erekem.lua
    { 0, { 54396, "habilidad" } }, -- DBM-Party-WotLK/VioletHold/Moragg.lua
    { 0, { 122, "habilidad" } }, -- DBM-Party-WotLK/VioletHold/PortalTimers.lua
    { 0, { 59743, "habilidad" }, { 59745, "disipar" }, { 54343, "aviso" } }, -- DBM-Party-WotLK/VioletHold/Zuramat.lua
    { 0, { 38451, "habilidad" }, { 38452, "habilidad" }, { 38455, "habilidad" }, { 38330, "interrumpir" }, { 38306, "cambiar" }, { 38304, "cambiar" }, { 38236, "cambiar" } }, -- DBM-Serpentshrine/Fathomlord.lua
    { 0, { 38235, "habilidad" }, { 38246, "habilidad" } }, -- DBM-Serpentshrine/Hydross.lua
    { 1, { 37676, "aviso" }, { 37749, "habilidad" }, { 37640, "correr" } }, -- DBM-Serpentshrine/Leotheras.lua
    { 0, { 37363, "habilidad" }, { 37433, "aviso" }, { 120, "habilidad" } }, -- DBM-Serpentshrine/TheLurkerBelow.lua
    { 0, { 37730, "habilidad" }, { 38049, "habilidad" }, { 37854, "habilidad" } }, -- DBM-Serpentshrine/Tidewalker.lua
    { 2, { 38280, "apartarse" }, { 38316, "habilidad" }, { 38575, "apartarse" }, { 38511, "habilidad" } }, -- DBM-Serpentshrine/Vashj.lua
    { 0, { 45150, "acumulaciones" }, { 46394, "aviso" }, { 45185, "provocar" } }, -- DBM-Sunwell/Brutallus.lua
    { 0, { 45248, "habilidad" }, { 45256, "habilidad" }, { 45333, "apartarse" }, { 45329, "apartarse" }, { 45230, "disipar" }, { 45347, "acumulaciones" }, { 45348, "acumulaciones" } }, -- DBM-Sunwell/EredarTwins.lua
    { 0, { 45665, "apartarse" }, { 45402, "aviso" }, { 45855, "aviso" }, { 45866, "provocar" }, { 45717, "aviso" } }, -- DBM-Sunwell/Felmyst.lua
    { 0, { 45018, "acumulaciones" }, { 44799, "habilidad" }, { 45029, "habilidad" }, { 46021, "habilidad" }, { 44867, "habilidad" } }, -- DBM-Sunwell/Kalecgos.lua
    { 3, { 45641, "aviso" }, { 45740, "habilidad" }, { 45848, "aviso" }, { 46589, "apartarse" }, { 46605, "apartarse" }, { 46680, "habilidad" } }, -- DBM-Sunwell/Kil'jaeden.lua
    { 1, { 45996, "habilidad" }, { 46282, "habilidad" } }, -- DBM-Sunwell/M'uru.lua
    { 1, { 35410, "provocar" }, { 35181, "habilidad" }, { 34229, "esquivar" }, { 35383, "apartarse" } }, -- DBM-TheEye/Alar.lua
    { 4, { 44863, "habilidad" }, { 37018, "habilidad" }, { 37027, "aviso" }, { 36834, "habilidad" }, { 36797, "habilidad" }, { 36723, "habilidad" }, { 36735, "habilidad" }, { 36819, "interrumpir" }, { 35966, "habilidad" }, { 36815, "aviso" }, { 35859, "acumulaciones" }, { 105, "habilidad" }, { 39427, "habilidad" }, { 35941, "habilidad" } }, -- DBM-TheEye/KaelThas.lua
    { 1, { 33045, "habilidad" }, { 37135, "interrumpir" }, { 42783, "apartarse" } }, -- DBM-TheEye/Solarian.lua
    { 0, { 34172, "esquivar" }, { 25778, "habilidad" }, { 34162, "habilidad" } }, -- DBM-TheEye/VoidReaver.lua
    { 1, { 64584, "aviso" }, { 65108, "habilidad" }, { 64412, "acumulaciones" }, { 64596, "esquivar" } }, -- DBM-Ulduar/Algalon.lua
    { 0, { 64396, "habilidad" }, { 64386, "aviso" }, { 64389, "interrumpir" }, { 64675, "apartarse" }, { 64688, "apartarse" }, { 64447, "habilidad" } }, -- DBM-Ulduar/Auriaya.lua
    { 0, { 62297, "habilidad" }, { 62475, "aviso" }, { 62396, "habilidad" }, { 62374, "habilidad" } }, -- DBM-Ulduar/FlameLeviathan.lua
    { 1, { 63571, "apartarse" }, { 62869, "cambiar" }, { 62584, "habilidad" }, { 64604, "apartarse" }, { 64587, "habilidad" }, { 62865, "apartarse" }, { 62438, "habilidad" }, { 62859, "aviso" } }, -- DBM-Ulduar/Freya.lua
    { 0, { 62928, "provocar" }, { 62344, "correr" }, { 62932, "aviso" } }, -- DBM-Ulduar/Freya_Elders.lua
    { 0, { 62660, "esquivar" }, { 63276, "apartarse" }, { 63322, "habilidad" }, { 62662, "defensivo" }, { 62661, "interrumpir" }, { 63145, "cambiar" }, { 212, "habilidad" } }, -- DBM-Ulduar/GeneralVezax.lua
    { 0, { 65123, "aviso" }, { 61968, "aviso" }, { 62188, "apartarse" }, { 63512, "habilidad" } }, -- DBM-Ulduar/Hodir.lua
    { 0, { 63477, "habilidad" }, { 62488, "habilidad" }, { 63472, "aviso" }, { 62382, "cambiar" }, { 63473, "habilidad" } }, -- DBM-Ulduar/Ignis.lua
    { 0, { 64215, "habilidad" }, { 63486, "correr" }, { 63481, "correr" }, { 63483, "interrumpir" }, { 64320, "habilidad" }, { 63490, "apartarse" }, { 62274, "disipar" }, { 62273, "habilidad" }, { 61973, "habilidad" }, { 61903, "habilidad" }, { 61888, "habilidad" }, { 63494, "habilidad" }, { 61920, "habilidad" } }, -- DBM-Ulduar/IronCouncil.lua
    { 0, { 63346, "correr" }, { 64002, "acumulaciones" }, { 63355, "habilidad" }, { 64003, "habilidad" }, { 64292, "habilidad" } }, -- DBM-Ulduar/Kologarn.lua
    { 0, { 63666, "habilidad" }, { 64529, "defensivo" }, { 63631, "correr" }, { 63027, "habilidad" }, { 63274, "esquivar" }, { 64402, "esquivar" }, { 63414, "habilidad" }, { 63811, "habilidad" }, { 64383, "habilidad" }, { 64566, "habilidad" }, { 610, "habilidad" }, { 64570, "habilidad" }, { 64623, "habilidad" }, { 65333, "habilidad" }, { 64616, "apartarse" } }, -- DBM-Ulduar/Mimiron.lua
    { 0, { 63236, "habilidad" }, { 64733, "apartarse" }, { 118, "habilidad" }, { 64771, "provocar" }, { 64021, "habilidad" } }, -- DBM-Ulduar/Razorscale.lua
    { 1, { 62042, "habilidad" }, { 62526, "apartarse" }, { 62017, "apartarse" }, { 62466, "habilidad" }, { 62130, "provocar" }, { 62507, "aviso" }, { 150, "habilidad" }, { 62605, "habilidad" }, { 62604, "habilidad" } }, -- DBM-Ulduar/Thorim.lua
    { 0, { 65121, "apartarse" }, { 64234, "apartarse" }, { 62776, "aviso" }, { 63849, "habilidad" }, { 64206, "suelo" } }, -- DBM-Ulduar/XT002.lua
    { 2, { 63138, "aviso" }, { 63802, "aviso" }, { 63830, "apartarse" }, { 64125, "habilidad" }, { 64059, "habilidad" }, { 64163, "mirar" }, { 64486, "habilidad" }, { 64189, "aviso" } }, -- DBM-Ulduar/YoggSaron.lua
    { 0, { 28785, "aviso" }, { 28783, "habilidad" }, { 56090, "habilidad" } }, -- DBM-VanillaNaxx/ArachnidQuarter/Anub'Rekhan.lua
    { 0, { 28732, "habilidad" }, { 28131, "defensivo" }, { 28794, "suelo" }, { 28796, "habilidad" } }, -- DBM-VanillaNaxx/ArachnidQuarter/Faerlina.lua
    { 0, { 28622, "cambiar" }, { 29484, "habilidad" } }, -- DBM-VanillaNaxx/ArachnidQuarter/Maexxna.lua
    { 0, { 19451, "disipar" }, { 28375, "habilidad" }, { 29685, "habilidad" } }, -- DBM-VanillaNaxx/ConstructQuarter/Gluth.lua
    { 0, { 28169, "aviso" }, { 28240, "habilidad" }, { 54364, "habilidad" } }, -- DBM-VanillaNaxx/ConstructQuarter/Grobbulus.lua
    { 0, { 28089, "habilidad" }, { 28338, "habilidad" } }, -- DBM-VanillaNaxx/ConstructQuarter/Thaddius.lua
    { 2, { 27808, "aviso" }, { 27810, "apartarse" }, { 27819, "apartarse" }, { 28410, "habilidad" }, { 29897, "esbirros" }, { 246, "habilidad" }, modelo = "creature\\lich\\lich.m2" }, -- DBM-VanillaNaxx/FrostwyrmLair/Kel'Thuzad.lua
    { 0, { 28542, "habilidad" }, { 28560, "habilidad" }, { 28547, "suelo" }, { 28522, "habilidad" }, { 28524, "aviso" } }, -- DBM-VanillaNaxx/FrostwyrmLair/Sapphiron.lua
    { 1, { 275, "habilidad" }, { 235, "habilidad" } }, -- DBM-VanillaNaxx/MilitaryQuarter/Gothik.lua
    { 0, { 57467, "habilidad" }, { 28863, "aviso" }, { 28883, "habilidad" }, { 29061, "habilidad" } }, -- DBM-VanillaNaxx/MilitaryQuarter/Horsemen.lua
    { 0, { 29107, "habilidad" }, { 29060, "habilidad" }, { 29061, "habilidad" }, { 605, "habilidad" } }, -- DBM-VanillaNaxx/MilitaryQuarter/Razuvious.lua
    { 0, { 30122, "habilidad" } }, -- DBM-VanillaNaxx/PlagueQuarter/Heigan.lua
    { 0, { 29234, "habilidad" }, { 29204, "habilidad" }, { 30281, "habilidad" } }, -- DBM-VanillaNaxx/PlagueQuarter/Loatheb.lua
    { 0, { 29213, "habilidad" }, { 29208, "habilidad" }, { 29247, "esbirros" } }, -- DBM-VanillaNaxx/PlagueQuarter/Noth.lua
    { 2, { 18500, "habilidad" }, { 18435, "habilidad" }, { 18392, "habilidad" }, { 17646, "habilidad" }, { 17086, "habilidad" }, { 18584, "aviso" }, { 68959, "esbirros" }, { 68958, "correr" }, { 18431, "aviso" } }, -- DBM-VanillaOnyxia/Onyxia.lua
    { 0, { 58678, "habilidad" }, { 60894, "habilidad" }, { 60880, "habilidad" } }, -- DBM-VoA/Archavon.lua
    { 0, { 64218, "habilidad" }, { 65279, "correr" } }, -- DBM-VoA/Emalon.lua
    { 0, { 66665, "habilidad" }, { 66725, "habilidad" }, { 66721, "habilidad" }, { 66684, "apartarse" } }, -- DBM-VoA/Koralon.lua
    { 0, { 72090, "habilidad" }, { 72034, "habilidad" }, { 72091, "habilidad" }, { 72004, "habilidad" }, { 300, "habilidad" } }, -- DBM-VoA/Toravon.lua
    { 0, { 37751, "habilidad" } }, -- DBM-WorldEvents/Holidays/Ahune.lua
    { 0, { 68821, "habilidad" }, { 68927, "suelo" } }, -- DBM-WorldEvents/Holidays/ApothecaryTrio.lua
    { 0, { 47310, "correr" }, { 47442, "habilidad" }, { 47376, "habilidad" }, { 47340, "habilidad" } }, -- DBM-WorldEvents/Holidays/CorenDirebrew.lua
    { 0, { 42380, "habilidad" }, { 42514, "habilidad" } }, -- DBM-WorldEvents/Holidays/HeadlessHorseman.lua
    { 0, { 24210, "aviso" }, { 24212, "habilidad" } }, -- DBM-ZG/Arlokk.lua
    { 0, { 24318, "habilidad" }, { 24314, "aviso" }, { 16856, "habilidad" } }, -- DBM-ZG/Bloodlord.lua
    { 0, { 24728, "habilidad" }, { 24664, "habilidad" }, { 24684, "habilidad" }, { 8269, "habilidad" }, { 24699, "habilidad" }, { 24683, "habilidad" } }, -- DBM-ZG/EdgeOfMadness.lua
    { 0, { 16099, "habilidad" }, { 22421, "habilidad" } }, -- DBM-ZG/Gahzranka.lua
    { 0, { 24324, "habilidad" }, { 24327, "habilidad" }, { 24328, "apartarse" }, { 24686, "habilidad" }, { 24689, "disipar" }, { 24690, "habilidad" }, { 24687, "habilidad" }, { 24688, "habilidad" } }, -- DBM-ZG/Hakkar.lua
    { 0, { 23918, "habilidad" }, { 22884, "habilidad" }, { 23952, "habilidad" }, { 23954, "interrumpir" } }, -- DBM-ZG/Jeklik.lua
    { 0, { 24306, "aviso" }, { 17172, "habilidad" }, { 24261, "habilidad" }, { 24466, "habilidad" }, { 24309, "cambiar" }, { 24262, "cambiar" } }, -- DBM-ZG/Jindo.lua
    { 0, { 24083, "habilidad" }, { 24300, "habilidad" }, { 24111, "habilidad" }, { 24109, "disipar" } }, -- DBM-ZG/Marli.lua
    { 1, { 21060, "habilidad" }, { 12540, "habilidad" }, { 24183, "habilidad" }, { 24208, "interrumpir" } }, -- DBM-ZG/Thekal.lua
    { 0, { 23865, "habilidad" }, { 23861, "habilidad" }, { 23895, "disipar" }, { 23860, "interrumpir" } }, -- DBM-ZG/Venoxis.lua
    { 0, { 43648, "aviso" } }, -- DBM-ZulAman/Akil'zon.lua
    { 0, { 43303, "habilidad" }, { 43139, "disipar" }, { 43290, "habilidad" }, { 43302, "aviso" } }, -- DBM-ZulAman/Halazzi.lua
    { 0, { 43140, "aviso" }, { 43962, "aviso" }, { 42630, "esquivar" } }, -- DBM-ZulAman/Jan'alai.lua
    { 0, { 43501, "habilidad" }, { 43383, "aviso" }, { 43548, "interrumpir" }, { 43451, "interrumpir" }, { 43431, "interrumpir" }, { 43421, "disipar" }, { 43429, "habilidad" }, { 43436, "cambiar" } }, -- DBM-ZulAman/Malacrass.lua
    { 0, { 42398, "habilidad" } }, -- DBM-ZulAman/Nalorakk.lua
    { 0, { 43093, "habilidad" }, { 43095, "disipar" }, { 43150, "habilidad" }, { 43213, "habilidad" } }, -- DBM-ZulAman/Zul'jin.lua
}
H.por = {
    [639] = 183, [642] = 188, [643] = 188, [644] = 187, [645] = 182, [646] = 186, [647] = 181, [1716] = 254,
    [1717] = 255, [1763] = 184, [1853] = 248, [2748] = 276, [3586] = 185, [3654] = 288, [3669] = 285, [3670] = 286,
    [3671] = 284, [3673] = 287, [3674] = 289, [3887] = 251, [3927] = 253, [3974] = 245, [3975] = 243, [3976] = 247,
    [3977] = 247, [3983] = 246, [4274] = 252, [4275] = 250, [4420] = 239, [4421] = 236, [4422] = 234, [4424] = 235,
    [4428] = 237, [4542] = 244, [4543] = 242, [4829] = 159, [4831] = 162, [4832] = 163, [4842] = 238, [4854] = 278,
    [4887] = 161, [5709] = 273, [5710] = 271, [5719] = 272, [5720] = 274, [5721] = 269, [5722] = 270, [5775] = 290,
    [5912] = 283, [6109] = 15, [6168] = 240, [6229] = 205, [6235] = 206, [6243] = 160, [6487] = 241, [6910] = 281,
    [7023] = 280, [7079] = 208, [7206] = 275, [7228] = 279, [7267] = 292, [7271] = 297, [7272] = 296, [7273] = 293,
    [7275] = 295, [7291] = 277, [7354] = 232, [7355] = 233, [7356] = 231, [7357] = 230, [7358] = 228, [7795] = 294,
    [7796] = 295, [7800] = 207, [8127] = 291, [8443] = 268, [8567] = 229, [8983] = 170, [9016] = 165, [9017] = 173,
    [9018] = 169, [9019] = 166, [9024] = 178, [9025] = 174, [9033] = 168, [9034] = 179, [9035] = 179, [9036] = 179,
    [9037] = 179, [9038] = 179, [9039] = 179, [9040] = 179, [9041] = 180, [9056] = 167, [9156] = 164, [9196] = 211,
    [9236] = 215, [9237] = 217, [9319] = 171, [9499] = 177, [9502] = 176, [9537] = 172, [9568] = 213, [9736] = 214,
    [9938] = 175, [10000] = 341, [10184] = 109, [10220] = 210, [10268] = 209, [10363] = 282, [10435] = 262, [10436] = 257,
    [10437] = 264, [10438] = 263, [10439] = 265, [10440] = 261, [10504] = 249, [10558] = 259, [10584] = 216, [10596] = 212,
    [10808] = 266, [10811] = 260, [10812] = 256, [10813] = 256, [10997] = 267, [11032] = 258, [11347] = 419, [11348] = 419,
    [11380] = 417, [11382] = 412, [11486] = 201, [11487] = 200, [11488] = 196, [11489] = 203, [11490] = 204, [11492] = 189,
    [11496] = 197, [11501] = 198, [11502] = 91, [11518] = 226, [11519] = 225, [11520] = 227, [11583] = 26, [11663] = 90,
    [11664] = 90, [11981] = 25, [11982] = 89, [11983] = 24, [11988] = 87, [12017] = 21, [12018] = 90, [12056] = 85,
    [12057] = 84, [12098] = 93, [12118] = 88, [12201] = 222, [12203] = 219, [12225] = 218, [12236] = 220, [12259] = 86,
    [12264] = 92, [12397] = 17, [12435] = 27, [13020] = 28, [13280] = 195, [13282] = 221, [13596] = 223, [13601] = 224,
    [14020] = 22, [14321] = 192, [14322] = 202, [14323] = 194, [14324] = 191, [14325] = 190, [14326] = 193, [14327] = 199,
    [14507] = 420, [14509] = 419, [14510] = 418, [14515] = 411, [14517] = 416, [14601] = 23, [14834] = 415, [14887] = 20,
    [14888] = 18, [14889] = 16, [14890] = 19, [14988] = 412, [15083] = 413, [15114] = 414, [15263] = 11, [15275] = 13,
    [15276] = 13, [15299] = 14, [15339] = 4, [15340] = 3, [15341] = 5, [15348] = 2, [15369] = 1, [15509] = 8,
    [15510] = 7, [15511] = 12, [15516] = 10, [15517] = 9, [15543] = 12, [15544] = 12, [15589] = 6, [15687] = 76,
    [15688] = 82, [15689] = 77, [15690] = 79, [15691] = 74, [15727] = 6, [15928] = 100, [15931] = 99, [15932] = 98,
    [15936] = 106, [15952] = 97, [15953] = 96, [15954] = 108, [15956] = 95, [15989] = 102, [15990] = 101, [16011] = 107,
    [16060] = 103, [16061] = 105, [16063] = 104, [16064] = 104, [16065] = 104, [16151] = 71, [16152] = 71, [16457] = 75,
    [16524] = 81, [16807] = 143, [16808] = 142, [17225] = 78, [17257] = 94, [17307] = 141, [17308] = 140, [17381] = 139,
    [17521] = 72, [17533] = 80, [17534] = 80, [17537] = 141, [17711] = 110, [17767] = 58, [17770] = 136, [17796] = 133,
    [17797] = 134, [17798] = 132, [17808] = 54, [17826] = 137, [17842] = 56, [17848] = 127, [17862] = 129, [17879] = 125,
    [17880] = 126, [17881] = 124, [17882] = 138, [17888] = 57, [17941] = 130, [17968] = 55, [17975] = 150, [17976] = 152,
    [17977] = 154, [17978] = 153, [17980] = 151, [17991] = 131, [18096] = 128, [18105] = 135, [18168] = 83, [18341] = 120,
    [18343] = 122, [18344] = 121, [18371] = 113, [18373] = 112, [18473] = 115, [18667] = 117, [18708] = 118, [18728] = 111,
    [18731] = 116, [18732] = 119, [18805] = 371, [18831] = 53, [18832] = 53, [18834] = 53, [18835] = 53, [18836] = 53,
    [19044] = 52, [19218] = 156, [19219] = 155, [19220] = 158, [19514] = 369, [19516] = 372, [19622] = 370, [19710] = 157,
    [20870] = 149, [20885] = 146, [20886] = 148, [20912] = 147, [21212] = 362, [21213] = 361, [21214] = 357, [21215] = 359,
    [21216] = 358, [21217] = 360, [21752] = 73, [22841] = 34, [22871] = 37, [22887] = 33, [22898] = 36, [22917] = 31,
    [22930] = 123, [22947] = 35, [22948] = 29, [22949] = 32, [22950] = 32, [22951] = 32, [22952] = 32, [23035] = 114,
    [23418] = 30, [23574] = 421, [23576] = 425, [23577] = 422, [23578] = 423, [23682] = 410, [23775] = 410, [23863] = 426,
    [23872] = 409, [23953] = 347, [23954] = 346, [23980] = 346, [24200] = 345, [24201] = 345, [24239] = 424, [24560] = 144,
    [24664] = 145, [24850] = 366, [24882] = 363, [25038] = 365, [25165] = 364, [25166] = 364, [25315] = 367, [25740] = 407,
    [25741] = 368, [26529] = 329, [26530] = 330, [26532] = 327, [26533] = 328, [26630] = 309, [26631] = 307, [26632] = 308,
    [26687] = 348, [26693] = 349, [26723] = 336, [26763] = 334, [26794] = 337, [26798] = 335, [26861] = 351, [27447] = 340,
    [27483] = 306, [27655] = 339, [27656] = 338, [27975] = 322, [27977] = 321, [27978] = 323, [28070] = 320, [28546] = 317,
    [28586] = 316, [28587] = 319, [28684] = 305, [28859] = 51, [28860] = 38, [28921] = 304, [28923] = 318, [29120] = 303,
    [29281] = 350, [29304] = 315, [29305] = 314, [29306] = 313, [29307] = 312, [29308] = 301, [29309] = 300, [29310] = 299,
    [29311] = 302, [29314] = 356, [29315] = 353, [29316] = 354, [30258] = 298, [30449] = 41, [30451] = 39, [30452] = 40,
    [30549] = 104, [30658] = 326, [31125] = 403, [31134] = 352, [32845] = 379, [32857] = 381, [32865] = 385, [32867] = 381,
    [32871] = 373, [32906] = 376, [32913] = 377, [32914] = 377, [32915] = 377, [32926] = 379, [32927] = 381, [32930] = 382,
    [33113] = 375, [33118] = 380, [33186] = 384, [33271] = 378, [33288] = 387, [33293] = 386, [33432] = 383, [33515] = 374,
    [33993] = 404, [34441] = 47, [34444] = 47, [34445] = 47, [34447] = 47, [34448] = 47, [34449] = 47, [34450] = 47,
    [34451] = 47, [34453] = 47, [34454] = 47, [34455] = 47, [34456] = 47, [34458] = 47, [34459] = 47, [34460] = 47,
    [34461] = 47, [34463] = 47, [34465] = 47, [34466] = 47, [34467] = 47, [34468] = 47, [34469] = 47, [34470] = 47,
    [34471] = 47, [34472] = 47, [34473] = 47, [34474] = 47, [34475] = 47, [34496] = 50, [34497] = 50, [34564] = 46,
    [34657] = 342, [34701] = 342, [34702] = 342, [34703] = 342, [34705] = 342, [34780] = 48, [34796] = 49, [34797] = 49,
    [34799] = 49, [34928] = 343, [35013] = 405, [35119] = 344, [35144] = 49, [35451] = 341, [35569] = 342, [35570] = 342,
    [35571] = 342, [35572] = 342, [35617] = 342, [36272] = 408, [36296] = 408, [36476] = 332, [36494] = 331, [36497] = 310,
    [36502] = 311, [36565] = 408, [36597] = 63, [36612] = 67, [36626] = 68, [36627] = 70, [36658] = 333, [36661] = 333,
    [36678] = 69, [36789] = 60, [36853] = 59, [36855] = 65, [36939] = 66, [37215] = 66, [37813] = 64, [37955] = 62,
    [37970] = 61, [37972] = 61, [37973] = 61, [38112] = 324, [38113] = 325, [38433] = 406, [39746] = 45, [39747] = 44,
    [39751] = 42, [39863] = 43, [99999] = 27,
}
