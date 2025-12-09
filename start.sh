#!/usr/bin/env bash
set -euo pipefail

VENV_DIR="${VENV_DIR:-/opt/env}"
REQ_FILE="/opt/requirements.txt"
PYTORCH_INDEX="${PYTORCH_INDEX:-https://download.pytorch.org/whl/cu121}"

# Create venv if missing
if [ ! -x "${VENV_DIR}/bin/python" ]; then
  python3 -m venv "${VENV_DIR}"
fi

source "${VENV_DIR}/bin/activate"
pip install --no-cache-dir --upgrade pip

# Install torch stack first from the CUDA 12.1 index to ensure correct wheels.
pip install --no-cache-dir --extra-index-url "${PYTORCH_INDEX}" \
  torch==2.1.2+cu121 \
  torchvision==0.16.2+cu121 \
  xformers==0.0.23.post1

# Install the rest
pip install --no-cache-dir -r "${REQ_FILE}"

# Jupyter config
mkdir -p /root/.jupyter
JPORT="${JUPYTER_PORT:-8888}"
JTOKEN="${JUPYTER_TOKEN:-codextoken}"
cat >/root/.jupyter/jupyter_server_config.py <<EOF
c.ServerApp.ip = '0.0.0.0'
c.ServerApp.port = ${JPORT}
c.ServerApp.open_browser = False
c.ServerApp.allow_root = True
c.ServerApp.token = '${JTOKEN}'
c.ServerApp.password = ''
EOF

if [ "${START_JUPYTER:-1}" != "0" ]; then
  exec jupyter lab \
    --config=/root/.jupyter/jupyter_server_config.py \
    --no-browser \
    --allow-root \
    --ip=0.0.0.0 \
    --port="${JPORT}"
fi

# Fallback: open a shell if Jupyter is disabled
exec "${@:-bash}"
