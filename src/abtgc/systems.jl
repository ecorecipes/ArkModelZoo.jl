# --- Helpers ---

function _abt_build_network!(rng, state::ABTState, edges_to_nodes::Float64)
    n = state.n_agents
    target_edges = round(Int, edges_to_nodes * n)

    # Handle lonely nodes first: nodes with 0 edges get priority
    for _ in 1:target_edges
        # Find lonely nodes (degree 0)
        lonely = [i for i in 1:n if isempty(state.adj[i])]
        if !isempty(lonely)
            src = lonely[rand(rng, 1:length(lonely))]
        else
            src = rand(rng, 1:n)
        end
        # Find unlinked nodes with different color (do not create same-color links)
        candidates = [j for j in 1:n if j != src && !(j in state.adj[src]) && state.value[j] != state.value[src]]
        isempty(candidates) && continue
        tgt = candidates[rand(rng, 1:length(candidates))]
        push!(state.adj[src], tgt)
        push!(state.adj[tgt], src)
    end
    return
end

function _abt_count_bad_links(state::ABTState)
    count = 0
    for i in 1:state.n_agents
        for j in state.adj[i]
            if j > i && state.value[i] == state.value[j]
                count += 1
            end
        end
    end
    return count
end

function _abt_count_unhandled(state::ABTState)
    total = 0
    for i in 1:state.n_agents
        total += length(state.message_queue[i])
    end
    return total
end

function _abt_send_ok!(state::ABTState, sender::Int)
    for nb in state.adj[sender]
        push!(state.message_queue[nb], (:ok, sender, state.value[sender]))
    end
    return
end

function _abt_check_value!(rng, state::ABTState, agent::Int, all_colors::Vector{Int})
    # Find a value consistent with local_view and no_goods
    for c in all_colors
        if _abt_consistent(state, agent, c)
            if state.value[agent] != c
                state.value[agent] = c
                _abt_send_ok!(state, agent)
            end
            return true
        end
    end
    # No consistent value found — backtrack and retry once if a nogood was sent
    if _abt_backtrack!(state, agent, all_colors)
        for c in all_colors
            if _abt_consistent(state, agent, c)
                if state.value[agent] != c
                    state.value[agent] = c
                    _abt_send_ok!(state, agent)
                end
                return true
            end
        end
    end
    return false
end

function _abt_consistent(state::ABTState, agent::Int, color::Int)
    # Check against local_view: no neighbor should have same color
    for (nb, nb_val) in state.local_view[agent]
        if nb_val == color
            return false
        end
    end
    # Check against no_goods
    for ng in state.no_goods[agent]
        # A nogood {i=>vi, j=>vj, ...} is violated if all assignments match
        # and the agent's candidate color matches its entry
        all_match = true
        for (k, v) in ng
            if k == agent
                if color != v
                    all_match = false
                    break
                end
            else
                lv = get(state.local_view[agent], k, nothing)
                if lv === nothing || lv != v
                    all_match = false
                    break
                end
            end
        end
        if all_match
            return false
        end
    end
    return true
end

function _abt_handle_ok!(state::ABTState, agent::Int, sender::Int, val::Int, all_colors::Vector{Int}, rng)
    state.local_view[agent][sender] = val
    return if !_abt_consistent(state, agent, state.value[agent])
        _abt_check_value!(rng, state, agent, all_colors)
    end
end

function _abt_handle_nogood!(rng, state::ABTState, agent::Int, sender::Int, nogood_list::Vector{Dict{Int, Int}}, all_colors::Vector{Int})
    for ng in nogood_list
        push!(state.no_goods[agent], ng)
        # Load nogood values into local_view and add unknown agents as neighbors (no global read of state.value)
        for (k, v) in ng
            if k != agent
                state.local_view[agent][k] = v
                if !(k in state.adj[agent])
                    push!(state.adj[agent], k)
                    push!(state.adj[k], agent)
                    push!(state.message_queue[k], (:new_neighbor, agent, nothing))
                end
            end
        end
    end
    return _abt_check_value!(rng, state, agent, all_colors)
