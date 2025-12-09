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

# Fetch Matrix-3D code (not baked into the image to keep size small)
MATRIX3D_REPO="${MATRIX3D_REPO:-https://github.com/SkyworkAI/Matrix-3D.git}"
MATRIX3D_BRANCH="${MATRIX3D_BRANCH:-main}"
MATRIX3D_DIR="${MATRIX3D_DIR:-/workspace/Matrix-3D}"
mkdir -p "$(dirname "${MATRIX3D_DIR}")"
if [ ! -d "${MATRIX3D_DIR}/.git" ]; then
  git clone --depth 1 --branch "${MATRIX3D_BRANCH}" "${MATRIX3D_REPO}" "${MATRIX3D_DIR}"
else
  git -C "${MATRIX3D_DIR}" fetch --depth 1 origin "${MATRIX3D_BRANCH}" && \
  git -C "${MATRIX3D_DIR}" checkout "${MATRIX3D_BRANCH}" && \
  git -C "${MATRIX3D_DIR}" pull --ff-only origin "${MATRIX3D_BRANCH}" || true
fi

# Optional: install project extras (keeps image light; installs at pod start)
if [ -f "${MATRIX3D_DIR}/code/DiffSynth-Studio/setup.py" ]; then
  pip install --no-cache-dir -e "${MATRIX3D_DIR}/code/DiffSynth-Studio"
fi
if [ -f "${MATRIX3D_DIR}/code/MoGe/requirements.txt" ]; then
  pip install --no-cache-dir -r "${MATRIX3D_DIR}/code/MoGe/requirements.txt"
fi

# Jupyter config (no token/password to avoid prompts)
mkdir -p /root/.jupyter
JPORT="${JUPYTER_PORT:-8888}"
JTOKEN="${JUPYTER_TOKEN:-}"
JALLOW_ORIGIN="${JUPYTER_ALLOW_ORIGIN:-*}"
cat >/root/.jupyter/jupyter_server_config.py <<EOF
c.ServerApp.ip = '0.0.0.0'
c.ServerApp.port = ${JPORT}
c.ServerApp.open_browser = False
c.ServerApp.allow_root = True
c.ServerApp.token = '${JTOKEN}'
c.ServerApp.password = ''
c.ServerApp.allow_origin = '${JALLOW_ORIGIN}'
c.ServerApp.disable_check_xsrf = True
EOF

# Set working dir to Matrix-3D for Jupyter
cd "${MATRIX3D_DIR}" || cd /workspace || cd /

# Force-disable tokens/passwords (Jupyter 2.x)
export JUPYTER_TOKEN=""
export JUPYTER_PASSWORD=""

if [ "${START_JUPYTER:-1}" != "0" ]; then
  exec jupyter lab \
    --config=/root/.jupyter/jupyter_server_config.py \
    --no-browser \
    --allow-root \
    --ip=0.0.0.0 \
    --port="${JPORT}" \
    --ServerApp.token='' \
    --ServerApp.password='' \
    --IdentityProvider.token='' \
    --NotebookApp.token='' \
    --NotebookApp.password=''
fi

# Fallback: open a shell if Jupyter is disabled
exec "${@:-bash}"
