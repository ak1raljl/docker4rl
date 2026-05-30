# rl_docker

## 依赖

- NVIDIA 驱动 ≥ 520（RTX 40 系；RTX 30 系 ≥ 470 即可）
- Docker + [nvidia-container-toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/install-guide.html)
- 从 [NVIDIA 官网](https://developer.nvidia.com/isaac-gym) 下载 Isaac Gym Preview 4，解压

## 目录结构

```
rl_docker/
├── Dockerfile
├── run.sh
├── requirement.txt
├── isaacgym/                # Isaac Gym 源码
└── work/                    # 训练代码 / 数据 / 日志（持久化挂载点）
```

## 用法

```bash
# 1. 准备配置
requirement.txt

# 2. 构建镜像
docker build --network host -t "rl_docker" -f Dockerfile .

# 3. 启动容器
bash run.sh -g all -d true           # 带 GUI
bash run.sh -g all -d false          # headless
bash run.sh -g 0   -d true           # 单卡

# 4. 在另一个终端进入同一容器
docker exec -it rl_docker_container /bin/bash
```

`Ctrl+P` 然后 `Ctrl+Q` 脱离终端但容器保留；`exit` 停止容器。

## work/ 目录

`run.sh` 会把宿主机的 `rl_docker/work/` 挂到容器的 `/home/root/rl_ws/work`，**双向实时同步、容器销毁不丢**。把训练代码、数据集、checkpoint、TensorBoard 日志都放这里。

## 常见问题

### GPU 架构不匹配（NVRTC `invalid -gpu-architecture`）
RTX 40 系把基础镜像换成 `pytorch:22.12-py3`；RTX 50 系/H100 用 `pytorch:24.10-py3` 起步。

## 验证
进容器后：
```bash
python -c "import torch, isaacgym; print(torch.cuda.is_available())"
cd /home/root/rl_ws/isaacgym
python python/examples/1080_balls_of_solitude.py
```
