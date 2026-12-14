# Fire


- [Overview](#overview)
  - [WHAT IS IT?](#what-is-it)
  - [HOW IT WORKS](#how-it-works)
  - [THINGS TO NOTICE](#things-to-notice)
  - [THINGS TO TRY](#things-to-try)
  - [EXTENDING THE MODEL](#extending-the-model)
  - [NETLOGO FEATURES](#netlogo-features)
  - [RELATED MODELS](#related-models)
  - [CREDITS AND REFERENCES](#credits-and-references)
  - [HOW TO CITE](#how-to-cite)
  - [COPYRIGHT AND LICENSE](#copyright-and-license)
- [Parameters](#parameters)
- [Source Code](#source-code)
- [Time Series](#time-series)
- [Ensemble Runs](#ensemble-runs)
- [Parameter Sensitivity](#parameter-sensitivity)
- [Appendix: Source Code](#appendix-source-code)
  - [Parameters (`parameters.jl`)](#parameters-parametersjl)
  - [Components (`components.jl`)](#components-componentsjl)
  - [Resources (`resources.jl`)](#resources-resourcesjl)
  - [Systems (`systems.jl`)](#systems-systemsjl)
  - [Model (`model.jl`)](#model-modeljl)

## Overview

### WHAT IS IT?

This project simulates the spread of a fire through a forest. It shows
that the fire’s chance of reaching the right edge of the forest depends
critically on the density of trees. This is an example of a common
feature of complex systems, the presence of a non-linear threshold or
critical parameter.

### HOW IT WORKS

The fire starts on the left edge of the forest, and spreads to
neighboring trees. The fire spreads in four directions: north, east,
south, and west.

The model assumes there is no wind. So, the fire must have trees along
its path in order to advance. That is, the fire cannot skip over an
unwooded area (patch), so such a patch blocks the fire’s motion in that
direction.

### THINGS TO NOTICE

When you run the model, how much of the forest burns. If you run it
again with the same settings, do the same trees burn? How similar is the
burn from run to run?

Each turtle that represents a piece of the fire is born and then dies
without ever moving. If the fire is made of turtles but no turtles are
moving, what does it mean to say that the fire moves? This is an example
of different levels in a system: at the level of the individual turtles,
there is no motion, but at the level of the turtles collectively over
time, the fire moves.

### THINGS TO TRY

Set the density of trees to 55%. At this setting, there is virtually no
chance that the fire will reach the right edge of the forest. Set the
density of trees to 70%. At this setting, it is almost certain that the
fire will reach the right edge. There is a sharp transition around 59%
density. At 59% density, the fire has a 50/50 chance of reaching the
right edge.

Try setting up and running a BehaviorSpace experiment (see Tools menu)
to analyze the percent burned at different tree density levels. Plot the
burn-percentage against the density. What kind of curve do you get?

Try changing the size of the lattice (`max-pxcor` and `max-pycor` in the
Model Settings). Does it change the burn behavior of the fire?

### EXTENDING THE MODEL

What if the fire could spread in eight directions (including diagonals)?
To do that, use `neighbors` instead of `neighbors4`. How would that
change the fire’s chances of reaching the right edge? In this model,
what “critical density” of trees is needed for the fire to propagate?

Add wind to the model so that the fire can “jump” greater distances in
certain directions.

Add the ability to plant trees where you want them. What configurations
of trees allow the fire to cross the forest? Which don’t? Why is over
59% density likely to result in a tree configuration that works? Why
does the likelihood of such a configuration increase so rapidly at the
59% density?

The physicist Per Bak asked why we frequently see systems undergoing
critical changes. He answers this by proposing the concept of
\[self-organzing criticality\]
(https://en.wikipedia.org/wiki/Self-organized_criticality) (SOC). Can
you create a version of the fire model that exhibits SOC?

### NETLOGO FEATURES

Unburned trees are represented by green patches; burning trees are
represented by turtles. Two breeds of turtles are used, “fires” and
“embers”. When a tree catches fire, a new fire turtle is created; a fire
turns into an ember on the next turn. Notice how the program gradually
darkens the color of embers to achieve the visual effect of burning out.

The `neighbors4` primitive is used to spread the fire.

You could also write the model without turtles by just having the
patches spread the fire, and doing it that way makes the code a little
simpler. Written that way, the model would run much slower, since all of
the patches would always be active. By using turtles, it’s much easier
to restrict the model’s activity to just the area around the leading
edge of the fire.

See the “CA 1D Rule 30” and “CA 1D Rule 30 Turtle” for an example of a
model written both with and without turtles.

### RELATED MODELS

- Percolation
- Rumor Mill

### CREDITS AND REFERENCES

https://en.wikipedia.org/wiki/Forest-fire_model

### HOW TO CITE

If you mention this model or the NetLogo software in a publication, we
ask that you include the citations below.

For the model itself:

- Wilensky, U. (1997). NetLogo Fire model.
  http://ccl.northwestern.edu/netlogo/models/Fire. Center for Connected
  Learning and Computer-Based Modeling, Northwestern University,
  Evanston, IL.

Please cite the NetLogo software as:

- Wilensky, U. (1999). NetLogo. http://ccl.northwestern.edu/netlogo/.
  Center for Connected Learning and Computer-Based Modeling,
  Northwestern University, Evanston, IL.

### COPYRIGHT AND LICENSE

Copyright 1997 Uri Wilensky.

![CC BY-NC-SA
3.0](http://ccl.northwestern.edu/images/creativecommons/byncsa.png)

This model is licensed under the Creative Commons
Attribution-NonCommercial-ShareAlike 3.0 License. To view a copy of this
license, visit https://creativecommons.org/licenses/by-nc-sa/3.0/ or
send a letter to Creative Commons, 559 Nathan Abbott Way, Stanford,
California 94305, USA.

NetLogo itself is free software for non-commercial use under the terms
of the GNU General Public License ([see full license information
here](https://ccl.northwestern.edu/netlogo/docs/copyright.html)).

To inquire about commercial licenses for either NetLogo or specific
models from the models library, please contact
netlogo-commercial-admin@ccl.northwestern.edu.

This model was created as part of the project: CONNECTED MATHEMATICS:
MAKING SENSE OF COMPLEX PHENOMENA THROUGH BUILDING OBJECT-BASED PARALLEL
MODELS (OBPML). The project gratefully acknowledges the support of the
National Science Foundation (Applications of Advanced Technologies
Program) – grant numbers RED \#9552950 and REC \#9632612.

This model was developed at the MIT Media Lab using CM StarLogo. See
Resnick, M. (1994) “Turtles, Termites and Traffic Jams: Explorations in
Massively Parallel Microworlds.” Cambridge, MA: MIT Press. Adapted to
StarLogoT, 1997, as part of the Connected Mathematics Project.

This model was converted to NetLogo as part of the projects:
PARTICIPATORY SIMULATIONS: NETWORK-BASED DESIGN FOR SYSTEMS LEARNING IN
CLASSROOMS and/or INTEGRATED SIMULATION AND MODELING ENVIRONMENT. The
project gratefully acknowledges the support of the National Science
Foundation (REPP & ROLE programs) – grant numbers REC \#9814682 and
REC-0126227. Converted from StarLogoT to NetLogo, 2001.

<!-- 1997 2001 MIT -->

## Parameters

| Parameter | Type | Default | Description |
|----|----|----|----|
| `density` | `Float64` | `57.0` | Initial percentage of grid patches occupied by trees (%) |
| `grid_width` | `Int` | `251` | Horizontal width of the 2D simulation grid (patches) |
| `grid_height` | `Int` | `251` | Vertical height of the 2D simulation grid (patches) |
| `max_ticks` | `Int` | `200` | Maximum number of simulation ticks before termination (ticks) |
| `seed` | `Int` | `42` | Random number generator seed for reproducible simulation runs (integer) |

## Source Code

The Julia code to run this model:

``` julia
using ArkModelZoo
_, trajectory = run_fire()
```

## Time Series

<img src="plot_timeseries.png" style="width:100.0%"
alt="Fire time series of InitialTrees, BurnedTrees" />

*Figure 1: Default-parameter trajectory of `InitialTrees`, `BurnedTrees`
for Fire, generated by `vignettes/prerender.jl`.*

## Ensemble Runs

<img src="plot_ensemble.png" style="width:100.0%"
alt="Fire ensemble mean and SD of BurnedTrees" />

*Figure 2: Mean ± 1 SD of `BurnedTrees` across 10 stochastic replicates
(seeds `1:10`), with error ribbons clamped at `>= 0` and any
early-terminating runs held at their final absorbing value.*

## Parameter Sensitivity

<img src="plot_sensitivity.png" style="width:100.0%"
alt="Fire sensitivity of BurnedTrees to density" />

*Figure 3: Effect of varying `density` over `45.0`, `57.0`, `70.0` on
`BurnedTrees` (mean across 5 random seeds per setting), generated by
`vignettes/prerender.jl`.*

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
Base.@kwdef mutable struct FireParams
    density::Float64 = 57.0      # percent chance each patch has a tree
    grid_width::Int = 251        # -125..125 = 251 patches
    grid_height::Int = 251
    max_ticks::Int = 200
    seed::Int = 42
end
```

### Components (`components.jl`)

Components are lightweight data types attached to individual entities
(agents). Mutable structs hold per-entity state, while empty tag structs
act as markers for the ECS query system to efficiently filter entities.

``` julia
# Position on the grid (patch coordinates)
mutable struct FirePosition
    x::Int
    y::Int
end
FirePosition() = FirePosition(0, 0)

# Tag component: active fire (NetLogo breed "fires")
struct FireTag end

# Tag component: fading ember (NetLogo breed "embers")
struct EmberTag end

# Ember color for fade-out (NetLogo color value, starts at 15.0 = red)
mutable struct EmberColor
    color::Float64
end
EmberColor() = EmberColor(15.0)
```

### Resources (`resources.jl`)

Resources are world-level singletons shared across all systems, used for
global state and aggregate statistics.

``` julia
# Grid tracking patch state: 0=empty, 1=tree(green), 2=burned(black)
mutable struct FireGrid
    width::Int
    height::Int
    state::Matrix{Int}
end
FireGrid(w::Int, h::Int) = FireGrid(w, h, zeros(Int, w, h))

# Tracked globals matching NetLogo
mutable struct FireStats
    initial_trees::Int
    burned_trees::Int
end
FireStats() = FireStats(0, 0)
```

### Systems (`systems.jl`)

Systems contain the model logic and execute in a defined order each
tick. Each system struct implements either `initialize!` (run once at
setup) or `update!` (run every tick).

``` julia
# Fire model systems matching NetLogo Forest Fire
# Execution order: init → spread fires → fade embers → count/terminate

# --- Initialization ---
# NetLogo: ask patches [if random-float 100 < density → green]
#          ask patches with [pxcor = min-pxcor] [ ignite ]

struct InitFireSystem <: System end

function initialize!(::InitFireSystem, world::World)
    params = get_resource(world, FireParams)
    rng = get_resource(world, RNGResource).rng
    grid = get_resource(world, FireGrid)
    stats = get_resource(world, FireStats)

    # Plant trees: each patch has density% chance of being a tree
    # NetLogo: random-float 100 < density (continuous random, not integer)
    for x in 1:grid.width, y in 1:grid.height
        if rand(rng) * 100.0 < params.density
            grid.state[x, y] = 1  # tree (green)
        end
    end

    # Ignite left column (pxcor = min-pxcor = -125 → grid x=1)
    # NetLogo: ask patches with [pxcor = min-pxcor] [ ignite ]
    # ALL left-column patches are ignited, not just trees
    for y in 1:grid.height
        _ignite!(world, grid, stats, 1, y)
    end

    stats.initial_trees = count(==(1), grid.state)
    # NetLogo: set burned-trees 0 (ignition during setup doesn't count)
    stats.burned_trees = 0
    return nothing
end

# Ignite a patch: create fire entity, mark patch burned, increment count
function _ignite!(world::World, grid::FireGrid, stats::FireStats, x::Int, y::Int)
    new_entity!(world, (FirePosition(x, y), FireTag()))
    grid.state[x, y] = 2  # burned (black)
    stats.burned_trees += 1
    return nothing
end

# --- Fire Spread ---
# NetLogo: ask fires [ ask neighbors4 with [pcolor = green] [ ignite ] ; set breed embers ]

struct FireSpreadSystem <: System
    to_ignite::Vector{Tuple{Int,Int}}
    to_convert::Vector{Entity}
end
FireSpreadSystem() = FireSpreadSystem(Tuple{Int,Int}[], Entity[])

function update!(system::FireSpreadSystem, world::World)
    grid = get_resource(world, FireGrid)
    stats = get_resource(world, FireStats)

    empty!(system.to_ignite)
    empty!(system.to_convert)

    # Collect all current fires — NetLogo shuffles with `ask fires`
    fire_list = Entity[]
    fire_pos = Tuple{Int,Int}[]
    for (eids, positions, _) in Query(world, (FirePosition, FireTag))
        @inbounds for i in eachindex(positions)
            push!(fire_list, eids[i])
            push!(fire_pos, (positions[i].x, positions[i].y))
        end
    end

    # Shuffle fire processing order (NetLogo `ask` shuffles agentset)
    rng = get_resource(world, RNGResource).rng
    n = length(fire_list)
    for i in n:-1:2
        j = rand(rng, 1:i)
        fire_list[i], fire_list[j] = fire_list[j], fire_list[i]
        fire_pos[i], fire_pos[j] = fire_pos[j], fire_pos[i]
    end

    # Process each fire: spread to green neighbors, then mark for conversion
    # NetLogo default topology is toroidal (wrapping on both axes)
    w, h = grid.width, grid.height
    for k in 1:n
        px, py = fire_pos[k]
        for (dx, dy) in ((0, 1), (0, -1), (1, 0), (-1, 0))
            nx = mod1(px + dx, w)
            ny = mod1(py + dy, h)
            if grid.state[nx, ny] == 1  # tree (green)
                grid.state[nx, ny] = 2  # mark burned immediately to avoid double-ignite
                push!(system.to_ignite, (nx, ny))
                stats.burned_trees += 1
            end
        end
        push!(system.to_convert, fire_list[k])
    end

    # Create new fire entities for ignited patches
    for (x, y) in system.to_ignite
        new_entity!(world, (FirePosition(x, y), FireTag()))
    end

    # Convert fires to embers: remove FireTag, add EmberTag + EmberColor
    for eid in system.to_convert
        is_alive(world, eid) || continue
        exchange_components!(world, eid;
            add = (EmberTag(), EmberColor(15.0)),
            remove = (FireTag,),
        )
    end
    return nothing
end

# --- Ember Fade ---
# NetLogo: ask embers [ set color color - 0.3; if color < red - 3.5 [ set pcolor color; die ] ]

struct EmberFadeSystem <: System
    to_remove::Vector{Entity}
end
EmberFadeSystem() = EmberFadeSystem(Entity[])

function update!(system::EmberFadeSystem, world::World)
    empty!(system.to_remove)

    for (eids, _, _, colors) in Query(world, (FirePosition, EmberTag, EmberColor))
        @inbounds for i in eachindex(colors)
            colors[i].color -= 0.3
            if colors[i].color < 11.5  # red(15.0) - 3.5
                push!(system.to_remove, eids[i])
            end
        end
    end

    for eid in system.to_remove
        is_alive(world, eid) && remove_entity!(world, eid)
    end
    return nothing
end

# --- Termination ---
# NetLogo: if not any? turtles [ stop ]

struct FireTerminationSystem <: System end

function update!(::FireTerminationSystem, world::World)
    params = get_resource(world, FireParams)
    tick = get_resource(world, Tick)

    # Count all fire + ember entities (must fully consume iterator — no break)
    has_active = false
    for (eids, _) in Query(world, (FirePosition,))
        if !isempty(eids)
            has_active = true
        end
    end

    if !has_active || tick.tick + 1 >= params.max_ticks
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
function fire_world(; initial_capacity::Int = 8192)
    return World(
        FirePosition,
        FireTag,
        EmberTag,
        EmberColor;
        initial_capacity = initial_capacity,
        allow_mutable = true,
    )
end

function fire_systems()
    return (
        InitFireSystem(),
        FireSpreadSystem(),
        EmberFadeSystem(),
        FireTerminationSystem(),
    )
end

function fire_model(params::FireParams = FireParams())
    world = fire_world()
    _add_standard_resources!(world, params)
    add_resource!(world, FireGrid(params.grid_width, params.grid_height))
    add_resource!(world, FireStats())
    scheduler = Scheduler(world, fire_systems())
    initialize!(scheduler)
    return scheduler
end

struct FireObserver end

function fire_headers(::FireObserver)
    return ["InitialTrees", "BurnedTrees"]
end

function fire_values(::FireObserver, world::World)
    stats = get_resource(world, FireStats)
    return Float64[stats.initial_trees, stats.burned_trees]
end

function run_fire(; params::FireParams = FireParams(), observe::Bool = true)
    return _run_model(fire_model, FireObserver(), fire_values; params, observe)
end
```
