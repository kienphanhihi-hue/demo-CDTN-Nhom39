import os
from dataclasses import dataclass, replace

import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from scipy.spatial.distance import cdist


@dataclass
class SimulationParams:
    cell_radius_m: float = 300.0
    num_users: int = 100
    frequency_hz: float = 3.5e9
    bandwidth_hz: float = 100e6
    noise_density_dbm_per_hz: float = -174.0
    noise_figure_db: float = 7.0
    initial_tx_power_dbm: float = 30.0
    min_tx_power_dbm: float = 10.0
    max_tx_power_dbm: float = 40.0
    path_loss_exponent: float = 3.2
    d0_m: float = 1.0
    sinr_target_low_db: float = 10.0
    sinr_target_high_db: float = 25.0
    power_step_up_db: float = 1.5
    power_step_down_db: float = 0.5
    iterations: int = 8
    constant_interference_dbm: float = -110.0
    enable_inter_cell_interference: bool = True
    num_neighbor_cells: int = 3
    inter_site_distance_m: float = 600.0
    neighbor_tx_power_dbm: float = 33.0
    shadowing_std_db: float = 6.0
    random_seed: int = 42


def dbm_to_watt(power_dbm: np.ndarray) -> np.ndarray:
    return 10 ** ((power_dbm - 30.0) / 10.0)


def watt_to_dbm(power_watt: np.ndarray) -> np.ndarray:
    return 10.0 * np.log10(power_watt) + 30.0


def generate_users(num_users: int, radius: float, seed: int = 42) -> np.ndarray:
    rng = np.random.default_rng(seed)
    theta = rng.uniform(0.0, 2.0 * np.pi, num_users)
    r = radius * np.sqrt(rng.uniform(0.0, 1.0, num_users))
    x = r * np.cos(theta)
    y = r * np.sin(theta)
    return np.column_stack((x, y))


def calculate_distance(users: np.ndarray, base_station: np.ndarray) -> np.ndarray:
    distances = cdist(users, base_station.reshape(1, 2)).flatten()
    return np.maximum(distances, 1.0)


def calculate_pl0_db(frequency_hz: float, d0_m: float = 1.0) -> float:
    # Free-space path loss at reference distance d0.
    frequency_mhz = frequency_hz / 1e6
    d0_km = d0_m / 1000.0
    return 32.44 + 20.0 * np.log10(frequency_mhz) + 20.0 * np.log10(d0_km)


def path_loss(
    distance: np.ndarray,
    frequency_hz: float,
    n: float = 3.2,
    d0_m: float = 1.0,
    shadowing_db: np.ndarray | None = None,
) -> np.ndarray:
    # Log-distance model: PL(d) = PL0 + 10*n*log10(d/d0)
    pl0_db = calculate_pl0_db(frequency_hz, d0_m=d0_m)
    path_loss_db = pl0_db + 10.0 * n * np.log10(distance / d0_m)
    if shadowing_db is not None:
        path_loss_db = path_loss_db + shadowing_db
    return path_loss_db


def calculate_noise_power_watt(noise_density_dbm_per_hz: float, bandwidth_hz: float, noise_figure_db: float = 0.0) -> float:
    noise_power_dbm = noise_density_dbm_per_hz + 10.0 * np.log10(bandwidth_hz) + noise_figure_db
    return float(dbm_to_watt(np.array([noise_power_dbm]))[0])


def calculate_sinr(
    tx_power_dbm: np.ndarray,
    path_loss_db: np.ndarray,
    noise_watt: float,
    interference_watt: float | np.ndarray = 0.0,
) -> np.ndarray:
    received_power_dbm = tx_power_dbm - path_loss_db
    signal_watt = dbm_to_watt(received_power_dbm)
    denominator = noise_watt + interference_watt
    return signal_watt / denominator


def sinr_to_throughput(sinr: np.ndarray, bandwidth_hz: float) -> np.ndarray:
    # Shannon capacity: C = B * log2(1 + SINR)
    return bandwidth_hz * np.log2(1.0 + sinr)