end

function _abt_handle_new_neighbor!(state::ABTState, agent::Int, sender::Int)
    # Send current value to new neighbor
    return push!(state.message_queue[sender], (:ok, agent, state.value[agent]))
end

function _abt_backtrack!(state::ABTState, agent::Int, all_colors::Vector{Int})
    # Build nogood from local_view (higher-priority assignments in conflict)
    ng = Dict{Int, Int}()
    for (k, v) in state.local_view[agent]
        ng[k] = v
    end
    if isempty(ng)
        return false  # Cannot backtrack further
    end
    # Send nogood to the lowest-who (minimum id) agent in the nogood per NetLogo source
    target = minimum(keys(ng))
    push!(state.message_queue[target], (:nogood, agent, [ng]))
    # Remove target from local_view
    delete!(state.local_view[agent], target)
    # Garbage collection: remove no_goods referencing target
    filter!(ngi -> !haskey(ngi, target), state.no_goods[agent])
    return true
end

# --- Systems ---

struct InitABTSystem <: System end

function initialize!(::InitABTSystem, world::World)
    params = get_resource(world, ABTParams)
    rng = get_resource(world, RNGResource).rng
    state = get_resource(world, ABTState)
    stats = get_resource(world, ABTStats)

    # Create agents at random positions with initial coloring for link generation
    for _ in 1:params.node_count
        val = rand(rng, 0:(params.possible_colors - 1))
        x = rand(rng) * Float64(params.grid_size)
        y = rand(rng) * Float64(params.grid_size)
        _abt_add_agent!(state, val, x, y)
    end

    # Build colorable network (only linking different-colored nodes)
    _abt_build_network!(rng, state, params.edges_to_nodes)

    # Re-draw random colors after linking (matching NetLogo setup-abt get-random),
    # giving ~1/possible_colors initial bad links; start with empty local views
    # and send initial ok messages to neighbors.
    for i in 1:state.n_agents
        state.value[i] = rand(rng, 0:(params.possible_colors - 1))
        empty!(state.local_view[i])
    end
    for i in 1:state.n_agents
        _abt_send_ok!(state, i)
    end

    stats.bad_links = _abt_count_bad_links(state)
    stats.unhandled_messages = _abt_count_unhandled(state)
    return nothing
end

struct ABTGoSystem <: System end

function update!(::ABTGoSystem, world::World)
    params = get_resource(world, ABTParams)
    rng = get_resource(world, RNGResource).rng
    state = get_resource(world, ABTState)
    stats = get_resource(world, ABTStats)
    all_colors = collect(0:(params.possible_colors - 1))

    # Find agents with non-empty queues
    important = [i for i in 1:state.n_agents if !isempty(state.message_queue[i])]

    if isempty(important)
        get_resource(world, Terminate).stop = true
        return nothing
    end

    # Pop at most one message per agent per tick in shuffled order (matching NetLogo handle-message)
    Random.shuffle!(rng, important)
    for agent in important
        isempty(state.message_queue[agent]) && continue
        msg = popfirst!(state.message_queue[agent])
        mtype, sender, payload = msg
        if mtype == :ok
            _abt_handle_ok!(state, agent, sender, payload::Int, all_colors, rng)
        elseif mtype == :nogood
            _abt_handle_nogood!(rng, state, agent, sender, payload::Vector{Dict{Int, Int}}, all_colors)
        elseif mtype == :new_neighbor
            _abt_handle_new_neighbor!(state, agent, sender)
        end
    end

    stats.bad_links = _abt_count_bad_links(state)
    stats.unhandled_messages = _abt_count_unhandled(state)
    return nothing
end

struct ABTTerminationSystem <: System end

function update!(::ABTTerminationSystem, world::World)
    params = get_resource(world, ABTParams)
    tick = get_resource(world, Tick)
    if tick.tick + 1 >= params.max_ticks
        get_resource(world, Terminate).stop = true
    end
    return nothing
end
