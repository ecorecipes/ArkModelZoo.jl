# Disinformation Bitstring Network


- [Overview](#overview)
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

**How do elite broadcasts, peer-to-peer network sharing, influencer
“trade-ups”, and rumor forgetting combine to circulate competing
disinformation narratives?**

This full bitstring disinformation model simulates `num_people` citizens
(a fraction `frac_influencers` designated as influencers) connected on a
`network_type` graph (`"preferential"`, `"small-world"`, or `"random"`)
alongside a single elite broadcaster and a spatial receptivity map
(`variant`, `initial_green_pct`). Each agent carries a binary bitstring
of length `max_rumors` recording which rumors it currently knows.

Every `model_rate_1_nth` ticks, non-elite agents act in shuffled order:
adopting a novel rumor from the elite (`elite_influence`), adopting a
rumor from informed network neighbors (`social_influence`), optionally
creating a new rumor (`rumor_generation`), and forgetting known rumors
(`dissipation_rate`). Influencers can also absorb rumors from regular
neighbors (`trade_up_influence`) and feed them upward.

**Tracked outputs:**

- **`EliteHeard`**: cumulative number of novel rumor adoptions directly
  from the elite broadcaster.
- **`SocialHeard`**: cumulative number of novel rumor adoptions from
  peer network neighbors.
- **`TradedUp`**: cumulative number of times an influencer adopted a
  rumor from a regular citizen.
- **`Created`**: cumulative number of newly generated rumors.

## Parameters

| Parameter | Type | Default | Description |
|----|----|----|----|
| `num_people` | `Int` | `100` | Number of regular citizens in the disinformation network (agents) |
| `frac_influencers` | `Float64` | `0.1` | Fraction of regular agents designated as high-influence hub nodes (0–1) |
| `network_type` | `String` | `"preferential"` | Social graph topology (`"preferential"`, `"small-world"`, or `"random"`) |
| `network_density` | `Float64` | `0.1` | Edge connection probability used when `network_type` is random (0–1) |
| `min_size` | `Int` | `1` | Minimum degree parameter for preferential-attachment network generation (edges/node) |
| `neighborhood_size` | `Int` | `4` | Initial ring degree used when `network_type` is small-world (neighbors) |
| `max_rumors` | `Int` | `10` | Length of the binary rumor bitstring (maximum distinct rumors tracked; rumors) |
| `elite_influence` | `Float64` | `0.6` | Per-tick probability that a citizen adopts a rumor broadcast by the elite source (0–1) |
| `social_influence` | `Float64` | `0.1` | Per-tick probability multiplier governing rumor adoption from informed network neighbors (0–1) |
| `trade_up_influence` | `Float64` | `0.1` | Probability that an influencer adopts a rumor from a regular neighbor (0–1) |
| `rumor_generation` | `Float64` | `0.05` | Per-tick probability that an eligible agent creates a novel rumor (0–1) |
| `initial_green_pct` | `Int` | `50` | Initial percentage of spatial patches initialized to the receptive elite-adoption state (%) |
| `variant` | `String` | `"irregular"` | Spatial elite-receptivity map variant (`"irregular"`, `"homogenous"`, or `"uniform"`) |
| `ticks_to_end` | `Int` | `3000` | Upper tick guard from the original NetLogo disinformation model (ticks) |
| `model_rate_1_nth` | `Int` | `1` | Tick stride controlling how often rumor-update steps execute (every Nth tick; ticks) |
| `heard_rumors_to_generate` | `Bool` | `true` | Whether an agent must have heard at least one rumor before generating a new one (boolean) |
| `influencers_generate_rumors` | `Bool` | `false` | Whether designated influencer nodes are allowed to originate new rumors (boolean) |
| `only_one_generates` | `Bool` | `true` | Whether at most one randomly chosen agent may originate a new rumor per tick (boolean) |
| `only_one_forgets` | `Bool` | `false` | Whether at most one randomly chosen agent forgets a rumor per tick (boolean) |
| `dissipation_rate` | `Float64` | `0.1` | Per-tick probability that an agent forgets a previously heard rumor (0–1) |
| `max_ticks` | `Int` | `200` | Maximum number of simulation ticks before termination (ticks) |
| `seed` | `Int` | `42` | Random number generator seed for reproducible simulation runs (integer) |

## Source Code

The Julia code to run this model:

``` julia
using ArkModelZoo
_, trajectory = run_disinfobitstringnw()
```

## Time Series

<img src="plot_timeseries.png" style="width:100.0%"
alt="Disinformation Bitstring Network time series of EliteHeard, SocialHeard, TradedUp, Created" />

*Figure 1: Default-parameter trajectory of `EliteHeard`, `SocialHeard`,
`TradedUp`, `Created` for Disinformation Bitstring Network, generated by
`vignettes/prerender.jl`.*

## Ensemble Runs

<img src="plot_ensemble.png" style="width:100.0%"
alt="Disinformation Bitstring Network ensemble mean and SD of EliteHeard" />

*Figure 2: Mean ± 1 SD of `EliteHeard` across 10 stochastic replicates
(seeds `1:10`), with error ribbons clamped at `>= 0` and any
early-terminating runs held at their final absorbing value.*

## Parameter Sensitivity

<img src="plot_sensitivity.png" style="width:100.0%"
alt="Disinformation Bitstring Network sensitivity of EliteHeard to elite_influence" />

*Figure 3: Effect of varying `elite_influence` over `0.2`, `0.6`, `0.9`
on `EliteHeard` (mean across 5 random seeds per setting), generated by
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
Base.@kwdef mutable struct DisBitParams
    num_people::Int = 100
    frac_influencers::Float64 = 0.1
    network_type::String = "preferential"
    network_density::Float64 = 0.1
    min_size::Int = 1
    neighborhood_size::Int = 4
    max_rumors::Int = 10
    elite_influence::Float64 = 0.6
    social_influence::Float64 = 0.1
    trade_up_influence::Float64 = 0.1
    rumor_generation::Float64 = 0.05
    initial_green_pct::Int = 50
    variant::String = "irregular"
    ticks_to_end::Int = 3000
    model_rate_1_nth::Int = 1
    heard_rumors_to_generate::Bool = true
    influencers_generate_rumors::Bool = false
    only_one_generates::Bool = true
    only_one_forgets::Bool = false
    dissipation_rate::Float64 = 0.1
    max_ticks::Int = 200
    seed::Int = 42
end
```

### Components (`components.jl`)

Components are lightweight data types attached to individual entities
(agents). Mutable structs hold per-entity state, while empty tag structs
act as markers for the ECS query system to efficiently filter entities.

``` julia
struct DisBitDummy end
```

### Resources (`resources.jl`)

Resources are world-level singletons shared across all systems, used for
global state and aggregate statistics.

``` julia
mutable struct DisBitNetwork
    n_total::Int                    # num_people + 1 (elite)
    adj::Vector{Set{Int}}
    agent_type::Vector{Int}         # 0=regular, 1=influencer, 2=elite
    rumors::Vector{BitVector}       # BitVector of length max_rumors per agent
    patch_vote::Matrix{Int}         # patch voting grid for irregular/block variant
end

function DisBitNetwork()
    DisBitNetwork(0, Set{Int}[], Int[], BitVector[], zeros(Int, 0, 0))
end

function _disbit_add_agent!(net::DisBitNetwork, max_rumors::Int)
    push!(net.adj, Set{Int}())
    push!(net.agent_type, 0)
    push!(net.rumors, falses(max_rumors))
    net.n_total += 1
    return net.n_total
end

function _disbit_add_edge!(net::DisBitNetwork, i::Int, j::Int)
    if j ∉ net.adj[i]
        push!(net.adj[i], j)
        push!(net.adj[j], i)
    end
end

mutable struct DisBitStats
    times_heard_from_elites::Int
    times_heard_from_social::Int
    times_traded_up::Int
    times_created_rumor::Int
end
DisBitStats() = DisBitStats(0, 0, 0, 0)
```

### Systems (`systems.jl`)

Systems contain the model logic and execute in a defined order each
tick. Each system struct implements either `initialize!` (run once at
setup) or `update!` (run every tick).

``` julia
# Participatory Disinformation NW+Bitstring — full variant with 3 network types and 3 elite variants

struct InitDisBitSystem <: System end

function _disbit_setup_irregular!(patch_vote::Matrix{Int}, rng, initial_green_pct::Int)
    w, h = size(patch_vote)
    for x in 1:w, y in 1:h
        patch_vote[x, y] = rand(rng, 0:99) < initial_green_pct ? 0 : 1
    end
    # Cellular automaton smoothing
    stop_count = 100
    for iter in 1:stop_count
        totals = zeros(Int, w, h)
        for x in 1:w, y in 1:h
            s = 0
            for dx in -1:1, dy in -1:1
                (dx == 0 && dy == 0) && continue
                nx, ny = x + dx, y + dy
                if 1 <= nx <= w && 1 <= ny <= h
                    s += patch_vote[nx, ny]
                end
            end
            totals[x, y] = s
        end
        any_changed = false
        for x in 1:w, y in 1:h
            prev = patch_vote[x, y]
            t = totals[x, y]
            if t < 3
                patch_vote[x, y] = 0
            elseif t == 3
                patch_vote[x, y] = 0
            elseif t == 4
                patch_vote[x, y] = 1 - patch_vote[x, y]
            elseif t == 5
                patch_vote[x, y] = 1
            else
                patch_vote[x, y] = 1
            end
            if patch_vote[x, y] != prev
                any_changed = true
            end
        end
        !any_changed && break
    end
end

function initialize!(::InitDisBitSystem, world::World)
    params = get_resource(world, DisBitParams)
    rng    = get_resource(world, RNGResource).rng
    net    = get_resource(world, DisBitNetwork)
    stats  = get_resource(world, DisBitStats)

    # Build network
    if params.network_type == "preferential"
        g = nw_generate_preferential_attachment(rng, params.num_people, params.min_size)
        for i in 1:g.n; _disbit_add_agent!(net, params.max_rumors); end
        net.adj[1:g.n] = g.adj
    elseif params.network_type == "random"
        g = nw_generate_random(rng, params.num_people, params.network_density)
        for i in 1:g.n; _disbit_add_agent!(net, params.max_rumors); end
        net.adj[1:g.n] = g.adj
    elseif params.network_type == "small-world"
        g = nw_generate_watts_strogatz(rng, params.num_people, params.neighborhood_size, 0.1)
        for i in 1:g.n; _disbit_add_agent!(net, params.max_rumors); end
        net.adj[1:g.n] = g.adj
    end

    # Assign influencers
    n_inf = max(1, round(Int, params.frac_influencers * params.num_people))
    indices = shuffle!(rng, collect(1:params.num_people))
    for k in 1:n_inf
        net.agent_type[indices[k]] = 1
    end

    # Create elite (last agent)
    elite_id = _disbit_add_agent!(net, params.max_rumors)
    net.agent_type[elite_id] = 2
    rumor_idx = rand(rng, 1:params.max_rumors)
    net.rumors[elite_id][rumor_idx] = true

    # Setup patch votes for variant
    pw = 33  # default NetLogo world width
    net.patch_vote = ones(Int, pw, pw)
    if params.variant == "uniform"
        # All vote=1 (all green/adopt)
    elseif params.variant == "block"
        green_y_pct = params.initial_green_pct
        cutoff = round(Int, pw * green_y_pct / 100)
        for x in 1:pw, y in 1:pw
            net.patch_vote[x, y] = y > cutoff ? 0 : 1
        end
    elseif params.variant == "irregular"
        _disbit_setup_irregular!(net.patch_vote, rng, params.initial_green_pct)
    end

    stats.times_heard_from_elites = 0
    stats.times_heard_from_social = 0
    stats.times_traded_up = 0
    stats.times_created_rumor = 0
    return nothing
end

# Bitstring helpers
function _disbit_adopt_rumor(my_rumors::BitVector, other_rumors::BitVector, rng)
    novel = other_rumors .& .!my_rumors
    if any(novel)
        novel_idx = findall(novel)
        chosen = novel_idx[rand(rng, 1:length(novel_idx))]
        result = copy(my_rumors)
        result[chosen] = true
        return result
    end
    return my_rumors
end

struct DisBitGoSystem <: System end

function update!(::DisBitGoSystem, world::World)
    params   = get_resource(world, DisBitParams)
    rng      = get_resource(world, RNGResource).rng
    net      = get_resource(world, DisBitNetwork)
    stats    = get_resource(world, DisBitStats)
    tick     = get_resource(world, Tick)
    elite_id = net.n_total  # last agent is elite

    # Check early termination: all heard all rumors
    all_heard = true
    for i in 1:params.num_people
        if !all(net.rumors[i])
            all_heard = false
            break
        end
    end
    if all_heard
        get_resource(world, Terminate).stop = true
        return nothing
    end

    # Only act on model-rate ticks
    if tick.tick % params.model_rate_1_nth != 0
        return nothing
    end

    # Process non-elite agents in random order
    order = shuffle!(rng, collect(1:params.num_people))
    for i in order
        net.agent_type[i] == 2 && continue  # skip elite

        # 1. Adopt from elite
        elite_adoption = params.elite_influence
        if params.variant == "irregular" || params.variant == "block"
            pw = size(net.patch_vote, 1)
            # Map agent to patch position (simple deterministic mapping)
            px = mod1(i, pw)
            py = mod1(div(i - 1, pw) + 1, pw)
            near_adopt = 0
            cnt = 0
            for dx in -1:1, dy in -1:1
                (dx == 0 && dy == 0) && continue
                nx, ny = px + dx, py + dy
                if 1 <= nx <= pw && 1 <= ny <= pw
                    cnt += 1
                    if net.patch_vote[nx, ny] == 1
                        near_adopt += 1
                    end
                end
            end
            near_pct = cnt > 0 ? near_adopt / 8.0 : 0.0
            own_adopt = net.patch_vote[px, py] == 1 ? 1.0 : 0.0
            elite_adoption = params.elite_influence * 0.5 * (near_pct + own_adopt)
        end

        if rand(rng) < elite_adoption
            new_rumors = _disbit_adopt_rumor(net.rumors[i], net.rumors[elite_id], rng)
            if new_rumors != net.rumors[i]
                net.rumors[i] = new_rumors
                stats.times_heard_from_elites += 1
            end
        end

        # 2. Adopt from network
        neighbors = net.adj[i]
        total_nbrs = length(neighbors)
        if total_nbrs > 0
            adopted_nbrs = [j for j in neighbors if any(net.rumors[j])]
            frac = length(adopted_nbrs) / total_nbrs
            if frac > 0.0 && rand(rng) < params.social_influence * frac
                source = adopted_nbrs[rand(rng, 1:length(adopted_nbrs))]
                new_rumors = _disbit_adopt_rumor(net.rumors[i], net.rumors[source], rng)
                if new_rumors != net.rumors[i]
                    net.rumors[i] = new_rumors
                    stats.times_heard_from_social += 1
                end
            end
        end

        # 3. Generate rumor
        if !params.only_one_generates || rand(rng, 0:(params.num_people-1)) == i - 1
            if net.agent_type[i] != 1 || params.influencers_generate_rumors
                if !params.heard_rumors_to_generate || any(net.rumors[i])
                    if rand(rng) < params.rumor_generation
                        pos = rand(rng, 1:params.max_rumors)
                        if !net.rumors[i][pos]
                            net.rumors[i][pos] = true
                            stats.times_created_rumor += 1
                        end
                    end
                end
            end
        end

        # 4. Forget rumor
        if !params.only_one_forgets || rand(rng, 0:(params.num_people-1)) == i - 1
            if rand(rng) < params.dissipation_rate
                pos = rand(rng, 1:params.max_rumors)
                net.rumors[i][pos] = false
            end
        end
    end

    # 5. Trade-up: influencer → elite
    influencer_ids = findall(==(1), net.agent_type)
    if !isempty(influencer_ids) && rand(rng) < params.trade_up_influence
        source = influencer_ids[rand(rng, 1:length(influencer_ids))]
        new_rumors = _disbit_adopt_rumor(net.rumors[elite_id], net.rumors[source], rng)
        if new_rumors != net.rumors[elite_id]
            net.rumors[elite_id] = new_rumors
            stats.times_traded_up += 1
        end
    end

    return nothing
end

struct DisBitTerminationSystem <: System end

function update!(::DisBitTerminationSystem, world::World)
    params = get_resource(world, DisBitParams)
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
function disinfobitstringnw_world(; initial_capacity::Int = 128)
    return World(DisBitDummy; initial_capacity = initial_capacity, allow_mutable = true)
end

function disinfobitstringnw_systems()
    return (InitDisBitSystem(), DisBitGoSystem(), DisBitTerminationSystem())
end

function disinfobitstringnw_model(params::DisBitParams = DisBitParams())
    world = disinfobitstringnw_world()
    _add_standard_resources!(world, params)
    add_resource!(world, DisBitNetwork())
    add_resource!(world, DisBitStats())
    scheduler = Scheduler(world, disinfobitstringnw_systems())
    initialize!(scheduler)
    return scheduler
end

struct DisBitObserver end

function disinfobitstringnw_headers(::DisBitObserver)
    return ["EliteHeard", "SocialHeard", "TradedUp", "Created"]
end

function disinfobitstringnw_values(::DisBitObserver, world::World)
    stats = get_resource(world, DisBitStats)
    return Float64[stats.times_heard_from_elites, stats.times_heard_from_social,
                    stats.times_traded_up, stats.times_created_rumor]
end

function run_disinfobitstringnw(; params::DisBitParams = DisBitParams(), observe::Bool = true)
    return _run_model(disinfobitstringnw_model, DisBitObserver(), disinfobitstringnw_values; params, observe)
end
```
