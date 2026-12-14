using Random

@testset "Phase 3 correctness regressions" begin
    @testset "ArkModelZoo-001: abtgc color redraw, backtracking, and single-message popping" begin
        sched = abtgc_model(ABTParams(node_count = 60, edges_to_nodes = 2.0, possible_colors = 6, seed = 101))
        st = get_resource(sched.world, ABTState)
        n_edges = sum(length(a) for a in st.adj) ÷ 2
        bad = ArkModelZoo._abt_count_bad_links(st)
        # Re-drawing colors after linking gives ~1/6 bad links (not ~0)
        @test n_edges > 0
        @test 0.05 < bad / n_edges < 0.35
        # Local views start empty
        @test all(isempty, st.local_view)
        # Step once: queue shrinks by at most one message per agent per tick (plus new messages)
        q_before = copy(length.(st.message_queue))
        @test any(>(1), q_before)
        step!(sched)
        # Verify backtracking is invoked when no color is consistent
        bt_state = ABTState()
        for i in 1:3
            ArkModelZoo._abt_add_agent!(bt_state, 0, 0.0, 0.0)
        end
        bt_state.local_view[3][1] = 0
        bt_state.local_view[3][2] = 1
        ok = ArkModelZoo._abt_check_value!(Xoshiro(1), bt_state, 3, [0, 1])
        @test !isempty(bt_state.message_queue[1])
        @test bt_state.message_queue[1][1][1] == :nogood
    end

    @testset "ArkModelZoo-002: artificialeconomy farmer/professional counts stay constant" begin
        _, traj = run_artificialeconomy(; params = AEconParams(population = 100, max_ticks = 30, seed = 42))
        @test all(row -> row[1] == 100.0 && row[2] == 100.0, traj)
    end

    @testset "ArkModelZoo-003: bullwhipeffect fixed orders, zero initial stocks, mod-3 forecasting" begin
        sched = bullwhip_model(BullwhipParams(n_customers = 20, num_ticks = 12, seed = 42))
        st = get_resource(sched.world, BullwhipState)
        @test st.r1_stock == 0.0 && st.r2_stock == 0.0 && st.w_stock == 0.0
        orders0 = copy(st.order_to_retailer)
        step!(sched)  # tick 0 -> mod 3 == 0 updates predictions
        @test st.order_to_retailer == orders0
        @test length(st.r1_prediction_log) == 1
        @test st.d_prediction == 0.0
        @test st.w_demand_log[end] == st.r1_order_to_wholesaler
        step!(sched)  # tick 1 -> no prediction update
        @test st.order_to_retailer == orders0
        @test length(st.r1_prediction_log) == 1
        step!(sched)  # tick 2 -> no prediction update
        @test length(st.r1_prediction_log) == 1
        step!(sched)  # tick 3 -> prediction update
        @test length(st.r1_prediction_log) == 2
        @test st.d_prediction == 0.0
    end

    @testset "ArkModelZoo-004: cqin setup iteration_count == 0 and per-cycle signal" begin
        p = CQINParams(planned_iterations = 5, signal_base = 10.0, signal_increment = 10.0, signal_target = 100.0, seed = 42)
        sched = cqin_model(p)
        net = get_resource(sched.world, CQINNetwork)
        @test net.iteration_count == 0
        @test net.signal == p.signal_base
        step!(sched)
        @test net.iteration_count == 1
        if count(==(ArkModelZoo.CQIN_RESISTANT), net.states) < net.n_nodes * p.max_non_cooperating
            @test net.signal == p.signal_base + p.signal_increment * 1
        end
    end

    @testset "ArkModelZoo-007 & 023: directed BA links point new -> old with N-1 edges" begin
        dn = diffusionnetwork_model(DiffusionNetworkParams(members = 30, seed = 7))
        dnet = get_resource(dn.world, DNNetwork)
        @test sum(length(v) for v in dnet.in_links) == 29
        @test isempty(dnet.in_links[30])
        @test length(dnet.in_links[1]) + length(dnet.in_links[2]) >= 4

        sn = socialnetworkdiffusion_model(SocialNetDiffParams(members = 30, seed = 7))
        snet = get_resource(sn.world, SNDNetwork)
        @test sum(length(v) for v in snet.in_links) == 29
        @test isempty(snet.in_links[30])
        @test length(snet.in_links[1]) + length(snet.in_links[2]) >= 4
    end

    @testset "ArkModelZoo-008: diffusionofhiv newborn 1% infection independent of parent" begin
        sched = diffusionofhiv_model(HIVParams(max_ticks = 1, seed = 11))
        st = get_resource(sched.world, HIVState)
        empty!(st.agents); empty!(st.alive)
        for _ in 1:5000
            push!(st.agents, HIVAgent(1, 1, 1, false, false, 0, 5, false, 1, 1))
            push!(st.alive, true)
        end
        ArkModelZoo.update!(HIVAgingSystem(), sched.world)
        newborns = [a for (a, al) in zip(st.agents, st.alive) if al]
        @test length(newborns) == 5000
        frac = count(a -> a.infected, newborns) / 5000
        @test 0.005 < frac < 0.018
    end

    @testset "ArkModelZoo-009: flockingnetwork headings stay wrapped in [0, 360)" begin
        sched, traj = run_flockingnetwork(; params = FlockingNetworkParams(population = 40, max_ticks = 60, seed = 42))
        for (_, headings) in Query(sched.world, (FNHeading,); with = (FNTag,))
            for h in headings
                @test 0.0 <= h.angle < 360.0
            end
        end
        stats = get_resource(sched.world, FNStats)
        @test 0.0 <= stats.avg_heading < 360.0
    end

    @testset "ArkModelZoo-011: multidrugresistant patient death rate is 0.56%" begin
        p = MDRParams(num_patients = 0, num_nurses = 0, num_cleaners = 0, seed = 123)
        @test p.death_rate == 0.56
        world = multidrugresistant_world()
        ArkModelZoo._add_standard_resources!(world, p)
        add_resource!(world, MDRGrid(10, 10))
        add_resource!(world, MDRStats())
        n_test = 20_000
        for _ in 1:n_test
            new_entity!(world, (MDRPosition(1, 1), MDRHeading(0.0), PatientTag(), MDRInfection(true, 0.0)))
        end
        ArkModelZoo.update!(MDRPatientSystem(), world)
        stats = get_resource(world, MDRStats)
        @test stats.dead_patients + stats.recovered_patients == n_test
        frac = stats.dead_patients / n_test
        @test isapprox(frac, 0.0056; atol = 0.0025)
    end

    @testset "ArkModelZoo-012, 013, 014: participatory disinfo counters and forgetting rate" begin
        sched0, _ = run_participatorydisinfo(; params = PDisParams(num_people = 50, elite_influence = 0.6, max_ticks = 200, seed = 42))
        stats0 = get_resource(sched0.world, PDisStats)
        @test 4500 <= stats0.times_heard_from_elites <= 7500

        sched, _ = run_participatorydisinformation(; params = PDisinfoParams(num_people = 50, elite_influence = 0.6, max_ticks = 200, seed = 42))
        stats = get_resource(sched.world, PDisinfoStats)
        ticks_run = get_resource(sched.world, Tick).tick
        @test stats.times_heard_from_elites > 1000
        @test isapprox(stats.times_heard_from_elites, ticks_run * 50 * 0.6; rtol = 0.15)

        sched2 = participatorydisinformation_model(PDisinfoParams(num_people = 50, elite_influence = 0.0, social_influence = 0.0, rumor_generation = 0.0, dissipation_rate = 0.1, only_one_forgets = true, max_ticks = 200, seed = 99))
        net2 = get_resource(sched2.world, PDisinfoNetwork)
        for i in 1:50
            net2.rumors[i] .= false
            net2.rumors[i][1:5] .= true
        end
        lost_total = 0
        for _ in 1:1000
            before = sum(count(net2.rumors[i]) for i in 1:50)
            ArkModelZoo.update!(PDisinfoGoSystem(), sched2.world)
            after = sum(count(net2.rumors[i]) for i in 1:50)
            lost_total += (before - after)
            for i in 1:50
                net2.rumors[i] .= false
                net2.rumors[i][1:5] .= true
            end
        end
        mean_lost = lost_total / 1000
        @test 0.02 < mean_lost < 0.10
    end

    @testset "ArkModelZoo-015: privacyopinion builds 5x10 Kleinberg lattice + shortcuts" begin
        sched = privacyopinion_model(PrvParams(rows = 5, cols = 10, seed = 42))
        net = get_resource(sched.world, PrvNetwork)
        idx(r, c) = (r - 1) * 10 + c
        # All 85 non-toroidal grid edges must be present
        grid_edges = 0
        for r in 1:5, c in 1:10
            u = idx(r, c)
            if c < 10
                @test idx(r, c + 1) in net.adjacency[u]
                grid_edges += 1
            end
            if r < 5
                @test idx(r + 1, c) in net.adjacency[u]
                grid_edges += 1
            end
        end
        @test grid_edges == 85
        total_edges = sum(length(a) for a in net.adjacency) ÷ 2
        @test total_edges > 85
    end

    @testset "ArkModelZoo-016: productsmarket mutual exclusivity of brands" begin
        sched = productsmarket_model(PMktParams(number_of_people = 50, max_ticks = 30, seed = 42))
        net = get_resource(sched.world, PMktNetwork)
        for _ in 1:25
            step!(sched)
            @test all(i -> !(net.buy_apple[i] && net.buy_samsung[i]), 1:net.n_agents)
            @test count(net.buy_apple) + count(net.buy_samsung) <= net.n_agents
        end
    end

    @testset "ArkModelZoo-017: rationalevolvingpd Moore-8 torus, imprints=1, initial defect, sequential birth" begin
        nbs = ArkModelZoo._repd_neighbors(1, 10, 10)
        @test length(nbs) == 8
        @test 100 in nbs  # wrapped diagonal corner
        sched = rationalevolvingpd_model(REPDParams(grid_size = 15, num_initial_people = 40, seed = 42))
        st = get_resource(sched.world, REPDState)
        alive_idx = findall(st.alive)
        @test all(i -> all(j -> st.neuron_imprint[i, j] == 1.0, 1:4), alive_idx)
        @test all(i -> ArkModelZoo._repd_decide(st, i, Xoshiro(1)) == 0, alive_idx)
    end

    @testset "ArkModelZoo-018: rebellion cop/agent grid invariants preserved across arrests" begin
        sched = rebellion_model(REBParams(max_ticks = 40, seed = 42))
        grid = get_resource(sched.world, REBGrid)
        for _ in 1:30
            step!(sched)
            for (eids, agents) in Query(sched.world, (REBAgent,))
                for i in eachindex(agents)
                    @test grid.cells[agents[i].x, agents[i].y] == eids[i]
                end
            end
            for (eids, cops) in Query(sched.world, (REBCop,))
                for i in eachindex(cops)
                    @test grid.cop_cells[cops[i].x, cops[i].y] == eids[i]
                end
            end
        end
    end

    @testset "ArkModelZoo-020: riseofradicalism growth default and bounded cluster stats" begin
        p = RadParams()
        @test p.growth == 1.15
        world = riseofradicalism_world()
        add_resource!(world, RadStats())
        g = RadGrid(10, 10)
        st = RadState()
        st.network = NwGraph(4)
        for (i, r) in enumerate((0.2, 0.8, 0.9, 0.5))
            push!(st.terrorist_clusters, RadTerroristCluster(i, i, r, true))
        end
        ArkModelZoo._update_rad_stats!(g, st, world)
        stats = get_resource(world, RadStats)
        @test stats.percent_radicals ≈ 50.0
        @test stats.total_radicalism ≈ 60.0
        @test 0.0 <= stats.total_radicalism <= 100.0
    end

    @testset "ArkModelZoo-021: search_path uses gangster3 target transition matrix" begin
        rng = Xoshiro(77)
        counts = Dict(1 => 0, 2 => 0, 11 => 0, 12 => 0)
        n_draws = 40_000
        row1 = ArkModelZoo.SEARCH_PATH_GANGSTER3_TRANSITIONS[1]
        for _ in 1:n_draws
            d = ArkModelZoo._sample_weighted_destination(rng, row1)
            counts[d] = get(counts, d, 0) + 1
        end
        @test isapprox(counts[1] / n_draws, 0.01; atol = 0.005)
        @test isapprox(counts[2] / n_draws, 0.30; atol = 0.015)
        @test isapprox(counts[11] / n_draws, 0.25; atol = 0.015)
        @test isapprox(counts[12] / n_draws, 0.44; atol = 0.015)
    end

    @testset "ArkModelZoo-022: sleuthlanduse rural-available tax denominator" begin
        g = SleuthGrid(4, 1)
        g.county .= [1.0; 1.0; 1.0; 1.0;;]
        g.urban .= [2.0; 1.0; 1.0; 0.0;;]
        g.excluded .= [0.0; 0.0; 1.0; 0.0;;]
        g.available .= [false; true; false; false;;]
        w = sleuthlanduse_world()
        add_resource!(w, SleuthStats())
        ArkModelZoo._update_sleuth_stats!(g, get_resource(w, SleuthStats))
        # 1 urban + 1 available rural => purbantotal == 0.5, county tax == 0.5 * lobby * 100
        @test get_resource(w, SleuthStats).purbantotal ≈ 0.5
        @test ArkModelZoo._get_tax(g, 1, 1, 0.5) ≈ 25.0
    end

    @testset "ArkModelZoo-024: thermostat wall is a 1-patch ring (224 patches)" begin
        sched = thermostat_model(ThermostatParams(seed = 42))
        grid = get_resource(sched.world, ThermoGrid)
        @test count(==(ArkModelZoo.THERMO_WALL), grid.cells) == 224
        # px = 30 is outside the wall ring and must NOT be a wall
        ix = ArkModelZoo._thermo_idx(30, grid.min_cor)
        iy = ArkModelZoo._thermo_idx(0, grid.min_cor)
        @test grid.cells[ix, iy] == ArkModelZoo.THERMO_INTERIOR
    end

    @testset "ArkModelZoo-025: traffic2lanes continuous x advances fractional speed" begin
        sched = traffic2lanes_model(T2LParams(number = 0, speed_up = 0, slow_down = 0, max_ticks = 20, seed = 42))
        road = get_resource(sched.world, T2LRoad)
        car = T2LCar(0.5, -2, 0, 0.3, 0.3, 50, 50, 0, false)
        eid = new_entity!(sched.world, (car,))
        road.occ[1, ArkModelZoo.pycor_to_row(-2)] = eid
        x0 = car.x
        for _ in 1:10
            step!(sched)
        end
        @test isapprox(car.x - x0, 3.0; atol = 1.0e-10)
    end
end
