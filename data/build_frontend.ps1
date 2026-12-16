# 生成前端 zip_data.json 与 33 个 noindex 子辐射页
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path   # data/
$siteRoot = Split-Path -Parent $root                     # usaaddr/
$builtAt = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
$baseUrl = 'https://usaaddr.vercel.app'

$master = Import-Csv (Join-Path $root 'boston_zip_master.csv')
$nbMapPath = Join-Path $root 'zip_neighborhood_map.json'
$nbMap = Get-Content -Path $nbMapPath -Raw | ConvertFrom-Json

# 1. zip_data.json
$zipData = foreach ($d in $master) {
  $nbs = @()
  if ($nbMap.PSObject.Properties.Name -contains $d.zip) {
    $nbs = @($nbMap.$($d.zip).PSObject.Properties.Name | Where-Object { $_ -and $_ -ne '(unknown)' })
  }
  [pscustomobject][ordered]@{
    zip = $d.zip
    type = $d.usps_type
    population = if ($d.census_population -ne '') { [int]$d.census_population } else { $null }
    housing = if ($d.housing_units -ne '') { [int]$d.housing_units } else { $null }
    alias = $d.alias_names
    land = if ($d.area_land_sqm -ne '') { [int64]$d.area_land_sqm } else { $null }
    water = if ($d.area_water_sqm -ne '') { [int64]$d.area_water_sqm } else { $null }
    lat = $d.centroid_lat
    lon = $d.centroid_lon
    neighborhoods = $nbs
  }
}
$zipData | ConvertTo-Json -Depth 5 | Set-Content (Join-Path $root 'zip_data.json') -Encoding UTF8
Write-Output "zip_data.json rows: $($zipData.Count)"

# 2. 子辐射页（仅活跃 ZIP 有边界/详情）
$zipDir = Join-Path $siteRoot 'zip'
if (-not (Test-Path $zipDir)) { New-Item -ItemType Directory -Path $zipDir | Out-Null }
$active = $zipData | Where-Object { $_.neighborhoods.Count -gt 0 -or $_.population }

function HtmlPage($d) {
  $zip = $d.zip
  $nbRows = ($d.neighborhoods | ForEach-Object {
    '<li><span>' + $_ + '</span></li>'
  }) -join ''
  $pop = if ($d.population) { $d.population } else { '0' }
  $land = if ($d.land) { [math]::Round($d.land / 1e6, 2) } else { '0' }
  $water = if ($d.water) { [math]::Round($d.water / 1e6, 2) } else { '0' }
  $alias = if ($d.alias) { $d.alias } else { '—' }

  return @"
<!DOCTYPE html>
<html lang="en">
<head>
  <link rel="icon" type="image/svg+xml" href="../favicon.svg">
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>ZIP Code $zip, Boston MA — Map, Population &amp; Neighborhoods</title>
  <meta name="description" content="ZIP code $zip ($($d.type)) in Boston, MA covers $($d.neighborhoods -join ', '). Interactive map, population, housing and area data from official City of Boston, USPS and Census sources.">
  <meta name="robots" content="noindex, follow">
  <link rel="canonical" href="$baseUrl/zip/$zip">
  <link rel="stylesheet" href="../assets/css/style.css?v=3">
  <link rel="stylesheet" href="https://fastly.jsdelivr.net/npm/leaflet@1.9.4/dist/leaflet.css">
</head>
<body>
  <header class="site-header">
    <div class="wrap header-inner">
      <a class="brand" href="/"><span class="mark">📍</span><span>UsaAddr</span></a>
      <nav class="nav"><a href="/#lookup">Lookup</a><a href="/#map-section">Map</a><a href="/boston/guide">ZIP Guide</a></nav>
    </div>
  </header>
  <main>
    <section class="hero">
      <div class="wrap">
        <span class="eyebrow">ZIP detail · noindex</span>
        <h1>ZIP Code $zip — Boston, MA</h1>
        <div class="lookup-card">
          <div class="result-main">
            <div class="zip-big">$zip</div>
            <div><span class="rlabel">Type</span><div class="rval">$($d.type)</div></div>
            <div><span class="rlabel">Alias / area</span><div class="rval">$alias</div></div>
          </div>
          <div class="result-meta">
            <div class="m"><span class="k">Population</span><span class="v">$pop</span></div>
            <div class="m"><span class="k">Housing units</span><span class="v">$($d.housing)</span></div>
            <div class="m"><span class="k">Land (km²)</span><span class="v">$land</span></div>
            <div class="m"><span class="k">Water (km²)</span><span class="v">$water</span></div>
          </div>
          <h3 style="margin-top:1.2rem">Neighborhoods covered</h3>
          <ul>$nbRows</ul>
          <div id="mini-map" style="height:340px;border-radius:12px;border:1px solid var(--line);margin-top:1rem"></div>
          <p class="small muted" style="margin-top:1rem">Built $builtAt from City of Boston SAM, USPS and Census records. <a href="/sources">How to trace this data</a>.</p>
          <p><a href="/#neighborhoods">← All Boston ZIP codes</a></p>
        </div>
      </div>
    </section>
  </main>
  <footer class="site-footer">
    <div class="wrap">
      <div class="footer-grid">
        <div>
          <a class="brand" href="/"><span class="mark">📍</span><span>UsaAddr</span></a>
          <p class="small" style="margin-top:.7rem">Address and ZIP lookup tools built on traceable official data.</p>
        </div>
        <div>
          <h4>Tools</h4>
          <a href="/#lookup">ZIP lookup</a>
          <a href="/#map-section">Boundary map</a>
          <a href="/#neighborhoods">Neighborhoods</a>
        </div>
        <div>
          <h4>Reference</h4>
          <a href="/boston/guide">ZIP guide</a>
          <a href="/sources">Data sources</a>
          <a href="/privacy">Privacy policy</a>
        </div>
      </div>
      <div class="footer-bottom">© 2026 UsaAddr. Data © USPS, City of Boston, U.S. Census Bureau. Not affiliated with the USPS. No ads, no accounts, no tracking.</div>
    </div>
  </footer>
  <script src="https://fastly.jsdelivr.net/npm/leaflet@1.9.4/dist/leaflet.js"></script>
  <script>
    var m = L.map('mini-map').setView([42.32, -71.06], 13);
    L.tileLayer('https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png', {attribution: '&copy; OpenStreetMap &copy; CARTO'}).addTo(m);
    fetch('../data/boston_zip_boundaries.geojson').then(function (r) { return r.json(); }).then(function (g) {
      var layer = L.geoJSON(g, {
        filter: function (f) { return f.properties.ZCTA5 === '$zip'; },
        style: { color: '#0d9488', weight: 2, fillColor: '#1e5aa8', fillOpacity: 0.6 }
      }).addTo(m);
      if (layer.getLayers().length) m.fitBounds(layer.getBounds());
    });
  </script>
</body>
</html>
"@
}

$count = 0
foreach ($d in $active) {
  $path = Join-Path $zipDir ($d.zip + '.html')
  Set-Content -Path $path -Value (HtmlPage $d) -Encoding UTF8
  $count++
}
Write-Output "sub-radiation pages generated: $count"
