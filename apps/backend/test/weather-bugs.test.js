import assert from 'node:assert/strict';
import { test } from 'node:test';
import { bearer, fixture } from '../test-support/fixture.js';

const WILAYAH = 'https://wilayah.id/api/';
const BMKG = 'https://api.bmkg.go.id/publik/prakiraan-cuaca';

const wilayah = {
  'provinces.json': [
    { code: '12', name: 'Sumatera Utara' },
    { code: '16', name: 'Sumatera Selatan' },
    { code: '19', name: 'Kepulauan Bangka Belitung' },
    { code: '31', name: 'DKI Jakarta' },
    { code: '34', name: 'Daerah Istimewa Yogyakarta' },
    { code: '35', name: 'Jawa Timur' },
    { code: '91', name: 'Papua' },
  ],
  'regencies/12.json': [{ code: '12.71', name: 'Kota Medan' }],
  'regencies/16.json': [{ code: '16.71', name: 'Kota Palembang' }],
  'regencies/19.json': [{ code: '19.71', name: 'Kota Pangkal Pinang' }],
  'regencies/31.json': [
    { code: '31.01', name: 'Kabupaten Administrasi Kepulauan Seribu' },
    { code: '31.71', name: 'Kota Administrasi Jakarta Pusat' },
    { code: '31.72', name: 'Kota Administrasi Jakarta Utara ' },
    { code: '31.74', name: 'Kota Administrasi Jakarta Selatan' },
  ],
  'regencies/34.json': [{ code: '34.71', name: 'Kota Yogyakarta' }],
  'regencies/35.json': [
    { code: '35.07', name: 'Kabupaten Malang' },
    { code: '35.09', name: 'Kabupaten Jember' },
    { code: '35.73', name: 'Kota Malang' },
  ],
  'regencies/91.json': [
    { code: '91.03', name: 'Kabupaten Jayapura' },
    { code: '91.71', name: 'Kota Jayapura' },
  ],
  'districts/12.71.json': [{ code: '12.71.05', name: 'Medan Barat' }],
  'districts/16.71.json': [{ code: '16.71.06', name: 'Ilir Timur Dua' }],
  'districts/19.71.json': [{ code: '19.71.01', name: 'Bukit Intan' }],
  'districts/31.01.json': [{ code: '31.01.01', name: 'Kepulauan Seribu Utara' }],
  'districts/31.71.json': [{ code: '31.71.01', name: 'Gambir' }],
  'districts/31.74.json': [{ code: '31.74.07', name: 'Kebayoran Baru' }],
  'districts/34.71.json': [{ code: '34.71.04', name: 'Danurejan' }],
  'districts/35.07.json': [
    { code: '35.07.01', name: 'Donomulyo' },
    { code: '35.07.13', name: 'Kepanjen' },
  ],
  'districts/35.09.json': [
    { code: '35.09.12', name: 'Ambulu' },
    { code: '35.09.13', name: 'Wuluhan' },
    { code: '35.09.20', name: 'Patrang' },
    { code: '35.09.21', name: 'Sumbersari' },
  ],
  'districts/35.73.json': [
    { code: '35.73.01', name: 'Kedungkandang' },
    { code: '35.73.02', name: 'Klojen' },
  ],
  'districts/91.03.json': [{ code: '91.03.01', name: 'Sentani' }],
  'districts/91.71.json': [{ code: '91.71.02', name: 'Jayapura Selatan' }],
  'villages/12.71.05.json': [{ code: '12.71.05.1002', name: 'Silalas' }],
  'villages/16.71.06.json': [{ code: '16.71.06.1003', name: 'Lawang Kidul' }],
  'villages/19.71.01.json': [{ code: '19.71.01.1001', name: 'Air Itam' }],
  'villages/31.01.01.json': [{ code: '31.01.01.1001', name: 'Pulau Panggang' }],
  'villages/31.71.01.json': [{ code: '31.71.01.1001', name: 'Gambir' }],
  'villages/31.74.07.json': [{ code: '31.74.07.1003', name: 'Cipete Utara' }],
  'villages/34.71.04.json': [{ code: '34.71.04.1001', name: 'Suryatmajan' }],
  'villages/35.07.01.json': [{ code: '35.07.01.2009', name: 'Mentaraman' }],
  'villages/35.07.13.json': [{ code: '35.07.13.1001', name: 'Kepanjen' }],
  'villages/35.09.12.json': [
    { code: '35.09.12.2002', name: 'Sabrang' },
    { code: '35.09.12.2003', name: 'Sumberejo' },
  ],
  'villages/35.09.13.json': [
    { code: '35.09.13.2002', name: 'Sumberejo' },
  ],
  'villages/35.09.20.json': [
    { code: '35.09.20.1004', name: 'Patrang' },
  ],
  'villages/35.09.21.json': [
    { code: '35.09.21.1005', name: 'Tegalgede' },
  ],
  'villages/35.73.01.json': [{ code: '35.73.01.1001', name: 'Kotalama' }],
  'villages/35.73.02.json': [{ code: '35.73.02.1002', name: 'Kauman' }],
  'villages/91.03.01.json': [{ code: '91.03.01.1001', name: 'Sentani Kota' }],
  'villages/91.71.02.json': [{ code: '91.71.02.1002', name: 'Ardipura' }],
};

