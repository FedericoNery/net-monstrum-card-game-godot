# Implementación en Godot — Minijuego de cartas

Este documento conecta las reglas de negocio definidas en [REGLAS_DE_NEGOCIO.md](REGLAS_DE_NEGOCIO.md) con el estado real del código Godot.

## 1. Arquitectura

La lógica de la partida es **estado puro** (sin nodos) en `domain/`, y la UI solo la muestra:

| Pieza | Archivo | Rol |
|---|---|---|
| Motor de partida | `domain/battle_phase_manager.gd` | Fases, turnos, invocación, cadena, rondas. Emite señales (`changed`, `phase_changed`, `round_ended`, `match_ended`, `logged`). |
| Estado | `domain/match_state.gd`, `domain/player_state.gd`, `domain/field_digimon.gd` | Jugadores, mazo, mano, campo, basura, S-Energy; movimiento entre zonas. |
| Batalla | `domain/battle_resolver.gd` | AP contra HP, combos, ganador de la ronda. |
| Cadena | `domain/chain_entry.gd`, `domain/chain_resolver.gd` | Ventana de reacción y resolución LIFO. |
| Efectos | `domain/effects/` | `EffectRegistry` (catálogo de operaciones), `TargetSelector` (objetivos), `ops/op_*.gd` (una por operación). |
| IA | `domain/simple_ai.gd` | Una acción por llamada (`SimpleAI.act`). |
| Cartas | `domain/card*.gd`, `cards_database.gd`, `data/programs.json` | Modelo y datos. |
| UI | `scenes/game_board.gd`, `player_hand.gd`, `scenes/digimon_field.gd`, `card_component.gd` | Sincronizan la vista con el estado. |

## 2. Tabla de cobertura

| Regla | Estado | Detalle |
|---|---|---|
| §2 Tipos de carta | 🟢 | `CardDigimon` y `CardProgramming`. Energy, Equipment y SummonDigimon son subtipos de Programación que generan sus efectos desde sus campos. |
| §2 Programación componible | 🟢 | Cada carta es una lista de efectos (`op` + parámetros + `target`). 10 operaciones: `modify_energy`, `modify_stats`, `swap_stats`, `damage`, `summon`, `move_card`, `draw`, `set_hand_size`, `take_control`, `cancel`. Las 60 cartas originales están en `data/programs.json`. |
| §3 Carpeta de 40, máx. 4 copias | 🟢 | `Deck.validate()`. |
| §4 Fases y rondas 2 de 3 | 🟢 | `BattlePhaseManager`. Si nadie puede robar o hay empate, pierde el retador. |
| §4 Robo de 6, mano máx. 10, perder sin mazo | 🟢 | Lo que excede la mano va a la basura. |
| §4/§5 Turnos alternados hasta dos pases seguidos | 🟢 | Load y Compile. |
| §4 Summon en bloque y simultánea | 🟢 | `toggle_summon` / `confirm_summon`: cada jugador elige en secreto; cuando confirman los dos, aparecen todos juntos. Se valida el costo total por color y el máximo de 5 en campo. |
| §4 Fin de ronda | 🟢 | Campo y mano a la basura (`clear_fields`, `discard_hands`); la S-Energy se conserva. |
| §5 Ventana de reacción y cadena LIFO | 🟢 | Solo cartas `cancel` en la ventana; el ejemplo de Delete Matrix de las reglas está como test. |
| §6 S-Energy | 🟢 | +1 por carta con color robada en Draw Phase; costo `max(0, nivel - 1)`. |
| §7 Combos | 🟢 | 3+ copias pelean como una unidad con AP/HP sumados. Bonus de 4+ = 0 (`BattleResolver.COMBO_BONUS_4PLUS_*`), pendiente de definir. |
| §8 Economía | 🟡 | `EconomyManager` y `BoosterPack` son autoloads, pero no hay colección del jugador ni escena de tienda. |
| Multijugador en red | 🔴 | `NetworkManager` existe pero el motor nuevo no está sincronizado por red. |

## 3. Interpretaciones adoptadas (no definidas en las reglas)

- **Combate**: la unidad *i* de cada lado ataca a la unidad *i* rival (o a la primera si el rival tiene menos); daño simultáneo. Gana la ronda quien deja al rival sin Digimon o, si ambos tienen, quien tiene más HP total. Está aislado en `BattleResolver.resolve`.
- **Objetivos**: se eligen al jugar la carta. Si un objetivo deja de existir antes de resolverse, se elige otro automáticamente.
- **Mazo/mano rival**: se toman al azar o desde arriba (el jugador no los ve).
- **Datos inventados**: Goburimon, Devimon y Hagurumon no existen en la base, así que sus cartas de invocación traen stats provisorios en `data/programs.json`. Los colores de varias cartas de Programación también son supuestos.

## 4. Cómo agregar cartas

1. Agregar una entrada a `data/programs.json` con `_id`, `name`, `description` y la lista `effects`.
2. Si hace falta una operación nueva: crear `domain/effects/ops/op_<nombre>.gd` que extienda `EffectOp`, y registrarla en `EffectRegistry.OPS` (o con `EffectRegistry.register()`).
3. Correr los tests: `test_all_program_cards_have_valid_effects` valida que todas las operaciones existan.

## 5. Tests

- GUT en `tests/unit/` (panel de GUT del editor).
- Alternativa sin caché del editor: ejecutar `tests/run_tests.tscn`; el resultado queda en `tests/results.xml`.

## 6. Pendientes

1. Colección del jugador, tienda (escena para `shop_ui.gd`) y monedas por victoria (§8).
2. Valor del bonus de combo con 4+ copias (§7).
3. Sincronizar el motor por red (`NetworkManager`).
4. Arte para las cartas de Programación (hoy usan el dorso).
