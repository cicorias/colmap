#!/bin/bash
#
# Run the COLMAP GUI inside a Docker container on WSL2.
#
# Requires a Windows X11 server such as VcXsrv running on the host
# with "Disable access control" enabled.
#
# Install:  winget install vcxsrv   (or https://sourceforge.net/projects/vcxsrv/)
# Launch:   XLaunch → Multiple windows → Display 0 → Start no client
#           → ☑ Disable access control → ☑ Native opengl → Finish
#
# The script auto-detects the Windows host IP and connects over TCP.

set -e

if [ $# -eq 0 ]; then
    echo "Usage: $0 <host_directory> [extra colmap gui args...]"
    echo "Example: $0 ../dataset/"
    exit 1
fi

# --- Detect Windows host IP ---
# The Windows host runs the X11 server. Use the default gateway, which
# is the most reliable way to reach Windows from inside WSL2.
WIN_HOST_IP=$(ip route show default | awk '{print $3; exit}')
if [ -z "$WIN_HOST_IP" ]; then
    # Fallback: try /etc/resolv.conf nameserver
    WIN_HOST_IP=$(grep -m1 nameserver /etc/resolv.conf | awk '{print $2}')
fi
if [ -z "$WIN_HOST_IP" ]; then
    echo "Error: Could not detect Windows host IP."
    echo "Set DISPLAY manually: DISPLAY=<windows_ip>:0 $0 <dir>"
    exit 1
fi
echo "Windows host IP: $WIN_HOST_IP"

# Allow override: if DISPLAY is already set to a remote host, use it.
if [ -z "$DISPLAY" ] || [[ "$DISPLAY" == :* ]]; then
    DISPLAY="${WIN_HOST_IP}:0"
fi
echo "Using DISPLAY=$DISPLAY"

# --- Docker Image Selection ---
if docker image inspect colmap:latest >/dev/null 2>&1; then
    echo "Using local COLMAP Docker image..."
    COLMAP_IMAGE="colmap:latest"
else
    echo "Local COLMAP image not found, pulling official image..."
    docker pull colmap/colmap:latest
    COLMAP_IMAGE="colmap/colmap:latest"
fi

# --- Resolve host directory ---
HOST_DIR=$(realpath "$1")
if [ ! -d "$HOST_DIR" ]; then
    echo "Error: Directory '$HOST_DIR' does not exist."
    exit 1
fi
echo "Running COLMAP container with directory: $HOST_DIR"

# --- Build Docker Arguments ---
# Connect to the Windows X11 server over TCP (no Unix socket / SHM needed).
DOCKER_ARGS=(
    -it --rm
    --net=host
    -e DISPLAY="${DISPLAY}"
    -e QT_QPA_PLATFORM=xcb
    -e LIBGL_ALWAYS_SOFTWARE=1
    -e XDG_RUNTIME_DIR=/tmp/xdg-runtime
    -v "${HOST_DIR}:/working"
    -w /working
)

# --- GPU Detection ---
echo "Testing for GPU acceleration..."
if docker run --rm --gpus all "${COLMAP_IMAGE}" nvidia-smi >/dev/null 2>&1; then
    echo "✅ GPU detected via WSL2 CUDA. Using --gpus all."
    DOCKER_ARGS+=(
        --gpus all
        -e NVIDIA_DRIVER_CAPABILITIES=all
    )
elif [ -d /dev/dri ]; then
    echo "⚠️  No NVIDIA GPU, but /dev/dri found. Mapping render devices."
    DOCKER_ARGS+=( --device=/dev/dri )
else
    echo "⚠️  No GPU detected. CPU-only mode."
fi

# --- Launch ---
echo "Launching COLMAP GUI..."
docker run "${DOCKER_ARGS[@]}" "${COLMAP_IMAGE}" \
    bash -c 'mkdir -p -m 0700 /tmp/xdg-runtime && colmap gui "$@"' _ "${@:2}"