function setupUpstream(options = {}) {
  const calls = [];
  const state = {
    wilayahFails: options.wilayahFails ?? false,
    failWilayahPaths: new Set(options.failWilayahPaths ?? []),
    bmkgFails: options.bmkgFails ?? false,
    bmkgEmpty: options.bmkgEmpty ?? false,
    bmkgNullCoordsFor: new Set(options.bmkgNullCoordsFor ?? []),
    points: options.points ?? {
      '35.09.12.2003': [-8.43, 113.58],
      '35.09.13.2002': [-8.3667, 113.5611],
      '35.07.13.1001': [-8.13, 112.57],
    },
  };
  const fetch = async (url) => {
    const href = String(url);
    calls.push(href);
    const json = (body, status = 200) =>
      new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json' } });
    if (href.startsWith(WILAYAH)) {
      const path = href.slice(WILAYAH.length);
      if (state.wilayahFails || state.failWilayahPaths.has(path)) return json({ message: 'down' }, 503);
      const rows = wilayah[path];
      return rows ? json({ data: rows }) : json({ message: 'not found' }, 404);
    }
    if (href.startsWith('https://nominatim.openstreetmap.org/reverse')) {
      const zoom = new URL(href).searchParams.get('zoom');
      const addr = options.addressByZoom ? (options.addressByZoom[zoom] ?? {}) : (options.address ?? {});
      return json({ address: addr });
    }
    if (href.startsWith(BMKG)) {
      if (state.bmkgFails) return json({ message: 'down' }, 503);
      const adm4 = new URL(href).searchParams.get('adm4');
      if (state.bmkgEmpty) return json({ lokasi: { adm4 }, data: [] });
      const pt = state.points[adm4];
      const lat = state.bmkgNullCoordsFor.has(adm4) ? null : (pt ? pt[0] : -8.0);
      const lon = state.bmkgNullCoordsFor.has(adm4) ? null : (pt ? pt[1] : 112.0);
      return json({
        lokasi: { adm4, desa: 'Uji', kecamatan: 'Uji', kotkab: 'Uji', lat, lon, timezone: 'Asia/Jakarta' },
        data: [{ lokasi: { adm4 }, cuaca: [[{ local_datetime: '2026-11-29 07:00:00', t: 28, hu: 75, tp: 0, weather_desc: 'Cerah', ws: 5, wd: 'N' }]] }],
      });
    }
    return json({}, 404);
  };
  return { fetch, calls, state };
}

async function createEnv(t, options = {}) {
  const up = setupUpstream(options);
  const f = await fixture(t, { weather: { fetch: up.fetch } });
  const petani = bearer((await f.login('petani')).json().data.access_token);
  const pegawai = bearer((await f.login('pegawai')).json().data.access_token);
  const get = (headers, url) => f.app.inject({ url: `/api/v1/weather${url}`, headers });
  return { ...f, ...up, petani, pegawai, get };
}

