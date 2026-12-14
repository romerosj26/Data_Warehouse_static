/* Mejoras del almacen en el dashboard:
   1) alertas atipicas registradas por colonia y bimestre, con el resultado de
      su revision (tablas alerta_atipica y revision_alerta);
   2) consumo por alcaldia desglosado por tipo de uso (fact_consumo_tipo).
   Lee mejoras_alertas.json y mejoras_tipo.json, exportados de las vistas
   vista_alertas_revisadas y vista_consumo_alcaldia_tipo con
   warehouse/verificacion/exportar_mejoras.sql. Autocontenido: se inserta como
   tarjetas despues del modulo de atipicos, sin tocar el resto del JavaScript. */
(function () {
  'use strict';
  var TOPE = 15;
  var TIPOS = ['DOMESTICO', 'MIXTO', 'NO_DOMESTICO'];
  var RES = { FUGA_CONFIRMADA: 'mj.res.fuga', CONSUMO_LEGITIMO: 'mj.res.legit', SIN_DETERMINAR: 'mj.res.sin' };
  var T = function (k, v) { return window.I18N.t(k, v); };
  var fmt = function (n) { return window.I18N.num(n, { maximumFractionDigits: 0 }); };
  var fmt2 = function (n) { return window.I18N.num(n, { minimumFractionDigits: 2, maximumFractionDigits: 2 }); };
  var esc = function (s) {
    return String(s == null ? '' : s).replace(/[&<>"]/g, function (c) {
      return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c];
    });
  };

  var CSS =
    '.mj-card{margin-bottom:1.25rem}' +
    '.mj-cuerpo{padding:1.1rem}' +
    '.mj-nota{margin:0 0 .8rem;font-size:.83rem;color:var(--texto-2);line-height:1.5}' +
    '.mj-controles{display:flex;gap:.8rem;align-items:end;flex-wrap:wrap;margin-bottom:.9rem}' +
    '.mj-controles>div{display:flex;flex-direction:column}' +
    '.mj-controles label{margin:0 0 .25rem}' +
    '.mj-controles select{min-width:160px;width:auto}' +
    '.mj-card .tabla-env{max-height:none}' +
    '.mj-card table{width:100%;border-collapse:collapse;font-size:.85rem}' +
    '.mj-card thead th{text-align:left;padding:.5rem .6rem;border-bottom:2px solid var(--borde);color:var(--texto-2);font-weight:700;white-space:nowrap}' +
    '.mj-card tbody td{padding:.45rem .6rem;border-bottom:1px solid var(--borde);color:var(--texto);vertical-align:middle}' +
    '.mj-card tbody tr:hover{background:var(--superficie-2)}' +
    '.mj-card tbody tr:last-child td{border-bottom:0}' +
    '.mj-card td.num,.mj-card th.num{text-align:right;font-variant-numeric:tabular-nums}' +
    '.mj-obs{max-width:16rem;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;color:var(--texto-2);font-size:.8rem}' +
    '.mj-est{font-size:.78rem;font-weight:700;white-space:nowrap}' +
    '.mj-est.fuga{color:var(--error)}.mj-est.legit{color:var(--ok)}.mj-est.sin{color:var(--alerta)}.mj-est.pend{color:var(--texto-3)}' +
    '.mj-leyenda{display:flex;gap:1rem;flex-wrap:wrap;margin:0 0 .7rem;font-size:.8rem;color:var(--texto-2)}' +
    '.mj-leyenda i{display:inline-block;width:.7rem;height:.7rem;border-radius:2px;margin-right:.3rem;vertical-align:-1px}' +
    '.mj-barra{display:flex;height:1rem;min-width:220px;border-radius:4px;overflow:hidden;background:var(--superficie-2)}' +
    '.mj-barra span{display:block;height:100%}' +
    '.mj-t0{background:var(--marca-600)}.mj-t1{background:var(--acento-500)}.mj-t2{background:var(--agua-500)}';

  function tarjeta(id, tituloClave, notaClave, controles) {
    var el = document.createElement('div');
    el.className = 'panel mj-card';
    el.id = id;
    el.innerHTML =
      '<h3 data-i18n="' + tituloClave + '">' + T(tituloClave) + '</h3>' +
      '<div class="mj-cuerpo">' +
        '<p class="mj-nota" data-i18n-html="' + notaClave + '">' + T(notaClave) + '</p>' +
        '<div class="mj-controles">' + controles + '</div>' +
        '<div class="mj-estado mj-nota">' + T('mj.cargando') + '</div>' +
        '<div class="tabla-env mj-tabla"></div>' +
      '</div>';
    return el;
  }

  function despues(ref, el) { ref.parentNode.insertBefore(el, ref.nextSibling); }

  function ancla() {
    return document.querySelector('.atipicos') || document.querySelector('.panels') ||
           document.querySelector('.kpis');
  }

  function pedir(url) {
    return fetch(url).then(function (r) {
      if (!r.ok) throw new Error(url + ': HTTP ' + r.status);
      return r.json();
    });
  }

  function opcionesBim(sel, filas) {
    var vistos = {};
    filas.forEach(function (f) { vistos[f.bimestre] = 1; });
    Object.keys(vistos).sort().forEach(function (b) {
      sel.add(new Option(T('com.bimestreN', { n: b }), b));
    });
  }

  /* ---------- 1. alertas atipicas y su revision ---------- */
  function alertas(datos) {
    var selB = document.getElementById('mjBim');
    var selE = document.getElementById('mjEst');
    var caja = document.querySelector('#mjAlertas');
    opcionesBim(selB, datos);

    function pintar() {
      var d = datos.filter(function (x) {
        if (selB.value && String(x.bimestre) !== selB.value) return false;
        if (selE.value === 'pend' && x.resultado) return false;
        if (selE.value === 'rev' && !x.resultado) return false;
        return true;
      });
      var rev = d.filter(function (x) { return x.resultado; }).length;
      caja.querySelector('.mj-estado').innerHTML = T('mj.al.estado', {
        total: fmt(d.length), rev: fmt(rev), pend: fmt(d.length - rev), mostradas: Math.min(TOPE, d.length)
      });
      var filas = d.slice(0, TOPE).map(function (x) {
        var est = x.resultado
          ? '<span class="mj-est ' + ({ FUGA_CONFIRMADA: 'fuga', CONSUMO_LEGITIMO: 'legit' }[x.resultado] || 'sin') + '">' +
            T(RES[x.resultado] || 'mj.res.sin') + '</span> <span class="mj-obs">' + esc(x.fecha_revision) + '</span>'
          : '<span class="mj-est pend">' + T('mj.al.pendiente') + '</span>';
        return '<tr><td>' + esc(x.colonia) + '</td><td>' + esc(x.alcaldia) + '</td>' +
          '<td class="num">' + esc(x.bimestre) + '</td>' +
          '<td class="num">' + fmt(x.consumo_agregado) + '</td>' +
          '<td class="num"><b>' + fmt2(x.puntaje_ag) + '</b></td>' +
          '<td>' + est + '</td>' +
          '<td class="mj-obs" title="' + esc(x.observaciones) + '">' + esc(x.observaciones) + '</td></tr>';
      }).join('');
      caja.querySelector('.mj-tabla').innerHTML = d.length
        ? '<table><thead><tr><th>' + T('at.th.colonia') + '</th><th>' + T('at.th.alcaldia') + '</th>' +
          '<th class="num">' + T('mj.al.th.bim') + '</th><th class="num">' + T('at.th.consumo') + '</th>' +
          '<th class="num">A<sub>g</sub></th><th>' + T('mj.al.th.rev') + '</th><th>' + T('mj.al.th.obs') + '</th></tr></thead>' +
          '<tbody>' + filas + '</tbody></table>'
        : '<p class="mj-nota">' + T('at.sinDatos') + '</p>';
    }
    selB.onchange = selE.onchange = pintar;
    pintar();
    return pintar;
  }

  /* ---------- 2. consumo por tipo de uso ---------- */
  function tipos(datos) {
    var selB = document.getElementById('mjTipoBim');
    var caja = document.querySelector('#mjTipo');
    opcionesBim(selB, datos);

    function pintar() {
      var por = {};
      datos.forEach(function (x) {
        if (selB.value && String(x.bimestre) !== selB.value) return;
        var a = por[x.alcaldia] = por[x.alcaldia] || { alcaldia: x.alcaldia, total: 0, t: {} };
        a.t[x.categoria] = (a.t[x.categoria] || 0) + Number(x.consumo_total);
        a.total += Number(x.consumo_total);
      });
      var lista = Object.keys(por).map(function (k) { return por[k]; })
        .sort(function (a, b) { return b.total - a.total; });
      var pct = function (a, c) { return a.total > 0 ? 100 * (a.t[c] || 0) / a.total : 0; };
      caja.querySelector('.mj-estado').innerHTML = T('mj.tp.estado', { n: fmt(lista.length) });
      var filas = lista.map(function (a) {
        var barra = TIPOS.map(function (c, i) {
          return '<span class="mj-t' + i + '" style="width:' + pct(a, c).toFixed(2) + '%" title="' +
            esc(T('mj.tipo.' + c)) + ' ' + fmt2(pct(a, c)) + '%"></span>';
        }).join('');
        return '<tr><td>' + esc(a.alcaldia) + '</td><td class="num">' + fmt(a.total) + '</td>' +
          '<td><div class="mj-barra">' + barra + '</div></td>' +
          TIPOS.map(function (c) { return '<td class="num">' + fmt2(pct(a, c)) + '%</td>'; }).join('') + '</tr>';
      }).join('');
      var leyenda = '<div class="mj-leyenda">' + TIPOS.map(function (c, i) {
        return '<span><i class="mj-t' + i + '"></i>' + T('mj.tipo.' + c) + '</span>';
      }).join('') + '</div>';
      caja.querySelector('.mj-tabla').innerHTML = lista.length
        ? leyenda + '<table><thead><tr><th>' + T('at.th.alcaldia') + '</th>' +
          '<th class="num">' + T('at.th.consumo') + '</th><th>' + T('mj.tp.th.dist') + '</th>' +
          TIPOS.map(function (c) { return '<th class="num">' + T('mj.tipo.' + c) + '</th>'; }).join('') +
          '</tr></thead><tbody>' + filas + '</tbody></table>'
        : '<p class="mj-nota">' + T('at.sinDatos') + '</p>';
    }
    selB.onchange = pintar;
    pintar();
    return pintar;
  }

  var repintar = [];

  function iniciar() {
    if (!document.querySelector('.app-container') || !ancla()) return;
    var st = document.createElement('style');
    st.textContent = CSS;
    document.head.appendChild(st);

    var a = tarjeta('mjAlertas', 'mj.al.titulo', 'mj.al.nota',
      '<div><label for="mjBim">' + T('com.bimestre') + '</label>' +
      '<select id="mjBim"><option value="">' + T('com.todos') + '</option></select></div>' +
      '<div><label for="mjEst">' + T('mj.al.th.rev') + '</label>' +
      '<select id="mjEst"><option value="">' + T('com.todos') + '</option>' +
      '<option value="rev">' + T('mj.al.soloRev') + '</option>' +
      '<option value="pend">' + T('mj.al.soloPend') + '</option></select></div>');
    var b = tarjeta('mjTipo', 'mj.tp.titulo', 'mj.tp.nota',
      '<div><label for="mjTipoBim">' + T('com.bimestre') + '</label>' +
      '<select id="mjTipoBim"><option value="">' + T('com.todos') + '</option></select></div>');
    despues(ancla(), a);
    despues(a, b);

    pedir('mejoras_alertas.json').then(function (d) { repintar.push(alertas(d || [])); })
      .catch(function (e) { a.querySelector('.mj-estado').textContent = T('mj.error', { msg: e.message || e }); });
    pedir('mejoras_tipo.json').then(function (d) { repintar.push(tipos(d || [])); })
      .catch(function (e) { b.querySelector('.mj-estado').textContent = T('mj.error', { msg: e.message || e }); });
  }

  /* Las tarjetas las inserta este script: se traducen a mano al cambiar
     de idioma. Los selectores de bimestre y estado se reconstruyen sin
     perder su valor porque solo se rotulan de nuevo sus etiquetas. */
  document.addEventListener('idiomacambiado', function () {
    ['mjAlertas', 'mjTipo'].forEach(function (id) {
      var t = document.getElementById(id);
      if (t) window.I18N.aplicar(t);
    });
    var rot = function (id, vacio, extra) {
      var s = document.getElementById(id);
      if (!s) return;
      for (var i = 0; i < s.options.length; i++) {
        var v = s.options[i].value;
        if (v === '') s.options[i].text = vacio;
        else if (extra && extra[v]) s.options[i].text = T(extra[v]);
        else s.options[i].text = T('com.bimestreN', { n: v });
      }
    };
    rot('mjBim', T('com.todos'));
    rot('mjTipoBim', T('com.todos'));
    rot('mjEst', T('com.todos'), { rev: 'mj.al.soloRev', pend: 'mj.al.soloPend' });
    var l1 = document.querySelector('#mjAlertas label[for="mjBim"]');
    var l2 = document.querySelector('#mjAlertas label[for="mjEst"]');
    var l3 = document.querySelector('#mjTipo label[for="mjTipoBim"]');
    if (l1) l1.textContent = T('com.bimestre');
    if (l2) l2.textContent = T('mj.al.th.rev');
    if (l3) l3.textContent = T('com.bimestre');
    repintar.forEach(function (f) { f(); });
  });

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', iniciar);
  else iniciar();
})();
