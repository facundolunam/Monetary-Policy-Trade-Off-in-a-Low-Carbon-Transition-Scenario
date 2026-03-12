# Monetary Policy Trade-offs in a Low Carbon Transition Scenario

## Replication Package

This repository replicates the results of the paper *"Monetary Policy Trade-offs in a Low Carbon Transition Scenario"* by Roberto Facundo Luna Mallea.

**Abstract:** This paper studies the role of monetary policy during the low-carbon transition in an economy with carbon taxation, financial frictions, and green/brown sectoral heterogeneity. Using an Environmental DSGE model with Epstein-Zin preferences and a Gertler-Karadi banking sector, I compare standard and emissions-augmented Taylor rules under both surprise and anticipated carbon tax increases. The results show that a modest emissions response in the Taylor rule yields welfare gains by smoothing the transition's financial disruption, while the long-run decarbonization path remains overwhelmingly determined by fiscal policy. Financial frictions amplify transition shocks through a collateral channel on brown assets, making the financial architecture a key determinant of transition costs.

---

## Requirements

- **MATLAB** (R2022b or later recommended)
- **Dynare** (version 5.x or later)
  - Ensure Dynare is added to your MATLAB path. See the [Dynare installation guide](https://www.dynare.org/manual/installation-and-configuration.html) for setup instructions.

## Quick Start

To replicate all main results and robustness checks, run the master script in MATLAB:

```matlab
run('Master.m')
```

This script sequentially executes all model calibrations, simulations, and figure/table generation.

## Repository Structure

```
├── Master.m                    # Main replication script — run this
├── model/
│   ├── baseline.mod            # Baseline E-DSGE model (Dynare .mod file)
│   ├── no_frictions.mod        # Model without financial frictions
│   └── crra.mod                # Model with CRRA preferences
├── calibration/
│   ├── params_baseline.m       # Baseline calibration parameters
│   ├── params_robustness.m     # Robustness check parameterizations
│   └── steady_state.m          # Steady-state computation
├── simulations/
│   ├── surprise_shock.m        # Surprise carbon tax shock simulations
│   ├── anticipated_shock.m     # Anticipated (gradual) carbon tax simulations
│   ├── osr_standard.m          # Optimal simple rule — standard Taylor rule
│   ├── osr_augmented.m         # Optimal simple rule — emissions-augmented
│   └── robustness/             # Robustness checks (risk aversion, IES, shock size)
├── figures/
│   └── ...                     # Generated figures (output)
├── tables/
│   └── ...                     # Generated tables (output)
└── README.md
```

> **Note:** Adjust the directory structure above to match your actual file organization. The names listed are illustrative.

## Main Results

The master script replicates the following outputs from the paper:

### Tables

| Table | Description |
|-------|-------------|
| Table 2.1 | Macroeconomic and household parameters |
| Table 2.2 | Environmental and sectoral parameters |
| Table 2.3 | Model validation — business cycle moments |
| Table 2.4 | Optimal Taylor rule parameters: standard vs. emissions-augmented |
| Table 2.5 | Welfare gains/losses of emissions-augmented rule relative to standard benchmarks |
| Table 2.6 | Robustness of optimal Taylor rule parameters |

### Figures

| Figure | Description |
|--------|-------------|
| Figure 2.1 | Impulse responses to surprise carbon tax shock |
| Figure 2.2 | Impulse responses to gradual (anticipated) carbon tax shock |

### Appendix B

| Output | Description |
|--------|-------------|
| Table B.1 | Robustness of optimal Taylor rule — gradual tax |
| Figures B.1–B.2 | Transition dynamics for financial variables |
| Figures B.3–B.4 | Transition dynamics without financial frictions |
| Figures B.5–B.6 | Impulse responses to 25bp monetary policy shock |
| Figures B.7–B.10 | Impulse responses with CRRA preferences |

## Model Overview

The model features:

- **Two production sectors** (green and brown) with sector-specific capital and Cobb-Douglas technology
- **Epstein-Zin preferences** that disentangle risk aversion from intertemporal substitution
- **Gertler-Karadi financial intermediaries** with an agency friction and endogenous leverage constraints
- **Endogenous emissions and abatement** with Nordhaus-type climate damage functions
- **Rotemberg price adjustment costs** for nominal rigidities
- **Carbon tax** modeled as an AR(1) process with both surprise and anticipated implementation paths

The central bank follows a Taylor-type rule with optional emissions augmentation:

$$r_t = r_{ss} \left(\frac{\pi_t}{\bar{\pi}}\right)^{\phi_\pi} \left(\frac{Y_t}{\bar{Y}}\right)^{\phi_y} \left(\frac{e_t}{\bar{e}}\right)^{\phi_e}$$

where $\phi_e = 0$ nests the standard rule.

## Computational Notes

- The baseline model is solved using a **third-order perturbation** to capture the effects of volatility shocks and risk premia under Epstein-Zin preferences.
- **Optimal Simple Rules (OSR)** are computed by searching over the Taylor rule parameter space to maximize household welfare (certainty equivalent consumption) or minimize a central bank loss function.
- **Generalized Impulse Response Functions (GIRFs)** are used for the perfect foresight anticipated shock scenario.
- Computation time varies by specification. The full replication (all robustness checks) may take several hours depending on hardware.

## Citation

```bibtex
@phdthesis{lunamallea2026,
  title   = {Essays on the Economic Effects of Climate Change Risks},
  author  = {Luna Mallea, Roberto Facundo},
  year    = {2026},
  school  = {Rutgers, The State University of New Jersey},
  type    = {{PhD} Dissertation}
}
```

## Contact

Roberto Facundo Luna Mallea — [facundolunam.github.io](https://facundolunam.github.io)

---

*This replication package accompanies Chapter 2 of the doctoral dissertation "Essays on the Economic Effects of Climate Change Risks," Rutgers University, May 2026.*