test('DKI Jakarta resolves when Nominatim omits state and puts city_district as regency', async (t) => {
  const gambir = await createEnv(t, {
    address: {
      country_code: 'id',
      city: 'Daerah Khusus Ibukota Jakarta',
      city_district: 'Jakarta Pusat',
      suburb: 'Gambir',
      neighbourhood: 'Gambir',
    },
  });
  const res1 = await gambir.get(gambir.petani, '/locate?lat=-6.1754&lon=106.8272');
  assert.equal(res1.statusCode, 200, res1.body);
  assert.equal(res1.json().data.adm4, '31.71.01.1001');
  assert.equal(res1.json().data.province, 'DKI Jakarta');

  const seribu = await createEnv(t, {
    address: {
      country_code: 'id',
      city: 'Daerah Khusus Ibukota Jakarta',
      city_district: 'Kepulauan Seribu',
      suburb: 'Kepulauan Seribu Utara',
      village: 'Pulau Panggang',
    },
  });
  const res2 = await seribu.get(seribu.petani, '/locate?lat=-5.7445&lon=106.6156');
  assert.equal(res2.statusCode, 200, res2.body);
  assert.equal(res2.json().data.adm4, '31.01.01.1001');
  assert.equal(res2.json().data.district, 'Kepulauan Seribu Utara');
});

test('Kota Malang and Kota Jayapura are not hijacked by Kabupaten with the same name', async (t) => {
  const malang = await createEnv(t, {
    address: {
      country_code: 'id',
      state: 'Jawa Timur',
      city: 'Kota Malang',
      district: 'Klojen',
      suburb: 'Kauman',
    },
  });
  const resMalang = await malang.get(malang.petani, '/locate?lat=-7.9826&lon=112.6308');
  assert.equal(resMalang.statusCode, 200, resMalang.body);
  assert.equal(resMalang.json().data.adm4, '35.73.02.1002');
  assert.equal(resMalang.json().data.regency, 'Kota Malang');

  const jayapura = await createEnv(t, {
    address: {
      country_code: 'id',
      state: 'Papua',
      city: 'Jayapura',
      village: 'Ardipura',
    },
  });
  const resJayapura = await jayapura.get(jayapura.petani, '/locate?lat=-2.5337&lon=140.7181');
  assert.equal(resJayapura.statusCode, 200, resJayapura.body);
  assert.equal(resJayapura.json().data.adm4, '91.71.02.1002');
  assert.equal(resJayapura.json().data.regency, 'Kota Jayapura');
});

test('address.town matches district so Kabupaten Malang Kepanjen does not jump to Donomulyo', async (t) => {
  const f = await createEnv(t, {
    address: {
      country_code: 'id',
      state: 'Jawa Timur',
      county: 'Kabupaten Malang',
      town: 'Kepanjen',
      hamlet: 'Mentaraman',
    },
  });
  const res = await f.get(f.petani, '/locate?lat=-8.1319&lon=112.5724');
  assert.equal(res.statusCode, 200, res.body);
  const data = res.json().data;
  assert.equal(data.district, 'Kepanjen');
  assert.equal(data.adm4, '35.07.13.1001');
  assert.equal(data.approximate, true);
});

test('province aliases Sumatra and DI Yogyakarta resolve cleanly', async (t) => {
  const sumut = await createEnv(t, {
    address: {
      country_code: 'id',
      state: 'Sumatra Utara',
      city: 'Kota Medan',
      city_district: 'Medan Barat',
      suburb: 'Silalas',
    },
  });
  const r1 = await sumut.get(sumut.petani, '/locate?lat=3.5952&lon=98.6722');
  assert.equal(r1.statusCode, 200, r1.body);
  assert.equal(r1.json().data.adm4, '12.71.05.1002');

  const diy = await createEnv(t, {
    address: {
      country_code: 'id',
      state: 'DI Yogyakarta',
      city: 'Kota Yogyakarta',
      city_district: 'Danurejan',
      suburb: 'Suryatmajan',
    },
  });
  const r2 = await diy.get(diy.petani, '/locate?lat=-7.7928&lon=110.3658');
  assert.equal(r2.statusCode, 200, r2.body);
  assert.equal(r2.json().data.adm4, '34.71.04.1001');
});

