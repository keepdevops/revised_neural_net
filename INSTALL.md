# Install revised_neural_net

This repository publishes install material and release packages. Application source is not included in the git tree.

## Quick install (Linux)

When a Linux-compatible release asset is available:

```bash
curl -fsSL https://keepdevops.github.io/revised_neural_net/install.sh | bash
# fallback if Pages is not live yet:
# curl -fsSL https://raw.githubusercontent.com/keepdevops/revised_neural_net/main/install.sh | bash
```

The script downloads the latest matching asset from [keepdevops/revised_neural_net Releases](https://github.com/keepdevops/revised_neural_net/releases), unpacks it under `~/.revised_neural_net`, creates a Python virtualenv, installs `requirements.txt`, and places launcher scripts in `~/.local/bin` (or a directory you set with `REVISED_NEURAL_NET_BIN_DIR`).

Make sure `~/.local/bin` is on your `PATH`, then run:

```bash
rnn-train --help
rnn-predict --help
rnn-gui
```

## Manual download

1. Open [Releases](https://github.com/keepdevops/revised_neural_net/releases).
2. Download `revised_neural_net-<version>.tar.gz` (or the Linux x86_64 asset when that name is published).
3. Extract, create a venv with Python 3.12+, and install requirements:

```bash
tar -xzf revised_neural_net-<version>.tar.gz
cd revised_neural_net-<version>
python3 -m venv .venv
. .venv/bin/activate
python -m pip install -U pip
python -m pip install -r requirements.txt
```

Asset naming used by `install.sh`:

| Platform | Asset pattern |
|----------|---------------|
| Linux (Python package) | `revised_neural_net-<version>.tar.gz` |
| Linux x86_64 (alternate name) | `revised_neural_net-*-linux-x86_64.tar.gz` |

Only platforms that have a published asset are supported for scripted install.

## System requirements

Requirements match the upstream build and run setup.

### Debian / Ubuntu

Install Tkinter for GUIs and `python3-venv` so `install.sh` can create a virtualenv:

```bash
sudo apt-get update
sudo apt-get install -y python3-tk python3.12-venv
```

Then install the release package with `install.sh` or the manual venv steps above.

Verified with approximately: Python 3.12.3, NumPy 2.x, pandas 2.x/3.x, matplotlib 3.x, scikit-learn 1.x.

### Display for GUIs

The Tkinter apps need a display. On a headless host, use Xvfb or another X server if you need the GUI. CLI train and predict can run with `MPLBACKEND=Agg` when no display is needed for plots.

## After install

Typical CLI flow from the install directory (or via the launchers):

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

Launch the modular GUI with `rnn-gui` (needs Tkinter and a display).

## Product site

[https://keepdevops.github.io/revised_neural_net/](https://keepdevops.github.io/revised_neural_net/)