def generate_neighbor_cells(inter_site_distance_m: float, num_neighbor_cells: int) -> np.ndarray:
    angles = np.linspace(0.0, 2.0 * np.pi, num_neighbor_cells, endpoint=False)
    x = inter_site_distance_m * np.cos(angles)
    y = inter_site_distance_m * np.sin(angles)
    return np.column_stack((x, y))


def calculate_interference_profile_watt(users: np.ndarray, params: SimulationParams, rng: np.random.Generator) -> np.ndarray:
    if not params.enable_inter_cell_interference or params.num_neighbor_cells <= 0:
        return np.zeros(users.shape[0])

    neighbor_cells = generate_neighbor_cells(params.inter_site_distance_m, params.num_neighbor_cells)
    total_interference_watt = np.zeros(users.shape[0])

    for nb in neighbor_cells:
        dist_nb = calculate_distance(users, nb)
        sh_nb = rng.normal(loc=0.0, scale=params.shadowing_std_db, size=users.shape[0])
        pl_nb = path_loss(
            dist_nb,
            frequency_hz=params.frequency_hz,
            n=params.path_loss_exponent,
            d0_m=params.d0_m,
            shadowing_db=sh_nb,
        )

        # Rayleigh fading (power gain ~ exponential(mean=1)) to mimic small-scale variations.
        fading_power_linear = np.clip(rng.exponential(scale=1.0, size=users.shape[0]), 1e-3, 10.0)
        fading_db = 10.0 * np.log10(fading_power_linear)

        rx_interf_dbm = params.neighbor_tx_power_dbm - pl_nb + fading_db
        total_interference_watt += dbm_to_watt(rx_interf_dbm)

    return total_interference_watt


def adaptive_power_control(
    initial_tx_power_dbm: np.ndarray,
    path_loss_db: np.ndarray,
    noise_watt: float,
    interference_watt: float | np.ndarray,
    sinr_low_db: float,
    sinr_high_db: float,
    min_tx_dbm: float,
    max_tx_dbm: float,
    step_up_db: float,
    step_down_db: float,
    iterations: int,
) -> np.ndarray:
    tx_power_dbm = initial_tx_power_dbm.copy()

    for _ in range(iterations):
        sinr_linear = calculate_sinr(tx_power_dbm, path_loss_db, noise_watt, interference_watt)
        sinr_db = 10.0 * np.log10(np.maximum(sinr_linear, 1e-12))

        low_mask = sinr_db < sinr_low_db
        high_mask = sinr_db > sinr_high_db

        # Proportional update makes weak/strong users move by different amounts,
        # producing clearer before/after spatial contrast.
        if np.any(low_mask):
            low_gap_db = sinr_low_db - sinr_db[low_mask]
            low_update_db = np.clip(step_up_db + 0.35 * low_gap_db, 0.0, 4.0)
            tx_power_dbm[low_mask] += low_update_db

        if np.any(high_mask):
            high_gap_db = sinr_db[high_mask] - sinr_high_db
            high_update_db = np.clip(step_down_db + 0.25 * high_gap_db, 0.0, 3.0)
            tx_power_dbm[high_mask] -= high_update_db

        tx_power_dbm = np.clip(tx_power_dbm, min_tx_dbm, max_tx_dbm)

    return tx_power_dbm


def compute_jain_fairness(throughputs: np.ndarray) -> float:
    numerator = np.sum(throughputs) ** 2
    denominator = len(throughputs) * np.sum(throughputs ** 2)
    if denominator == 0:
        return 0.0
    return float(numerator / denominator)


