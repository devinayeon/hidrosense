export interface Region { id: string; name: string; adm4?: string }

const noise = new Set([
  'kabupaten', 'kab', 'kota', 'administrasi', 'adm',
  'kecamatan', 'kec', 'desa', 'kelurahan', 'kel', 'provinsi', 'prov',
]);

const typeNoise = new Set(['administrasi', 'adm', 'kecamatan', 'kec', 'desa', 'kelurahan', 'kel', 'provinsi', 'prov']);

const numerals: Record<string, string> = {
  i: 'satu', '1': 'satu',
  ii: 'dua', '2': 'dua',
  iii: 'tiga', '3': 'tiga',
  iv: 'empat', '4': 'empat',
  v: 'lima', '5': 'lima',
};

export function normalize(name: string): string {
  const words = name.toLowerCase().replace(/[^a-z0-9\s]/g, ' ').split(/\s+/).filter((word) => word && !noise.has(word));
  for (let index = 1; index < words.length; index++) {
    const mapped = numerals[words[index]];
    if (mapped) words[index] = mapped;
  }
  return words.join(' ');
}

function normalizeWithType(name: string): string {
  const words = name.toLowerCase().replace(/[^a-z0-9\s]/g, ' ').split(/\s+/).filter((word) => word && !typeNoise.has(word));
  if (words[0] === 'kab') words[0] = 'kabupaten';
  return words.join(' ');
}

function provinceAlias(value: string): string {
  const clean = value.toLowerCase().replace(/[^a-z0-9\s]/g, ' ').replace(/\s+/g, ' ').trim();
  if (clean === 'daerah khusus ibukota jakarta' || clean === 'jakarta') return 'dki jakarta';
  if (clean === 'di yogyakarta' || clean === 'yogyakarta') return 'daerah istimewa yogyakarta';
  if (clean === 'nanggroe aceh darussalam') return 'aceh';
  if (clean.startsWith('sumatra ')) return `sumatera ${clean.slice('sumatra '.length)}`;
  return value;
}

export function usable(candidates: unknown[]): string[] {
  const out: string[] = [];
  for (const value of candidates) {
    if (typeof value !== 'string') continue;
    const clean = normalize(value);
    if (clean.length >= 3) out.push(clean);
  }
  return out;
}

const compact = (value: string) => value.replace(/\s+/g, '');

/** Cocok persis dulu, lalu tanpa spasi, lalu saling memuat; kandidat kosong atau terlalu pendek tidak dipakai. */
export function matchRegion(regions: Region[], candidates: unknown[]): Region | undefined {
  const wanted = usable(candidates);
  for (const want of wanted) {
    const exact = regions.find((region) => normalize(region.name) === want);
    if (exact) return exact;
  }
  for (const want of wanted) {
    const noSpace = compact(want);
    const joined = regions.find((region) => compact(normalize(region.name)) === noSpace);
    if (joined) return joined;
  }
  for (const want of wanted) {
    const loose = regions.find((region) => {
      const name = normalize(region.name);
      return name.length >= 4 && (name.includes(want) || want.includes(name));
    });
    if (loose) return loose;
  }
  return undefined;
}

/** Mencocokkan provinsi termasuk alias umum Nominatim (DKI Jakarta, DI Yogyakarta, Sumatra). */
export function matchProvince(regions: Region[], address: Record<string, unknown>): Region | undefined {
  const list: unknown[] = [];
  for (const raw of [address.state, address.city, address.region]) {
    if (typeof raw !== 'string') continue;
    const alias = provinceAlias(raw);
    if (alias !== raw) list.push(alias);
    list.push(raw);
  }
  return matchRegion(regions, list);
}

/**
 * Mencocokkan kabupaten/kota sambil membedakan Kota vs Kabupaten yang namanya kembar
 * (mis. Kota Malang vs Kabupaten Malang, Kota Jayapura vs Kabupaten Jayapura).
 */
export function matchRegency(regions: Region[], address: Record<string, unknown>): Region | undefined {
  const entries: Array<{ value: unknown; hint: 'kabupaten' | 'kota' | '' }> = [
    { value: address.county, hint: 'kabupaten' },
    { value: address.regency, hint: 'kabupaten' },
    { value: address.city, hint: 'kota' },
    { value: address.city_district, hint: '' },
    { value: address.state_district, hint: '' },
    { value: address.town, hint: '' },
  ];

  for (const entry of entries) {
    if (typeof entry.value !== 'string') continue;
    const plain = normalize(entry.value);
    if (plain.length < 3) continue;
    const typed = normalizeWithType(entry.value);
    if (typed.startsWith('kota ') || typed.startsWith('kabupaten ')) {
      const hit = regions.find((region) => compact(normalizeWithType(region.name)) === compact(typed));
      if (hit) return hit;
    } else if (entry.hint) {
      const hinted = compact(`${entry.hint} ${plain}`);
      const hit = regions.find((region) => compact(normalizeWithType(region.name)) === hinted);
      if (hit) return hit;
    }
    const exact = regions.find((region) => compact(normalize(region.name)) === compact(plain));
    if (exact) return exact;
  }

  return matchRegion(regions, entries.map((entry) => entry.value));
}

function editDistance(a: string, b: string): number {
  let previous = Array.from({ length: b.length + 1 }, (_, index) => index);
  for (let i = 1; i <= a.length; i++) {
    const row = [i];
    for (let j = 1; j <= b.length; j++) {
      row[j] = Math.min(previous[j] + 1, row[j - 1] + 1, previous[j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1));
    }
    previous = row;
  }
  return previous[b.length];
}

function nearlyEqual(a: string, b: string): boolean {
  if (Math.min(a.length, b.length) < 6) return false;
  return editDistance(a, b) <= (Math.max(a.length, b.length) >= 11 ? 2 : 1);
}

/** Semua yang cocok dengan kandidat pertama yang punya kecocokan; `near` melonggarkan ejaan. */
export function matchAll(regions: Region[], candidates: unknown[], near = false): Region[] {
  for (const want of usable(candidates)) {
    const found = regions.filter((region) => near ? nearlyEqual(normalize(region.name), want) : normalize(region.name) === want);
    if (found.length) return found;
  }
  return [];
}

export function distanceKm(aLat: number, aLon: number, bLat: number, bLon: number): number {
  const toRad = (deg: number) => deg * Math.PI / 180;
  const dLat = toRad(bLat - aLat);
  const dLon = toRad(bLon - aLon);
  const h = Math.sin(dLat / 2) ** 2 + Math.cos(toRad(aLat)) * Math.cos(toRad(bLat)) * Math.sin(dLon / 2) ** 2;
  return 6371 * 2 * Math.asin(Math.sqrt(h));
}
