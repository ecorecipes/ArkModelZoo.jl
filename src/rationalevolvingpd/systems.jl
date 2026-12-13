# --- Helper: get Moore-8 neighbors on a torus ---
function _repd_neighbors(idx::Int, w::Int, h::Int)
    x = mod1(idx, w)
    y = (idx - 1) ÷ w + 1
    nbs = Int[]
    sizehint!(nbs, 8)
    for dy in -1:1, dx in -1:1
        (dx == 0 && dy == 0) && continue
        nx = mod1(x + dx, w)
        ny = mod1(y + dy, h)
        push!(nbs, (ny - 1) * w + nx)
    end
    return nbs
end

# Event pattern index: CC=1, CD=2, DC=3, DD=4
@inline function _event_idx(my_move::Int, partner_move::Int)
    return my_move * 2 + partner_move + 1
    # C=1,D=0: CC → 1*2+1+1=4... let me fix:
    # my_move: 1=C, 0=D; partner: 1=C, 0=D
    # We want: CC=1, CD=2, DC=3, DD=4
end

# Actually let's use: (my_move, partner_move) both 0 or 1
# CC(1,1)=1, CD(1,0)=2, DC(0,1)=3, DD(0,0)=4
@inline function _repd_event_idx(my::Int, partner::Int)
    if my == 1 && partner == 1
        return 1
    end
    if my == 1 && partner == 0
        return 2
    end
    if my == 0 && partner == 1
        return 3
    end
    return 4
end

# Payoff lookup: my_move (0=D,1=C) vs partner_move (0=D,1=C)
@inline function _repd_payoff(params::REPDParams, my::Int, partner::Int)
    if my == 1 && partner == 1
        return params.payoff_CC
    end
    if my == 1 && partner == 0
        return params.payoff_CD
    end
    if my == 0 && partner == 1
        return params.payoff_DC
    end
    return params.payoff_DD
end

# --- Initialization ---

struct InitREPDSystem <: System end

function initialize!(::InitREPDSystem, world::World)
    params = get_resource(world, REPDParams)
    rng = get_resource(world, RNGResource).rng
    state = get_resource(world, REPDState)
    stats = get_resource(world, REPDStats)

    n = state.n_patches
    # Select initial alive patches
    alive_indices = randperm(rng, n)[1:min(params.num_initial_people, n)]
    for idx in alive_indices
        state.alive[idx] = true
        state.energy[idx] = params.people_birth_energy
        state.counter[idx] = 20
        # Initialize emotion matrix with params defaults
        state.emo_matrix[idx, 1] = params.emo_CC
        state.emo_matrix[idx, 2] = params.emo_CD
        state.emo_matrix[idx, 3] = params.emo_DC
        state.emo_matrix[idx, 4] = params.emo_DD
        # Initialize 4 neurons with imprint = 1.0 (matching NetLogo source)
        for j in 1:4
            state.neuron_imprint[idx, j] = 1.0
        end
        state.current_event[idx] = 0
        state.my_move[idx] = 0
        state.played[idx] = false
        state.partner[idx] = 0
    end

    n_alive = count(state.alive)
    stats.n_alive = n_alive
    stats.n_neurons = n_alive * 4
    return nothing
end

# --- Find Partners ---

struct REPDFindPartnersSystem <: System end

function update!(::REPDFindPartnersSystem, world::World)
    rng = get_resource(world, RNGResource).rng
    state = get_resource(world, REPDState)
    w, h = state.width, state.height

    # Reset pairing
    for i in 1:state.n_patches
        state.partner[i] = 0
        state.played[i] = false
        state.score[i] = 0.0
    end

    # Shuffle alive patches and pair them with random alive neighbor
    alive_list = findall(state.alive)
    perm = randperm(rng, length(alive_list))

    for pi in perm
        idx = alive_list[pi]
        state.partner[idx] != 0 && continue  # already paired
        nbs = _repd_neighbors(idx, w, h)
        # Filter alive unpaired neighbors
        candidates = Int[]
        for nb in nbs
            if state.alive[nb] && state.partner[nb] == 0 && nb != idx
                push!(candidates, nb)
            end
        end
        isempty(candidates) && continue
        partner = candidates[rand(rng, 1:length(candidates))]
        state.partner[idx] = partner
        state.partner[partner] = idx
    end
    return nothing
end

# --- Play PD Round ---

struct REPDPlaySystem <: System end

function update!(::REPDPlaySystem, world::World)
    params = get_resource(world, REPDParams)
    rng = get_resource(world, RNGResource).rng
    state = get_resource(world, REPDState)

    for i in 1:state.n_patches
        state.alive[i] || continue
        state.partner[i] == 0 && continue
        state.played[i] && continue

        partner = state.partner[i]

        # Decision: fire neurons based on last event
        my_decision = _repd_decide(state, i, rng)
        partner_decision = _repd_decide(state, partner, rng)

        state.my_move[i] = my_decision
        state.my_move[partner] = partner_decision

        # Compute event index
        ev_i = _repd_event_idx(my_decision, partner_decision)
        ev_p = _repd_event_idx(partner_decision, my_decision)
        state.current_event[i] = ev_i
        state.current_event[partner] = ev_p

        # Payoffs
        state.score[i] = _repd_payoff(params, my_decision, partner_decision)
        state.score[partner] = _repd_payoff(params, partner_decision, my_decision)

        state.played[i] = true
        state.played[partner] = true

        # Update neuron imprints based on outcome (reinforcement learning)
        _repd_learn!(state, params, i, ev_i)
        _repd_learn!(state, params, partner, ev_p)
    end
    return nothing
end