def plot_heatmap(
    users: np.ndarray,
    metric: np.ndarray,
    title: str,
    output_path: str,
    vmin: float | None = None,
    vmax: float | None = None,
) -> None:
    plt.figure(figsize=(7, 6))
    scatter = plt.scatter(
        users[:, 0],
        users[:, 1],
        c=metric,
        cmap="viridis",
        s=45,
        edgecolors="k",
        linewidths=0.2,
        vmin=vmin,
        vmax=vmax,
    )
    plt.colorbar(scatter, label="SINR (dB)")
    plt.xlabel("X Position (m)")
    plt.ylabel("Y Position (m)")
    plt.title(title)
    plt.axis("equal")
    plt.grid(alpha=0.3)
    plt.tight_layout()
    plt.savefig(output_path, dpi=200)
    plt.close()


def plot_cdf(before_mbps: np.ndarray, after_mbps: np.ndarray, output_path: str) -> None:
    before_sorted = np.sort(before_mbps)
    after_sorted = np.sort(after_mbps)

    cdf_before = np.arange(1, len(before_sorted) + 1) / len(before_sorted)
    cdf_after = np.arange(1, len(after_sorted) + 1) / len(after_sorted)

    plt.figure(figsize=(7, 5))
    plt.plot(before_sorted, cdf_before, label="Before", linewidth=2)
    plt.plot(after_sorted, cdf_after, label="After", linewidth=2)
    plt.xlabel("Throughput (Mbps)")
    plt.ylabel("CDF")
    plt.title("Throughput CDF Comparison")
    plt.grid(alpha=0.3)
    plt.legend()
    plt.tight_layout()
    plt.savefig(output_path, dpi=200)
    plt.close()


def plot_bar_comparison(total_before_mbps: float, total_after_mbps: float, output_path: str) -> None:
    plt.figure(figsize=(6, 5))
    labels = ["Before", "After"]
    values = [total_before_mbps, total_after_mbps]
    bars = plt.bar(labels, values, color=["#4C78A8", "#F58518"])

    for bar in bars:
        yval = bar.get_height()
        plt.text(bar.get_x() + bar.get_width() / 2.0, yval, f"{yval:.2f}", ha="center", va="bottom")

    plt.ylabel("Total Throughput (Mbps)")
    plt.title("Total Throughput Before vs After")
    plt.tight_layout()
    plt.savefig(output_path, dpi=200)
    plt.close()


def plot_sinr_histogram(sinr_before_db: np.ndarray, sinr_after_db: np.ndarray, output_path: str) -> None:
    plt.figure(figsize=(8, 5))
    plt.hist(sinr_before_db, bins=20, alpha=0.6, label="Before", color="#4C78A8")
    plt.hist(sinr_after_db, bins=20, alpha=0.6, label="After", color="#F58518")
    plt.xlabel("SINR (dB)")
    plt.ylabel("Number of Users")
    plt.title("SINR Distribution")
    plt.legend()
    plt.grid(alpha=0.25)
    plt.tight_layout()
    plt.savefig(output_path, dpi=200)
    plt.close()


def plot_sinr_gain_heatmap(users: np.ndarray, sinr_gain_db: np.ndarray, output_path: str) -> None:
    plt.figure(figsize=(7, 6))
    max_abs = float(np.max(np.abs(sinr_gain_db)))
    limit = max(max_abs, 1e-6)
    scatter = plt.scatter(
        users[:, 0],
        users[:, 1],
        c=sinr_gain_db,
        cmap="coolwarm",
        s=45,
        edgecolors="k",
        linewidths=0.2,
        vmin=-limit,
        vmax=limit,
    )
    plt.colorbar(scatter, label="SINR Gain (dB)")
    plt.xlabel("X Position (m)")
    plt.ylabel("Y Position (m)")
    plt.title("User SINR Gain Heatmap (After - Before)")
    plt.axis("equal")
    plt.grid(alpha=0.3)
    plt.tight_layout()
    plt.savefig(output_path, dpi=200)
    plt.close()


def export_results_to_csv(results_df: pd.DataFrame, output_path: str) -> None:
    results_df.to_csv(output_path, index=False)


