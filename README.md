# revised_neural_net

NumPy stock-price neural net with CLI train and predict tools, plus Tkinter GUIs for loading OHLCV data, training, predicting, and plotting.

**Product site:** [https://keepdevops.github.io/revised_neural_net/](https://keepdevops.github.io/revised_neural_net/)

This repository holds the public website and installation material. Runnable packages are published under [Releases](https://github.com/keepdevops/revised_neural_net/releases). Application source is not included here.

## Install

Quick install on Linux when a matching release asset is published:

```bash
curl -fsSL https://keepdevops.github.io/revised_neural_net/install.sh | bash
```

Fallback if Pages is not live yet:

```bash
curl -fsSL https://raw.githubusercontent.com/keepdevops/revised_neural_net/main/install.sh | bash
```

Or download a package from [Releases](https://github.com/keepdevops/revised_neural_net/releases). Full steps: [INSTALL.md](INSTALL.md).

Scripted install targets **Linux** (x86_64 and arm64). Other platforms can unpack a release tarball manually.

## System requirements

- Python 3.12+ (verified on 3.12.3)
- `python3-venv` / `python3.12-venv` on Debian/Ubuntu (for the installer virtualenv)
- Core Python packages: NumPy, pandas, matplotlib, scikit-learn, Pillow
- For Debian/Ubuntu installs: `python3-tk` (GUIs) and `python3.12-venv` (installer virtualenv), plus a display or Xvfb for GUIs
- Optional extras documented in the release package `requirements.txt` (TensorFlow/Keras, duckdb, pyarrow, h5py, polars, and related)

See [INSTALL.md](INSTALL.md) for install options and Debian/Ubuntu package steps.

## License

[Apache License 2.0](LICENSE). Copyright 2026 Bret Kuhne, Coficube LLC.
