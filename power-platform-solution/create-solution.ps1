param(
    [Parameter(Mandatory = $true)]
    [string]$PublisherName,

    [Parameter(Mandatory = $true)]
    [string]$PublisherPrefix,

    [Parameter(Mandatory = $false)]
    [string]$SolutionName = "pp-connection-health",

    [Parameter(Mandatory = $false)]
    [string]$OutputDirectory = "./out"
)

$ErrorActionPreference = "Stop"

if (-not (Get-Command pac -ErrorAction SilentlyContinue)) {
    throw "Power Platform CLI (pac) wurde nicht gefunden. Bitte installieren und erneut ausführen."
}

$solutionPath = Join-Path $OutputDirectory $SolutionName

if (-not (Test-Path $OutputDirectory)) {
    New-Item -ItemType Directory -Path $OutputDirectory | Out-Null
}

Write-Host "Erstelle Solution-Struktur: $solutionPath"
pac solution init --publisher-name "$PublisherName" --publisher-prefix "$PublisherPrefix" --outputDirectory "$solutionPath"

Write-Host "Hinweis: Füge den Cloud Flow und die Dataverse-Tabelle in Power Platform hinzu und exportiere anschließend als Managed/Unmanaged Solution."
