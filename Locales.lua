local _, enhancer = ...
local FLT = enhancer.OneForAll
if not FLT then return end

local settingsLabels = {
  "Restock (Enhancer)", "Additional settings and features for OneForAll.", "Bags & Loot",
  "Group & Chat", "NPCs & Vendors", "Map & Travel", "Minimap Buttons", "Combat & Healing",
  "OneForAll Enhancer %s loaded. Settings opened.",
}
local settingsTranslations = ({
  deDE = { "Nachfüllen (Enhancer)", "Zusätzliche Einstellungen und Funktionen für OneForAll.", "Taschen & Beute",
    "Gruppe & Chat", "NSCs & Händler", "Karte & Reisen", "Minikartenbuttons", "Kampf & Heilung", "OneForAll Enhancer %s geladen. Einstellungen geöffnet." },
  esES = { "Reponer (Enhancer)", "Funcionalidades y ajustes adicionales para OneForAll.", "Bolsas y botín",
    "Grupo y chat", "PNJ y vendedores", "Mapa y viajes", "Botones del minimapa", "Combate y sanación", "OneForAll Enhancer %s cargado. Ajustes abiertos." },
  frFR = { "Réassort (Enhancer)", "Fonctionnalités et réglages supplémentaires pour OneForAll.", "Sacs et butin",
    "Groupe et discussion", "PNJ et marchands", "Carte et voyages", "Boutons de la minicarte", "Combat et soins", "OneForAll Enhancer %s chargé. Réglages ouverts." },
  ptBR = { "Repor (Enhancer)", "Recursos e configurações adicionais para OneForAll.", "Bolsas e saque",
    "Grupo e bate-papo", "PNJs e vendedores", "Mapa e viagens", "Botões do minimapa", "Combate e cura", "OneForAll Enhancer %s carregado. Configurações abertas." },
})[FLT.Language()]
if settingsTranslations then
  for i, label in ipairs(settingsLabels) do FLT.L[label] = settingsTranslations[i] end
end
local transportMessages = {
  "Boat and zeppelin timers",
  "Show arrival and departure countdowns near docks and towers.",
  "Transport timers on the world map",
  "Show countdowns beside boat and zeppelin pins from Map Landmarks.",
  "Arrives in %s",
  "Departs in %s",
  "No Timer Available",
  "Share transport timers",
  "Exchange recent route sightings with other Enhancer users in your guild, party, or raid.",
}
local transportTranslations = ({
  deDE = {
    "Schiffs- und Zeppelintimer", "Zeigt Ankunfts- und Abfahrtszeiten an Anlegestellen und Türmen.",
    "Transporttimer auf der Weltkarte", "Zeigt Timer neben Schiffs- und Zeppelinsymbolen auf der Weltkarte.",
    "Ankunft in %s", "Abfahrt in %s", "Kein Timer verfügbar",
    "Transporttimer teilen", "Tauscht aktuelle Beobachtungen mit anderen Enhancer-Nutzern in deiner Gilde, Gruppe oder deinem Schlachtzug aus.",
  },
  esES = {
    "Temporizadores de barcos y zepelines", "Muestra la cuenta atrás de llegada y salida cerca de muelles y torres.",
    "Temporizadores de transporte en el mapa", "Muestra la cuenta atrás junto a los iconos de barcos y zepelines.",
    "Llega en %s", "Sale en %s", "Temporizador no disponible",
    "Compartir temporizadores de transporte", "Intercambia horarios recientes con otros usuarios de Enhancer de tu hermandad, grupo o banda.",
  },
  frFR = {
    "Minuteurs des bateaux et zeppelins", "Affiche les délais d’arrivée et de départ près des quais et des tours.",
    "Minuteurs de transport sur la carte", "Affiche les délais près des icônes de bateaux et de zeppelins.",
    "Arrivée dans %s", "Départ dans %s", "Aucun minuteur disponible",
    "Partager les minuteurs de transport", "Échange les relevés récents avec les autres utilisateurs d’Enhancer de votre guilde, groupe ou raid.",
  },
  ptBR = {
    "Temporizadores de barcos e zepelins", "Mostra a contagem de chegada e saída perto de cais e torres.",
    "Temporizadores de transporte no mapa", "Mostra a contagem ao lado dos ícones de barcos e zepelins.",
    "Chega em %s", "Parte em %s", "Temporizador indisponível",
    "Compartilhar temporizadores de transporte", "Troca registros recentes com outros usuários do Enhancer na sua guilda, grupo ou raide.",
  },
  ruRU = {
    "Таймеры кораблей и дирижаблей", "Показывает время до прибытия и отправления рядом с причалами и башнями.",
    "Таймеры транспорта на карте мира", "Показывает таймеры рядом со значками кораблей и дирижаблей.",
    "Прибытие через %s", "Отправление через %s", "Таймер недоступен",
    "Делиться таймерами транспорта", "Обменивается свежими наблюдениями с другими пользователями Enhancer в гильдии, группе или рейде.",
  },
})[FLT.Language()]
if transportTranslations then
  for i, message in ipairs(transportMessages) do FLT.L[message] = transportTranslations[i] end
end

local disableBookAlerts = ({
  deDE = "Buchwarnungen ausschalten",
  esES = "Desactivar avisos de libros",
  frFR = "Désactiver les alertes de livres",
  ptBR = "Desativar alertas de livros",
})[FLT.Language()]
if disableBookAlerts then FLT.L["Turn off book alerts"] = disableBookAlerts end

