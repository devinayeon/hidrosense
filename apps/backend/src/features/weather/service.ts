import { ApiError } from '../../common/errors.js';
import {
  distanceKm,
  matchAll,
  matchProvince,
  matchRegency,
  matchRegion,
  normalize,
  type Region,
  usable,
} from './match.js';

export type { Region };

/** Hanya `fetch` yang bisa diganti; pengujian menyuntikkan jawaban palsu supaya tidak memanggil internet. */
export interface WeatherDeps { fetch?: typeof fetch }

/** Daftar wilayah dengan kode Kemendagri bertitik (35.09.12.2002), sama dengan `adm4` BMKG. */
const WILAYAH = 'https://wilayah.id/api/';
const NOMINATIM = 'https://nominatim.openstreetmap.org/reverse';
const BMKG = 'https://api.bmkg.go.id/publik/prakiraan-cuaca';
const USER_AGENT = 'HidroSense-Backend/1.0 (weather-region-lookup)';

const REGION_TTL_MS = 24 * 60 * 60 * 1000;
const GEOCODE_TTL_MS = 24 * 60 * 60 * 1000;
const FORECAST_TTL_MS = 10 * 60 * 1000;
/** Prakiraan lama masih berguna daripada layar kosong saat BMKG gangguan, tetapi tidak selamanya. */
const FORECAST_STALE_MS = 6 * 60 * 60 * 1000;
const MAX_CANDIDATES = 6;
const SCAN_CONCURRENCY = 6;
const MAX_CACHE_ENTRIES = 500;

export type RegionLevel = 'province' | 'regency' | 'district' | 'village';

/** Panjang kode induk: provinsi `35`, kabupaten `35.09`, kecamatan `35.09.12`. */
export const parentLength: Record<Exclude<RegionLevel, 'province'>, number> = { regency: 2, district: 5, village: 8 };

const upstreamDown = () => new ApiError(502, 'WEATHER_UPSTREAM_UNAVAILABLE', 'Layanan data wilayah atau cuaca sedang tidak tersedia.');

function parseCoord(value: unknown): number {
  if (typeof value === 'number') return value;
  if (typeof value === 'string' && value.trim() !== '') return Number(value);
  return Number.NaN;
}