test('trailing whitespace in wilayah.id names is trimmed', async (t) => {
  const f = await createEnv(t);
  const res = await f.get(f.petani, '/regions?level=regency&parent=31');
  assert.equal(res.statusCode, 200, res.body);
  const utara = res.json().data.find((row) => row.id === '31.72');
  assert.equal(utara.name, 'Kota Administrasi Jakarta Utara');
});

test('single village match in locate skips BMKG network call', async (t) => {
  const f = await createEnv(t, {
    bmkgFails: true,
    address: {
      country_code: 'id',
      state: 'Jawa Timur',
      county: 'Kabupaten Jember',
      municipality: 'Ambulu',
      village: 'Sabrang',
    },
  });
  const res = await f.get(f.petani, '/locate?lat=-8.4007&lon=113.6089');
  assert.equal(res.statusCode, 200, res.body);
  assert.equal(res.json().data.adm4, '35.09.12.2002');
  assert.equal(f.calls.filter((u) => u.startsWith(BMKG)).length, 0);
});

test('null coordinates from BMKG are ignored instead of treated as (0, 0)', async (t) => {
  // User is near (0.1, 0.1) in test coords: if null becomes (0, 0), the null candidate would falsely win!
  const f = await createEnv(t, {
    bmkgNullCoordsFor: ['35.09.12.2003'],
    points: {
      '35.09.13.2002': [-8.3667, 113.5611],
    },
    address: {
      country_code: 'id',
      state: 'Jawa Timur',
      county: 'Jember',
      village: 'Sumberejo',
    },
  });
  const res = await f.get(f.petani, '/locate?lat=0.1&lon=0.1');
  assert.equal(res.statusCode, 200, res.body);
  assert.equal(res.json().data.adm4, '35.09.13.2002');
});

test('empty BMKG data array is rejected and falls back to stale forecast', async (t) => {
  const f = await createEnv(t);
  const first = await f.get(f.petani, '/forecast?adm4=35.09.12.2002');
  assert.equal(first.statusCode, 200);
  f.state.bmkgEmpty = true;
  f.advance(11 * 60 * 1000);
  const fresh = bearer((await f.login('petani')).json().data.access_token);
  const stale = await f.get(fresh, '/forecast?adm4=35.09.12.2002');
  assert.equal(stale.statusCode, 200, stale.body);
  assert.equal(stale.json().meta.stale, true);
  assert.equal(stale.json().data.data.length, 1);

  const cold = await createEnv(t, { bmkgEmpty: true });
  const fail = await cold.get(cold.petani, '/forecast?adm4=35.09.12.2002');
  assert.equal(fail.statusCode, 502);
});

test('stale cached regions are served if wilayah.id fails after 24h TTL', async (t) => {
  const f = await createEnv(t);
  const ok = await f.get(f.petani, '/regions?level=province');
  assert.equal(ok.statusCode, 200);
  f.state.wilayahFails = true;
  f.advance(25 * 60 * 60 * 1000);
  const fresh = bearer((await f.login('petani')).json().data.access_token);
  const fallback = await f.get(fresh, '/regions?level=province');
  assert.equal(fallback.statusCode, 200, fallback.body);
  assert.ok(fallback.json().data.length > 0);
});

test('regency scan tolerates a single failing district when another district has the village', async (t) => {
  const f = await createEnv(t, {
    failWilayahPaths: ['villages/35.09.13.json'],
    address: {
      country_code: 'id',
      state: 'Jawa Timur',
      county: 'Jember',
      village: 'Sabrang',
    },
  });
  const res = await f.get(f.petani, '/locate?lat=-8.4007&lon=113.6089');
  assert.equal(res.statusCode, 200, res.body);
  assert.equal(res.json().data.adm4, '35.09.12.2002');
});

test('high-precision GPS coordinates and pegawai 403 across all weather routes', async (t) => {
  const f = await createEnv(t, {
    address: {
      country_code: 'id',
      state: 'Jawa Timur',
      county: 'Kabupaten Jember',
      municipality: 'Ambulu',
      village: 'Sabrang',
    },
  });
  const res = await f.get(f.petani, '/locate?lat=-8.400735228123&lon=113.608936391945');
  assert.equal(res.statusCode, 200, res.body);
  assert.equal((await f.get(f.pegawai, '/locate?lat=-8.4007&lon=113.6089')).statusCode, 403);
  assert.equal((await f.get(f.pegawai, '/forecast?adm4=35.09.12.2002')).statusCode, 403);
});