local thankDescriptions = {
  deDE = { "Leer = /thank. Emote, eigener Text oder /say, /yell, /whisper.", "Für Chat: /say, /yell oder /whisper und danach die Nachricht eingeben. %n ist der Name des Spielers. Für /say und /yell öffnet sich ein Fenster zur Bestätigung. /whisper und Emotes benötigen keine Bestätigung." },
  esES = { "Vacío = /thank. Emote, texto propio o /say, /yell, /whisper.", "Para el chat: escribe /say, /yell o /whisper seguido del mensaje. %n es el nombre del jugador. Para /say y /yell se abre una ventana de confirmación. /whisper y los emotes no necesitan confirmación." },
  frFR = { "Vide = /thank. Emote, texte ou /say, /yell, /whisper.", "Pour le chat : saisissez /say, /yell ou /whisper suivi du message. %n est le nom du joueur. Une fenêtre de confirmation s’ouvre pour /say et /yell. /whisper et les emotes ne nécessitent aucune confirmation." },
  ptBR = { "Vazio = /thank. Emote, texto ou /say, /yell, /whisper.", "Para o chat: digite /say, /yell ou /whisper seguido da mensagem. %n é o nome do jogador. Uma janela de confirmação aparece para /say e /yell. /whisper e emotes não precisam de confirmação." },
  ruRU = { "Пустое поле = /thank. Можно указать эмоцию, свой текст или команду /say, /yell, /whisper.", "Для отправки в чат введите /say, /yell или /whisper, а затем сообщение. Вместо %n подставляется имя игрока. Для /say и /yell появится окно подтверждения. Для /whisper и эмоций подтверждение не требуется." },
}
local thankDescription = thankDescriptions[FLT.Language()] or {
  "Empty = /thank. Emote, custom text, or /say, /yell, /whisper.",
  "For chat, enter /say, /yell or /whisper followed by your message. %n is the player's name. A confirmation window pops up for /say and /yell. Whispers and emotes do not need confirmation.",
}
local thankShort = "Empty = /thank. Or another emote (/hello) or your own text (/emote says thank you, %n!)."
local thankTip = "An emote command like /hello, /bow or /cheer is done at the player. /emote, /e, /me or text without a slash becomes an emote line in the chat; %n is the player's name."
FLT.L[thankShort] = thankDescription[1]
FLT.L[thankTip] = FLT.L[thankTip] .. " " .. thankDescription[2]

