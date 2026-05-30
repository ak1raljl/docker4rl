FROM nvcr.io/nvidia/pytorch:22.12-py3

# set WORKDIR
WORKDIR /home/root/rl_ws

# setup environment
ENV LANG=C.UTF-8
ENV LC_ALL=C.UTF-8
ENV DEBIAN_FRONTEND=noninteractive

# replace apt mirror (Tsinghua TUNA, jammy = Ubuntu 22.04 base of pytorch:22.12)
# use http (not https) to avoid potential cert/proxy issues during build
RUN if [ -f /etc/apt/sources.list ]; then mv /etc/apt/sources.list /etc/apt/sources.list.bak; fi && \
    echo "deb http://mirrors.aliyun.com/ubuntu/ jammy main restricted universe multiverse"           > /etc/apt/sources.list && \
    echo "deb http://mirrors.aliyun.com/ubuntu/ jammy-updates main restricted universe multiverse"  >> /etc/apt/sources.list && \
    echo "deb http://mirrors.aliyun.com/ubuntu/ jammy-backports main restricted universe multiverse">> /etc/apt/sources.list && \
    echo "deb http://mirrors.aliyun.com/ubuntu/ jammy-security main restricted universe multiverse" >> /etc/apt/sources.list && \
    rm -rf /etc/apt/sources.list.d/*

# dependencies for Isaac Gym
# Note: jammy no longer ships gcc-8/g++-8 by default; pytorch:22.12 uses gcc-11 which works fine for CUDA 11.8.
# Note: vulkan-utils was renamed to vulkan-tools on jammy.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
    libxcursor-dev \
    libxrandr-dev \
    libxinerama-dev \
    libxi-dev \
    mesa-common-dev \
    zip \
    unzip \
    make \
    vulkan-tools \
    mesa-vulkan-drivers \
    pigz \
    git \
    libegl1 \
    git-lfs \
    libsm6 \
    xauth \
    x11-apps \
    wget \
    ca-certificates \
 && rm -rf /var/lib/apt/lists/*

# change pip mirror (Tsinghua TUNA)
RUN pip config set global.index-url https://mirrors.aliyun.com/pypi/simple

# update pip
RUN python -m pip install --upgrade pip

# pip install common python requirements (BEFORE isaacgym, so numpy stays pinned)
COPY requirement.txt .
RUN pip install -r requirement.txt

# WAR for eglReleaseThread shutdown crash in libEGL_mesa.so.0
# (can't remove libegl-mesa0 directly because libegl1 depends on it)
RUN rm -f /usr/lib/x86_64-linux-gnu/libEGL_mesa.so.0 \
          /usr/lib/x86_64-linux-gnu/libEGL_mesa.so.0.0.0 \
          /usr/share/glvnd/egl_vendor.d/50_mesa.json

# inject NVIDIA Vulkan / EGL ICDs so containerized graphics use NVIDIA driver
COPY nvidia_icd.json /usr/share/vulkan/icd.d/nvidia_icd.json
COPY 10_nvidia.json  /usr/share/glvnd/egl_vendor.d/10_nvidia.json

# Isaac Gym needs to find libpython, which lives under /opt/conda/lib in NGC images
ENV LD_LIBRARY_PATH=/opt/conda/lib:${LD_LIBRARY_PATH}

# ===== install Isaac Gym into the image =====
COPY isaacgym /home/root/rl_ws/isaacgym
RUN cd /home/root/rl_ws/isaacgym/python && pip install -e .

# build-time smoke test: fail fast if isaacgym import is broken
RUN python -c "import torch; print('torch', torch.__version__, 'cuda_built', torch.version.cuda)" \
 && python -c "import isaacgym; print('isaacgym OK')"

############################
# ADD YOUR OWN REQUIREMENT #
############################
# Examples:
# RUN pip install stable-baselines3 tianshou
# COPY my_project /home/root/rl_ws/my_project
# RUN pip install -e /home/root/rl_ws/my_project

ENV NVIDIA_VISIBLE_DEVICES=all NVIDIA_DRIVER_CAPABILITIES=all

WORKDIR /home/root/rl_ws
CMD ["/bin/bash"]
