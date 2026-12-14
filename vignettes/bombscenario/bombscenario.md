# Bomb Scenario


- [Overview](#overview)
- [Parameters](#parameters)
- [Source Code](#source-code)
- [Time Series](#time-series)
- [Ensemble Runs](#ensemble-runs)
- [Appendix: Source Code](#appendix-source-code)
  - [Parameters (`parameters.jl`)](#parameters-parametersjl)
  - [Components (`components.jl`)](#components-componentsjl)
  - [Resources (`resources.jl`)](#resources-resourcesjl)
  - [Systems (`systems.jl`)](#systems-systemsjl)
  - [Model (`model.jl`)](#model-modeljl)

## Overview

**How effectively can patrolling security officers detect and arrest
suspicious commuters inside a crowded transit station layout?**

This GIS-driven agent-based security model simulates commuter movement
and police patrol inside a 93×535 transit station grid loaded from an
ESRI ASCII (`.asc`) raster via `data_path` (originally built for the
L’Enfant Plaza station raster `lenfant_new_clipped3.asc`). Positive
raster cells denote walkable concourse areas with directional
attractiveness weights, while `NODATA_value` (or values `< -9000`)
denote impassable walls.

At setup, 5 police officers are placed on random walkable patches. Every
5 ticks, 45 commuters spawn at the platform entry with a random travel
direction (`0` or `1`). Each tick, commuters accumulate a
`suspiciousness` counter and step toward the best walkable Moore
neighbor aligned with their travel direction. Officers scan a radius of
5 patches for the most suspicious commuter, move toward that target (or
patrol randomly if none is nearby), and arrest adjacent commuters whose
suspiciousness exceeds `1250`.

**Tracked output:**

- **`ArrestedTotal`**: cumulative number of suspicious commuters
  arrested by patrolling officers.

## Parameters

| Parameter | Type | Default | Description |
|----|----|----|----|
| `max_ticks` | `Int` | `50` | Maximum number of simulation ticks before termination (ticks) |
| `seed` | `Int` | `42` | Random number generator seed for reproducible simulation runs (integer) |
| `data_path` | `String` | `""` | Path to the required ESRI ASCII (.asc) raster file defining the spatial environment (filesystem path) |

## Source Code

This model requires an ESRI ASCII grid (`.asc`) raster defining the
station floorplan (`ncols`, `nrows`, `xllcorner`, `yllcorner`,
`cellsize`, `NODATA_value`; positive values mark walkable concourse
cells and `NODATA_value` marks walls — originally
`lenfant_new_clipped3.asc`). The snippet below generates a small
synthetic `.asc` station raster and runs the model directly:

``` julia
using ArkModelZoo

# Write a minimal synthetic ESRI ASCII (.asc) station raster
asc_path = tempname() * ".asc"
open(asc_path, "w") do io
    println(io, "ncols 20\nnrows 40\nxllcorner 0\nyllcorner 0\ncellsize 1\nNODATA_value -9999")
    for r in 1:40
        row = [(r == 1 || r == 40 || c == 1 || c == 20) ? "-9999" : string(10 + r) for c in 1:20]
        println(io, join(row, " "))
    end
end

_, trajectory = run_bombscenario(params = BombParams(data_path = asc_path))
```

## Time Series

<img src="plot_timeseries.png" style="width:100.0%"
alt="Bomb Scenario time series of ArrestedTotal" />

*Figure 1: Default-parameter trajectory of `ArrestedTotal` for Bomb
Scenario using a synthetic ESRI ASCII (`.asc`) raster fixture, generated
by `vignettes/prerender.jl`.*

## Ensemble Runs

<img src="plot_ensemble.png" style="width:100.0%"
alt="Bomb Scenario ensemble mean and SD of ArrestedTotal" />

*Figure 2: Mean ± 1 SD of `ArrestedTotal` across 10 stochastic
replicates (seeds `1:10`) using a synthetic ESRI ASCII (`.asc`) raster
fixture, with error ribbons clamped at `>= 0` and any early-terminating
runs held at their final absorbing value.*

## Appendix: Source Code

This model is implemented in the
[Ark.jl](https://github.com/sdwfrost/Ark.jl) Entity-Component-System
(ECS) framework. The code is split into five files, each with a distinct
role:

- **Parameters**: a mutable struct holding all configurable values.
- **Components**: lightweight data types attached to individual entities
  (agents).
- **Resources**: world-level shared state accessible to all systems.
- **Systems**: functions that operate on entities each tick, defining
  model behavior.
- **Model**: wiring that assembles the world, registers resources and
  systems, and provides the run entry point.

### Parameters (`parameters.jl`)

The parameter struct uses `@kwdef` so that every field has a default
value and can be overridden by keyword. These defaults match the
original NetLogo model’s slider settings.

``` julia
Base.@kwdef mutable struct BombParams
    max_ticks::Int = 50
    seed::Int = 42
    data_path::String = ""
end
```

### Components (`components.jl`)

Components are lightweight data types attached to individual entities
(agents). Mutable structs hold per-entity state, while empty tag structs
act as markers for the ECS query system to efficiently filter entities.

``` julia
mutable struct BombPosition
    x::Int
    y::Int
end
BombPosition() = BombPosition(0, 0)

struct OfficerTag end
struct CitizenTag end
struct BomberTag end

mutable struct BombCitizenState
    going_direction::Int    # 0 or 1
    suspiciousness::Float64
end
BombCitizenState() = BombCitizenState(0, 0.0)
```

### Resources (`resources.jl`)

Resources are world-level singletons shared across all systems, used for
global state and aggregate statistics.

``` julia
# Grid: 93×535 non-wrapping (NL -46..46 × -267..267)
# Offset: grid_x = nlx + 47, grid_y = nly + 268
mutable struct BombGrid
    width::Int
    height::Int
    patch_type::Matrix{Float64}   # walkable > 0, walls = 0
end
function BombGrid(w::Int, h::Int)
    BombGrid(w, h, zeros(w, h))
end

mutable struct BombStats
    arrested_total::Int
end
BombStats() = BombStats(0)
```

### Systems (`systems.jl`)

Systems contain the model logic and execute in a defined order each
tick. Each system struct implements either `initialize!` (run once at
setup) or `update!` (run every tick).

``` julia
# Bomb Scenario systems
# Order: init → spawn → citizen_move → officer_patrol → termination

# --- Initialization ---
struct InitBombSystem <: System end

function _bomb_walkable(grid::BombGrid, x::Int, y::Int)
    (x < 1 || x > grid.width || y < 1 || y > grid.height) && return false
    return grid.patch_type[x, y] > 0.0
end

function initialize!(::InitBombSystem, world::World)
    params = get_resource(world, BombParams)
    rng    = get_resource(world, RNGResource).rng
    grid   = get_resource(world, BombGrid)

    # Load raster and apply to grid
    raster = gis_load_asc(params.data_path)
    env = gis_envelope(raster)
    transform = gis_set_world_envelope(env, -46.0, 46.0, -267.0, 267.0)
    grid.patch_type = gis_apply_raster(raster, 93, 535, transform)

    # Replace nodata with 0 (walls)
    for i in eachindex(grid.patch_type)
        if grid.patch_type[i] < -9000.0
            grid.patch_type[i] = 0.0
        end
    end

    # Create 5 officers on random walkable patches
    walkable = Tuple{Int,Int}[]
    for x in 1:grid.width, y in 1:grid.height
        if grid.patch_type[x, y] > 0.0
            push!(walkable, (x, y))
        end
    end

    for _ in 1:min(5, length(walkable))
        idx = rand(rng, 1:length(walkable))
        wx, wy = walkable[idx]
        new_entity!(world, (BombPosition(wx, wy), OfficerTag()))
    end

    return nothing
end

# --- Spawn citizens every 5 ticks ---
struct BombSpawnSystem <: System end

function update!(::BombSpawnSystem, world::World)
    tick = get_resource(world, Tick)
    rng  = get_resource(world, RNGResource).rng
    grid = get_resource(world, BombGrid)

    # NL (28, -90) → grid (75, 178)
    spawn_x, spawn_y = 75, 178

    if tick.tick % 5 == 0
        for _ in 1:45
            dir = rand(rng, 0:1)
            state = BombCitizenState(dir, 0.0)
            new_entity!(world, (BombPosition(spawn_x, spawn_y), CitizenTag(), state))
        end
    end

    # Bombers every 200 ticks (won't trigger with max_ticks=50)
    if tick.tick > 0 && tick.tick % 200 == 0
        if _bomb_walkable(grid, spawn_x, spawn_y)
            new_entity!(world, (BombPosition(spawn_x, spawn_y), BomberTag()))
        end
    end

    return nothing
end

# --- Citizen movement and suspiciousness ---
struct BombCitizenMoveSystem <: System end

function update!(::BombCitizenMoveSystem, world::World)
    rng  = get_resource(world, RNGResource).rng
    grid = get_resource(world, BombGrid)

    for (_, positions, _, states) in Query(world, (BombPosition, CitizenTag, BombCitizenState))
        @inbounds for i in eachindex(positions)
            pos   = positions[i]
            state = states[i]
            state.suspiciousness += 1.0

            # Move to best walkable Moore neighbor (highest patch_type value)
            best_val = -Inf
            best_x, best_y = pos.x, pos.y
            for dx in -1:1, dy in -1:1
                (dx == 0 && dy == 0) && continue
                nx = pos.x + dx
                ny = pos.y + dy
                if _bomb_walkable(grid, nx, ny)
                    # Prefer direction based on goingDirection
                    dir_bonus = state.going_direction == 0 ? Float64(dy) : Float64(-dy)
                    val = grid.patch_type[nx, ny] + dir_bonus * 0.1
                    if val > best_val
                        best_val = val
                        best_x = nx
                        best_y = ny
                    end
                end
            end
            pos.x = best_x
            pos.y = best_y
        end
    end
    return nothing
end

# --- Officer patrol and arrests ---
struct BombOfficerSystem <: System
    to_arrest::Vector{Entity}
end
BombOfficerSystem() = BombOfficerSystem(Entity[])

function update!(system::BombOfficerSystem, world::World)
    grid  = get_resource(world, BombGrid)
    rng   = get_resource(world, RNGResource).rng
    stats = get_resource(world, BombStats)
    empty!(system.to_arrest)

    # Collect citizen positions and suspiciousness
    citizen_data = Tuple{Entity, Int, Int, Float64}[]
    for (eids, positions, _, states) in Query(world, (BombPosition, CitizenTag, BombCitizenState))
        @inbounds for i in eachindex(positions)
            push!(citizen_data, (eids[i], positions[i].x, positions[i].y, states[i].suspiciousness))
        end
    end

    # Officers move toward most suspicious nearby citizen and arrest
    for (_, positions, _) in Query(world, (BombPosition, OfficerTag))
        @inbounds for i in eachindex(positions)
            pos = positions[i]

            # Find most suspicious citizen within radius 5
            best_susp = -1.0
            best_cx, best_cy = pos.x, pos.y
            best_eid = nothing
            for (ceid, cx, cy, susp) in citizen_data
                dist = abs(cx - pos.x) + abs(cy - pos.y)
                if dist <= 5 && susp > best_susp
                    best_susp = susp
                    best_cx = cx
                    best_cy = cy
                    best_eid = ceid
                end
            end

            # Move toward that citizen
            if best_susp > 0.0
                dx = sign(best_cx - pos.x)
                dy = sign(best_cy - pos.y)
                nx = pos.x + dx
                ny = pos.y + dy
                if _bomb_walkable(grid, nx, ny)
                    pos.x = nx
                    pos.y = ny
                end
            else
                # Random patrol on walkable patches
                dx = rand(rng, -1:1)
                dy = rand(rng, -1:1)
                nx = pos.x + dx
                ny = pos.y + dy
                if _bomb_walkable(grid, nx, ny)
                    pos.x = nx
                    pos.y = ny
                end
            end

            # Arrest adjacent citizens with suspiciousness > 1250
            if best_eid !== nothing && best_susp > 1250.0
                dist = abs(best_cx - pos.x) + abs(best_cy - pos.y)
                if dist <= 1
                    push!(system.to_arrest, best_eid)
                    stats.arrested_total += 1
                end
            end
        end
    end

    for eid in system.to_arrest
        is_alive(world, eid) && remove_entity!(world, eid)
    end
    return nothing
end

# --- Termination ---
struct BombTerminationSystem <: System end

function update!(::BombTerminationSystem, world::World)
    params = get_resource(world, BombParams)
    tick   = get_resource(world, Tick)
    if tick.tick + 1 >= params.max_ticks
        get_resource(world, Terminate).stop = true
    end
    return nothing
end
```

### Model (`model.jl`)

The model file assembles all pieces: it creates the ECS `World` with the
required component types, registers resources, builds the `Scheduler`
with systems in execution order, and exposes the public `run` entry
point. The observer pattern records the trajectory each tick.

``` julia
function bombscenario_world(; initial_capacity::Int = 4096)
    return World(
        BombPosition,
        OfficerTag,
        CitizenTag,
        BomberTag,
        BombCitizenState;
        initial_capacity = initial_capacity,
        allow_mutable = true,
    )
end

function bombscenario_systems()
    return (
        InitBombSystem(),
        BombSpawnSystem(),
        BombCitizenMoveSystem(),
        BombOfficerSystem(),
        BombTerminationSystem(),
    )
end

function bombscenario_model(params::BombParams = BombParams())
    world = bombscenario_world()
    _add_standard_resources!(world, params)
    add_resource!(world, BombGrid(93, 535))
    add_resource!(world, BombStats())
    scheduler = Scheduler(world, bombscenario_systems())
    initialize!(scheduler)
    return scheduler
end

struct BombObserver end

function bombscenario_headers(::BombObserver)
    return ["ArrestedTotal"]
end

function bombscenario_values(::BombObserver, world::World)
    stats = get_resource(world, BombStats)
    return Float64[Float64(stats.arrested_total)]
end

function run_bombscenario(; params::BombParams = BombParams(), observe::Bool = true)
    return _run_model(bombscenario_model, BombObserver(), bombscenario_values; params, observe)
end
```