if FLT.Language() == "deDE" then
  FLT.L["Wishlist overview"] = "Wunschlistenübersicht"
  FLT.L["Adds an Overview button to the Wishlist tab. Requires a UI reload."] = "Fügt der Wunschliste eine Schaltfläche für die Übersicht hinzu. Erfordert ein Neuladen der Benutzeroberfläche."
  FLT.L["Show Bagnon slot padlocks"] = "Schlösser an Bagnon-Plätzen anzeigen"
  FLT.L["Customize Loot Feed text"] = "Text der Beuteanzeige anpassen"
  FLT.L["Book alert disable button"] = "Schaltfläche zum Abschalten von Buchhinweisen"
  FLT.L["Class trainer spell details"] = "Zauberdetails beim Klassenlehrer"
  FLT.L["Dungeon boss quest links"] = "Questlinks für Dungeonbosse"
  FLT.L["Transport map links"] = "Kartenlinks für Transportziele"
  FLT.L["Enhanced minimap collector"] = "Erweiterter Minikarten-Sammler"
  FLT.L["Automatic minimap tracking"] = "Automatische Minikartensuche"
  FLT.L["No tracking skills available"] = "Keine Suchfähigkeiten verfügbar"
  FLT.L["Restores tracking after you revive."] = "Schaltet die Suche nach der Wiederbelebung ein."
  FLT.L["Restores your chosen tracking spell at login and after resurrection if your character knows it."] = "Aktiviert beim Einloggen und nach der Wiederbelebung die gewählte Suche, sofern dein Charakter sie beherrscht."
  FLT.L["Find Herbs"] = "Kräutersuche"
  FLT.L["Find Minerals"] = "Mineraliensuche"
  FLT.L["Find Treasure"] = "Schatzsucher"
  FLT.L["Info Bar rate counters"] = "Stundenzähler in der Infoleiste"
  FLT.L["Russian game content names"] = "Russische Namen für Spielinhalte"
  FLT.L["Share game language"] = "Spielsprache teilen"
  FLT.L["Share your WoW client language with your current party or raid, including matched groups."] = "Teilt die Sprache deines WoW-Clients mit deiner aktuellen Gruppe oder deinem Schlachtzug, auch in automatisch zusammengestellten Gruppen."
  FLT.L["Show game language in tooltips"] = "Spielsprache im Tooltip anzeigen"
  FLT.L["Show the WoW client language shared by group members in their tooltips."] = "Zeigt die von Gruppenmitgliedern geteilte WoW-Clientsprache in ihren Tooltips an."
  FLT.L["Game language: %s"] = "Spielsprache: %s"
  FLT.L["English"] = "Englisch"
  FLT.L["French"] = "Französisch"
  FLT.L["German"] = "Deutsch"
  FLT.L["Spanish"] = "Spanisch"
  FLT.L["Portuguese"] = "Portugiesisch"
  FLT.L["Italian"] = "Italienisch"
  FLT.L["Russian"] = "Russisch"
  FLT.L["Korean"] = "Koreanisch"
  FLT.L["Simplified Chinese"] = "Chinesisch (vereinfacht)"
  FLT.L["Traditional Chinese"] = "Chinesisch (traditionell)"
  local translations = {
  ["XP per hour"] = "EP pro Stunde",
  ["Time to level"] = "Zeit bis zum Levelaufstieg",
  ["Gold per hour"] = "Gold pro Stunde",
  ["%s XP/h"] = "%s EP/h",
  ["%s (paused)"] = "%s (pausiert)",
  ["Max level"] = "Maximallevel",
  ["%d min"] = "%d Min.",
  ["%dh %02dm"] = "%d Std. %02d Min.",
  ["Pause"] = "Pause",
  ["Resume"] = "Weiter",
  ["Check HealBot spell ranks"] = "HealBot-Zauberränge prüfen",
  ["Offers the highest known rank for HealBot click bindings."] = "Bietet den höchsten bekannten Rang für HealBot-Klickbelegungen an.",
  ["Update HealBot bindings from %s to %s?"] = "HealBot-Belegungen von %s auf %s aktualisieren?",
  ["Update rank"] = "Rang aktualisieren",
  ["Keep rank"] = "Rang behalten",
  ["Collector button size"] = "Größe der Sammler-Schaltfläche",
  ["Changes the floating collector button (25–300%)."] = "Ändert die Größe der frei verschiebbaren Sammler-Schaltfläche (25–300 %).",
  ["Drag icons in the collector to reorder them."] = "Ziehe Symbole im Sammler, um sie neu anzuordnen.",
  ["Text style"] = "Textstil",
  ["Choose how Loot Feed text stands out."] = "Bestimmt, wie sich der Text der Beuteanzeige abhebt.",
  ["Standard outline"] = "Standardkontur",
  ["Thin outline"] = "Dünne Kontur",
  ["Shadow only"] = "Nur Schatten",
  ["Hide immediately"] = "Sofort ausblenden",
  ["Closes mouse-positioned tooltips without fading."] = "Blendet Tooltips an der Maus ohne Übergang aus.",
  ["Keep unit frame tooltips in their usual position"] = "Tooltips für Einheitenfenster an gewohnter Position anzeigen",
  ["Keeps party, raid, and other unit frame tooltips away from the mouse."] = "Zeigt Tooltips von Gruppen-, Schlachtzugs- und anderen Einheitenfenstern abseits der Maus an.",
  ["Nearby rare alerts"] = "Warnung vor seltenen Gegnern",
    ["Blizzard-style Bagnon sorting"] = "Bagnon-Sortierung im Blizzard-Stil",
    ["Alt-click to lock Bagnon slots"] = "Bagnon-Plätze per Alt-Klick sperren",
    ["Alt-left-click a slot in your bags or personal bank to lock or unlock it for Bagnon's local sort."] = "Mit Alt-Linksklick kannst du Plätze in deinen Taschen oder deiner persönlichen Bank für Bagnons lokale Sortierung sperren oder entsperren.",
    ["Use Blizzard-style ordering with Bagnon's slot locks in your bags and personal bank."] = "Sortiert deine Taschen und deine persönliche Bank im Blizzard-Stil und berücksichtigt gesperrte Bagnon-Plätze.",
  ["Shows a popup when a rare creature is nearby."] = "Zeigt seltene Gegner in der Nähe an.",
  ["Rare creature nearby"] = "Seltener Gegner in der Nähe",
    ["Chat history"] = "Chatverlauf",
    ["Restores chat after reloading or logging in."] = "Stellt den Chat nach dem Neuladen oder Einloggen wieder her.",
    ["Lines to keep per chat tab"] = "Gespeicherte Zeilen pro Chat-Tab",
    ["Prat or ForeverPlus controls restoration while its chat history is enabled."] = "Prat oder ForeverPlus stellt den Chat wieder her, solange dort der Chatverlauf aktiviert ist.",
    ["Player talent summary"] = "Spielertalente",
    ["Gathering skill requirements"] = "Sammelfertigkeit anzeigen",
    ["Shows required and current skill on herb and ore tooltips."] = "Zeigt die benötigte und aktuelle Fertigkeit im Tooltip von Kräutern und Erzvorkommen an.",
    ["%s %d required"] = "%s %d erforderlich",
    ["%s %d / %d required"] = "%s %d / %d erforderlich",
    ["%s %d / %d required (%d short)"] = "%s %d / %d erforderlich (%d fehlen)",
    ["%s %d required (not learned)"] = "%s %d erforderlich (nicht erlernt)",
    ["Fade world map while moving"] = "Weltkarte bei Bewegung ausblenden",
    ["Makes the world map transparent while your character moves."] = "Macht die Weltkarte beim Laufen teilweise durchsichtig.",
    ["Quest reward vendor prices"] = "Händlerpreise für Questbelohnungen",
    ["Shows the vendor price per item on quest rewards."] = "Zeigt bei Questbelohnungen den Händlerverkaufspreis pro Stück an.",
    ["Shows the main talent tree and points spent in each tree on player tooltips."] = "Zeigt den Haupttalentbaum und die verteilten Punkte im Spieler-Tooltip.",
    ["No talents"] = "Keine Talente",
  ["Click a pin to open its destination map."] = "Klick öffnet die Zielkarte.",
  ["Click: choose a destination"] = "Klick: Ziel auswählen",
  ["Restocking"] = "Vorräte auffüllen",
  ["Keep supplies in your bags."] = "Halte Vorräte in deinen Taschen bereit.",
  ["Bandages"] = "Verbände",
  ["Spell reagents"] = "Zauberreagenzien",
  ["Automatic chooses the highest usable bandage the merchant sells."] = "Automatisch wählt den besten nutzbaren Verband beim Händler.",
  ["Automatic tops up each usable poison family the merchant sells."] = "Automatisch füllt jede nutzbare Giftart auf, die der Händler anbietet.",
  ["Automatic tops up each spell reagent sold for your class and level."] = "Automatisch füllt jede angebotene Zauberreagenz für deine Klasse und Stufe auf.",
  ["Restock at merchants"] = "Vorräte beim Händler auffüllen",
  ["Settings are per character. Hold Shift when opening a merchant to skip purchases."] = "Einstellungen gelten pro Charakter. Halte beim Öffnen des Händlers Umschalt gedrückt, um Käufe zu überspringen.",
  ["Food"] = "Essen",
  ["Drinks"] = "Getränke",
  ["Ammo"] = "Munition",
  ["Minimum in bags. 0 disables this category."] = "Mindestbestand in den Taschen. 0 deaktiviert diese Kategorie.",
  ["Automatic uses the highest usable tier and prefers supplies you already carry in that tier. Ammo matches your ranged weapon. Visit merchants to add items to the list."] = "Automatisch wählt die höchste nutzbare Stufe und bevorzugt Vorräte dieser Stufe, die du bereits dabeihast. Munition passt zur Fernkampfwaffe. Besuche Händler, um ihr Angebot zur Liste hinzuzufügen.",
  ["Wishlist overview"] = "Wunschlistenübersicht",
  ["Source unknown"] = "Quelle unbekannt",
  ["Your wishlist is empty."] = "Deine Wunschliste ist leer.",
  ["Group wishlist by source"] = "Wunschliste nach Quelle gruppieren",
  ["Group the overview by dungeon or profession, with the most wished items first."] = "Gruppiert die Übersicht nach Dungeon oder Beruf. Dungeons mit den meisten Wunschgegenständen stehen zuerst.",
  ["Open wishlist in a separate window"] = "Wunschliste in einem separaten Fenster öffnen",
  ["Sync wishlist with Auctionator"] = "Wunschliste mit Auctionator synchronisieren",
  ["Keeps a separate Auctionator shopping list of this character's tradeable wishlist items."] = "Führt in Auctionator eine eigene Einkaufsliste mit den handelbaren Wunschgegenständen dieses Charakters.",
  ["Opens the Wishlist overview in a movable window."] = "Öffnet die Wunschlistenübersicht in einem verschiebbaren Fenster.",
  ["Hide boss quest markers"] = "Bossquest-Markierungen ausblenden",
  ["Shows the run as a list of its bosses: the next boss on top with a gold bar, the bosses killed folded into one line (with their kill times when unfolded), the rest under \"N more\"; a green triangle when a boss drops an upgrade for you, a star for your wishlist, a yellow \"?\" for an active boss quest and a grey \"?\" for a missing one. Click either marker to open the quest. The first line counts the bosses killed (3 / 8 defeated), the head holds map, quests and settings; below the time (with your best time), the mobs' XP and the gold. Left-click a boss: target it (a rare also gets a skull) and pick a raid mark in the dropdown, Shift-click: OneForAll on that boss, right-click: its loot (both close by themselves after 5 s). Drag to move, the corner to resize, /ofa tracker hides or shows it. Every run is kept in Dungeons & Raids > History, also with the tracker off."] = "Zeigt den Lauf als Liste seiner Bosse: der nächste Boss oben mit goldenem Balken, die getöteten Bosse in einer Zeile zusammengefasst (aufgeklappt mit ihren Kill-Zeiten), der Rest unter \"N weitere\"; ein grünes Dreieck, wenn ein Boss eine Verbesserung für dich droppt, ein Stern für deine Wunschliste, ein gelbes „?“ für eine aktive Bossquest und ein graues „?“ für eine fehlende. Klicke darauf, um die Quest zu öffnen. Die erste Zeile zählt die getöteten Bosse (3 / 8 besiegt), im Kopf Karte, Quests und Einstellungen; unten die Zeit (mit deiner Bestzeit), die XP der Gegner und das Gold. Linksklick auf einen Boss: ins Ziel nehmen (ein Rare bekommt dazu einen Totenkopf) und im Dropdown ein Zielsymbol wählen, Shift-Klick: OneForAll bei diesem Boss, Rechtsklick: seine Beute (beide schließen nach 5 s von selbst). Ziehen zum Verschieben, die Ecke zum Vergrößern, /ofa tracker blendet ihn aus oder ein. Jeder Lauf bleibt unter Dungeons & Raids > Verlauf, auch mit ausgeschaltetem Tracker.",
  }
  for key, value in pairs(translations) do FLT.L[key] = value end
