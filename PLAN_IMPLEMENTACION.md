# Plan de implementación — pendientes

Estado de partida: el motor de partida (fases, invocación en bloque, cadena de Programación, batalla, rondas 2 de 3, fin de ronda) funciona contra la IA y tiene 56 tests GUT en verde. Ver [IMPLEMENTACION_GODOT.md](IMPLEMENTACION_GODOT.md) para la arquitectura y [REGLAS_DE_NEGOCIO.md](REGLAS_DE_NEGOCIO.md) para las reglas.

Este documento lista lo que quedó pendiente, ordenado por prioridad. Cada etapa se cierra corriendo `tests/run_tests.tscn` (resultado en `tests/results.xml`) y probando `game_board.tscn`.

---

## Etapa A — Decisiones de diseño a confirmar

Antes de seguir con contenido conviene cerrar estas reglas, porque hoy son interpretaciones propias:

| Tema | Cómo está hoy | Dónde se cambia |
|---|---|---|
| Combate (§4) | La unidad *i* ataca a la unidad *i* rival (o a la primera); daño simultáneo; gana quien deja al rival sin Digimon o con más HP total. | `domain/battle_resolver.gd` → `resolve()` |
| Bonus de combo con 4+ copias (§7) | 0 | `BattleResolver.COMBO_BONUS_4PLUS_AP/HP` |
| Cartas permitidas en Load Phase (§4) | Todas las de Programación se pueden jugar en Load y en Compile. | `allowed_phases` de cada carta en `data/programs.json` |
| "All digimon" en buffs (Gold Aura, etc.) | Solo afecta a tus Digimon. | `side` del `target` en `data/programs.json` |
| Fortune Gate | Intercambia AP y HP de todos los Digimon rivales. | `data/programs.json` (pg-32) |
| Eclipse Undo, Chaos Virus | Solo apuntan a Digimon rivales. | `data/programs.json` (pg-10, pg-27) |
| Objetivos | Se eligen al jugar la carta; si desaparecen antes de resolverse, se elige otro solo. | `TargetSelector.resolve()` |
| Retador | El jugador humano es siempre el retador (pierde los empates). | `GameBoard.new_match()` |

**Criterio de cierre:** cada fila confirmada o corregida, y reflejada en `REGLAS_DE_NEGOCIO.md`.

## Etapa B — Carpetas y selección de mazo (§3)

Hoy cada partida usa un mazo de demo armado al azar (`GameBoard.build_demo_deck()`).

1. **Colección del jugador:** clase `PlayerCollection` (cartas que posee y cantidad), persistida en `user://` como JSON, siguiendo el patrón de `domain/deck_repository.gd`.
2. **Editor de carpetas:** escena para armar una carpeta de exactamente 40 cartas con máximo 4 copias, usando `Deck.validate()` y guardando con `DeckRepository`. Solo deja usar cartas de la colección.
3. **Selección antes de la batalla:** pantalla para elegir la carpeta guardada; `GameBoard` recibe el `Deck` en lugar de generarlo.
4. **Mazos de la IA:** mazos fijos por rival (por ejemplo, en `data/opponents.json`) en vez de aleatorios.
5. Ordenar `DB.MAZO1` / `DB.MAZO2` (hoy vacíos): borrarlos o usarlos como mazos iniciales.

**Criterio de cierre:** se puede armar, guardar, elegir y jugar con una carpeta propia; tests de colección y de validación.

## Etapa C — Economía y tienda (§8)

1. **Monedas por victoria:** al emitirse `match_ended` con victoria del humano, sumar monedas en `EconomyManager` (definir monto; hoy todos empiezan con 1000 sin regla).
2. **Persistir el saldo** en `user://` junto con la colección.
3. **`BoosterPack`:** que las cartas del sobre se agreguen a la colección (hoy no se guardan en ningún lado, `domain/booster_pack.gd:23`). Definir el contenido de cada sobre (las listas de "booster" de `reglas_del_juego.txt`).
4. **Tienda:** crear `scenes/ui/shop_ui.tscn` para `shop_ui.gd`. Corregir la ruta fija `$"../ResourceCounter/Label"`; sumar sobres y cartas sueltas en oferta.
5. Pantalla de inicio o menú para ir a jugar, a la tienda o a las carpetas.

**Criterio de cierre:** ganar da monedas, se compran sobres y las cartas aparecen en el editor de carpetas.

