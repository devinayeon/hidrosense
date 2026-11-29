import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/core/app_resume.dart';

void main() {
  testWidgets(
    'resume hanya memuat ulang setelah benar-benar dari latar, maksimal sekali per 60 detik',
    (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      var now = DateTime.utc(2026, 10, 9, 17);
      var refresh = 0;
      var resume = 0;
      final refresher = AppResumeRefresher(
        clock: () => now,
        onRefresh: () => refresh++,
        onResume: () => resume++,
      );
      addTearDown(refresher.dispose);

      void keLatar() {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      }

      void kembaliDariLatar() {
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
      }

      // Buka lalu tutup laci notifikasi: inactive -> resumed tanpa paused.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(refresh, 0, reason: 'laci notifikasi tidak boleh memuat ulang');
      expect(resume, 0);

      // Kembali dari latar belakang sungguhan: sekali muat. Lewati 60 detik
      // sejak listener dibuat supaya throttle awal tidak menahannya.
      now = now.add(const Duration(seconds: 61));
      keLatar();
      kembaliDariLatar();
      await tester.pump();
      expect(refresh, 1);
      expect(resume, 1);

      // Kembali lagi dalam 60 detik: data tidak diambil ulang.
      now = now.add(const Duration(seconds: 30));
      keLatar();
      kembaliDariLatar();
      await tester.pump();
      expect(refresh, 1, reason: 'throttle 60 detik menahan muat ulang');
      expect(resume, 2, reason: 'onResume ringan tetap dipanggil');

      // Setelah lewat 60 detik: boleh memuat ulang lagi.
      now = now.add(const Duration(seconds: 31));
      keLatar();
      kembaliDariLatar();
      await tester.pump();
      expect(refresh, 2);
      expect(resume, 3);
    },
  );
}
