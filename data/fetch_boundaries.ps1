# 从 Census TIGERweb 获取 Boston ZCTA 边界 GeoJSON（含人口/面积/中心点，官方可回溯）
$ErrorActionPreference = 'Stop'
$outDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$retrievedAt = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
$layer = 'https://tigerweb.geo.census.gov/arcgis/rest/services/TIGERweb/PUMA_TAD_TAZ_UGA_ZCTA/MapServer/1/query'

# 活跃 ZIP（SAM 验证有地址点）
$active = Import-Csv (Join-Path $outDir 'zip_verification.csv') |
  Where-Object { [int]$_.sam_address_count -gt 0 } |
  ForEach-Object { $_.zip } | Sort-Object
$inList = ($active | ForEach-Object { "'$_'" }) -join ','

$url = "${layer}?where=ZCTA5%20IN%20(${inList})&outFields=ZCTA5,GEOID,POP100,HU100,AREALAND,AREAWATER,INTPTLAT,INTPTLON,CENTLAT,CENTLON&returnGeometry=true&f=geojson"
Write-Output "requesting $($active.Count) ZIPs ..."
$geo = Invoke-RestMethod -Uri $url -TimeoutSec 120
$outPath = Join-Path $outDir 'boston_zip_boundaries.geojson'
$geo | ConvertTo-Json -Depth 20 | Set-Content $outPath -Encoding UTF8

$returned = $geo.features | ForEach-Object { $_.properties.ZCTA5 } | Sort-Object
$missing = $active | Where-Object { $_ -notin $returned }
[pscustomobject][ordered]@{
  requested = $active.Count
  features_returned = $geo.features.Count
  missing_zips = ($missing -join ',')
  source_url = $url
  output = 'data/boston_zip_boundaries.geojson'
  retrieved_at = $retrievedAt
} | Export-Csv (Join-Path $outDir 'boundaries_request_manifest.csv') -NoTypeInformation -Encoding UTF8

Write-Output "features returned: $($geo.features.Count)"
Write-Output "missing (no ZCTA, likely PO Box/Unique/small): $($missing -join ', ')"