function _repd_decide(state::REPDState, idx::Int, rng)
    # Sum imprint * emotion over the 4 event neurons: cooperate iff (CC + CD) - (DC + DD) > 0
    # With initial imprints = 1 and default emotions (3, 0, 5, 1), score is (3+0)-(5+1) = -3 <= 0 -> defect.
    coop_score = state.neuron_imprint[idx, 1] * state.emo_matrix[idx, 1] +
        state.neuron_imprint[idx, 2] * state.emo_matrix[idx, 2]
    defect_score = state.neuron_imprint[idx, 3] * state.emo_matrix[idx, 3] +
        state.neuron_imprint[idx, 4] * state.emo_matrix[idx, 4]
    return (coop_score - defect_score) > 0.0 ? 1 : 0
end

function _repd_learn!(state::REPDState, params::REPDParams, idx::Int, event_idx::Int)
    # Reinforcement + forgetting on all neurons, floored at 0.001 (matching NetLogo source)
    for j in 1:4
        old = state.neuron_imprint[idx, j]
        boost = j == event_idx ? abs(state.emo_matrix[idx, j]) / (old + 1.0) : 0.0
        state.neuron_imprint[idx, j] = max(0.001, old + boost - old * params.forgetfulness)
    end
    return nothing
end

# --- Energy & Survival ---

struct REPDEnergySystem <: System end

function update!(::REPDEnergySystem, world::World)
    params = get_resource(world, REPDParams)
    state = get_resource(world, REPDState)

    for i in 1:state.n_patches
        state.alive[i] || continue
        # Gain score from PD game
        if state.played[i]
            state.energy[i] += state.score[i]
        end
        # Pay per-tick cost
        state.energy[i] -= params.energy_cost_per_person
        # Pay neuron cost
        state.energy[i] -= 4 * params.energy_cost_per_neuron
    end
    return nothing
end

# --- Reproduction ---

struct REPDReproduceSystem <: System end

function update!(::REPDReproduceSystem, world::World)
    params = get_resource(world, REPDParams)
    rng = get_resource(world, RNGResource).rng
    state = get_resource(world, REPDState)
    w, h = state.width, state.height

    # Sequential reproduction in shuffled order: occupy empty child cell immediately
    # so no two parents can overwrite the same cell.
    parents = [i for i in 1:state.n_patches if state.alive[i] && state.energy[i] > params.people_birth_threshold]
    Random.shuffle!(rng, parents)

    variation = params.relative_genetic_variation / 100.0
    for parent in parents
        state.alive[parent] || continue
        state.energy[parent] > params.people_birth_threshold || continue

        nbs = _repd_neighbors(parent, w, h)
        empty_nbs = filter(nb -> !state.alive[nb], nbs)
        isempty(empty_nbs) && continue

        child = empty_nbs[rand(rng, 1:length(empty_nbs))]
        state.alive[child] = true
        state.energy[parent] -= params.people_birth_energy
        state.energy[child] = params.people_birth_energy
        state.counter[child] = 20
        state.current_event[child] = 0
        state.my_move[child] = 0
        state.played[child] = false
        state.partner[child] = 0

        # Inherit emotion matrix with mutation (SD proportional to mean of parent's 4 entries)
        mean_emo = 0.25 * (
            state.emo_matrix[parent, 1] + state.emo_matrix[parent, 2] +
                state.emo_matrix[parent, 3] + state.emo_matrix[parent, 4]
        )
        sd_emo = abs(mean_emo) * variation
        for j in 1:4
            state.emo_matrix[child, j] = state.emo_matrix[parent, j] + randn(rng) * sd_emo
        end

        # Child's neuron imprints reset to 1.0 (matching NetLogo source)
        for j in 1:4
            state.neuron_imprint[child, j] = 1.0
        end
    end
    return nothing
end

# --- Death ---

struct REPDDeathSystem <: System end

function update!(::REPDDeathSystem, world::World)
    params = get_resource(world, REPDParams)
    rng = get_resource(world, RNGResource).rng
    state = get_resource(world, REPDState)

    alive_list = findall(state.alive)
    isempty(alive_list) && return nothing

    # Kill patches with zero or negative energy
    for i in alive_list
        if state.energy[i] <= 0.0
            _repd_kill!(state, i)
        end
    end

    # Death race: cull bottom best_competition% by energy
    alive_list = findall(state.alive)
    n_alive = length(alive_list)
    n_alive <= 1 && return nothing

    if params.best_competition > 0
        n_cull = max(1, div(n_alive * params.best_competition, 100))
        # Sort alive by energy ascending
        sort!(alive_list, by = i -> state.energy[i])
        for k in 1:min(n_cull, length(alive_list))
            _repd_kill!(state, alive_list[k])
        end
    end
    return nothing
end

function _repd_kill!(state::REPDState, idx::Int)
    state.alive[idx] = false
    state.energy[idx] = 0.0
    state.partner[idx] = 0
    state.played[idx] = false
    return state.current_event[idx] = 0
end

# --- Stats ---

struct REPDStatsSystem <: System end

function update!(::REPDStatsSystem, world::World)
    state = get_resource(world, REPDState)
    stats = get_resource(world, REPDStats)
    n_alive = count(state.alive)
    stats.n_alive = n_alive
    stats.n_neurons = n_alive * 4
    return nothing
end

# --- Termination ---

struct REPDTerminationSystem <: System end

function update!(::REPDTerminationSystem, world::World)
    params = get_resource(world, REPDParams)
    tick = get_resource(world, Tick)
    stats = get_resource(world, REPDStats)

    if stats.n_alive == 0 || tick.tick + 1 >= params.max_ticks
        get_resource(world, Terminate).stop = true
    end
    return nothing
end