export function createWeatherService(clock: () => number, deps: WeatherDeps = {}) {
  const doFetch = deps.fetch ?? fetch;
  const cache = new Map<string, { at: number; value: unknown }>();

  function setCache(key: string, at: number, value: unknown) {
    if (cache.has(key)) {
      cache.delete(key);
    } else if (cache.size >= MAX_CACHE_ENTRIES) {
      const oldest = cache.keys().next().value;
      if (oldest !== undefined) cache.delete(oldest);
    }
    cache.set(key, { at, value });
  }

  async function getJson(url: string, headers: Record<string, string> = {}): Promise<unknown> {
    let response: Response;
    try {
      response = await doFetch(url, { headers: { accept: 'application/json', ...headers }, signal: AbortSignal.timeout(8000) });
    } catch { throw upstreamDown(); }
    if (!response.ok) throw upstreamDown();
    try { return await response.json(); } catch { throw upstreamDown(); }
  }

  async function cached<T>(key: string, ttl: number, load: () => Promise<T>, allowStale = false): Promise<T> {
    const hit = cache.get(key);
    if (hit && clock() - hit.at < ttl) return hit.value as T;
    try {
      const value = await load();
      setCache(key, clock(), value);
      return value;
    } catch (error) {
      if (allowStale && hit) return hit.value as T;
      throw error;
    }
  }

  async function regions(level: RegionLevel, parent?: string): Promise<Region[]> {
    const path = level === 'province' ? 'provinces.json'
      : `${level === 'regency' ? 'regencies' : level === 'district' ? 'districts' : 'villages'}/${parent}.json`;
    return cached(`region:${path}`, REGION_TTL_MS, async () => {
      const body = await getJson(WILAYAH + path) as { data?: unknown };
      if (!body || !Array.isArray(body.data)) throw upstreamDown();
      const rows: Region[] = [];
      for (const row of body.data) {
        if (!row || typeof row.code !== 'string' || typeof row.name !== 'string') throw upstreamDown();
        const id = row.code.trim();
        const name = row.name.trim();
        if (!id || !name) throw upstreamDown();
        rows.push(level === 'village' ? { id, name, adm4: id } : { id, name });
      }
      return rows.sort((a, b) => a.name.localeCompare(b.name, 'id'));
    }, true);
  }

  /** Prakiraan BMKG satu desa. Disimpan 10 menit; saat BMKG gangguan, yang terakhir (maks. 6 jam) disajikan dengan tanda `stale`. */
  async function forecast(adm4: string) {
    const key = `forecast:${adm4}`;
    const hit = cache.get(key);
    const now = clock();
    if (hit && now - hit.at < FORECAST_TTL_MS) {
      return { body: hit.value, stale: false, fetchedAt: hit.at };
    }
    try {
      const body = await getJson(`${BMKG}?adm4=${encodeURIComponent(adm4)}`) as { lokasi?: { adm4?: unknown }; data?: unknown };
      // Jawaban untuk desa lain atau data kosong tidak boleh disimpan.
      if (!body || typeof body !== 'object' || body.lokasi?.adm4 !== adm4 || !Array.isArray(body.data) || body.data.length === 0) {
        throw upstreamDown();
      }
      setCache(key, now, body);
      return { body, stale: false, fetchedAt: now };
    } catch (error) {
      if (hit && now - hit.at < FORECAST_STALE_MS) return { body: hit.value, stale: true, fetchedAt: hit.at };
      throw error;
    }
  }

  /** Koordinat desa menurut BMKG; null bila BMKG tidak menjawab atau koordinat kosong. */
  async function villagePoint(adm4: string): Promise<{ lat: number; lon: number } | null> {
    try {
      const { body } = await forecast(adm4);
      const lokasi = (body as { lokasi?: { lat?: unknown; lon?: unknown } }).lokasi;
      const lat = parseCoord(lokasi?.lat);
      const lon = parseCoord(lokasi?.lon);
      return Number.isFinite(lat) && Number.isFinite(lon) ? { lat, lon } : null;
    } catch { return null; }
  }

  /** Dari beberapa desa kembar, yang koordinatnya paling dekat dengan posisi pengguna. */
  async function nearest<T extends { village: Region }>(candidates: T[], lat: number, lon: number): Promise<T> {
    if (candidates.length === 1) return candidates[0];
    const limited = candidates.slice(0, MAX_CANDIDATES);
    const points = await Promise.all(limited.map((candidate) => villagePoint(candidate.village.id)));
    let best = limited[0];
    let bestDistance = Infinity;
    limited.forEach((candidate, index) => {
      const point = points[index];
      if (!point) return;
      const distance = distanceKm(lat, lon, point.lat, point.lon);
      if (distance < bestDistance) { best = candidate; bestDistance = distance; }
    });
    return best;
  }

  async function inBatches<T, R>(items: T[], size: number, work: (item: T) => Promise<R>): Promise<R[]> {
    const results: R[] = [];
    for (let start = 0; start < items.length; start += size) {
      results.push(...await Promise.all(items.slice(start, start + size).map(work)));
    }
    return results;
  }

  async function reverseGeocode(lat: number, lon: number, zoom: number) {
    const key = `geo:${zoom}:${lat.toFixed(3)},${lon.toFixed(3)}`;
    return cached(key, GEOCODE_TTL_MS, () => getJson(
      `${NOMINATIM}?format=jsonv2&addressdetails=1&zoom=${zoom}&accept-language=id&lat=${lat}&lon=${lon}`,
      { 'User-Agent': USER_AGENT },
    )) as Promise<{ address?: Record<string, unknown> }>;
  }

  function pickDistrict(districts: Region[], regencyPlain: string, address: Record<string, unknown>) {
    const list: unknown[] = [address.municipality];
    if (typeof address.city_district === 'string' && normalize(address.city_district) !== regencyPlain) {
      list.push(address.city_district);
    }
    list.push(address.district, address.town);
    if (typeof address.village === 'string' && address.village.trim()) {
      list.push(address.suburb);
    }
    return matchRegion(districts, list);
  }

  /** Posisi GPS ke desa/kelurahan berdasarkan daftar resmi Kemendagri. */
  async function locate(lat: number, lon: number) {
    const body = await reverseGeocode(lat, lon, 14);
    const address = body?.address;
    const notFound = () => new ApiError(404, 'LOCATION_NOT_FOUND', 'Lokasi tidak dikenali. Pilih wilayah secara manual.');
    if (!address || String(address.country_code ?? '').toLowerCase() !== 'id') throw notFound();

    const province = matchProvince(await regions('province'), address);
    if (!province) throw notFound();
    const regency = matchRegency(await regions('regency', province.id), address);
    if (!regency) throw notFound();
    const districts = await regions('district', regency.id);

    const regencyPlain = normalize(regency.name);
    const district = pickDistrict(districts, regencyPlain, address);
    const villageNames = [address.village, address.suburb, address.neighbourhood, address.quarter, address.hamlet];
    const hasRawVillage = villageNames.some((value) => typeof value === 'string' && value.trim().length > 0);
    const hasVillageName = usable(villageNames).length > 0;

    type Found = { district: Region; village: Region };
    let found: Found | undefined;
    let approximate = false;
    if (district) {
      const villages = await regions('village', district.id);
      const exact = matchAll(villages, villageNames);
      const named = exact.length ? exact : matchAll(villages, villageNames, true);
      if (named.length) {
        found = await nearest(named.map((village) => ({ district, village })), lat, lon);
      } else if (villages.length) {
        found = await nearest(villages.map((village) => ({ district, village })), lat, lon);
        approximate = true;
      }
    } else {
      if (hasVillageName) {
        let failed = 0;
        const scanned = await inBatches(districts, SCAN_CONCURRENCY, async (item) => {
          try {
            return { district: item, villages: await regions('village', item.id) };
          } catch {
            failed += 1;
            return { district: item, villages: [] as Region[] };
          }
        });
        if (districts.length > 0 && failed === districts.length) throw upstreamDown();
        const pick = (near: boolean) => scanned.flatMap(({ district: item, villages }) =>
          matchAll(villages, villageNames, near).map((village) => ({ district: item, village })));
        const candidates = pick(false);
        const chosen = candidates.length ? candidates : pick(true);
        if (chosen.length) found = await nearest(chosen, lat, lon);
      }
      if (!found) {
        try {
          const broader = await reverseGeocode(lat, lon, 12);
          const z12District = broader?.address ? pickDistrict(districts, regencyPlain, broader.address) : undefined;
          if (z12District) {
            const villages = await regions('village', z12District.id);
            if (villages.length) {
              found = await nearest(villages.map((village) => ({ district: z12District, village })), lat, lon);
              approximate = true;
            }
          }
        } catch { /* fallback zoom=12 bersifat opsional */ }
      }
      if (!found && !hasRawVillage && districts.length) {
        const sample = await inBatches(districts.slice(0, MAX_CANDIDATES), SCAN_CONCURRENCY, async (item) => {
          try {
            const villages = await regions('village', item.id);
            return villages[0] ? { district: item, village: villages[0] } : null;
          } catch { return null; }
        });
        const reps = sample.filter((item): item is Found => item !== null);
        if (reps.length) {
          found = await nearest(reps, lat, lon);
          approximate = true;
        }
      }
    }
    if (!found?.village.adm4) throw notFound();
    return {
      adm4: found.village.adm4,
      province: province.name,
      regency: regency.name,
      district: found.district.name,
      village: found.village.name,
      approximate,
    };
  }

  return { regions, locate, forecast };
}

export type WeatherService = ReturnType<typeof createWeatherService>;
