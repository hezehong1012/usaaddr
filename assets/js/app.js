/* ===== UsaAddr 中心页交互 ===== */
(function () {
  'use strict';

  var SAM_GEOCODE = 'https://api.sam.boston.gov/geocode';
  var GEOJSON_URL = 'data/boston_zip_boundaries.geojson';
  var ZIPDATA_URL = 'data/zip_data.json';

  var state = { data: [], byZip: {}, featureByZip: {}, selectedLayer: null };

  /* ---------- utils ---------- */
  function esc(s) {
    return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) {
      return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c];
    });
  }
  function fmt(n) {
    n = Number(n);
    return isFinite(n) ? n.toLocaleString('en-US') : '—';
  }
  function tagClass(t) {
    if (/p\.?o\.?/i.test(t)) return 'po';
    if (/unique/i.test(t)) return 'unique';
    return 'standard';
  }

  /* ---------- Lookup ---------- */
  var form = document.getElementById('lookup-form');
  var input = document.getElementById('address-input');
  var btn = document.getElementById('lookup-btn');
  var box = document.getElementById('result-box');
  var main = document.getElementById('result-main');

  function setLoading(on) {
    btn.disabled = on;
    btn.innerHTML = on ? '<span class="spinner"></span><span>Searching…</span>' : '<span>Find ZIP</span>';
  }

  function renderError(msg) {
    main.hidden = true;
    box.classList.add('show');
    box.querySelector('#r-meta').innerHTML = '';
    box.querySelector('#match-list').innerHTML =
      '<div class="alert err"><span>' + esc(msg) + '</span></div>';
  }

  function renderResult(matches, query) {
    if (!matches.length) {
      main.hidden = true;
      box.querySelector('#r-meta').innerHTML = '';
      box.querySelector('#match-list').innerHTML =
        '<div class="alert warn"><span>No official match for “' + esc(query) +
        '”. Check the street spelling, or verify on <a href="https://tools.usps.com/zip-code-lookup.htm" target="_blank" rel="noopener">USPS ZIP Lookup</a>.</span></div>';
      box.classList.add('show');
      return;
    }
    var best = matches.slice().sort(function (a, b) {
      return Number(b.match_score) - Number(a.match_score);
    })[0];

    document.getElementById('r-zip').textContent = best.zip_code;
    document.getElementById('r-address').textContent = best.matching_address_full;
    document.getElementById('r-neighborhood').textContent = best.planning_neighborhood || '—';
    main.hidden = false;

    var d = state.byZip[best.zip_code] || {};
    var meta = [
      ['Match score', best.match_score + '/100'],
      ['ZIP type', d.type || '—'],
      ['Population', d.population != null ? fmt(d.population) : '—'],
      ['SAM ID', best.sam_id || '—']
    ];
    document.getElementById('r-meta').innerHTML = meta.map(function (m) {
      return '<div class="m"><span class="k">' + esc(m[0]) + '</span><span class="v">' + esc(m[1]) + '</span></div>';
    }).join('');

    var others = matches.filter(function (m) { return m !== best; });
    var listHtml = '';
    if (others.length) {
      listHtml = '<details><summary>Other official units &amp; nearby matches (' + others.length + ')</summary><ul>' +
        others.map(function (m) {
          return '<li>' + esc(m.matching_address_full) + ' — <strong>' + esc(m.zip_code) + '</strong></li>';
        }).join('') + '</ul></details>';
    }
    document.getElementById('match-list').innerHTML = listHtml;
    box.classList.add('show');
    focusZip(best.zip_code);
  }

  function doLookup(query) {
    query = (query || '').trim();
    if (!query) return;
    setLoading(true);
    var url = SAM_GEOCODE + '?address=' + encodeURIComponent(query);
    fetch(url).then(function (r) {
      if (!r.ok) throw new Error('HTTP ' + r.status);
      return r.json();
    }).then(function (data) {
      renderResult(Array.isArray(data) ? data : [], query);
    }).catch(function () {
      renderError('The lookup service is temporarily unavailable. Please try again, or use the USPS tool.');
    }).finally(function () {
      setLoading(false);
    });
  }

  form.addEventListener('submit', function (e) {
    e.preventDefault();
    doLookup(input.value);
  });
  Array.prototype.forEach.call(document.querySelectorAll('.chip'), function (c) {
    c.addEventListener('click', function () {
      input.value = c.getAttribute('data-q');
      doLookup(input.value);
    });
  });

  /* ---------- Map ---------- */
  var map, geoLayer;
  function baseStyle() {
    return { color: '#ffffff', weight: 1.2, fillColor: '#1e5aa8', fillOpacity: 0.55 };
  }
  function highlightStyle() {
    return { color: '#0d9488', weight: 2.5, fillColor: '#0d9488', fillOpacity: 0.75 };
  }

  function popupHtml(f) {
    var p = f.properties;
    var d = state.byZip[p.ZCTA5] || {};
    return '<div class="pop-zip">' + esc(p.ZCTA5) + '</div>' +
      '<table>' +
      '<tr><td>Type</td><td>' + esc(d.type || '—') + '</td></tr>' +
      '<tr><td>Population</td><td>' + fmt(p.POP100) + '</td></tr>' +
      '<tr><td>Housing</td><td>' + fmt(p.HU100) + '</td></tr>' +
      '<tr><td>Land</td><td>' + (p.AREALAND ? (p.AREALAND / 1e6).toFixed(2) + ' km²' : '—') + '</td></tr>' +
      '<tr><td>Alias</td><td>' + esc(d.alias || '—') + '</td></tr>' +
      '</table>';
  }

  function initMap(geoJson) {
    map = L.map('map', { scrollWheelZoom: false }).setView([42.32, -71.065], 12);
    L.tileLayer('https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png', {
      attribution: '&copy; OpenStreetMap &copy; CARTO',
      maxZoom: 19
    }).addTo(map);

    geoLayer = L.geoJSON(geoJson, {
      style: baseStyle,
      onEachFeature: function (f, layer) {
        state.featureByZip[f.properties.ZCTA5] = layer;
        layer.bindPopup(popupHtml(f));
        layer.on('mouseover', function () { layer.setStyle(highlightStyle()); });
        layer.on('mouseout', function () {
          if (state.selectedLayer !== layer) layer.setStyle(baseStyle());
        });
        layer.on('click', function () { selectLayer(layer); });
      }
    }).addTo(map);
    map.fitBounds(geoLayer.getBounds());
  }

  function selectLayer(layer) {
    if (state.selectedLayer && state.selectedLayer !== layer) state.selectedLayer.setStyle(baseStyle());
    layer.setStyle(highlightStyle());
    state.selectedLayer = layer;
  }

  function focusZip(zip) {
    var layer = state.featureByZip[zip];
    if (!layer || !map) return;
    selectLayer(layer);
    map.fitBounds(layer.getBounds(), { padding: [30, 30], maxZoom: 15 });
    layer.openPopup();
  }

  document.getElementById('map-search-btn').addEventListener('click', function () {
    var v = document.getElementById('map-search-input').value.trim();
    if (/^\d{5}$/.test(v)) focusZip(v);
  });
  document.getElementById('map-search-input').addEventListener('keydown', function (e) {
    if (e.key === 'Enter') document.getElementById('map-search-btn').click();
  });

  /* ---------- Table & Neighborhood ---------- */
  function renderTable() {
    var rows = state.data.slice().sort(function (a, b) {
      return a.zip < b.zip ? -1 : 1;
    });
    document.getElementById('zip-table-body').innerHTML = rows.map(function (d) {
      return '<tr>' +
        '<td><a class="zip-link" href="zip/' + d.zip + '.html">' + esc(d.zip) + '</a></td>' +
        '<td><span class="tag ' + tagClass(d.type) + '">' + esc(d.type) + '</span></td>' +
        '<td>' + fmt(d.population) + '</td>' +
        '<td>' + fmt(d.housing) + '</td>' +
        '<td>' + esc(d.alias || '') + '</td>' +
        '</tr>';
    }).join('');
  }

  function renderNeighborhoods() {
    var groups = {};
    state.data.forEach(function (d) {
      var nbs = d.neighborhoods && d.neighborhoods.length ? d.neighborhoods : [];
      nbs.forEach(function (nb) {
        nb = nb.trim();
        if (!nb || nb === '(unknown)') return;
        if (!groups[nb]) groups[nb] = [];
        if (groups[nb].indexOf(d.zip) === -1) groups[nb].push(d.zip);
      });
    });
    var names = Object.keys(groups).sort();
    document.getElementById('nb-grid').innerHTML = names.map(function (nb) {
      var zips = groups[nb].sort().map(function (z) {
        return '<a href="zip/' + z + '.html">' + esc(z) + '</a>';
      }).join('');
      return '<div class="nb-card"><h3>' + esc(nb) + '</h3>' +
        '<div class="zips">' + zips + '</div></div>';
    }).join('');
  }

  /* ---------- boot ---------- */
  Promise.all([
    fetch(ZIPDATA_URL).then(function (r) {
      if (!r.ok) throw new Error('zip_data missing');
      return r.json();
    }),
    fetch(GEOJSON_URL).then(function (r) {
      if (!r.ok) throw new Error('geojson missing');
      return r.json();
    })
  ]).then(function (res) {
    state.data = res[0];
    state.data.forEach(function (d) { state.byZip[d.zip] = d; });
    renderTable();
    renderNeighborhoods();
    initMap(res[1]);
  }).catch(function (e) {
    var note = document.getElementById('map-note');
    if (note) { note.className = 'alert err small'; note.textContent = 'Map data failed to load: ' + e.message; }
  });
})();
