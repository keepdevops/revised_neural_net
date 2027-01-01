# revised_neural_net

NumPy stock-price neural net with CLI train and predict tools, plus Tkinter GUIs for loading OHLCV data, training, predicting, and plotting.

**Product site:** [https://keepdevops.github.io/revised_neural_net/](https://keepdevops.github.io/revised_neural_net/)

This repository holds the public website and installation material. Runnable packages are published under [Releases](https://github.com/keepdevops/revised_neural_net/releases). Application source is not included here.

## Install

One command (Linux or macOS):

```bash
curl -fsSL https://keepdevops.github.io/revised_neural_net/install.sh | bash
```

The installer detects your OS/arch, offers to install missing Python 3.12+ / venv / Tkinter packages (one prompt, or pass `--yes`), downloads the latest release, sets up a venv and launchers, then runs a short health check.

Non-interactive:

```bash
curl -fsSL https://keepdevops.github.io/revised_neural_net/install.sh | bash -s -- --yes
```

Fallback if Pages is not live yet: use the same commands with
`https://raw.githubusercontent.com/keepdevops/revised_neural_net/main/install.sh`.

Full steps and flags: [INSTALL.md](INSTALL.md).

## System requirements

- Linux (x86_64, arm64) or macOS (arm64, x86_64)
- Python 3.12+ with venv and Tkinter (installer can install these)
- Core Python packages pulled from the release `requirements.txt` (NumPy, pandas, matplotlib, scikit-learn, Pillow)
- A display or Xvfb for GUIs; CLI train/predict can use `MPLBACKEND=Agg`

## License

[Apache License 2.0](LICENSE). Copyright 2026 Bret Kuhne, Coficube LLC.
