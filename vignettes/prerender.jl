# Pre-render vignette plots in a single Julia session.
# Run from ArkModelZoo.jl root:
#   julia --project=vignettes -e 'using Pkg; Pkg.instantiate()'
#   julia --project=vignettes vignettes/prerender.jl [model1 model2 ...]
#
# Produces PNG files in each vignette directory:
#   vignettes/{model}/plot_timeseries.png
#   vignettes/{model}/plot_ensemble.png      (for stochastic models)
#   vignettes/{model}/plot_sensitivity.png   (when configured in plot_config.jl)

ENV["GKSwstype"] = "100"

import Pkg
if Base.find_package("ArkModelZoo") === nothing || Base.find_package("Plots") === nothing
    Pkg.activate(@__DIR__; io = devnull)
end

using ArkModelZoo, Plots, Statistics

include(joinpath(@__DIR__, "plot_config.jl"))

println("Packages loaded. Starting pre-render...")

const SRCDIR = joinpath(@__DIR__, "..", "src")
const VIGDIR = @__DIR__
const LINE_STYLES = [:solid, :dash, :dot, :dashdot]

# Discover all models by scanning src/
function discover_models()
    models = String[]
    for d in readdir(SRCDIR)
        dp = joinpath(SRCDIR, d)
        isdir(dp) || continue
        d in ("common", "ext") && continue
        isfile(joinpath(dp, "model.jl")) || continue
        isfile(joinpath(VIGDIR, d, "$d.qmd")) || continue
        push!(models, d)
    end
    sort!(models)
    return models
end

# Build lookup of (run_fn, params_struct, headers) per model
function parse_model_meta(name::String)
    mfile = joinpath(SRCDIR, name, "model.jl")
    mc = read(mfile, String)

    m_run = match(r"function (run_\w+)\(", mc)
    run_fn = m_run === nothing ? "run_$(name)" : m_run.captures[1]

    m_hdr = match(r"return\s*\[([^\]]+)\]", mc)
    headers = String[]
    if m_hdr !== nothing
        for h in split(m_hdr.captures[1], ",")
            h = strip(strip(h), '"')
            isempty(h) || push!(headers, h)
        end
    end

    struct_name = nothing
    for fname in ("parameters.jl", "resources.jl")
        pfile = joinpath(SRCDIR, name, fname)
        isfile(pfile) || continue
        pc = read(pfile, String)
        m_st = match(r"struct\s+(\w*Params\w*)", pc)
        if m_st !== nothing
            struct_name = m_st.captures[1]
            break
        end
    end
    return (run_fn, struct_name, headers)
end

function model_display_title(name::String)
    if name == "virus"
        return "Virus (Spatial Contact Network SIRS)"
    end
    try
        info = model_info(name)
        return info.title
    catch
        return name
    end
end

# Generate synthetic ESRI ASCII (.asc) fixtures in a temp directory for GIS models
function write_asc(path::String, mat::Matrix{Float64}; xll::Float64 = 0.0, yll::Float64 = 0.0, cellsize::Float64 = 1.0, nodata::Float64 = -9999.0)
    nrows, ncols = size(mat)
    open(path, "w") do io
        println(io, "ncols $ncols")
        println(io, "nrows $nrows")
        println(io, "xllcorner $xll")
        println(io, "yllcorner $yll")
        println(io, "cellsize $cellsize")
        println(io, "NODATA_value $nodata")
        for r in 1:nrows
            println(io, join([string(round(mat[r, c]; digits = 3)) for c in 1:ncols], " "))
        end
    end
    return path
end