test('spaced vs joined regency and district names match (Pangkalpinang / Bukitintan)', async (t) => {
  const f = await createEnv(t, {
    address: {
      country_code: 'id',
      state: 'Kepulauan Bangka Belitung',
      city: 'Pangkalpinang',
      district: 'Bukitintan',
      village: 'Air Itam',
    },
  });
  const res = await f.get(f.petani, '/locate?lat=-2.1316&lon=106.1169');
  assert.equal(res.statusCode, 200, res.body);
  assert.equal(res.json().data.adm4, '19.71.01.1001');
  assert.equal(res.json().data.regency, 'Kota Pangkal Pinang');
});

test('regency scan returns 502 if every district lookup fails', async (t) => {
  const f = await createEnv(t, {
    failWilayahPaths: [
      'villages/35.09.12.json',
      'villages/35.09.13.json',
      'villages/35.09.20.json',
      'villages/35.09.21.json',
    ],
    address: {
      country_code: 'id',
      state: 'Jawa Timur',
      county: 'Jember',
      village: 'Sabrang',
    },
  });
  const res = await f.get(f.petani, '/locate?lat=-8.4007&lon=113.6089');
  assert.equal(res.statusCode, 502, res.body);
});

test('Nominatim zoom=14 resolves urban Jember where zoom=18 only returned a road', async (t) => {
  const f = await createEnv(t, {
    addressByZoom: {
      18: { country_code: 'id', state: 'Jawa Timur', county: 'Jember', city: 'Jember', road: 'gang mastrip 3' },
      14: { country_code: 'id', state: 'Jawa Timur', county: 'Jember', village: 'Tegalgede' },
    },
  });
  const res = await f.get(f.petani, '/locate?lat=-8.1598&lon=113.7231');
  assert.equal(res.statusCode, 200, res.body);
  assert.equal(res.json().data.adm4, '35.09.21.1005');
  assert.equal(res.json().data.district, 'Sumbersari');
});

test('Nominatim zoom=12 fallback resolves kecamatan when zoom=14 village is a non-official kampung', async (t) => {
  const f = await createEnv(t, {
    addressByZoom: {
      14: { country_code: 'id', state: 'Jawa Timur', county: 'Jember', village: 'Sumber Lor' },
      12: { country_code: 'id', state: 'Jawa Timur', county: 'Jember', town: 'Patrang' },
    },
  });
  const res = await f.get(f.petani, '/locate?lat=-8.1489&lon=113.7032');
  assert.equal(res.statusCode, 200, res.body);
  assert.equal(res.json().data.district, 'Patrang');
  assert.equal(res.json().data.adm4, '35.09.20.1004');
  assert.equal(res.json().data.approximate, true);
});

test('Roman numeral district names match Indonesian number words (Ilir Timur II -> Ilir Timur Dua)', async (t) => {
  const f = await createEnv(t, {
    address: {
      country_code: 'id',
      state: 'Sumatera Selatan',
      city: 'Palembang',
      city_district: 'Ilir Timur II',
      neighbourhood: '03',
    },
  });
  const res = await f.get(f.petani, '/locate?lat=-2.9761&lon=104.7754');
  assert.equal(res.statusCode, 200, res.body);
  assert.equal(res.json().data.district, 'Ilir Timur Dua');
  assert.equal(res.json().data.adm4, '16.71.06.1003');
  assert.equal(res.json().data.approximate, true);
});

test('regency-only Nominatim answer without village/district resolves approximate instead of 404', async (t) => {
  const f = await createEnv(t, {
    address: {
      country_code: 'id',
      state: 'Kepulauan Bangka Belitung',
      city: 'Pangkalpinang',
    },
  });
  const res = await f.get(f.petani, '/locate?lat=-2.1316&lon=106.1169');
  assert.equal(res.statusCode, 200, res.body);
  assert.equal(res.json().data.regency, 'Kota Pangkal Pinang');
  assert.equal(res.json().data.adm4, '19.71.01.1001');
  assert.equal(res.json().data.approximate, true);
});
