#!/usr/bin/env bash
# Pixi replacement for setup_dev.sh. Avoids conda.anaconda.org entirely
# by using pixi (single static binary from github releases) and the
# prefix.dev mirror of conda-forge / nvidia channels.

set -ex

SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )

source ${SCRIPT_DIR}/source_common.sh
echo "Installing ${ENV_NAME} dependencies via pixi"
echo "SCRIPT_DIR=$SCRIPT_DIR"

SENTINEL_FILE=${WORKSPACE_DIR}/.env_setup_finished_dev_pixi
mkdir -p $WORKSPACE_DIR

# Use a project-local TMPDIR to avoid filling small container /tmp during
# CUDA toolkit extraction.
export TMPDIR="${TMPDIR:-$WORKSPACE_DIR/tmp}"
mkdir -p "$TMPDIR"

if [[ ! -f $SENTINEL_FILE ]]; then
  # 1. Install pixi (static binary from github.com — does not touch anaconda.org)
  PIXI_BIN="$HOME/.pixi/bin/pixi"
  if [[ ! -x "$PIXI_BIN" ]]; then
    curl -fsSL https://pixi.sh/install.sh | bash
  fi
  export PATH="$HOME/.pixi/bin:$PATH"
  pixi --version

  # 2. Resolve and install the env defined in pixi.toml
  cd "$SCRIPT_DIR"
  pixi install

  # 3. Download Isaac Gym (unchanged — comes from developer.nvidia.com, not anaconda)
  if [[ ! -d isaacgym ]]; then
    wget https://developer.nvidia.com/isaac-gym-preview-4 -O IsaacGym_Preview_4_Package.tar.gz
    tar -xzf IsaacGym_Preview_4_Package.tar.gz
  fi

  # 4. Editable install of the project using uv inside the pixi env
  pixi run uv pip install -e .

  touch $SENTINEL_FILE
fi

echo
echo "=========================================="
echo "Environment ready."
echo "Activate with:"
echo "  cd $SCRIPT_DIR && pixi shell"
echo "Or run a one-off command with:"
echo "  pixi run --manifest-path $SCRIPT_DIR/pixi.toml <command>"
echo "=========================================="