end

if FLT.Language() == "esES" then
  local translations = {
  ["Collector button size"] = "Tamaño del botón del recolector",
  ["Changes the floating collector button (25–300%)."] = "Cambia el tamaño del botón flotante del recolector (25–300 %).",
  ["Drag icons in the collector to reorder them."] = "Arrastra los iconos en el recolector para reordenarlos.",
  ["Text style"] = "Estilo de texto",
  ["Choose how Loot Feed text stands out."] = "Elige cómo resaltar el texto del aviso de botín.",
  ["Standard outline"] = "Contorno normal",
  ["Thin outline"] = "Contorno fino",
  ["Shadow only"] = "Solo sombra",
  ["Hide immediately"] = "Ocultar de inmediato",
  ["Closes mouse-positioned tooltips without fading."] = "Oculta sin desvanecimiento los tooltips junto al ratón.",
  ["Keep unit frame tooltips in their usual position"] = "Mantener los tooltips de marcos de unidad en su posición habitual",
  ["Keeps party, raid, and other unit frame tooltips away from the mouse."] = "Muestra los tooltips de marcos de grupo, banda y otras unidades lejos del ratón.",
  ["Nearby rare alerts"] = "Avisos de criaturas poco comunes",
  ["Shows a popup when a rare creature is nearby."] = "Avisa si hay una criatura poco común cerca.",
  ["Rare creature nearby"] = "Criatura poco común cerca",
    ["Chat history"] = "Historial del chat",
    ["Restores chat after reloading or logging in."] = "Restaura el chat al recargar la interfaz o al iniciar sesión.",
    ["Lines to keep per chat tab"] = "Líneas guardadas por pestaña de chat",
    ["Prat or ForeverPlus controls restoration while its chat history is enabled."] = "Prat o ForeverPlus restaura el chat si tiene activado su historial.",
    ["Player talent summary"] = "Talentos del jugador",
    ["Gathering skill requirements"] = "Requisitos de recolección",
    ["Shows required and current skill on herb and ore tooltips."] = "Muestra la habilidad actual y la requerida en las descripciones de hierbas y menas.",
    ["%s %d required"] = "%s %d requerido",
    ["%s %d / %d required"] = "%s %d / %d requerido",
    ["%s %d / %d required (%d short)"] = "%s %d / %d requerido (faltan %d)",
    ["%s %d required (not learned)"] = "%s %d requerido (sin aprender)",
    ["Fade world map while moving"] = "Atenuar el mapa del mundo al moverse",
    ["Makes the world map transparent while your character moves."] = "Hace que el mapa del mundo sea parcialmente transparente al moverte.",
    ["Quest reward vendor prices"] = "Precio de venta de las recompensas de misión",
    ["Shows the vendor price per item on quest rewards."] = "Muestra el precio de venta por unidad de las recompensas de misión.",
    ["Shows the main talent tree and points spent in each tree on player tooltips."] = "Muestra la rama principal y los puntos de cada rama en la información del jugador.",
    ["No talents"] = "Sin talentos",
  ["Click a pin to open its destination map."] = "Haz clic para abrir el mapa de destino.",
  ["Click: choose a destination"] = "Clic: elige un destino",
  ["Restocking"] = "Reposición",
  ["Keep supplies in your bags."] = "Mantén suministros en tus bolsas.",
  ["Bandages"] = "Vendas",
  ["Spell reagents"] = "Componentes de hechizos",
  ["Automatic chooses the highest usable bandage the merchant sells."] = "El modo automático elige la mejor venda que puedas usar y que venda el comerciante.",
  ["Automatic tops up each usable poison family the merchant sells."] = "El modo automático repone cada tipo de veneno que puedas usar y que venda el comerciante.",
  ["Automatic tops up each spell reagent sold for your class and level."] = "El modo automático repone cada componente de hechizos disponible para tu clase y nivel.",
  ["Restock at merchants"] = "Reponer suministros con vendedores",
  ["Settings are per character. Hold Shift when opening a merchant to skip purchases."] = "Los ajustes son por personaje. Mantén Mayús al abrir un vendedor para omitir las compras.",
  ["Food"] = "Comida",
  ["Drinks"] = "Bebida",
  ["Ammo"] = "Munición",
  ["Minimum in bags. 0 disables this category."] = "Mínimo en las bolsas. 0 desactiva esta categoría.",
  ["Automatic uses the highest usable tier and prefers supplies you already carry in that tier. Ammo matches your ranged weapon. Visit merchants to add items to the list."] = "El modo automático elige el nivel más alto que puedas utilizar y da prioridad a los suministros que ya lleves de ese nivel. La munición coincide con tu arma a distancia. Visita vendedores para añadir sus artículos a la lista.",
  ["Wishlist overview"] = "Resumen de la lista de deseos",
  ["Source unknown"] = "Fuente desconocida",
  ["Your wishlist is empty."] = "Tu lista de deseos está vacía.",
  ["Group wishlist by source"] = "Agrupar la lista de deseos por fuente",
  ["Group the overview by dungeon or profession, with the most wished items first."] = "Agrupa el resumen por mazmorra o profesión. Primero aparecen las mazmorras con más objetos deseados.",
  ["Open wishlist in a separate window"] = "Abrir la lista de deseos en una ventana separada",
  ["Sync wishlist with Auctionator"] = "Sincronizar la lista de deseos con Auctionator",
  ["Keeps a separate Auctionator shopping list of this character's tradeable wishlist items."] = "Mantiene en Auctionator una lista de compras con los objetos comerciables que desea este personaje.",
  ["Opens the Wishlist overview in a movable window."] = "Abre el resumen de la lista de deseos en una ventana que puedes mover.",
  ["Hide boss quest markers"] = "Ocultar marcas de misiones de jefe",
  ["Shows the run as a list of its bosses: the next boss on top with a gold bar, the bosses killed folded into one line (with their kill times when unfolded), the rest under \"N more\"; a green triangle when a boss drops an upgrade for you, a star for your wishlist, a yellow \"?\" for an active boss quest and a grey \"?\" for a missing one. Click either marker to open the quest. The first line counts the bosses killed (3 / 8 defeated), the head holds map, quests and settings; below the time (with your best time), the mobs' XP and the gold. Left-click a boss: target it (a rare also gets a skull) and pick a raid mark in the dropdown, Shift-click: OneForAll on that boss, right-click: its loot (both close by themselves after 5 s). Drag to move, the corner to resize, /ofa tracker hides or shows it. Every run is kept in Dungeons & Raids > History, also with the tracker off."] = "Muestra la partida como una lista de sus jefes: el siguiente jefe arriba con una barra dorada, los jefes derrotados reunidos en una línea (con sus tiempos al desplegarla), el resto bajo \"N más\"; un triángulo verde cuando un jefe suelta una mejora para ti, una estrella para tu lista de deseos, un «?» amarillo para una misión de jefe activa y uno gris para una que te falte. Haz clic para abrir la misión. La primera línea cuenta los jefes derrotados (3 / 8 derrotados), la cabecera lleva mapa, misiones y ajustes; abajo el tiempo (con tu mejor tiempo), la XP de los enemigos y el oro. Clic izquierdo en un jefe: seleccionarlo (un raro recibe además una calavera) y elegir una marca en el desplegable, Mayús-clic: OneForAll en ese jefe, clic derecho: su botín (ambos se cierran solos tras 5 s). Arrastra para mover, la esquina para cambiar el tamaño, /ofa tracker lo oculta o lo muestra. Cada partida se guarda en Mazmorras y bandas > Historial, también con el rastreador desactivado.",
  }
  for key, value in pairs(translations) do FLT.L[key] = value end
