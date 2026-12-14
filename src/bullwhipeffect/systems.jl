# --- Helper functions ---

function _bullwhip_frequency_chooser(rng)
    temp = round(Int, randn(rng) * 2 + 2)
    return temp > 0 ? temp : 1
end

function _bullwhip_order_chooser(rng, max_purchase::Float64)
    mean_order = round(max_purchase / 2)
    std_order = (max_purchase - mean_order) / 3
    temp = randn(rng) * std_order + mean_order
    if temp > 0
        return min(temp, max_purchase)
    else
        return rand(rng) * (max_purchase - 0.1) + 0.1
    end
end

function _bullwhip_predict_linear(demand_log::Vector{Float64})
    n = length(demand_log)
    n == 0 && return 0.0
    n == 1 && return demand_log[1]
    # OLS linear regression over full demand log (matching NetLogo matrix:forecast-linear-growth)
    t_mean = 0.5 * (n + 1)
    y_mean = sum(demand_log) / n
    num = 0.0
    den = 0.0
    for t in 1:n
        dt = t - t_mean
        num += dt * (demand_log[t] - y_mean)
        den += dt * dt
    end
    slope = den > 0 ? num / den : 0.0
    intercept = y_mean - slope * t_mean
    return intercept + slope * (n + 1)
end

function _bullwhip_predict_continuous(demand_log::Vector{Float64})
    n = length(demand_log)
    n == 0 && return 0.0
    n == 1 && return demand_log[1]
    # OLS log-linear regression over positive demand log (matching matrix:forecast-continuous-growth)
    if all(>(0.0), demand_log)
        t_mean = 0.5 * (n + 1)
        ly = [log(v) for v in demand_log]
        ly_mean = sum(ly) / n
        num = 0.0
        den = 0.0
        for t in 1:n
            dt = t - t_mean
            num += dt * (ly[t] - ly_mean)
            den += dt * dt
        end
        slope = den > 0 ? num / den : 0.0
        intercept = ly_mean - slope * t_mean
        return exp(clamp(intercept + slope * (n + 1), -50.0, 50.0))
    end
    return _bullwhip_predict_linear(demand_log)
end

# --- Systems ---

struct InitBullwhipSystem <: System end

function initialize!(::InitBullwhipSystem, world::World)
    params = get_resource(world, BullwhipParams)
    rng = get_resource(world, RNGResource).rng
    state = get_resource(world, BullwhipState)

    nc = params.n_customers
    state.n_customers = nc

    # Initialize customer arrays
    state.frequency = [_bullwhip_frequency_chooser(rng) for _ in 1:nc]
    state.order_to_retailer = [_bullwhip_order_chooser(rng, params.max_purchase) for _ in 1:nc]
    state.lucky_number = zeros(Int, nc)

    # NetLogo setup never calls setup-globals, so STOCKS and BUFFERS start at 0
    stocks = 0.0
    buffers = 0.0

    # Retailer 1 (continuous growth)
    state.r1_stock = stocks
    state.r1_buffer = buffers
    state.r1_backorder = 0.0
    state.r1_demand_log = Float64[]
    state.r1_prediction = 0.0
    state.r1_prediction_log = Float64[]
    state.r1_order_to_wholesaler = 0.0

    # Retailer 2 (linear growth)
    state.r2_stock = stocks
    state.r2_buffer = buffers
    state.r2_backorder = 0.0
    state.r2_demand_log = Float64[]
    state.r2_prediction = 0.0
    state.r2_prediction_log = Float64[]
    state.r2_order_to_wholesaler = 0.0

    # Wholesaler (1x stocks, matching STOCKS * count retailers / count wholesalers = 1x)
    state.w_stock = stocks
    state.w_buffer = buffers
    state.w_backorder = 0.0
    state.w_demand_log = Float64[]
    state.w_prediction = 0.0
    state.w_prediction_log = Float64[]
    state.w_order_to_distributor = 0.0

    # Distributor
    state.d_demand_log = Float64[]
    state.d_prediction = 0.0
    state.d_prediction_log = Float64[]

    state.return_flag = 0

    # Update stats
    stats = get_resource(world, BullwhipStats)
    stats.n_customers = state.n_customers
    stats.r1_stock = state.r1_stock
    stats.r2_stock = state.r2_stock
    return stats.w_stock = state.w_stock
end

struct BullwhipStepSystem <: System end

