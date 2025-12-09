# Matrix3D-V2 (RunPod-friendly, lightweight)

But : image Docker minimale (CUDA 12.1 runtime) qui installe tout au démarrage du pod pour limiter la taille. Jupyter est lancé automatiquement avec un token.

## Contenu
- `Dockerfile` : base `nvidia/cuda:12.1.1-cudnn8-runtime-ubuntu22.04`, dépendances système légères, bootstrap au runtime.
- `requirements.txt` : versions pinées (torch/cu121, torchvision, numpy 1.26.x, xformers, cupy-cuda12x, DiffSynth/MoGe deps, Jupyter, entrypoints).
- `start.sh` : crée un venv, installe torch/xformers depuis l’index cu121, installe le reste, clone Matrix-3D dans `/workspace/Matrix-3D`, écrit la conf Jupyter, lance Jupyter Lab sur 8888.

## Variables (modifiable au runtime)
- `JUPYTER_TOKEN` (défaut vide, pas de prompt)
- `JUPYTER_PORT` (défaut `8888`)
- `START_JUPYTER` (1 pour lancer Jupyter, 0 pour juste ouvrir un shell)
- `PYTORCH_INDEX` (défaut `https://download.pytorch.org/whl/cu121`)
- `MATRIX3D_REPO` (défaut `https://github.com/SkyworkAI/Matrix-3D.git`)
- `MATRIX3D_BRANCH` (défaut `main`)
- `MATRIX3D_DIR` (défaut `/workspace/Matrix-3D`)

## Build & Push (exemple)
```bash
cd Matrix3D-V2
docker build -t ghcr.io/your-org/matrix3d-v2:latest .
docker push ghcr.io/your-org/matrix3d-v2:latest
```

## Run local (test)
```bash
docker run --gpus all -p 8888:8888 ghcr.io/your-org/matrix3d-v2:latest
# ouvrir http://localhost:8888 (pas de token par défaut)
```

## Notes
- L’image reste légère car les libs Python sont installées au démarrage du conteneur, pas au build. Le premier boot prend quelques minutes (torch/xformers/cupy).
- Pinned `entrypoints==0.4` évite le bug Jupyter rencontré sur l’image précédente.
- Torch 2.1.2/cu121 + numpy 1.26.4 pour éviter les conflits numpy 2.x.
- Si vous ne voulez pas Jupyter, lancez avec `-e START_JUPYTER=0` et `CMD`/`command` custom.
