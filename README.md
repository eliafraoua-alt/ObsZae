# Observatoire Économique RPDF — MVP

Pipeline de données et tableau de bord pour l'observatoire des Zones d'Activités
Économiques de la Communauté d'Agglomération Roissy Pays de France.

## Architecture

```
Sources open data
(INSEE, France Travail, BODACC, SITADEL, DVF+)
         │
         ▼
Airflow DAGs  ──► MinIO (Data Lake Parquet)
         │
         ▼
     DuckDB (Warehouse)
         │
    ┌────┴────┐
    ▼         ▼
FastAPI    dbt + ML
(REST)   (KPIs, anomalies)
    │
    ├── Streamlit Dashboard (élus)
    ├── Alertes Slack/Email
    └── Export CSV/Excel
```

## Démarrage rapide (dev)

```bash
# Cloner et démarrer la stack complète
git clone https://github.com/rpdf/observatoire.git
cd observatoire-mvp

# Copier et renseigner les secrets
cp .env.example .env
# Éditer .env avec vos tokens INSEE et France Travail

# Lancer tous les services
docker compose up -d

# Vérifier que tout est up
docker compose ps

# Accès
# Airflow    : http://localhost:8080  (admin / admin)
# API        : http://localhost:8000/docs
# Dashboard  : http://localhost:8501
# MinIO      : http://localhost:9001  (minioadmin / minioadmin)
# Grafana    : http://localhost:3000  (admin / admin)
```

## Premier pipeline

```bash
# Déclencher manuellement le DAG d'ingestion depuis l'UI Airflow
# ou via CLI :
docker compose exec airflow-scheduler \
  airflow dags trigger observatoire_rpdf_ingestion

# Surveiller l'exécution
docker compose logs -f airflow-scheduler
```

## Déposer les données Nikonoff

Le fichier CSV des effectifs ZAE doit être déposé dans MinIO :
```bash
# Via la console MinIO : http://localhost:9001
# Bucket : rpdf-observatoire
# Chemin : uploads/zae_nikonoff.csv

# Ou via mc (MinIO Client) :
mc alias set myminio http://localhost:9000 minioadmin minioadmin
mc cp ./data/zae_nikonoff_2026.csv myminio/rpdf-observatoire/uploads/zae_nikonoff.csv
```

Format attendu du CSV :
```
zone,commune,effectif_2021,effectif_2026,evolution_pct,etab_2021,etab_2026
ZAE Mitry-Compans,Mitry-Mory,5981,6315,5.6,295,335
...
```

## API — Endpoints principaux

| Méthode | Endpoint | Description |
|---------|----------|-------------|
| GET | `/kpis` | 6 KPIs de synthèse |
| GET | `/zae` | Liste toutes les ZAE (filtrable) |
| GET | `/zae/{zone}` | Détail d'une zone |
| GET | `/signaux` | Anomalies + alertes synthétiques |
| GET | `/alertes` | Procédures collectives BODACC |
| GET | `/previsions/{zone}` | Projection emploi N+1 à N+10 |
| GET | `/export/csv` | Export CSV complet |

Documentation interactive : http://localhost:8000/docs

## Déploiement production (AWS)

### Prérequis

- Compte AWS avec droits ECS, ECR, S3, EFS, Secrets Manager
- Terraform >= 1.8
- GitHub Actions secrets configurés :
  - `AWS_ACCOUNT_ID`
  - `SLACK_WEBHOOK_URL`

### Déploiement

```bash
# 1. Créer le bucket Terraform state
aws s3 mb s3://rpdf-terraform-state --region eu-west-3

# 2. Renseigner les secrets dans AWS Secrets Manager
aws secretsmanager create-secret --name rpdf/insee-token --secret-string "VOTRE_TOKEN"
aws secretsmanager create-secret --name rpdf/ft-client-id --secret-string "VOTRE_CLIENT_ID"
aws secretsmanager create-secret --name rpdf/ft-secret --secret-string "VOTRE_SECRET"

# 3. Initialiser et appliquer Terraform
cd infra/terraform
terraform init
terraform plan -var="aws_account_id=123456789012"
terraform apply

# 4. Le CI/CD GitHub Actions prend ensuite le relais sur chaque push main
```

## Secrets et tokens nécessaires

| Secret | Source | Obtention |
|--------|--------|-----------|
| `INSEE_TOKEN` | api.insee.fr | Inscription sur https://api.insee.fr |
| `FRANCE_TRAVAIL_CLIENT_ID` | entreprise.francetravail.fr | https://francetravail.io/data/api |
| `FRANCE_TRAVAIL_SECRET` | idem | idem |

Note : BODACC et SITADEL sont accessibles sans authentification via data.gouv.fr.

## Structure du projet

```
observatoire-mvp/
├── docker-compose.yml          # Stack dev complète
├── .env.example                # Variables d'environnement
├── ingestion/
│   └── dags/
│       └── observatoire_ingestion.py   # DAG Airflow principal
├── api/
│   ├── main.py                 # FastAPI
│   ├── requirements.txt
│   └── Dockerfile
├── dashboard/
│   ├── app.py                  # Streamlit
│   └── Dockerfile
├── processing/                 # dbt models + ML (à compléter)
├── infra/
│   ├── terraform/
│   │   └── main.tf            # Infrastructure AWS
│   └── prometheus.yml
├── tests/                      # Tests unitaires
└── .github/
    └── workflows/
        └── ci-cd.yml          # GitHub Actions
```

## KPIs suivis (tableau de bord)

1. Emplois totaux en ZAE (estimé)
2. Nombre de zones analysées
3. Évolution moyenne 2021–2026 (%)
4. Zones en croissance (évol > 0)
5. Zones en alerte (évol < -20 %)
6. Poids ZAE / emploi territorial total

## Roadmap MVP → V2

- [ ] Intégration DVF+ (valeurs foncières — données foncières.data.gouv.fr)
- [ ] Cartographie Kepler.gl avec géolocalisation des ZAE
- [ ] Modèle Prophet pour prévisions long terme
- [ ] Digest email hebdomadaire automatique (AWS SES)
- [ ] Connecteur France Travail offres d'emploi géolocalisées
- [ ] Module enquête panel entreprises (formulaire Tally/Typeform)

## Contact

Agence de développement économique — CA Roissy Pays de France
observatoire@roissypaysdefrance.fr