end

if FLT.Language() == "frFR" then
  local translations = {
  ["Collector button size"] = "Taille du bouton du collecteur",
  ["Changes the floating collector button (25–300%)."] = "Modifie la taille du bouton flottant du collecteur (25–300 %).",
  ["Drag icons in the collector to reorder them."] = "Faites glisser les icônes dans le collecteur pour les réorganiser.",
  ["Text style"] = "Style du texte",
  ["Choose how Loot Feed text stands out."] = "Choisissez comment faire ressortir le texte du butin.",
  ["Standard outline"] = "Contour standard",
  ["Thin outline"] = "Contour fin",
  ["Shadow only"] = "Ombre seule",
  ["Hide immediately"] = "Masquer immédiatement",
  ["Closes mouse-positioned tooltips without fading."] = "Masque les infobulles à la souris sans fondu.",
  ["Keep unit frame tooltips in their usual position"] = "Garder les infobulles des cadres d’unité à leur place habituelle",
  ["Keeps party, raid, and other unit frame tooltips away from the mouse."] = "Affiche les infobulles des cadres de groupe, de raid et d’autres unités loin de la souris.",
  ["Nearby rare alerts"] = "Alertes de créatures rares",
  ["Shows a popup when a rare creature is nearby."] = "Affiche une alerte si une créature rare est proche.",
  ["Rare creature nearby"] = "Créature rare à proximité",
    ["Chat history"] = "Historique de discussion",
    ["Restores chat after reloading or logging in."] = "Restaure la discussion après un rechargement ou une connexion.",
    ["Lines to keep per chat tab"] = "Lignes conservées par onglet de discussion",
    ["Prat or ForeverPlus controls restoration while its chat history is enabled."] = "Prat ou ForeverPlus restaure la discussion si son historique est activé.",
    ["Player talent summary"] = "Talents du joueur",
    ["Gathering skill requirements"] = "Niveau requis pour la récolte",
    ["Shows required and current skill on herb and ore tooltips."] = "Affiche la compétence actuelle et celle requise dans les infobulles des plantes et des minerais.",
    ["%s %d required"] = "%s %d requis",
    ["%s %d / %d required"] = "%s %d / %d requis",
    ["%s %d / %d required (%d short)"] = "%s %d / %d requis (il manque %d)",
    ["%s %d required (not learned)"] = "%s %d requis (compétence non apprise)",
    ["Fade world map while moving"] = "Estomper la carte du monde en mouvement",
    ["Makes the world map transparent while your character moves."] = "Rend la carte du monde partiellement transparente lorsque vous vous déplacez.",
    ["Quest reward vendor prices"] = "Prix de vente des récompenses de quête",
    ["Shows the vendor price per item on quest rewards."] = "Affiche le prix de vente à l’unité des récompenses de quête.",
    ["Shows the main talent tree and points spent in each tree on player tooltips."] = "Affiche la branche principale et les points de chaque branche dans l’infobulle du joueur.",
    ["No talents"] = "Aucun talent",
  ["Click a pin to open its destination map."] = "Cliquez pour ouvrir la carte de destination.",
  ["Click: choose a destination"] = "Clic : choisir une destination",
  ["Restocking"] = "Réapprovisionnement",
  ["Keep supplies in your bags."] = "Gardez des provisions dans vos sacs.",
  ["Bandages"] = "Bandages",
  ["Spell reagents"] = "Composants de sorts",
  ["Automatic chooses the highest usable bandage the merchant sells."] = "Le mode automatique choisit le meilleur bandage utilisable vendu par le marchand.",
  ["Automatic tops up each usable poison family the merchant sells."] = "Le mode automatique renouvelle chaque famille de poison utilisable vendue par le marchand.",
  ["Automatic tops up each spell reagent sold for your class and level."] = "Le mode automatique renouvelle chaque composant de sort vendu pour votre classe et votre niveau.",
  ["Restock at merchants"] = "Se réapprovisionner chez les marchands",
  ["Settings are per character. Hold Shift when opening a merchant to skip purchases."] = "Les réglages sont propres au personnage. Maintenez Maj en ouvrant le marchand pour ignorer les achats.",
  ["Food"] = "Nourriture",
  ["Drinks"] = "Boissons",
  ["Ammo"] = "Munitions",
  ["Minimum in bags. 0 disables this category."] = "Minimum dans les sacs. 0 désactive cette catégorie.",
  ["Automatic uses the highest usable tier and prefers supplies you already carry in that tier. Ammo matches your ranged weapon. Visit merchants to add items to the list."] = "Le mode automatique choisit le meilleur niveau utilisable et privilégie les articles de ce niveau que vous portez déjà. Les munitions correspondent à votre arme à distance. Visitez des marchands pour ajouter leurs articles à la liste.",
  ["Wishlist overview"] = "Vue d’ensemble de la liste de souhaits",
  ["Source unknown"] = "Source inconnue",
  ["Your wishlist is empty."] = "Votre liste de souhaits est vide.",
  ["Group wishlist by source"] = "Grouper la liste de souhaits par source",
  ["Group the overview by dungeon or profession, with the most wished items first."] = "Groupe la vue d’ensemble par donjon ou métier. Les donjons avec le plus d’objets souhaités sont affichés en premier.",
  ["Open wishlist in a separate window"] = "Ouvrir la liste de souhaits dans une fenêtre séparée",
  ["Sync wishlist with Auctionator"] = "Synchroniser la liste de souhaits avec Auctionator",
  ["Keeps a separate Auctionator shopping list of this character's tradeable wishlist items."] = "Tient à jour dans Auctionator une liste de courses avec les objets échangeables souhaités par ce personnage.",
  ["Opens the Wishlist overview in a movable window."] = "Ouvre la vue d’ensemble de la liste de souhaits dans une fenêtre déplaçable.",
  ["Hide boss quest markers"] = "Masquer les marqueurs de quêtes de boss",
  ["Shows the run as a list of its bosses: the next boss on top with a gold bar, the bosses killed folded into one line (with their kill times when unfolded), the rest under \"N more\"; a green triangle when a boss drops an upgrade for you, a star for your wishlist, a yellow \"?\" for an active boss quest and a grey \"?\" for a missing one. Click either marker to open the quest. The first line counts the bosses killed (3 / 8 defeated), the head holds map, quests and settings; below the time (with your best time), the mobs' XP and the gold. Left-click a boss: target it (a rare also gets a skull) and pick a raid mark in the dropdown, Shift-click: OneForAll on that boss, right-click: its loot (both close by themselves after 5 s). Drag to move, the corner to resize, /ofa tracker hides or shows it. Every run is kept in Dungeons & Raids > History, also with the tracker off."] = "Affiche la course sous forme de liste de ses boss : le prochain boss en haut avec une barre dorée, les boss tués réunis sur une ligne (avec leurs temps une fois dépliée), le reste sous « N de plus » ; un triangle vert quand un boss lâche une amélioration pour vous, une étoile pour votre liste de souhaits, un « ? » jaune pour une quête de boss active et un gris pour une quête manquante. Cliquez dessus pour ouvrir la quête. La première ligne compte les boss tués (3 / 8 vaincus), l'en-tête porte la carte, les quêtes et les réglages ; en bas le temps (avec votre meilleur temps), l'XP des monstres et l'or. Clic gauche sur un boss : le cibler (un rare reçoit aussi un crâne) et choisir une marque dans le menu, Maj-clic : OneForAll sur ce boss, clic droit : son butin (les deux se ferment seuls après 5 s). Glisser pour déplacer, le coin pour redimensionner, /ofa tracker le masque ou l'affiche. Chaque course reste dans Donjons et raids > Historique, même tracker désactivé.",
  }
  for key, value in pairs(translations) do FLT.L[key] = value end
