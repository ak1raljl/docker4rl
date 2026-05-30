#!/bin/bash
set -e
set -u

HOMENAME=$(basename "$HOME")

display_flag=""
gpus=""

usage() {
  echo "Usage: bash $0 -g <gpus> -d <true/false>" 1>&2
  exit 1
}

while getopts "g:d:" opt; do
  case $opt in
    g) gpus=$OPTARG ;;
    d) display_flag=$OPTARG ;;
    ?) usage ;;
  esac
done
shift $(( OPTIND - 1 ))

errors=""
if [ -z "$gpus" ]; then
  errors+="GPUs parameter is required.\n"
elif ! [[ "$gpus" =~ ^[0-9]+$ ]] && [ "$gpus" != "all" ]; then
  errors+="Invalid GPUs parameter. Must be a numeric value or 'all'.\n"
fi
if [ -z "${display_flag}" ]; then
  errors+="Display parameter is required.\n"
fi
if [ -n "$errors" ]; then
  echo -e "$errors" >&2
  usage
fi

echo -e "Use Docker Image:        rl_docker"
echo -e "Start Docker Container:  rl_docker_container"
echo -e "Use GPU:                 $gpus"
echo -e "Use Display:             $display_flag\n"

mkdir -p "rl_docker/work"

COMMON_ARGS=(
  -it --rm
  --network=host
  --gpus="${gpus}"
  --name="rl_docker_container"
  -v "rl_docker/work:/home/root/rl_ws/work"
)

if [ "$display_flag" = "true" ]; then
  echo "Setting display to $DISPLAY"
  xhost +local:root >/dev/null
  docker run "${COMMON_ARGS[@]}" \
    -e DISPLAY="$DISPLAY" \
    -v /tmp/.X11-unix:/tmp/.X11-unix \
    -v "/home/${HOMENAME}/.Xauthority:/root/.Xauthority" \
    "rl_docker"
else
  echo "Running Docker without display"
  docker run "${COMMON_ARGS[@]}" \
    "rl_docker"
fi
