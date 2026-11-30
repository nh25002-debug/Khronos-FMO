$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
function Check($etapa) { if ($LASTEXITCODE -ne 0) { throw "Error en $etapa (codigo $LASTEXITCODE). No borre volumenes. Revise el mensaje anterior." } }
Write-Host '1. Compilar frontend y backend antes de tocar datos.'
docker compose build backend frontend
Check 'compilacion'
Write-Host '2. Detener backend y frontend.'
docker compose stop backend frontend
Check 'detener servicios'
docker compose up -d --wait pg-ues
Check 'PostgreSQL'
Write-Host '3. Guardar respaldo de la base existente.'
$folder = Join-Path $PSScriptRoot 'respaldos'
New-Item -ItemType Directory -Force $folder | Out-Null
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$dest = Join-Path $folder "Khronos-antes-$stamp.backup"
docker compose exec -T pg-ues pg_dump -U postgres -d Khronos-FMO -Fc -f /tmp/khronos-antes.backup
Check 'pg_dump'
docker compose cp pg-ues:/tmp/khronos-antes.backup $dest
Check 'copiar respaldo'
Write-Host "Respaldo: $dest"
Write-Host '4. Aplicar migraciones SQL en orden (sin eliminar datos).'
foreach ($file in @('20261129_justificacion_extraordinaria.sql','20261129_solo_extraordinarias.sql','20261129_piloto.sql')) {
    docker compose cp (Join-Path $PSScriptRoot "database\$file") pg-ues:/tmp/khronos-migracion.sql
    Check "copiar $file"
    docker compose exec -T pg-ues psql -U postgres -d Khronos-FMO -v ON_ERROR_STOP=1 -P pager=off -f /tmp/khronos-migracion.sql
    Check "migracion $file"
}
Write-Host '5. Iniciar todos los servicios.'
docker compose up -d
Check 'inicio'
docker compose ps
Check 'estado'
Write-Host 'Abre http://localhost:4200 y http://localhost:8025 (correo local de prueba).'