def export_summary_to_csv(summary_df: pd.DataFrame, output_path: str) -> None:
    summary_df.to_csv(output_path, index=False)


def run_simulation(params: SimulationParams) -> dict:
    base_station = np.array([0.0, 0.0])
    users = generate_users(params.num_users, params.cell_radius_m, params.random_seed)
    distance = calculate_distance(users, base_station)

    shadow_rng = np.random.default_rng(params.random_seed + 1000)
    shadowing_db = shadow_rng.normal(loc=0.0, scale=params.shadowing_std_db, size=params.num_users)

    pl_db = path_loss(
        distance,
        frequency_hz=params.frequency_hz,
        n=params.path_loss_exponent,
        d0_m=params.d0_m,
        shadowing_db=shadowing_db,
    )

    noise_watt = calculate_noise_power_watt(
        params.noise_density_dbm_per_hz,
        params.bandwidth_hz,
        noise_figure_db=params.noise_figure_db,
    )

    const_interference_watt = float(dbm_to_watt(np.array([params.constant_interference_dbm]))[0])
    interf_rng = np.random.default_rng(params.random_seed + 2000)
    spatial_interference_watt = calculate_interference_profile_watt(users, params, interf_rng)
    interference_watt = const_interference_watt + spatial_interference_watt

    tx_before_dbm = np.full(params.num_users, params.initial_tx_power_dbm)
    sinr_before_linear = calculate_sinr(tx_before_dbm, pl_db, noise_watt, interference_watt)
    sinr_before_db = 10.0 * np.log10(np.maximum(sinr_before_linear, 1e-12))
    throughput_before_bps = sinr_to_throughput(sinr_before_linear, params.bandwidth_hz)

    tx_after_dbm = adaptive_power_control(
        initial_tx_power_dbm=tx_before_dbm,
        path_loss_db=pl_db,
        noise_watt=noise_watt,
        interference_watt=interference_watt,
        sinr_low_db=params.sinr_target_low_db,
        sinr_high_db=params.sinr_target_high_db,
        min_tx_dbm=params.min_tx_power_dbm,
        max_tx_dbm=params.max_tx_power_dbm,
        step_up_db=params.power_step_up_db,
        step_down_db=params.power_step_down_db,
        iterations=params.iterations,
    )

    sinr_after_linear = calculate_sinr(tx_after_dbm, pl_db, noise_watt, interference_watt)
    sinr_after_db = 10.0 * np.log10(np.maximum(sinr_after_linear, 1e-12))
    throughput_after_bps = sinr_to_throughput(sinr_after_linear, params.bandwidth_hz)

    throughput_before_mbps = throughput_before_bps / 1e6
    throughput_after_mbps = throughput_after_bps / 1e6

    fairness_before = compute_jain_fairness(throughput_before_bps)
    fairness_after = compute_jain_fairness(throughput_after_bps)

    results_df = pd.DataFrame(
        {
            "user_id": np.arange(1, params.num_users + 1),
            "x_m": users[:, 0],
            "y_m": users[:, 1],
            "distance_m": distance,
            "shadowing_db": shadowing_db,
            "path_loss_db": pl_db,
            "interference_watt": interference_watt,
            "tx_power_before_dbm": tx_before_dbm,
            "tx_power_after_dbm": tx_after_dbm,
            "sinr_before_db": sinr_before_db,
            "sinr_after_db": sinr_after_db,
            "sinr_gain_db": sinr_after_db - sinr_before_db,
            "throughput_before_mbps": throughput_before_mbps,
            "throughput_after_mbps": throughput_after_mbps,
        }
    )

    summary = {
        "min_throughput_before_mbps": float(np.min(throughput_before_mbps)),
        "min_throughput_after_mbps": float(np.min(throughput_after_mbps)),
        "total_throughput_before_mbps": float(np.sum(throughput_before_mbps)),
        "total_throughput_after_mbps": float(np.sum(throughput_after_mbps)),
        "jain_fairness_before": fairness_before,
        "jain_fairness_after": fairness_after,
    }

    summary["min_throughput_improvement_percent"] = (
        (summary["min_throughput_after_mbps"] - summary["min_throughput_before_mbps"])
        / max(summary["min_throughput_before_mbps"], 1e-12)
        * 100.0
    )

    summary["total_throughput_improvement_percent"] = (
        (summary["total_throughput_after_mbps"] - summary["total_throughput_before_mbps"])
        / max(summary["total_throughput_before_mbps"], 1e-12)
        * 100.0
    )

    return {
        "users": users,
        "sinr_before_db": sinr_before_db,
        "sinr_after_db": sinr_after_db,
        "throughput_before_mbps": throughput_before_mbps,
        "throughput_after_mbps": throughput_after_mbps,
        "results_df": results_df,
        "summary": summary,
    }


