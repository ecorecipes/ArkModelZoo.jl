# --- Small-world graph generation (Kleinberg 2D lattice + long-range shortcut) ---
# Matches NetLogo nw:generate-small-world turtles employeelinks rows cols clustering_exponent false.

function _prv_build_small_world!(net::PrvNetwork, rng, rows::Int, cols::Int, clustering_exponent::Float64)
    n = rows * cols
    for i in 1:n
        empty!(net.adjacency[i])
    end
    idx(r, c) = (r - 1) * cols + c

    # 1. Non-toroidal 4-neighbor grid lattice
    for r in 1:rows, c in 1:cols
        u = idx(r, c)
        if c < cols
            v = idx(r, c + 1)
            push!(net.adjacency[u], v)
            push!(net.adjacency[v], u)
        end
        if r < rows
            v = idx(r + 1, c)
            push!(net.adjacency[u], v)
            push!(net.adjacency[v], u)
        end
    end

    # 2. One long-range link per node with probability proportional to (Manhattan distance)^(-q)
    for r1 in 1:rows, c1 in 1:cols
        u = idx(r1, c1)
        candidates = Int[]
        weights = Float64[]
        w_sum = 0.0
        for r2 in 1:rows, c2 in 1:cols
            v = idx(r2, c2)
            (v == u || (v in net.adjacency[u])) && continue
            d = abs(r1 - r2) + abs(c1 - c2)
            w = Float64(d)^(-clustering_exponent)
            push!(candidates, v)
            push!(weights, w)
            w_sum += w
        end
        isempty(candidates) && continue
        draw = rand(rng) * w_sum
        acc = 0.0
        chosen = candidates[end]
        for (v, w) in zip(candidates, weights)
            acc += w
            if acc >= draw
                chosen = v
                break
            end
        end
        push!(net.adjacency[u], chosen)
        push!(net.adjacency[chosen], u)
    end
    return
end

# --- Initialization ---

struct InitPrvSystem <: System end

function initialize!(::InitPrvSystem, world::World)
    params = get_resource(world, PrvParams)
    rng = get_resource(world, RNGResource).rng
    net = get_resource(world, PrvNetwork)
    counters = get_resource(world, PrvCounters)
    stats = get_resource(world, PrvStats)

    _prv_build_small_world!(net, rng, params.rows, params.cols, params.clustering_exponent)

    adopters = 0
    for i in 1:net.n
        net.attitudes[i] = rand(rng)
        net.willingness[i] = rand(rng)
        net.updated_attitudes[i] = net.attitudes[i]
        net.adopted[i] = net.attitudes[i] >= params.adoption_threshold
        if net.adopted[i]
            adopters += 1
        end
    end

    counters.hr_tick_counter = 0
    counters.pv_tick_counter = 0

    stats.adopters_total = adopters
    stats.adopter_percent = 100.0 * adopters / net.n
    return nothing
end

# --- Propagate privacy thresholds (bounded-confidence averaging) ---

struct PrvPropagateSystem <: System end

function update!(::PrvPropagateSystem, world::World)
    params = get_resource(world, PrvParams)
    net = get_resource(world, PrvNetwork)
    threshold = params.bounded_confidence_threshold

    for i in 1:net.n
        my_att = net.attitudes[i]
        delta_sum = 0.0
        eligible_count = 0
        for nb in net.adjacency[i]
            diff = net.attitudes[nb] - my_att
            if abs(diff) <= threshold
                delta_sum += diff
                eligible_count += 1
            end
        end
        if eligible_count > 0
            att_delta = delta_sum / (1 + eligible_count)
            net.updated_attitudes[i] = my_att + net.willingness[i] * att_delta
        else
            net.updated_attitudes[i] = my_att
        end
    end
    return nothing
end

# --- Block update: copy updated attitudes ---

struct PrvBlockUpdateSystem <: System end

function update!(::PrvBlockUpdateSystem, world::World)
    net = get_resource(world, PrvNetwork)
    for i in 1:net.n
        net.attitudes[i] = clamp(net.updated_attitudes[i], 0.0, 1.0)
    end
    return nothing
end

# --- Check adopters ---

struct PrvCheckAdoptersSystem <: System end

function update!(::PrvCheckAdoptersSystem, world::World)
    params = get_resource(world, PrvParams)
    net = get_resource(world, PrvNetwork)
    stats = get_resource(world, PrvStats)
    adopters = 0
    for i in 1:net.n
        net.adopted[i] = net.attitudes[i] >= params.adoption_threshold
        if net.adopted[i]
            adopters += 1
        end
    end
    stats.adopters_total = adopters
    stats.adopter_percent = 100.0 * adopters / net.n
    return nothing
end

# --- HR material distribution ---

struct PrvHRSystem <: System end

function update!(::PrvHRSystem, world::World)
    params = get_resource(world, PrvParams)
    net = get_resource(world, PrvNetwork)
    counters = get_resource(world, PrvCounters)
    rng = get_resource(world, RNGResource).rng

    counters.hr_tick_counter += 1
    if !params.enable_hr
        return nothing
    end
    if counters.hr_tick_counter < counters.hr_tick_interval
        return nothing
    end
    counters.hr_tick_counter = 0
    # Push attitudes toward 1.0 for agents within HR bounded confidence threshold
    hr_threshold = params.hr_bounded_confidence_threshold
    for i in 1:net.n
        if abs(1.0 - net.attitudes[i]) <= hr_threshold
            delta = (1.0 - net.attitudes[i])
            net.attitudes[i] = clamp(net.attitudes[i] + net.willingness[i] * delta, 0.0, 1.0)
        end
    end
    return nothing
end

# --- Privacy violation ---

struct PrvPVSystem <: System end

function update!(::PrvPVSystem, world::World)
    params = get_resource(world, PrvParams)
    net = get_resource(world, PrvNetwork)
    counters = get_resource(world, PrvCounters)
    rng = get_resource(world, RNGResource).rng

    counters.pv_tick_counter += 1
    if !params.enable_pv
        return nothing
    end
    if counters.pv_tick_counter < counters.pv_tick_interval
        return nothing
    end
    counters.pv_tick_counter = 0

    # Power-law random shock: draw PL value, push attitudes down proportionally
    # NetLogo PLRandomValue: power-law distributed magnitude of privacy incident
    u = rand(rng)
    pl_value = u^2  # power-law concentrated near 0, max 1.0

    pv_threshold = params.pv_bounded_confidence_threshold
    for i in 1:net.n
        if net.attitudes[i] <= pv_threshold
            shock = pl_value * net.willingness[i] * net.attitudes[i] * 0.15
            net.attitudes[i] = clamp(net.attitudes[i] - shock, 0.0, 1.0)
        end
    end
    return nothing
end

# --- Termination ---

struct PrvTerminationSystem <: System end

function update!(::PrvTerminationSystem, world::World)
    params = get_resource(world, PrvParams)
    tick = get_resource(world, Tick)
    if tick.tick + 1 >= params.max_ticks
        get_resource(world, Terminate).stop = true
    end
    return nothing
end
