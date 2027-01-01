# Install revised_neural_net

This repository publishes install material and release packages. Application source is not included in the git tree.

## One-command install

```bash
curl -fsSL https://keepdevops.github.io/revised_neural_net/install.sh | bash
```

Non-interactive (skip the single prereq prompt):

```bash
curl -fsSL https://keepdevops.github.io/revised_neural_net/install.sh | bash -s -- --yes
```

What it does:

1. Detects Linux or macOS (`x86_64` / `arm64`)
2. Checks for Python 3.12+, `venv`/`ensurepip`, and Tkinter; if anything is missing, asks once before using sudo/brew (unless `--yes`)
3. Downloads the latest pure-Python release tarball from [Releases](https://github.com/keepdevops/revised_neural_net/releases)
4. Unpacks under `~/.revised_neural_net`, creates a virtualenv, installs `requirements.txt`
5. Writes launchers into `~/.local/bin` (`rnn-train`, `rnn-predict`, `rnn-sample-data`, `rnn-view-results`, `rnn-gui`)
6. Runs a health check (`rnn-train --help` plus a tiny sample train/predict)

Make sure `~/.local/bin` is on your `PATH`, then run:

```bash
rnn-train --help
rnn-predict --help
rnn-gui
```

### Installer flags

```bash
./install.sh --yes         # assume yes for the prereq prompt
./install.sh --uninstall   # remove ~/.revised_neural_net and launchers
./install.sh --version     # installer + installed package tag
./install.sh --help
```

Env overrides: `REVISED_NEURAL_NET_HOME`, `REVISED_NEURAL_NET_BIN_DIR`, `REVISED_NEURAL_NET_REPO`.

## Platforms

| OS | Arch | Prereq packages (auto) |
|----|------|------------------------|
| Linux (Debian/Ubuntu) | x86_64, arm64 | `python3.12`, `python3.12-venv`, `python3-tk` |
| Linux (Fedora/RHEL-like) | x86_64, arm64 | `python3.12`, `python3-venv` / `python3.12-venv`, `python3-tkinter` |
| macOS | arm64, x86_64 | Homebrew `python@3.12`, `python-tk@3.12` |

The published release asset is a pure-Python package (`revised_neural_net-<version>.tar.gz`), so the same tarball is used on Linux and macOS.

## Manual download

1. Open [Releases](https://github.com/keepdevops/revised_neural_net/releases).
2. Download `revised_neural_net-<version>.tar.gz`.
3. Extract, create a venv with Python 3.12+, and install requirements:

```bash
tar -xzf revised_neural_net-<version>.tar.gz
cd revised_neural_net-<version>
python3 -m venv .venv
. .venv/bin/activate
python -m pip install -U pip
python -m pip install -r requirements.txt
```

## After install

```bash
# Create sample OHLCV CSV
rnn-sample-data

# Train StockNet
rnn-train --data_file sample_stock_data.csv --model_dir /tmp/demo_model \
  --x_features open,high,low,vol --y_feature close --epochs 50

# Predict
rnn-predict sample_stock_data.csv --model_dir /tmp/demo_model \
  --x_features open,high,low,vol --y_feature close --output_dir /tmp/demo_preds
```

Canonical input columns are `open`, `high`, `low`, `close`, `vol`.

Launch the modular GUI with `rnn-gui` (needs Tkinter and a display). On a headless host, use Xvfb for the GUI; CLI plots can use `MPLBACKEND=Agg`.

## Product site

[https://keepdevops.github.io/revised_neural_net/](https://keepdevops.github.io/revised_neural_net/)
