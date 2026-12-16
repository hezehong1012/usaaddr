# 合并三源数据为最终 master：zip-codes(类型/别名) + SAM(地址计数) + Census(人口/面积/中心)
$ErrorActionPreference = 'Stop'
$outDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$builtAt = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')

$zc = Import-Csv (Join-Path $outDir 'zipcodes_type_population.csv')
$sam = Import-Csv (Join-Path $outDir 'zip_verification.csv')
$geoPath = Join-Path $outDir 'boston_zip_boundaries.geojson'
$geo = (Get-Content -Path $geoPath -Raw | ConvertFrom-Json).features

$samMap = @{}; foreach ($r in $sam) { $samMap[$r.zip] = $r }
$geoMap = @{}; foreach ($f in $geo) { $geoMap[$f.properties.ZCTA5] = $f.properties }

$master = @()
foreach ($r in $zc) {
  $zip = $r.zip
  $s = $samMap[$zip]
  $c = $geoMap[$zip]
  $master += [pscustomobject][ordered]@{
    zip = $zip
    usps_type = $r.type
    alias_names = $r.alias_names
    sam_address_count = if ($s) { $s.sam_address_count } else { '' }
    zc_population = $r.population
    census_population = if ($c) { $c.POP100 } else { '' }
    housing_units = if ($c) { $c.HU100 } else { '' }
    area_land_sqm = if ($c) { $c.AREALAND } else { '' }
    area_water_sqm = if ($c) { $c.AREAWATER } else { '' }
    centroid_lat = if ($c) { $c.INTPTLAT } else { '' }
    centroid_lon = if ($c) { $c.INTPTLON } else { '' }
    zc_source_url = $r.source_url
    zc_source_row = $r.source_row
    sam_source_url = if ($s) { $s.api_url } else { '' }
    built_at = $builtAt
  }
}

# 补充：SAM 活跃但 zip-codes Boston 页未收录的 ZIP（如 02467 Chestnut Hill，被归到 Brookline/Newton）
$existing = @($master | ForEach-Object { $_.zip })
foreach ($srow in ($sam | Where-Object { [int]$_.sam_address_count -gt 0 })) {
  if ($srow.zip -in $existing) { continue }
  $c = $geoMap[$srow.zip]
  $master += [pscustomobject][ordered]@{
    zip = $srow.zip
    usps_type = 'Standard'   # 有实际街道地址且 Census 存在 ZCTA，按 Standard 处理
    alias_names = 'Chestnut Hill'
    sam_address_count = $srow.sam_address_count
    zc_population = ''
    census_population = if ($c) { $c.POP100 } else { '' }
    housing_units = if ($c) { $c.HU100 } else { '' }
    area_land_sqm = if ($c) { $c.AREALAND } else { '' }
    area_water_sqm = if ($c) { $c.AREAWATER } else { '' }
    centroid_lat = if ($c) { $c.INTPTLAT } else { '' }
    centroid_lon = if ($c) { $c.INTPTLON } else { '' }
    zc_source_url = ''
    zc_source_row = ''
    sam_source_url = $srow.api_url
    built_at = $builtAt
  }
}

$out = Join-Path $outDir 'boston_zip_master.csv'
$master | Export-Csv $out -NoTypeInformation -Encoding UTF8
Write-Output "master rows: $($master.Count)"
$master | Group-Object usps_type | Select-Object Name, Count | Format-Table -AutoSize
Write-Output "CSV: $out"