def get_predefined_scenarios(base_params: SimulationParams) -> dict:
    # Predefined contexts matching the report guidance document.
    return {
        "A_baseline_edge_users": {
            "description": "Baseline context with edge-user weakness due to distance-dependent path loss.",
            "params": replace(base_params, num_users=70),
        },
        "B_peak_load": {
            "description": "Higher user load (near peak-hour behavior).",
            "params": replace(base_params, num_users=100),
        },
        "C_high_interference": {
            "description": "Higher environmental interference/noise floor.",
            "params": replace(base_params, constant_interference_dbm=-92.0),
        },
        "D_urban_obstruction": {
            "description": "Moderate urban obstruction represented by larger path-loss exponent.",
            "params": replace(base_params, path_loss_exponent=3.8),
        },
        "E_suboptimal_initial_power": {
            "description": "Conservative initial TX power before optimization.",
            "params": replace(base_params, initial_tx_power_dbm=26.0),
        },
        "F_higher_service_quality_target": {
            "description": "Higher service expectation with stricter optimization targets.",
            "params": replace(base_params, sinr_target_low_db=12.0, sinr_target_high_db=27.0),
        },
    }


def save_single_run_outputs(sim: dict, output_dir: str) -> None:
    os.makedirs(output_dir, exist_ok=True)

    sinr_vmin = float(np.min(np.concatenate((sim["sinr_before_db"], sim["sinr_after_db"]))))
    sinr_vmax = float(np.max(np.concatenate((sim["sinr_before_db"], sim["sinr_after_db"]))))

    plot_heatmap(
        sim["users"],
        sim["sinr_before_db"],
        "User SINR Heatmap (Before Optimization)",
        os.path.join(output_dir, "sinr_heatmap_before.png"),
        vmin=sinr_vmin,
        vmax=sinr_vmax,
    )
    plot_heatmap(
        sim["users"],
        sim["sinr_after_db"],
        "User SINR Heatmap (After Optimization)",
        os.path.join(output_dir, "sinr_heatmap_after.png"),
        vmin=sinr_vmin,
        vmax=sinr_vmax,
    )
    plot_cdf(
        sim["throughput_before_mbps"],
        sim["throughput_after_mbps"],
        os.path.join(output_dir, "throughput_cdf_comparison.png"),
    )
    plot_bar_comparison(
        sim["summary"]["total_throughput_before_mbps"],
        sim["summary"]["total_throughput_after_mbps"],
        os.path.join(output_dir, "total_throughput_bar.png"),
    )
    plot_sinr_histogram(
        sim["sinr_before_db"],
        sim["sinr_after_db"],
        os.path.join(output_dir, "sinr_histogram.png"),
    )
    plot_sinr_gain_heatmap(
        sim["users"],
        sim["sinr_after_db"] - sim["sinr_before_db"],
        os.path.join(output_dir, "sinr_gain_heatmap.png"),
    )
    export_results_to_csv(sim["results_df"], os.path.join(output_dir, "simulation_results.csv"))


