# Participatory Disinfo


- [Overview](#overview)
  - [WHAT IS IT?](#what-is-it)
  - [THINGS TO NOTICE](#things-to-notice)
  - [THINGS TO TRY](#things-to-try)
  - [EXTENDING THE MODEL](#extending-the-model)
  - [NETLOGO FEATURES](#netlogo-features)
  - [RELATED MODELS](#related-models)
  - [CREDITS AND REFERENCES](#credits-and-references)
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

The purpose of this model is to simulate the top-down/bottom-up dynamics
of what has come to be known as “participatory disinformation.”

See the article [“What is participatory
disinformation?”](https://www.cip.uw.edu/2021/05/26/participatory-disinformation-kate-starbird/)
for a description of the real-world phenomenon. This is based on the
work of researchers at the University of Washington Center for an
Informed Public, et al, in the context of disinformation about the 2020
United States presidential election.

In short, participatory disinformation describes the feedback loop by
which disinformation about a particular topic or “frame” is dissimenated
in a top-down fashion by political elites to their audiences, who then
produce their own false/misleading rumors about the topic in a bottom-up
participatory manner. These new rumors are then “traded-up” the media
chain by connected social media influencers in an attempt to reach the
ear of the political elites. Finally the political elites echo these new
rumors back to the audiences who originally created them, reinforcing
the frame of the disinformation story.

### THINGS TO NOTICE

It is easier to see some of the interesting behavior when you slow the
model down.

As elites adopt traded-up rumors and echo them back to the audiences,
you can see staggered “regimes” of mass rumor adoption that quickly
spread across the entire network. A newly generated rumor might be
slowly passed around the social network, but as soon as it is picked up
and echoed back by the elites it gets disperesed quickly and totally to
all of the elite-exposed agents. You can visually see this occur in the
world, and by looking at the “Rumors heard” line chart.

When rumor dissipation is turned on, rumors in the social network
fluctuate without settling into a pattern of total rumor adoption.
However for audience agents who have exposure to elite influence, the
repeated broadcasting of new and old rumors constantly reinforces the
“frame” of rumors and counteracts the ongoing dissipation of rumors. You
can visually see this in the world by comparing the color of agents with
and without elite exposure.

Sometimes specific rumors don’t catch on. Either they fail to get
randomly generated, or they aren’t traded up, or they are forgotten. It
is possible that in a given execution, only a handful of the total
rumors catch on and reach full information disperal, while other times
all of the rumors will eventually get fully adopted. Note: It is not yet
clear why this happens. It is possible that this is an artifact of the
rumor creation procedure instead of being a meaningful model dyname.
More testing and instrumentation is needed to better understand the
behavior.

Without rumor dissipation, the model is essentially a runaway
reinforcing feedback loop. It still demonstrates interesting patterns
like staggered regimes, but having a countervailing stabilizing feedback
loops makes the overall system dynamics more interesting.

### THINGS TO TRY

Try setting up the model with different variants of elite exposure
distribution and noting the effect this has on rumor adoption.

Try changing the relative balances of `elite-influence`,
`social-influence`, `trade-up-influence`, and `rumor-generation` and
seeing what effect this has on adoption and dispersal through the whole
network.

Try turning rumor `dissipation-rate` down to zero or up really high. How
much adoption influence is necessary for the amplifying feedback loop of
accumulating influence to continue dominating the stabilizing loop of
rumor dissipation?

### EXTENDING THE MODEL

This model could be extended in a number of ways:

We could expliclitly model the process by which newly generated rumors
are “traded up” to elite agents instead of this occurring automatically
outside of the social network. We could also include the elies as part
of the network itself instead of leaving them solely as a disconnected
media influence.

Influencers themselves could be modeled in a manner that more closely
resembles real-world patterns of social network influence. For example
the set of agents that are selected to be influencers could be weighted
to be drawn from the top end of the set of agents with a higher degree
of connectivity within the network. Additionally we don’t model
influencers as having any particular influence within the context of
social network adoption, but real-world influencers would certainly have
more peer-to-peer influence.

The rumor generation process itself is pretty naive and not informed by
any real world understanding of participatory rumors and conspiracy
theories (e.g. Mike Caulfield’s concept of “trope-field fit”). We could
more explicitly model how rumors are created relative to events and
ongoing narratives.

### NETLOGO FEATURES

This model makes use of the NetLogo network extension to simulate the
social network connection between audience agents.

The model also makes significant use of the third-party NetLogo
bitstring extension in order to model rumor adoption. See the
[netlogo-bitstring
documentation](https://github.com/garypolhill/netlogo-bitstring/tree/nl6)
for more details on how this extension works.

### RELATED MODELS

This model draws from and builds on foundational mechanics for
simulating information dispersal in a network from two other models from
the Modeling Commons:

- [The Spread of a Meme Across a Social
  Network](http://modelingcommons.org/browse/one_model/4424) by Kristen
  Amaddio

- [Correcting Information - delay and media
  effects](http://modelingcommons.org/browse/one_model/5125) by Kjirste
  Morrell

### CREDITS AND REFERENCES

Rand, W. Introduction to Agent-Based Modeling (Summer 2017) Unit 4,
Model.
https://s3.amazonaws.com/complexityexplorer/ABMwithNetLogo/model-7.nlogo
7:Influentials.

Starbird, K., et al. (2021) [“What is participatory
disinformation?”](https://www.cip.uw.edu/2021/05/26/participatory-disinformation-kate-starbird/).
Center for an Informed Public, University of Washington, Seattle, WA.

Wilensky, U. (2005). NetLogo Preferential Attachment model.
http://ccl.northwestern.edu/netlogo/models/PreferentialAttachment.
Center for Connected Learning and Computer-Based Modeling, Northwestern
University, Evanston, IL.

Wilensky, U. (1999). NetLogo. http://ccl.northwestern.edu/netlogo/.
Center for Connected Learning and Computer-Based Modeling, Northwestern
Institute on Complex Systems, Northwestern University, Evanston, IL.

### COPYRIGHT AND LICENSE

Copyright 2021 Scott Johnson.

This work is licensed under the Creative Commons
Attribution-NonCommercial-ShareAlike 3.0 License. To view a copy of this
license, visit http://creativecommons.org/licenses/by-nc-sa/3.0/ or send
a letter to Creative Commons, 559 Nathan Abbott Way, Stanford,
California 94305, USA.

This model was submitted as a student project for the Intro to
Agent-Based Modeling class, summer 2021, offered by Santa Fe Institute
and taught by William Rand.

## Parameters

| Parameter | Type | Default | Description |
|----|----|----|----|
| `num_people` | `Int` | `50` | Number of regular agents exchanging rumors (agents) |
| `frac_influencers` | `Float64` | `0.1` | Fraction of regular agents designated as high-influence hub nodes (0–1) |
| `min_size` | `Int` | `2` | Minimum degree parameter for preferential-attachment network generation (edges/node) |
| `max_rumors` | `Int` | `10` | Length of the binary rumor bitstring (maximum distinct rumors tracked; rumors) |
| `elite_influence` | `Float64` | `0.05` | Per-tick probability that a citizen adopts a rumor broadcast by the elite source (0–1) |
| `social_influence` | `Float64` | `0.3` | Per-tick probability multiplier governing rumor adoption from informed network neighbors (0–1) |
| `trade_up_influence` | `Float64` | `0.1` | Probability that an influencer adopts a rumor from a regular neighbor (0–1) |
| `rumor_generation` | `Float64` | `0.01` | Per-tick probability that an eligible agent creates a novel rumor (0–1) |
| `dissipation_rate` | `Float64` | `0.005` | Per-tick probability that an agent forgets a previously heard rumor (0–1) |
| `heard_rumors_to_generate` | `Bool` | `true` | Whether an agent must have heard at least one rumor before generating a new one (boolean) |
| `influencers_generate_rumors` | `Bool` | `false` | Whether designated influencer nodes are allowed to originate new rumors (boolean) |
| `only_one_generates` | `Bool` | `false` | Whether at most one randomly chosen agent may originate a new rumor per tick (boolean) |
| `only_one_forgets` | `Bool` | `false` | Whether at most one randomly chosen agent forgets a rumor per tick (boolean) |
| `model_rate_1_nth` | `Int` | `1` | Tick stride controlling how often rumor-update steps execute (every Nth tick; ticks) |
| `max_ticks` | `Int` | `200` | Maximum number of simulation ticks before termination (ticks) |
| `seed` | `Int` | `42` | Random number generator seed for reproducible simulation runs (integer) |

## Source Code

The Julia code to run this model:

``` julia
using ArkModelZoo
_, trajectory = run_participatorydisinfo()
```

## Time Series

<img src="plot_timeseries.png" style="width:100.0%"
alt="Participatory Disinfo time series of EliteHeard, SocialHeard, TradedUp, Created" />

*Figure 1: Default-parameter trajectory of `EliteHeard`, `SocialHeard`,
`TradedUp`, `Created` for Participatory Disinfo, generated by
`vignettes/prerender.jl`.*

## Ensemble Runs

<img src="plot_ensemble.png" style="width:100.0%"
alt="Participatory Disinfo ensemble mean and SD of SocialHeard" />

*Figure 2: Mean ± 1 SD of `SocialHeard` across 10 stochastic replicates
(seeds `1:10`), with error ribbons clamped at `>= 0` and any
early-terminating runs held at their final absorbing value.*

## Parameter Sensitivity

<img src="plot_sensitivity.png" style="width:100.0%"
alt="Participatory Disinfo sensitivity of SocialHeard to social_influence" />

*Figure 3: Effect of varying `social_influence` over `0.1`, `0.3`, `0.6`
on `SocialHeard` (mean across 5 random seeds per setting), generated by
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
Base.@kwdef mutable struct PDisParams
    num_people::Int = 50
    frac_influencers::Float64 = 0.1
    min_size::Int = 2
    max_rumors::Int = 10
    elite_influence::Float64 = 0.05
    social_influence::Float64 = 0.3
    trade_up_influence::Float64 = 0.1
    rumor_generation::Float64 = 0.01
    dissipation_rate::Float64 = 0.005
    heard_rumors_to_generate::Bool = true
    influencers_generate_rumors::Bool = false
    only_one_generates::Bool = false
    only_one_forgets::Bool = false
    model_rate_1_nth::Int = 1
    max_ticks::Int = 200
    seed::Int = 42
end
```

### Components (`components.jl`)

Components are lightweight data types attached to individual entities
(agents). Mutable structs hold per-entity state, while empty tag structs
act as markers for the ECS query system to efficiently filter entities.

``` julia
struct PDisDummy end
```

### Resources (`resources.jl`)

Resources are world-level singletons shared across all systems, used for
global state and aggregate statistics.

``` julia
mutable struct PDisNetwork
    n_total::Int
    adj::Vector{Set{Int}}
    agent_type::Vector{Int}         # 0=regular, 1=influencer, 2=elite
    rumors::Vector{BitVector}
end

function PDisNetwork()
    PDisNetwork(0, Set{Int}[], Int[], BitVector[])
end

function _pdis_add_agent!(net::PDisNetwork, max_rumors::Int)
    push!(net.adj, Set{Int}())
    push!(net.agent_type, 0)
    push!(net.rumors, falses(max_rumors))
    net.n_total += 1
    return net.n_total
end

function _pdis_add_edge!(net::PDisNetwork, i::Int, j::Int)
    if j ∉ net.adj[i]
        push!(net.adj[i], j)
        push!(net.adj[j], i)
    end
end

mutable struct PDisStats
    times_heard_from_elites::Int
    times_heard_from_social::Int
    times_traded_up::Int
    times_created_rumor::Int
end
PDisStats() = PDisStats(0, 0, 0, 0)
```

### Systems (`systems.jl`)

Systems contain the model logic and execute in a defined order each
tick. Each system struct implements either `initialize!` (run once at
setup) or `update!` (run every tick).

``` julia
# Participatory Disinfo (simplified) — preferential attachment + uniform elite

struct InitPDisSystem <: System end

function initialize!(::InitPDisSystem, world::World)
    params = get_resource(world, PDisParams)
    rng    = get_resource(world, RNGResource).rng
    net    = get_resource(world, PDisNetwork)
    stats  = get_resource(world, PDisStats)

    # Build preferential attachment network
    g = nw_generate_preferential_attachment(rng, params.num_people, params.min_size)
    for i in 1:g.n; _pdis_add_agent!(net, params.max_rumors); end
    net.adj[1:g.n] = g.adj

    # Assign influencers
    n_inf = max(1, round(Int, params.frac_influencers * params.num_people))
    indices = shuffle!(rng, collect(1:params.num_people))
    for k in 1:n_inf
        net.agent_type[indices[k]] = 1
    end

    # Create elite
    elite_id = _pdis_add_agent!(net, params.max_rumors)
    net.agent_type[elite_id] = 2
    rumor_idx = rand(rng, 1:params.max_rumors)
    net.rumors[elite_id][rumor_idx] = true

    # Uniform variant: all patches vote=1, so elite_adoption = elite_influence always
    stats.times_heard_from_elites = 0
    stats.times_heard_from_social = 0
    stats.times_traded_up = 0
    stats.times_created_rumor = 0
    return nothing
end

function _pdis_adopt_rumor(my_rumors::BitVector, other_rumors::BitVector, rng)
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

struct PDisGoSystem <: System end

function update!(::PDisGoSystem, world::World)
    params   = get_resource(world, PDisParams)
    rng      = get_resource(world, RNGResource).rng
    net      = get_resource(world, PDisNetwork)
    stats    = get_resource(world, PDisStats)
    tick     = get_resource(world, Tick)
    elite_id = net.n_total

    if tick.tick % params.model_rate_1_nth != 0
        return nothing
    end

    order = shuffle!(rng, collect(1:params.num_people))
    for i in order
        # 1. Adopt from elite (uniform: always full elite_influence)
        if rand(rng) < params.elite_influence
            new_rumors = _pdis_adopt_rumor(net.rumors[i], net.rumors[elite_id], rng)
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
                new_rumors = _pdis_adopt_rumor(net.rumors[i], net.rumors[source], rng)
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

    # 5. Trade-up
    influencer_ids = findall(==(1), net.agent_type)
    if !isempty(influencer_ids) && rand(rng) < params.trade_up_influence
        source = influencer_ids[rand(rng, 1:length(influencer_ids))]
        new_rumors = _pdis_adopt_rumor(net.rumors[elite_id], net.rumors[source], rng)
        if new_rumors != net.rumors[elite_id]
            net.rumors[elite_id] = new_rumors
            stats.times_traded_up += 1
        end
    end

    return nothing
end

struct PDisTerminationSystem <: System end

function update!(::PDisTerminationSystem, world::World)
    params = get_resource(world, PDisParams)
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
function participatorydisinfo_world(; initial_capacity::Int = 128)
    return World(PDisDummy; initial_capacity = initial_capacity, allow_mutable = true)
end

function participatorydisinfo_systems()
    return (InitPDisSystem(), PDisGoSystem(), PDisTerminationSystem())
end

function participatorydisinfo_model(params::PDisParams = PDisParams())
    world = participatorydisinfo_world()
    _add_standard_resources!(world, params)
    add_resource!(world, PDisNetwork())
    add_resource!(world, PDisStats())
    scheduler = Scheduler(world, participatorydisinfo_systems())
    initialize!(scheduler)
    return scheduler
end

struct PDisObserver end

function participatorydisinfo_headers(::PDisObserver)
    return ["EliteHeard", "SocialHeard", "TradedUp", "Created"]
end

function participatorydisinfo_values(::PDisObserver, world::World)
    stats = get_resource(world, PDisStats)
    return Float64[stats.times_heard_from_elites, stats.times_heard_from_social,
                    stats.times_traded_up, stats.times_created_rumor]
end

function run_participatorydisinfo(; params::PDisParams = PDisParams(), observe::Bool = true)
    return _run_model(participatorydisinfo_model, PDisObserver(), participatorydisinfo_values; params, observe)
end
```
