Projet Gitea - Déploiement Docker sur VPS

Étudiant :TEMATIO FOUEKEU Ernest Aubin  
Matricule : 23V2126  
Université : Université de Yaoundé I  
URL : https://23v2126.systeme-res30.app

 Description

Gitea est une plateforme Git auto-hébergée légère, alternative à GitHub/GitLab. Elle permet de gérer des dépôts Git privés, la collaboration en équipe, et l'intégration continue.

Cas d'usage en entreprise :
- Hébergement de code source privé sans dépendre de services tiers
- Gestion de projets internes avec contrôle total des données
- Collaboration sécurisée entre développeurs
- Alternative économique à GitHub Enterprise (gratuit vs $21/utilisateur/mois)

---

Architecture

Internet (HTTPS:443)
    ↓
NGINX (Reverse Proxy + SSL)
    ↓
Gitea (Port 5090) ←→ PostgreSQL (Port 5432)
    ↓
Volumes persistants (gitea_app, postgres_data)


Services déployés :
- Gitea : Application Git (port 5090 HTTP, 5090 SSH)
- PostgreSQL 15 : Base de données
- NGINX : Reverse proxy avec certificat Let's Encrypt

 Structure du projet

~/gitea/
├── docker-compose.yml       # Orchestration des conteneurs
├── .env                     # Variables d'environnement (secrets)
├── gitea_app/              # Données Gitea (dépôts Git, config)
├── postgres_data/          # Données PostgreSQL
└── nginx/
    └── 23v2126.conf        # Configuration NGINX
    
 Démarrage rapide

1. Cloner et configurer
bash
cd ~/gitea
Vérifier la présence des fichiers
ls -la docker-compose.yml .env


 2. Lancer les conteneurs
bash
docker compose -p gitea_ernest up -d

 3. Vérifier le déploiement
bash
 Statut des conteneurs
docker compose -p gitea_ernest ps

 Logs en temps réel
docker compose -p gitea_ernest logs -f

 Ports ouverts
ss -tulpen | grep -E '5090|5091'


 4. Accéder à Gitea

- Interface web :** https://23v2126.systeme-res30.app
- Clone SSH :** `git clone ssh://git@23v2126.systeme-res30.app:5090/user/repo.git`


 Explication des services (docker-compose.yml)

 Service PostgreSQL

postgres:
  image: postgres:15-alpine          # Base de données légère
  volumes:
    - ./postgres_data:/var/lib/postgresql/data  # Persistance des données
  environment:
    - POSTGRES_USER=gitea            # Utilisateur de la base
    - POSTGRES_PASSWORD=***          # Mot de passe (depuis .env)
    - POSTGRES_DB=gitea              # Nom de la base
  networks:
    - gitea_network                  # Réseau isolé
  healthcheck:                       # Vérifie que PostgreSQL est prêt


Rôle : Stocke les utilisateurs, dépôts, issues, pull requests, etc.


 Service Gitea
yaml
gitea:
  image: gitea/gitea:1.21            # Application Gitea
  ports:
    - "5090:3000"                    # HTTP interne
    - "5091:22"                      # SSH pour git push/pull
  volumes:
    - ./gitea_app:/data              # Dépôts Git + configuration
  environment:
    - GITEA__database__HOST=postgres:5432     # Connexion à PostgreSQL
    - GITEA__server__ROOT_URL=https://23v2126.systeme-res30.app/
  depends_on:
    - postgres                        Démarre après PostgreSQL


Rôle : Interface web et serveur Git pour gérer les dépôts.



Variables d'environnement (.env)
env
Base de données
POSTGRES_USER=gitea
POSTGRES_PASSWORD=***                Mot de passe fort (non versionné)
POSTGRES_DB=gitea

Configuration Gitea
GITEA_DB_HOST=postgres:5432
GITEA_DB_USER=gitea
GITEA_DB_PASSWD=***                  # Identique à POSTGRES_PASSWORD

Domaine
DOMAIN=23v2126.systeme-res30.app


Sécurité : Le fichier `.env` contient des secrets et ne doit **jamais** être commité dans Git.



 Configuration NGINX + HTTPS

Fichier : `/etc/nginx/sites-available/23v2126.conf` sur le VPS
nginx
server {
    listen 443 ssl http2;
    server_name 23v2126.systeme-res30.app;

    # Certificats SSL Let's Encrypt
    ssl_certificate /etc/letsencrypt/live/23v2126.systeme-res30.app/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/23v2126.systeme-res30.app/privkey.pem;

    # Redirection vers le conteneur Gitea
    location / {
        proxy_pass http://localhost:5091;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}

server {
    listen 80;
    server_name 23v2126.systeme-res30.app;
    return 301 https://$server_name$request_uri;  # Redirection HTTP → HTTPS
}


Activation :

sudo ln -s /etc/nginx/sites-available/23v2126.conf /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl reload nginx
```

---

Génération du certificat SSL
 Commande Certbot utilisée :

sudo certbot certonly --nginx \
  -d 23v2126.systeme-res30.app \
  --non-interactive \
  --agree-tos \
  --email aubin.tematio@facsciences-uy1.cm


Résultat :
- Certificat : `/etc/letsencrypt/live/23v2126.systeme-res30.app/fullchain.pem`
- Clé privée : `/etc/letsencrypt/live/23v2126.systeme-res30.app/privkey.pem`
- Validité :90 jours (renouvellement automatique avec `certbot renew`)



 Persistance des données (Bind Volumes)

Volume Gitea (`./gitea_app`)
Contient :
- `/data/git/repositories/` : Tous les dépôts Git
- `/data/gitea/conf/app.ini` : Configuration de Gitea
- `/data/gitea/log/` : Logs de l'application

Volume PostgreSQL (`./postgres_data`)
Contient :
- Toutes les tables de la base de données
- Index et fichiers de transaction



Commandes utiles

Démarrer les services
docker compose -p gitea_ernest up -d

 Arrêter les services
docker compose -p gitea_ernest down

 Voir les logs
docker compose -p gitea_ernest logs -f gitea

 Redémarrer un service
docker compose -p gitea_ernest restart gitea

 Mettre à jour Gitea
docker compose -p gitea_ernest pull
docker compose -p gitea_ernest up -d

# Vérifier l'utilisation des ressources
docker stats gitea_app gitea_postgres



 Sécurité

Mesures implémentées :
- HTTPS avec certificat Let's Encrypt
- Mots de passe stockés dans `.env` (non versionné)
- Réseau Docker isolé (`gitea_network`)
- Reverse proxy NGINX (pas d'exposition directe de Gitea)



Projet académique - Université de Yaoundé I © 2026