function update!(::BullwhipStepSystem, world::World)
    params = get_resource(world, BullwhipParams)
    rng = get_resource(world, RNGResource).rng
    state = get_resource(world, BullwhipState)

    nc = state.n_customers

    # --- Return flag logic (respawn customers after alien strike) ---
    if state.return_flag >= 1
        if state.return_flag == 1
            # Respawn missing customers
            while state.n_customers < params.n_customers
                state.n_customers += 1
                push!(state.frequency, _bullwhip_frequency_chooser(rng))
                push!(state.order_to_retailer, _bullwhip_order_chooser(rng, params.max_purchase))
                push!(state.lucky_number, 0)
            end
        end
        state.return_flag -= 1
    end
    if state.n_customers < params.n_customers && state.return_flag == 0
        state.return_flag = params.return_in_weeks
    end

    nc = state.n_customers

    # --- Customers: who's shopping ---
    for i in 1:nc
        state.lucky_number[i] = rand(rng, 0:2)
    end

    # --- Update retailer demand logs ---
    # Demand = sum of orders from customers whose lucky_number == 0
    demand = 0.0
    for i in 1:nc
        if state.lucky_number[i] == 0
            demand += state.order_to_retailer[i]
        end
    end
    push!(state.r1_demand_log, demand)
    push!(state.r2_demand_log, demand)

    # --- Retailer predictions (only updated when ticks mod 3 == 0) ---
    tick_now = get_resource(world, Tick).tick
    if tick_now % 3 == 0
        state.r1_prediction = _bullwhip_predict_continuous(state.r1_demand_log)
        push!(state.r1_prediction_log, state.r1_prediction)

        state.r2_prediction = _bullwhip_predict_linear(state.r2_demand_log)
        push!(state.r2_prediction_log, state.r2_prediction)
    end

    # --- Update retailer 1 inventory (keep previous order_to_wholesaler if no branch sets it) ---
    d1 = state.r1_demand_log[end]
    if (d1 + state.r1_backorder) > state.r1_stock
        state.r1_backorder = d1 - state.r1_stock
        state.r1_stock = 0.0
        deficit = state.r1_backorder + max(0.0, state.r1_buffer - state.r1_stock)
        state.r1_order_to_wholesaler = deficit
        state.r1_stock += deficit
    else
        state.r1_stock -= d1
        state.r1_backorder = 0.0
        if (state.r1_buffer - state.r1_stock) > 0
            deficit = state.r1_backorder + (state.r1_buffer - state.r1_stock)
            state.r1_order_to_wholesaler = deficit
            state.r1_stock += deficit
        end
    end
    if (state.r1_stock - state.r1_prediction) < state.r1_buffer
        extra = state.r1_prediction - state.r1_stock
        state.r1_order_to_wholesaler += extra
        state.r1_stock += state.r1_order_to_wholesaler + extra
    end

    # --- Update retailer 2 inventory (keep previous order_to_wholesaler if no branch sets it) ---
    d2 = state.r2_demand_log[end]
    if (d2 + state.r2_backorder) > state.r2_stock
        state.r2_backorder = d2 - state.r2_stock
        state.r2_stock = 0.0
        deficit = state.r2_backorder + max(0.0, state.r2_buffer - state.r2_stock)
        state.r2_order_to_wholesaler = deficit
        state.r2_stock += deficit
    else
        state.r2_stock -= d2
        state.r2_backorder = 0.0
        if (state.r2_buffer - state.r2_stock) > 0
            deficit = state.r2_backorder + (state.r2_buffer - state.r2_stock)
            state.r2_order_to_wholesaler = deficit
            state.r2_stock += deficit
        end
    end
    if (state.r2_stock - state.r2_prediction) < state.r2_buffer
        extra = state.r2_prediction - state.r2_stock
        state.r2_order_to_wholesaler += extra
        state.r2_stock += state.r2_order_to_wholesaler + extra
    end

    # --- Update wholesaler demand log (NetLogo: sum [order_to_wholesaler] of retailers only) ---
    w_demand = state.r1_order_to_wholesaler
    push!(state.w_demand_log, w_demand)

    # --- Wholesaler prediction (only updated when ticks mod 3 == 0) ---
    if tick_now % 3 == 0
        state.w_prediction = _bullwhip_predict_linear(state.w_demand_log)
        push!(state.w_prediction_log, state.w_prediction)
    end

    # --- Update wholesaler inventory (keep previous order_to_distributor if no branch sets it) ---
    wd = state.w_demand_log[end]
    if (wd + state.w_backorder) > state.w_stock
        state.w_backorder = wd - state.w_stock
        state.w_stock = 0.0
        deficit = state.w_backorder + max(0.0, state.w_buffer - state.w_stock)
        state.w_order_to_distributor = deficit
        state.w_stock += deficit
    else
        state.w_stock -= wd
        state.w_backorder = 0.0
        if (state.w_buffer - state.w_stock) > 0
            deficit = state.w_backorder + (state.w_buffer - state.w_stock)
            state.w_order_to_distributor = deficit
            state.w_stock += deficit
        end
    end
    if (state.w_stock - state.w_prediction) < state.w_buffer
        extra = state.w_prediction - state.w_stock
        state.w_order_to_distributor += extra
        state.w_stock += state.w_order_to_distributor + extra
    end

    # --- Update distributor demand log (distributor never forecasts in source; keeps 0.0) ---
    push!(state.d_demand_log, state.w_order_to_distributor)

    # --- Customers update frequency only (order_to_retailer stays fixed from setup) ---
    for i in 1:nc
        state.frequency[i] = _bullwhip_frequency_chooser(rng)
    end
    return
end

struct BullwhipStatsSystem <: System end

function update!(::BullwhipStatsSystem, world::World)
    state = get_resource(world, BullwhipState)
    stats = get_resource(world, BullwhipStats)
    stats.n_customers = state.n_customers
    stats.r1_stock = state.r1_stock
    stats.r2_stock = state.r2_stock
    return stats.w_stock = state.w_stock
end

struct BullwhipTerminationSystem <: System end

function update!(::BullwhipTerminationSystem, world::World)
    params = get_resource(world, BullwhipParams)
    tick = get_resource(world, Tick).tick
    return if tick >= params.num_ticks
        get_resource(world, Terminate).stop = true
    end
end