end

if FLT.Language() == "ptBR" then
  local translations = {
  ["Collector button size"] = "Tamanho do botão do coletor",
  ["Changes the floating collector button (25–300%)."] = "Altera o tamanho do botão flutuante do coletor (25–300%).",
  ["Drag icons in the collector to reorder them."] = "Arraste os ícones no coletor para reordená-los.",
  ["Text style"] = "Estilo do texto",
  ["Choose how Loot Feed text stands out."] = "Escolha como destacar o texto de saque.",
  ["Standard outline"] = "Contorno padrão",
  ["Thin outline"] = "Contorno fino",
  ["Shadow only"] = "Só sombra",
  ["Hide immediately"] = "Ocultar imediatamente",
  ["Closes mouse-positioned tooltips without fading."] = "Oculta as dicas junto ao mouse sem esmaecer.",
  ["Keep unit frame tooltips in their usual position"] = "Manter as dicas dos quadros de unidade na posição habitual",
  ["Keeps party, raid, and other unit frame tooltips away from the mouse."] = "Exibe as dicas dos quadros de grupo, raide e outras unidades longe do mouse.",
  ["Nearby rare alerts"] = "Alertas de criaturas raras",
  ["Shows a popup when a rare creature is nearby."] = "Mostra um aviso se houver uma criatura rara por perto.",
  ["Rare creature nearby"] = "Criatura rara por perto",
    ["Chat history"] = "Histórico de bate-papo",
    ["Restores chat after reloading or logging in."] = "Restaura o bate-papo após recarregar a interface ou entrar no jogo.",
    ["Lines to keep per chat tab"] = "Linhas salvas por aba de bate-papo",
    ["Prat or ForeverPlus controls restoration while its chat history is enabled."] = "Prat ou ForeverPlus restaura o bate-papo se o histórico dele estiver ativado.",
    ["Player talent summary"] = "Talentos do jogador",
    ["Gathering skill requirements"] = "Requisitos de coleta",
    ["Shows required and current skill on herb and ore tooltips."] = "Exibe a perícia atual e a necessária nas dicas de ervas e minérios.",
    ["%s %d required"] = "%s %d necessário",
    ["%s %d / %d required"] = "%s %d / %d necessário",
    ["%s %d / %d required (%d short)"] = "%s %d / %d necessário (faltam %d)",
    ["%s %d required (not learned)"] = "%s %d necessário (não aprendido)",
    ["Fade world map while moving"] = "Atenuar o mapa-múndi ao se mover",
    ["Makes the world map transparent while your character moves."] = "Deixa o mapa-múndi parcialmente transparente enquanto você se move.",
    ["Quest reward vendor prices"] = "Preço de venda das recompensas de missão",
    ["Shows the vendor price per item on quest rewards."] = "Mostra o preço de venda por unidade das recompensas de missão.",
    ["Shows the main talent tree and points spent in each tree on player tooltips."] = "Mostra a árvore principal e os pontos de cada árvore na dica do jogador.",
    ["No talents"] = "Sem talentos",
  ["Click a pin to open its destination map."] = "Clique para abrir o mapa de destino.",
  ["Click: choose a destination"] = "Clique: escolha um destino",
  ["Restocking"] = "Reposição",
  ["Keep supplies in your bags."] = "Mantenha suprimentos nas suas bolsas.",
  ["Bandages"] = "Bandagens",
  ["Spell reagents"] = "Reagentes de feitiços",
  ["Automatic chooses the highest usable bandage the merchant sells."] = "O modo automático escolhe a melhor bandagem utilizável que o mercador vende.",
  ["Automatic tops up each usable poison family the merchant sells."] = "O modo automático repõe cada família de veneno utilizável vendida pelo mercador.",
  ["Automatic tops up each spell reagent sold for your class and level."] = "O modo automático repõe cada reagente de feitiço vendido para sua classe e nível.",
  ["Restock at merchants"] = "Repor suprimentos em mercadores",
  ["Settings are per character. Hold Shift when opening a merchant to skip purchases."] = "As configurações são por personagem. Segure Shift ao abrir um mercador para pular as compras.",
  ["Food"] = "Comida",
  ["Drinks"] = "Bebidas",
  ["Ammo"] = "Munição",
  ["Minimum in bags. 0 disables this category."] = "Quantidade mínima nas bolsas. 0 desativa esta categoria.",
  ["Automatic uses the highest usable tier and prefers supplies you already carry in that tier. Ammo matches your ranged weapon. Visit merchants to add items to the list."] = "O modo automático escolhe o melhor nível utilizável e dá preferência aos suprimentos desse nível que você já carrega. A munição combina com sua arma de longo alcance. Visite mercadores para adicionar seus itens à lista.",
  ["Wishlist overview"] = "Visão geral da lista de desejos",
  ["Source unknown"] = "Fonte desconhecida",
  ["Your wishlist is empty."] = "Sua lista de desejos está vazia.",
  ["Group wishlist by source"] = "Agrupar a lista de desejos por fonte",
  ["Group the overview by dungeon or profession, with the most wished items first."] = "Agrupa a visão geral por masmorra ou profissão. As masmorras com mais itens desejados aparecem primeiro.",
  ["Open wishlist in a separate window"] = "Abrir a lista de desejos em uma janela separada",
  ["Sync wishlist with Auctionator"] = "Sincronizar a lista de desejos com o Auctionator",
  ["Keeps a separate Auctionator shopping list of this character's tradeable wishlist items."] = "Mantém no Auctionator uma lista de compras com os itens negociáveis desejados por este personagem.",
  ["Opens the Wishlist overview in a movable window."] = "Abre a visão geral da lista de desejos em uma janela móvel.",
  ["Hide boss quest markers"] = "Ocultar marcadores de missões de chefes",
  ["Shows the run as a list of its bosses: the next boss on top with a gold bar, the bosses killed folded into one line (with their kill times when unfolded), the rest under \"N more\"; a green triangle when a boss drops an upgrade for you, a star for your wishlist, a yellow \"?\" for an active boss quest and a grey \"?\" for a missing one. Click either marker to open the quest. The first line counts the bosses killed (3 / 8 defeated), the head holds map, quests and settings; below the time (with your best time), the mobs' XP and the gold. Left-click a boss: target it (a rare also gets a skull) and pick a raid mark in the dropdown, Shift-click: OneForAll on that boss, right-click: its loot (both close by themselves after 5 s). Drag to move, the corner to resize, /ofa tracker hides or shows it. Every run is kept in Dungeons & Raids > History, also with the tracker off."] = "Mostra a incursão como uma lista dos chefes: o próximo chefe no topo com uma barra dourada, os chefes derrotados reunidos em uma linha (com os tempos ao abrir), o resto em \"mais N\"; um triângulo verde quando um chefe solta uma melhoria para você, uma estrela para sua lista de desejos, um «?» amarelo para uma missão de chefe ativa e um cinza para uma missão que falta. Clique para abrir a missão. A primeira linha conta os chefes derrotados (3 / 8 derrotados), o cabeçalho traz mapa, missões e ajustes; embaixo o tempo (com seu melhor tempo), o XP dos inimigos e o ouro. Clique esquerdo em um chefe: selecioná-lo como alvo (um raro também recebe uma caveira) e escolher uma marca no menu, Shift-clique: OneForAll nesse chefe, clique direito: o saque dele (ambos fecham sozinhos após 5 s). Arraste para mover, o canto para redimensionar, /ofa tracker oculta ou mostra. Cada incursão fica em Masmorras e raides > Histórico, mesmo com o rastreador desligado.",
  }
  for key, value in pairs(translations) do FLT.L[key] = value end
end
