#!/bin/bash

# API key de Shodan
SHODAN_API_KEY="kDHBboGP9eXWktZd9pUAkFbJNlcVdnJF"

# Función para escanear puertos con nmap
scan_ports() {
    local target=$1
    nmap -sV -p- $target -oN nmap_scan.txt
}

# Función para analizar el output de nmap y extraer servicios y versiones
analyze_nmap() {
    local file=$1
    grep -E '^[0-9]+/' $file | while read -r line; do
        port=$(echo $line | cut -d'/' -f1)
        service=$(echo $line | cut -d'/' -f2- | awk '{print $1}')
        version=$(echo $line | cut -d'/' -f2- | awk '{print $2}' | cut -d'(' -f1)
        if [[ -n $service && -n $version ]]; then
            echo "Port: $port, Service: $service, Version: $version"
        fi
    done
}

# Función para buscar CVEs y exploits con searchsploit
search_exploits() {
    local service=$1
    local version=$2
    echo "Buscando CVEs y exploits para $service $version..."
    searchsploit $service $version
}

# Función para buscar información en Shodan
search_shodan() {
    local target=$1
    local api_key=$2
    curl -s "https://api.shodan.io/shodan/host/$target?key=$api_key" | jq .
}

# Función principal
main() {
    local target=$1

    # Escanear puertos
    echo "Escaneando puertos en $target..."
    scan_ports $target

    # Analizar el output de nmap
    echo "Analizando el output de nmap..."
    analyze_nmap nmap_scan.txt

    # Buscar CVEs y exploits para cada servicio conocido
    echo "Buscando CVEs y exploits para cada servicio conocido..."
    while read -r line; do
        port=$(echo $line | cut -d',' -f1 | cut -d' ' -f2)
        service=$(echo $line | cut -d',' -f2 | cut -d' ' -f2)
        version=$(echo $line | cut -d',' -f3 | cut -d' ' -f2)
        echo "Service: $service, Version: $version, Port: $port"
        search_exploits $service $version
        echo
    done < <(analyze_nmap nmap_scan.txt)

    # Buscar información en Shodan
    echo "Buscando información en Shodan para $target..."
    search_shodan $target $SHODAN_API_KEY
}

# Verificar que se proporcionó el argumento necesario
if [ "$#" -ne 1 ]; then
    echo "Uso: $0 <target>"
    exit 1
fi

# Ejecutar la función principal
main $1