function build_gis_fixtures(tmpdir::String)
    fixtures = Dict{String, Dict{Symbol, Any}}()

    # bombscenario: walkable station concourse with gradient values
    bomb_mat = fill(10.0, 40, 20)
    for r in 1:40, c in 1:20
        bomb_mat[r, c] = (r == 1 || r == 40 || c == 1 || c == 20) ? -9999.0 : Float64(10 + r)
    end
    bomb_path = write_asc(joinpath(tmpdir, "synthetic_station.asc"), bomb_mat)
    fixtures["bombscenario"] = Dict{Symbol, Any}(:data_path => bomb_path)

    # hikingelevation: 262x184 synthetic elevation DEM rising toward goal
    hike_mat = [1000.0 + 2.0 * c + 1.5 * (185 - r) for r in 1:184, c in 1:262]
    hike_path = write_asc(joinpath(tmpdir, "synthetic_elevation.asc"), hike_mat)
    fixtures["hikingelevation"] = Dict{Symbol, Any}(:data_path => hike_path)

    # multidrugresistant: hospital floorplan (rooms=10.0, exit row=0.0, walls=-9999.0)
    mdr_mat = fill(10.0, 25, 40)
    mdr_mat[1, :] .= -9999.0
    mdr_mat[end, :] .= 0.0
    mdr_mat[:, 1] .= -9999.0
    mdr_mat[:, end] .= -9999.0
    mdr_path = write_asc(joinpath(tmpdir, "synthetic_hospital.asc"), mdr_mat)
    fixtures["multidrugresistant"] = Dict{Symbol, Any}(:data_path => mdr_path)

    # sleuthlanduse: 4 synthetic rasters in a temp directory
    sleuth_dir = joinpath(tmpdir, "sleuth")
    mkpath(sleuth_dir)
    nx, ny = 60, 60
    urban = fill(1.0, ny, nx)
    urban[26:34, 26:34] .= 2.0
    county = fill(43.0, ny, nx)
    county[1:30, 1:30] .= 35.0
    county[31:60, 31:60] .= 53.0
    excluded = fill(-9999.0, ny, nx)
    excluded[1:4, :] .= 1.0
    road = fill(-9999.0, ny, nx)
    road[30, :] .= 1.0
    road[:, 30] .= 1.0
    write_asc(joinpath(sleuth_dir, "urbandclr3.asc"), urban)
    write_asc(joinpath(sleuth_dir, "countyls.asc"), county)
    write_asc(joinpath(sleuth_dir, "excludedlr.asc"), excluded)
    write_asc(joinpath(sleuth_dir, "rasterroad.asc"), road)
    fixtures["sleuthlanduse"] = Dict{Symbol, Any}(:data_dir => sleuth_dir, :grid_width => 61, :grid_height => 61)

    # riseofradicalism: 4 synthetic rasters in a temp directory
    rad_dir = joinpath(tmpdir, "radicalism")
    mkpath(rad_dir)
    dem = [100.0 + 0.5 * r + 0.3 * c for r in 1:60, c in 1:60]
    tslb = fill(5.0, 60, 60)
    veg = fill(2.0, 60, 60)
    wet = fill(1.0, 60, 60)
    write_asc(joinpath(rad_dir, "KIMB_DEM_1.asc"), dem)
    write_asc(joinpath(rad_dir, "KIMB_YSLB_2.asc"), tslb)
    write_asc(joinpath(rad_dir, "KIMB_VEG_1.asc"), veg)
    write_asc(joinpath(rad_dir, "KIMB_WET_2.asc"), wet)
    fixtures["riseofradicalism"] = Dict{Symbol, Any}(:data_dir => rad_dir)

    return fixtures
end

# Pad a collection of column vectors to max length by holding each trajectory's final value
function pad_trajectories(vecs::Vector{Vector{Float64}})
    max_len = maximum(length(v) for v in vecs)
    mat = Matrix{Float64}(undef, max_len, length(vecs))
    for (j, v) in enumerate(vecs)
        lv = length(v)
        mat[1:lv, j] .= v
        if lv < max_len
            mat[(lv + 1):max_len, j] .= v[end]
        end
    end
    return mat
end

function needs_subplots(data::AbstractMatrix{Float64})
    nc = size(data, 2)
    nc <= 1 && return false
    nc > 4 && return true
    scales = [maximum(abs, data[:, j]) for j in 1:nc]
    pos_scales = filter(>(1.0e-9), scales)
    length(pos_scales) >= 2 && (maximum(pos_scales) / minimum(pos_scales) > 20.0) && return true
    return false
end

function run_with_kwargs(run_fn, ParamsType, kwargs::Dict{Symbol, Any})
    if ParamsType === nothing || isempty(kwargs)
        return run_fn()
    else
        return run_fn(; params = ParamsType(; kwargs...))
    end
end