def run_scenarios_and_export(base_params: SimulationParams, outputs_dir: str) -> pd.DataFrame:
    scenarios_root = os.path.join(outputs_dir, "scenarios")
    os.makedirs(scenarios_root, exist_ok=True)

    scenario_rows = []
    scenarios = get_predefined_scenarios(base_params)

    for scenario_name, scenario_info in scenarios.items():
        scenario_params = scenario_info["params"]
        scenario_desc = scenario_info["description"]

        if not (50 <= scenario_params.num_users <= 100):
            raise ValueError(f"Scenario '{scenario_name}' has num_users outside [50, 100]")

        scenario_output_dir = os.path.join(scenarios_root, scenario_name)
        sim = run_simulation(scenario_params)
        save_single_run_outputs(sim, scenario_output_dir)

        scenario_rows.append(
            {
                "scenario": scenario_name,
                "description": scenario_desc,
                "num_users": scenario_params.num_users,
                "path_loss_exponent": scenario_params.path_loss_exponent,
                "initial_tx_power_dbm": scenario_params.initial_tx_power_dbm,
                "constant_interference_dbm": scenario_params.constant_interference_dbm,
                "enable_inter_cell_interference": scenario_params.enable_inter_cell_interference,
                "num_neighbor_cells": scenario_params.num_neighbor_cells,
                "neighbor_tx_power_dbm": scenario_params.neighbor_tx_power_dbm,
                "shadowing_std_db": scenario_params.shadowing_std_db,
                "sinr_target_low_db": scenario_params.sinr_target_low_db,
                "sinr_target_high_db": scenario_params.sinr_target_high_db,
                "min_throughput_before_mbps": sim["summary"]["min_throughput_before_mbps"],
                "min_throughput_after_mbps": sim["summary"]["min_throughput_after_mbps"],
                "total_throughput_before_mbps": sim["summary"]["total_throughput_before_mbps"],
                "total_throughput_after_mbps": sim["summary"]["total_throughput_after_mbps"],
                "jain_fairness_before": sim["summary"]["jain_fairness_before"],
                "jain_fairness_after": sim["summary"]["jain_fairness_after"],
                "min_throughput_improvement_percent": sim["summary"]["min_throughput_improvement_percent"],
                "total_throughput_improvement_percent": sim["summary"]["total_throughput_improvement_percent"],
            }
        )

    summary_df = pd.DataFrame(scenario_rows)
    export_summary_to_csv(summary_df, os.path.join(outputs_dir, "scenario_summary.csv"))
    return summary_df


def main() -> None:
    params = SimulationParams()

    if not (50 <= params.num_users <= 100):
        raise ValueError("num_users must be between 50 and 100")

    outputs_dir = "outputs"
    os.makedirs(outputs_dir, exist_ok=True)

    sim = run_simulation(params)
    save_single_run_outputs(sim, outputs_dir)
    scenario_summary_df = run_scenarios_and_export(params, outputs_dir)

    summary = sim["summary"]
    print(f"Users: {params.num_users}")
    print(f"Minimum Throughput Before (Mbps): {summary['min_throughput_before_mbps']:.4f}")
    print(f"Minimum Throughput After  (Mbps): {summary['min_throughput_after_mbps']:.4f}")
    print(f"Total Throughput Before   (Mbps): {summary['total_throughput_before_mbps']:.4f}")
    print(f"Total Throughput After    (Mbps): {summary['total_throughput_after_mbps']:.4f}")
    print(f"Jain Fairness Before: {summary['jain_fairness_before']:.6f}")
    print(f"Jain Fairness After : {summary['jain_fairness_after']:.6f}")
    print(f"Minimum Throughput Improvement (%): {summary['min_throughput_improvement_percent']:.2f}")
    print(f"Total Throughput Improvement   (%): {summary['total_throughput_improvement_percent']:.2f}")
    print(f"Scenario summary exported to: {os.path.join(outputs_dir, 'scenario_summary.csv')}")
    print(f"Scenario output folders: {len(scenario_summary_df)}")


if __name__ == "__main__":
    main()
