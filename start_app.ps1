# Script de démarrage local pour l'Observatoire Économique RPDF (Version Autonome)

# Configurer les variables d'environnement
$env:UV_SYSTEM_CERTS="true"
# Placer la base DuckDB à la racine du projet (c'est-à-dire un niveau au-dessus du dossier dashboard)
$env:DUCKDB_PATH="..\warehouse.duckdb"

Write-Host "Lancement de l'Observatoire Économique RPDF..." -ForegroundColor Cyan
Write-Host "Le Dashboard interroge la base DuckDB locale directement." -ForegroundColor Green
Write-Host "Ouverture de l'application sur http://localhost:8501..." -ForegroundColor Cyan

# Démarrer le Dashboard Streamlit
& "C:\Users\fraou\.local\bin\uv.exe" run --python 3.11 --directory dashboard --with streamlit==1.35.0 --with plotly==5.22.0 --with requests==2.32.3 --with pandas==2.2.2 --with duckdb==0.10.3 --with pyarrow==16.1.0 streamlit run app.py --server.port 8501
