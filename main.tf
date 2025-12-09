terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

# ==================================================
# TODO 1 : Créer un réseau Docker
# Nom requis : ia-network
# Driver requis : bridge
# ==================================================

resource "docker_network" "ia_network" {
  name   = "ia-network"
  driver = "bridge"
}

# ==================================================
# TODO 2 : Créer les 2 volumes persistants
# ==================================================

resource "docker_volume" "ollama_storage" {
  name = "ollama_storage"
}

resource "docker_volume" "webui_storage" {
  name = "webui_storage"
}

# ==================================================
# TODO 3 : Conteneur Ollama (Le Moteur)
# ==================================================

resource "docker_container" "ollama" {
  name  = "mon-moteur-ia"
  image = "ollama/ollama:latest"
  
  # Configuration du réseau
  networks_advanced {
    name = docker_network.ia_network.name
  }

  # Configuration des ports
  ports {
    internal = 11434
    external = 11434
  }

  # Configuration des volumes (Volume Persistant)
  volumes {
    volume_name    = docker_volume.ollama_storage.name
    container_path = "/root/.ollama"
  }  

  # Politique de redémarrage
  restart = "always"
}

# ==================================================
# TODO 4 : Conteneur Open WebUI (L'Interface)
# ==================================================

resource "docker_container" "webui" {
  name  = "mon-interface-web"
  image = "ghcr.io/open-webui/open-webui:main"
  
  # Dépendance sur Ollama (Terraform le gère via l'ordre de création)
  depends_on = [docker_container.ollama]

  # Configuration du réseau
  networks_advanced {
    name = docker_network.ia_network.name
    # Le nom d'hôte est nécessaire pour l'URL OLLAMA_BASE_URL
    aliases = ["webui"] 
  }

  # Configuration des ports
  ports {
    internal = 8080
    external = 3000
  }

  # Variables d'environnement
  env = [
    "OLLAMA_BASE_URL=http://${docker_container.ollama.name}:11434"
  ]

  # Configuration des volumes
  volumes {
    volume_name    = docker_volume.webui_storage.name
    container_path = "/app/backend/data"
  }

  # Politique de redémarrage
  restart = "always"
}
