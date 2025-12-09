FROM nvidia/cuda:12.1.1-cudnn8-runtime-ubuntu22.04

ENV DEBIAN_FRONTEND=noninteractive

# System deps kept minimal to reduce image size; Python/venv installed at runtime.
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        python3 \
        python3-venv \
        python3-pip \
        git \
        ffmpeg \
        ca-certificates && \
    rm -rf /var/lib/apt/lists/*

COPY requirements.txt /opt/requirements.txt
COPY start.sh /usr/local/bin/start.sh
RUN chmod +x /usr/local/bin/start.sh

ENV VENV_DIR=/opt/env \
    JUPYTER_PORT=8888 \
    JUPYTER_TOKEN=codextoken \
    START_JUPYTER=1 \
    PYTORCH_INDEX=https://download.pytorch.org/whl/cu121

EXPOSE 8888

# All heavy Python deps are installed at container start (not at build time)
# to keep the image small and align with the runtime GPU/driver env.
CMD ["/usr/local/bin/start.sh"]
