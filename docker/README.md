# How to build COLMAP using Docker

## Requirements

- Host machine with at least one NVIDIA GPU/CUDA support and installed drivers
  (to support dense reconstruction).
- Docker (for CUDA support 19.03+).

## Quick Start

1. Check that Docker >=19.03 installed on your host machine:

    ```bash
    docker --version
    ```

2. Setup the NVIDIA driver and nvidia-toolkit on your host machine:

    For Ubuntu host machines: `./setup-ubuntu.sh`
    For CentOS host machines: `./setup-centos.sh`

3. Run the *run* script, using the *full local path* to your preferred local
   working directory (a folder with your input files/images, etc.):

    ```bash
    ./run.sh /path/where/your/working/folder/is
    ```

    This will put you in a directory (inside the Docker container) mounted to
    the local path you specified. Now you can run COLMAP binaries on your own
    inputs like this:

    ```bash
    colmap automatic_reconstructor --image_path ./images --workspace_path .
    ```

    Alternatively, you can run the *run-gui* script, which will start the graphical user interface of COLMAP:

    ```bash
    ./run-gui.sh /path/where/your/working/folder/is
    ```

## Running the GUI on WSL2 (Windows)

If you are using WSL2, the standard `run-gui.sh` script will not work because
it depends on `xhost`, which is not available in WSL. Use the WSL-specific
script with a Windows X11 server instead.

> **Note:** This has only been tested with
> [X410 (version 3)](https://apps.microsoft.com/detail/9NLP712ZMN9Q) from the
> Microsoft Store. Other X11 servers such as VcXsrv may also work but are
> untested.

### 1. Install an X11 server on Windows

**X410 (tested):** Install from the
[Microsoft Store](https://apps.microsoft.com/detail/9NLP712ZMN9Q?hl=en-us&gl=US&ocid=pdpshare).

**VcXsrv (untested alternative):**

```powershell
winget install vcxsrv
```

### 2. Configure the X11 server

Ensure the X11 server is running with **public/open access** enabled:

- **X410:** Settings → ☑ Allow Public Access
- **VcXsrv:** XLaunch → Multiple windows → Display 0 → Start no client
  → ☑ Disable access control → ☑ Native opengl → Finish

> If Windows Firewall prompts, allow the X11 server on **Private networks**.

### 3. Run the script

```bash
./run-gui-wsl.sh /path/where/your/working/folder/is
```

The script auto-detects the Windows host IP and connects to VcXsrv over TCP.
NVIDIA CUDA is used automatically if the
[NVIDIA CUDA on WSL](https://docs.nvidia.com/cuda/wsl-user-guide/) driver is
installed.

## Build from Scratch

After completing steps 1-2, you can build the Docker image from scratch using the **Dockerfile**.
First, update the CUDA and Ubuntu versions in Dockerfile lines 1-2 to match your system, then:

```bash
./build.sh
./run.sh /path/where/your/working/folder/is
```