## Etapa D — Multijugador en red

Hoy `NetworkManager` (`scenes/network_manager.gd`) solo conecta host y cliente; el motor no se sincroniza, y `rpc_summon_digimon` / `rpc_remove_digimon` de `digimon_field.gd` quedaron sin uso.

1. **Host autoritativo:** el host corre `BattlePhaseManager`; el cliente manda *acciones* por RPC: `pass_turn`, `toggle_summon`, `confirm_summon`, `play_program` con sus objetivos y `next_round`.
2. **Serialización del estado:** convertir `MatchState` a un diccionario, ocultando la mano, el mazo y la selección de invocación del rival, y enviarlo después de cada `changed`.
3. **Referencias de cartas:** darle a cada copia en juego un id estable para poder referenciar objetivos entre procesos.
4. Integrar `scenes/ui/network_lobby.tscn` con `GameBoard` y quitar la IA cuando hay un rival humano.
5. Revisar `domain/room_manager.gd`: completarlo o eliminarlo si no hace falta.

**Criterio de cierre:** dos instancias juegan una partida completa sin desincronizarse.

## Etapa E — Contenido y datos

1. **Stats reales** de Goburimon, Devimon y Hagurumon. Hoy son provisorios dentro de `data/programs.json`; agregarlos a la base de Digimon.
2. **Colores de las cartas de Programación:** confirmarlos. Varios son supuestos, y afectan la energía al robar y a Cancel Wheel.
3. **Las 254 cartas restantes** de `reglas_del_juego.txt`: sumar los Digimon que faltan en `cards_database.gd`.
4. **Cartas inventadas** ("Armor 2x", "Red Energy +1", etc.): decidir si quedan o si se reemplazan por las originales.
5. **Pasar los Digimon a datos:** moverlos de `cards_database.gd` a `data/digimon.json`, igual que la Programación.

## Etapa F — UI y experiencia

1. **Arte de las cartas de Programación:** hoy muestran el dorso (`card_back4.webp`).
2. **Nombres cortados** en las cartas (por ejemplo "FLAME" en vez de "Flame Gatlin"): ajustar la fuente o usar autoajuste.
3. **Selector de objetivos:** muestra los stats base de la carta y no el AP/HP actual del Digimon en campo. Mostrar los actuales y resaltar los objetivos válidos sobre el tablero.
4. **Animaciones de batalla:** ataques, daño y cartas yendo a la basura. Hoy la batalla se resuelve de golpe.
5. **Ver la basura propia** (y la rival) con `CardGridPopup`.
6. **Pantallas de fin de ronda y de fin de partida.** Hoy son solo texto en el panel lateral.
7. **IA:**
   - Que cancele solo cartas dañinas para ella (hoy cancela todo lo que puede).
   - Que no juegue todas sus Programaciones seguidas.
   - Que evalúe mejor la invocación según el campo rival.
8. **Detalle visual:** al hacer clic en una carta ya elegida para invocar, se levanta dos veces por un instante.

## Etapa G — Deuda técnica

1. **Exportación:** agregar `data/*.json` al filtro de recursos de exportación, porque si no la build no incluye las cartas de Programación. Todavía no existe `export_presets.cfg`.
2. **Autoloads sin uso:** `EnergyTracker` (la energía ahora vive en `PlayerState`) y `CardsDatabase` (todo usa la clase estática `DB`). Quitarlos de `project.godot`.
3. **Enums duplicados:** `domain/card_type.gd` y `domain/colors.gd` repiten `DB.CARD_TYPE` / `DB.COLORS_CARD`. Borrarlos.
4. **UIDs inválidos** en `scenes/card.tscn` y `main.tscn` (advertencia "invalid UID … using text path"). Regenerarlos desde el editor.
5. **Imagen mal nombrada:** `digimon-images/MagnaGarurumon.jpg` difiere en mayúsculas del nombre en la base, y va a fallar en Linux/Android.
6. **`SPEC.md` desactualizado:** revisarlo o fusionarlo con `IMPLEMENTACION_GODOT.md`.
7. **`main.tscn`:** quedó como escena de prueba vieja. Decidir si se borra.
8. **Tests de UI:** sumar tests de `GameBoard` (flujo de selección de objetivos e invocación) con el doble de entrada de GUT.
9. **Commit:** todo el trabajo actual está sin commitear y hay archivos sin trackear (`domain/`, `data/`, `tests/`).
