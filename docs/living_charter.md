# The Living Charter — design & 50-hour roadmap

The Charter is the spine that ties Forager (hand gathering), Clicky Islands
(incremental town), BTD6 (tower defense), Lego Fortnite (base building &
villagers), Mini Land (adjacency/synergy), Terrafactor (automation chains &
drones), Bad North (coastal last stands) and Northgard (seasons, lore, feasts)
into one continuous journey. Objectives live in
`app/src/game/clicky/chronicle_catalog.gd`; progress, claiming and lifetime
counters live in `ClickyState` (`get_chronicle_metric`,
`claim_chronicle_current`) and persist across Set Sail and Ascension.

## How it plays

- Claimed **strictly in order** — the next objective is always the goal, shown
  in the camp tent's menu (the only ingame menu besides your inventory) and
  before a voyage.
- Metrics are **lifetime counters**, so a 60-second island hop never wastes
  progress and Ascension realms make later chapters faster, not shorter.
- Rewards alternate currencies (gold → gems → lore → XP → Reputation) so each
  claim also feeds a second system: forge upgrades, lore nodes, mastery,
  meta perks.

## Chapter map (target pacing)

| Chapter | Objectives | Teaches / unlocks | Rough time |
|---|---|---|---|
| I · First Law | gather 25 → hire 2 → Base Lv.2 → first ship | deposits, trees, building, worker assignment (right-click!), shipping | 0–1 h |
| II · The Workshop | 1,000 gathered, fossils, Base Lv.4, 8 buildings, first brew | production chains, ruins→artifacts, Market auto-sell, Cauldron blessings | 1–6 h |
| III · Guard the Shore | first tower → 5 waves → 100 kills → 3 bosses | BTD6 towers, target modes, Rally Horn, upgrade paths | 4–10 h |
| IV · The Northgard Year | Year 2, 3 lore nodes, Iron Gear, first feast | seasons/winter warmth, lore tree, gear workbench | 8–16 h |
| V · King & Forge | Kingdom, 5 building upgrades, 6 artifacts, Mastery 15, 20 contracts | Lv.3 buildings, Star Gem Forge, ascension prep | 14–28 h |
| VI · Eternal | 50/100 waves, Realm 1/5, 10 islands, Mastery 40 | elite affixes, Temperaments, endless realms | 28–50 h+ |

## Systems added/refined in 0.2.0

- **Visible workers** (`ClickyWorker` nodes synced in `world_screen.gd`):
  right-click deposits/ruins/buildings to assign; deposits and ruins harvest
  themselves (`WorldDeposit.step_workers`, `WorldRuin.step_workers`);
  production buildings require staffing, auto-staffed on placement in the world.
- **Building levels 1–3** (`ClickyCatalog.get_building_upgrade_cost`,
  `ClickyState.upgrade_building`/`sell_building`): speed ×1.0/1.6/2.2,
  housing ×level, comfort scaling, market batches 3/4/5, watchtower/cauldron
  lore ×level, sprite scale grows, demolish refunds 50% × level.
- **Tower specializations** (`EndgameCatalog.TOWER_PATHS`,
  `get_tower_path_stats`): Path A/B chosen at Lv.3 (free first pick, gold
  respec), doubled at Lv.5; applied in `DefenseController` to damage, rate,
  range, splash, pierce, chains, frost slow time and beacon aura.
- **Elite affixes** (`get_wave_affix`): waves 10/20/30/40… are Swift /
  Armored / Regenerating / Giant; bosses stay pure. Forecasts call them out.
- **Island Temperaments** (`GrandCatalog.get_temperaments_for_seed`): two
  seeded, previewable mutators per island (deterministic from `run_seed`, so
  the Voyage screen can show them before sailing and saves need no new field).
- **Winter teeth:** cold camps slow all worker output (already in
  `get_worker_speed_multiplier`); hosting a Feast restores warmth, as does
  Hearth Wood lore or stockpiling wood + food.

## Replayability loops

1. **New island** → new seed, new Temperaments, new biome layout, Charter
   lifetime progress, prestige Reputation → meta perks sooner each run.
2. **Ascension realm** → ×2 yield per realm, Star Gem forge persists.
3. **Defense** → infinite waves with affixes, respec towers per island layout.
4. **Contracts + events + expeditions** → rotating short-term goals on top of
   the Charter spine.