function render_model(name::String, fixtures::Dict{String, Dict{Symbol, Any}})
    outdir = joinpath(VIGDIR, name)
    isdir(outdir) || mkpath(outdir)

    run_fn_name, struct_name, headers = parse_model_meta(name)
    run_fn = getfield(ArkModelZoo, Symbol(run_fn_name))
    ParamsType = struct_name === nothing ? nothing : getfield(ArkModelZoo, Symbol(struct_name))
    spec = get(MODEL_PLOT_SPECS, name, ModelPlotSpec())
    title = model_display_title(name)
    base_kwargs = get(fixtures, name, Dict{Symbol, Any}())

    # ── Plot 1: Time series ──
    _, trajectory = run_with_kwargs(run_fn, ParamsType, base_kwargs)
    data = Matrix{Float64}(reduce(hcat, trajectory)')
    ticks = 0:(size(data, 1) - 1)
    n_cols = size(data, 2)
    hdrs = isempty(headers) ? ["var$k" for k in 1:n_cols] : headers
    nh = min(n_cols, length(hdrs))
    col_idx = clamp(spec.col, 1, nh)
    col_name = hdrs[col_idx]

    if !needs_subplots(data[:, 1:nh])
        p1 = plot(
            xlabel = "Tick",
            ylabel = nh == 1 ? hdrs[1] : "Value",
            title = "$title: Time Series",
            legend = nh == 1 ? false : :outertopright,
            size = (720, 420),
        )
        for j in 1:nh
            plot!(
                p1, ticks, data[:, j];
                label = hdrs[j],
                linewidth = 1.8,
                linestyle = LINE_STYLES[mod1(j, length(LINE_STYLES))],
            )
        end
    else
        plots_vec = [
            plot(
                ticks, data[:, j];
                label = hdrs[j],
                xlabel = j == nh ? "Tick" : "",
                ylabel = hdrs[j],
                title = j == 1 ? "$title: Time Series" : "",
                linewidth = 1.8,
                legend = false,
            ) for j in 1:nh
        ]
        p1 = plot(plots_vec...; layout = (nh, 1), size = (720, max(420, 200 * nh)))
    end
    savefig(p1, joinpath(outdir, "plot_timeseries.png"))

    # ── Plot 2: Ensemble ──
    has_seed = ParamsType !== nothing && hasfield(ParamsType, :seed)
    ens_path = joinpath(outdir, "plot_ensemble.png")
    if spec.do_ensemble && has_seed
        vecs = Vector{Float64}[]
        n_early = 0
        for s in 1:spec.n_ensemble
            kw = copy(base_kwargs)
            kw[:seed] = s
            _, traj = run_with_kwargs(run_fn, ParamsType, kw)
            d = Matrix{Float64}(reduce(hcat, traj)')
            push!(vecs, vec(d[:, col_idx]))
        end
        lens = [length(v) for v in vecs]
        max_len = maximum(lens)
        n_early = count(<(max_len), lens)
        mat = pad_trajectories(vecs)
        ticks_ens = 0:(max_len - 1)
        mean_v = vec(mean(mat; dims = 2))
        std_v = vec(std(mat; dims = 2))

        lower_band = max.(spec.lower_bound, mean_v .- std_v)
        upper_band = min.(spec.upper_bound, mean_v .+ std_v)
        ribbon_err = (mean_v .- lower_band, upper_band .- mean_v)

        subtitle_note = n_early > 0 ? " (n=$(spec.n_ensemble); $n_early early-stopping runs held at final value)" : " (n=$(spec.n_ensemble))"
        p2 = plot(
            ticks_ens, mean_v;
            ribbon = ribbon_err,
            fillalpha = 0.25,
            label = "Mean ± SD (clamped to valid range)",
            xlabel = "Tick",
            ylabel = col_name,
            title = "$title: Ensemble$subtitle_note",
            titlefontsize = 11,
            linewidth = 2.0,
            legend = :best,
            size = (720, 420),
        )
        savefig(p2, ens_path)
    elseif isfile(ens_path)
        rm(ens_path; force = true)
    end

    # ── Plot 3: Sensitivity ──
    sens_path = joinpath(outdir, "plot_sensitivity.png")
    if !spec.skip_sensitivity && spec.sens_param !== nothing && !isempty(spec.sens_values) && ParamsType !== nothing && hasfield(ParamsType, spec.sens_param)
        n_reps = (has_seed && spec.do_ensemble) ? spec.n_sens_reps : 1
        rep_note = n_reps > 1 ? " (mean of $n_reps seeds)" : ""
        p3 = plot(
            title = "$title: Effect of $(spec.sens_param)$rep_note",
            titlefontsize = 11,
            xlabel = "Tick",
            ylabel = col_name,
            legend = :outertopright,
            size = (720, 420),
        )
        for (idx, val) in enumerate(spec.sens_values)
            vecs = Vector{Float64}[]
            for s in 1:n_reps
                kw = copy(base_kwargs)
                kw[spec.sens_param] = val
                if has_seed
                    kw[:seed] = s
                end
                _, traj = run_with_kwargs(run_fn, ParamsType, kw)
                d = Matrix{Float64}(reduce(hcat, traj)')
                push!(vecs, vec(d[:, col_idx]))
            end
            mat = pad_trajectories(vecs)
            mean_v = vec(mean(mat; dims = 2))
            plot!(
                p3, 0:(length(mean_v) - 1), mean_v;
                label = "$(spec.sens_param)=$val",
                linewidth = 1.8,
                linestyle = LINE_STYLES[mod1(idx, length(LINE_STYLES))],
            )
        end
        savefig(p3, sens_path)
    elseif isfile(sens_path)
        rm(sens_path; force = true)
    end

    return nothing
end

function main(args::Vector{String})
    all_models = discover_models()
    models = isempty(args) ? all_models : filter(m -> m in all_models, args)
    if isempty(models)
        error("No matching models found for args: $(join(args, ", "))")
    end

    total = length(models)
    succeeded = 0
    failed = String[]

    mktempdir() do tmpdir
        fixtures = build_gis_fixtures(tmpdir)
        for (i, name) in enumerate(models)
            print("[$i/$total] $name ... ")
            try
                render_model(name, fixtures)
                succeeded += 1
                println("✓")
            catch e
                push!(failed, name)
                println("FAIL: ", sprint(showerror, e))
            end
        end
    end

    println("\n=== Pre-render complete ===")
    println("Succeeded: $succeeded / $total")
    if !isempty(failed)
        println("Failed: ", join(failed, ", "))
    end
    return isempty(failed) ? 0 : 1
end

if abspath(PROGRAM_FILE) == @__FILE__
    exit(main(ARGS))
end
