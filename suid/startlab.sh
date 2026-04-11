#!/bin/bash

# =====================================================
# Script de despliegue para WHOAMI-LABS.COM
# Laboratorio: SUID
# =====================================================

NEON="\e[96m"
BOLD="\e[1m"
RESET="\e[0m"
YELLOW="\e[33m"
GREEN="\e[32m"
RED="\e[31m"

show_banner() {
  tput sc
  tput cup 0 0
  echo -e "${NEON}${BOLD}"
  if command -v figlet &> /dev/null; then
    figlet -f small "WHOAMI-LABS.COM"
  else
    echo -e "WHOAMI-LABS.COM"
  fi
  echo -e "${RESET}"
  tput rc
}

print_separator() {
  printf "%0.s─" {1..80}
  printf "\n"
}

usage() {
  echo -e "${NEON}Uso: ${RESET}$0 suid.tar"
  echo -e "Ejemplo: sudo bash $0 suid.tar"
  exit 1
}

if [[ "$1" == "-h" || "$1" == "--help" || $# -ne 1 ]]; then
  usage
fi

if [[ $EUID -ne 0 ]]; then
  echo -e "${RED}Este script debe ejecutarse como root (o con sudo).${RESET}"
  exit 1
fi

clear
show_banner
for i in {1..10}; do echo ""; done

print_separator
echo -e "${NEON}${BOLD}Bienvenido a WHOAMI-LABS.COM. Laboratorio: SUID.${RESET}"
print_separator

if ! command -v docker &> /dev/null; then
  echo -e "${NEON}Docker no está instalado. Intentando instalar...${RESET}"
  apt update && apt install docker.io -y
  systemctl restart docker && systemctl enable docker
  if [ $? -eq 0 ]; then
    echo -e "${GREEN}Docker instalado correctamente.${RESET}"
  else
    echo -e "${RED}Error instalando Docker. Instala Docker manualmente e inténtalo de nuevo.${RESET}"
    exit 1
  fi
fi

TAR_FILE="$1"
CONTAINER_NAME="suid_lab"

limpiar_maquinas() {
  docker stop $CONTAINER_NAME > /dev/null 2>&1
  docker rm $CONTAINER_NAME > /dev/null 2>&1
}

trap ctrl_c INT
ctrl_c() {
  echo -e "\n${NEON}Cerrando laboratorio y finalizando...${RESET}"
  limpiar_maquinas
  echo -e "${GREEN}¡Laboratorio cerrado!${RESET}"
  exit 0
}

limpiar_maquinas
echo -e "${GREEN}Cargando la máquina vulnerable...${RESET}"
docker load -i "$TAR_FILE" > /dev/null 2>&1
tput cuu1
tput el

IMAGE_ID=$(docker images -q | head -1)
docker run -dit \
  --name $CONTAINER_NAME \
  -p 2224:22 \
  -p 8083:8080 \
  $IMAGE_ID > /dev/null

echo ""
echo ""

print_separator
echo -e "${GREEN}${BOLD}Tu laboratorio SUID está desplegado correctamente.${RESET}"
IP_ADDRESS=$(docker inspect -f '{{range.NetworkSettings.Networks}}{{.IPAddress}}{{end}}' $CONTAINER_NAME)
echo -e "${YELLOW}IP interna de la máquina desplegada: ${BOLD}$IP_ADDRESS${RESET}"
print_separator

ACTUAL_FLAG=$(docker exec $CONTAINER_NAME cat /root/flag.txt 2>/dev/null)
echo -en "${NEON}Ingresa la flag: ${RESET}"
while true; do
  read input_flag
  if [[ "$input_flag" == "$ACTUAL_FLAG" ]]; then
    echo -e "${GREEN}¡Felicitaciones hacker! Has conseguido la flag.${RESET}"
    break
  else
    echo -en "${RED}Flag incorrecta, intenta de nuevo:\n${NEON}Ingresa la flag: ${RESET}"
  fi
done

echo -en "${NEON}¿Quieres eliminar la máquina? (s/n): ${RESET}"
read opt
if [[ "$opt" =~ ^[sS]$ ]]; then
  limpiar_maquinas
  echo -e "${GREEN}Laboratorio eliminado.${RESET}"
  exit 0
else
  echo -e "${YELLOW}El contenedor sigue ejecutándose.${RESET}"
fi

while true; do sleep 1; done
