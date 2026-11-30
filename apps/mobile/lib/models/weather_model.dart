class TindakanRekomendasi {
  final String judul;
  final String deskripsi;
  final String alasan;
  final String labelTag; // Contoh: "Penting", "Rutin"
  final bool isPenting;

  /// Derajat kebenaran aturan fuzzy 0..1; null untuk tindakan rutin tanpa pemicu cuaca.
  final double? derajat;

  const TindakanRekomendasi({
    required this.judul,
    required this.deskripsi,
    required this.alasan,
    required this.labelTag,
    this.isPenting = false,
    this.derajat,
  });
}

class PrakiraanHarian {
  final String waktu; // Contoh: "Hari Ini • 25 Okt 2026"
  final String status; // Kondisi dominan, contoh: "Hujan Ringan"
  final int suhu; // Suhu maksimum harian, contoh: 29
  final String ringkasanSaran;
  final List<TindakanRekomendasi> rekomendasiList;

  const PrakiraanHarian({
    required this.waktu,
    required this.status,
    required this.suhu,
    required this.ringkasanSaran,
    required this.rekomendasiList,
  });
}

/// Prakiraan yang datang dari backend saat BMKG tidak terjangkau langsung
/// dari HP.
///
/// [fetchedAt] adalah waktu server mengambil data dari BMKG (bukan waktu HP
/// memintanya), dan [stale] menandai cache terakhir yang dipakai karena BMKG
/// sedang gangguan. Keduanya dipakai supaya label "Diperbarui" tidak
/// menampilkan data berumur beberapa jam sebagai baru saja diambil.
class ServerForecast {
  const ServerForecast({
    required this.body,
    this.stale = false,
    this.fetchedAt,
  });

  final Map<String, dynamic> body;
  final bool stale;
  final DateTime? fetchedAt;
}

class WeatherData {
  final String lokasi;
  final String kota;
  final String sumber;
  final int suhu;
  final String statusSuhu;
  final int kelembapan;
  final String statusKelembapan;
  final String curahHujan;
  final String estimasiHujan;
  final int kecepatanAngin;
  final String arahAngin;
  final List<PrakiraanHarian> prakiraanHarian;
  final String lastUpdated;

  /// Prakiraan dari cache server saat BMKG tidak terjangkau; angkanya bisa
  /// sudah berubah dan UI menandainya.
  final bool stale;

  const WeatherData({
    required this.lokasi,
    required this.kota,
    required this.sumber,
    required this.suhu,
    required this.statusSuhu,
    required this.kelembapan,
    required this.statusKelembapan,
    required this.curahHujan,
    required this.estimasiHujan,
    required this.kecepatanAngin,
    required this.arahAngin,
    required this.prakiraanHarian,
    required this.lastUpdated,
    this.stale = false,
  });
}
