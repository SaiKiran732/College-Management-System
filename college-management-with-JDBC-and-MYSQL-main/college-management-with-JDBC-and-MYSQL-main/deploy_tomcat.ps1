param(
    [string]$TomcatPath,
    [string]$AppName = "college-management",
    [string]$ProjectPath = $(Split-Path -Parent $MyInvocation.MyCommand.Definition)
)

if (-not $TomcatPath) {
    Write-Host "Usage: .\deploy_tomcat.ps1 -TomcatPath 'C:\path\to\apache-tomcat' [-AppName name]" -ForegroundColor Yellow
    exit 1
}

$WebappSrc = Join-Path $ProjectPath 'pp\src\main\webapp'
$ClassesSrc = Join-Path $ProjectPath 'pp\build\classes'
$LibSrc = Join-Path $WebappSrc 'WEB-INF\lib'

if (-not (Test-Path $WebappSrc)) {
    Write-Error "Webapp source not found at $WebappSrc"
    exit 1
}

$TempDir = Join-Path $env:TEMP "$AppName-deploy"
if (Test-Path $TempDir) { Remove-Item -Recurse -Force $TempDir }
New-Item -ItemType Directory -Path $TempDir | Out-Null

Write-Host "Copying webapp files to temp..."
Copy-Item -Recurse -Force -Path (Join-Path $WebappSrc '*') -Destination $TempDir

# Ensure WEB-INF/classes exists and copy compiled classes
$TargetClasses = Join-Path $TempDir 'WEB-INF\classes'
if (-not (Test-Path $TargetClasses)) { New-Item -ItemType Directory -Path $TargetClasses -Force | Out-Null }
if (Test-Path $ClassesSrc) {
    Write-Host "Copying compiled classes..."
    Copy-Item -Recurse -Force -Path (Join-Path $ClassesSrc '*') -Destination $TargetClasses
} else {
    Write-Warning "Compiled classes directory not found at $ClassesSrc. You may need to compile sources first." -ForegroundColor Yellow
}

# Ensure WEB-INF/lib exists and copy libs from source (if present)
$TargetLib = Join-Path $TempDir 'WEB-INF\lib'
if (-not (Test-Path $TargetLib)) { New-Item -ItemType Directory -Path $TargetLib -Force | Out-Null }
if (Test-Path $LibSrc) {
    Copy-Item -Recurse -Force -Path (Join-Path $LibSrc '*') -Destination $TargetLib
}

$WarPath = Join-Path $env:TEMP "$AppName.war"
if (Test-Path $WarPath) { Remove-Item -Force $WarPath }

Write-Host "Creating WAR at $WarPath..."
Compress-Archive -Path (Join-Path $TempDir '*') -DestinationPath $WarPath -Force

# Deploy WAR to Tomcat
$DestWar = Join-Path $TomcatPath "webapps\$AppName.war"
if (Test-Path $DestWar) { Remove-Item -Force $DestWar }
Copy-Item -Force $WarPath -Destination $DestWar

Write-Host "WAR deployed to $DestWar"

Write-Host "If Tomcat is not running, start it with:`n`$TomcatPath\bin\startup.bat`nTo stop use:`n`$TomcatPath\bin\shutdown.bat" -ForegroundColor Green
Write-Host "Database setup: run the SQL in 'mysql code.txt' using the MySQL client or Workbench. Default DB user/password in code: 'root' / 'Root'" -ForegroundColor Yellow

Write-Host "Done. Tomcat will expand the WAR and make the app available at http://localhost:8080/$AppName (after Tomcat starts)." -ForegroundColor Green
