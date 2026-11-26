import 'dart:convert';

import 'package:camera/camera.dart';
import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:absensi_khaleedcoffe/app.dart';
import 'package:absensi_khaleedcoffe/core/api.dart';
import 'package:absensi_khaleedcoffe/fitur/absensi/halaman_pemindaian_wajah.dart';
import 'package:absensi_khaleedcoffe/fitur/absensi/halaman_validasi_lokasi.dart';

class _UnavailableCameraPlatform extends CameraPlatform {
  int calls = 0;

  @override
  Future<List<CameraDescription>> availableCameras() async {
    calls++;
    if (calls == 1) {
      throw CameraException('CameraAccessDenied', 'Access denied');
    }
    return [];
  }
}

class _AvailableCameraPlatform extends CameraPlatform {
  CameraDescription? selected;
  MediaSettings? settings;
  int opened = 0;
  int disposed = 0;

  @override
  Future<List<CameraDescription>> availableCameras() async => const [
    CameraDescription(
      name: 'back',
      lensDirection: CameraLensDirection.back,
      sensorOrientation: 0,
    ),
    CameraDescription(
      name: 'front',
      lensDirection: CameraLensDirection.front,
      sensorOrientation: 0,
    ),
  ];

  @override
  Future<int> createCameraWithSettings(
    CameraDescription cameraDescription,
    MediaSettings mediaSettings,
  ) async {
    selected = cameraDescription;
    settings = mediaSettings;
    opened++;
    return 1;
  }

  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() =>
      Stream.value(
        const DeviceOrientationChangedEvent(DeviceOrientation.portraitUp),
      );

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) =>
      Stream.value(
        CameraInitializedEvent(
          cameraId,
          640,
          480,
          ExposureMode.auto,
          true,
          FocusMode.auto,
          true,
        ),
      );

  @override
  Stream<CameraErrorEvent> onCameraError(int cameraId) => Stream.multi((_) {});

  @override
  Stream<CameraClosingEvent> onCameraClosing(int cameraId) =>
      Stream.multi((_) {});

  @override
  Future<void> initializeCamera(
    int cameraId, {
    ImageFormatGroup? imageFormatGroup,
  }) async {}

  @override
  Widget buildPreview(int cameraId) => const SizedBox();

  @override
  Future<void> dispose(int cameraId) async {
    disposed++;
  }
}

void main() {
  setUp(() async {
    Api.instance = Api(
      client: MockClient((request) async {
        final route = request.url.queryParameters['route'];
        if (route == 'login') {
          return http.Response(jsonEncode({'token': 'a' * 64}), 200);
        }
        if (route == 'profil') {
          return http.Response(
            jsonEncode({
              'data': {'nama': 'Pegawai Uji'},
            }),
            200,
          );
        }
        if (route == 'jadwal') {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 1,
                  'tanggal': '2026-11-24',
                  'nama': 'Giliran 1',
                  'jam_mulai': '08:00',
                  'jam_selesai': '16:00',
                },
              ],
            }),
            200,
          );
        }
        if (route == 'giliran') {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 2,
                  'nama': 'Giliran 2',
                  'jam_mulai': '16:00',
                  'jam_selesai': '00:00',
                },
              ],
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'data': []}), 200);
      }),
    );
    await Api.instance.login('test', 'test');
  });
  testWidgets('absensi blocks face scan until location is valid', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const AplikasiAbsensiKhaleed());

    await tester.tap(find.text('Absensi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Validasi lokasi'), findsOneWidget);
    expect(find.text('Pastikan lokasi Anda'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.byType(CircleLayer), findsOneWidget);
    expect(find.byType(MarkerLayer), findsOneWidget);
    expect(find.byType(RichAttributionWidget), findsOneWidget);
    final circleLayer = tester.widget<CircleLayer>(find.byType(CircleLayer));
    final markerLayer = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
    expect(circleLayer.circles, hasLength(2));
    expect(circleLayer.circles.every((circle) => circle.radius == 15), isTrue);
    expect(markerLayer.markers, hasLength(2));
    final continueButton = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Lanjutkan Pemindaian Wajah'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(continueButton.onPressed, isNull);
    expect(
      circleLayer.circles.any(
        (circle) =>
            circle.point.latitude == -7.300023 &&
            circle.point.longitude == 112.767572,
      ),
      isTrue,
    );
    expect(
      markerLayer.markers.any(
        (marker) =>
            marker.point.latitude == -7.300023 &&
            marker.point.longitude == 112.767572,
      ),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  for (final (label, latitude, longitude, accuracy, allowed) in [
    ('Toko 1 inside', -7.255681, 112.734909, 5.0, true),
    ('Toko 1 outside', -7.255645, 112.734909, 5.0, false),
    ('Toko 2 inside', -7.299915, 112.767572, 5.0, true),
    ('Toko 2 outside', -7.299879, 112.767572, 5.0, false),
    ('Toko 1 outside with poor accuracy', -7.255645, 112.734909, 151.0, false),
    ('Toko 2 outside with poor accuracy', -7.299879, 112.767572, 151.0, false),
  ]) {
    testWidgets('15 meter absensi radius: $label', (tester) async {
      const channel = MethodChannel('flutter.baseflow.com/geolocator');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            switch (call.method) {
              case 'isLocationServiceEnabled':
                return true;
              case 'checkPermission':
                return 2;
              case 'getCurrentPosition':
                return {
                  'latitude': latitude,
                  'longitude': longitude,
                  'accuracy': accuracy,
                  'timestamp': 0,
                };
              default:
                throw MissingPluginException(
                  'Unexpected method ${call.method}',
                );
            }
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: HalamanValidasiLokasi())),
      );
      await tester.pump();
      await tester.pump();
      final button = tester.widget<FilledButton>(
        find.ancestor(
          of: find.text('Lanjutkan Pemindaian Wajah'),
          matching: find.byType(FilledButton),
        ),
      );
      expect(button.onPressed != null, allowed);
      expect(
        find.text(
          allowed ? 'Anda berada dalam radius' : 'Anda di luar radius absensi',
        ),
        findsOneWidget,
      );
      if (!allowed) {
        expect(find.textContaining('batas absensi 15 meter'), findsOneWidget);
      }
    });
  }

  testWidgets('in-radius location opens face scan despite poor GPS accuracy', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const channel = MethodChannel('flutter.baseflow.com/geolocator');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          switch (call.method) {
            case 'isLocationServiceEnabled':
              return true;
            case 'checkPermission':
              return 2;
            case 'getCurrentPosition':
              return {
                'latitude': -7.299969,
                'longitude': 112.767572,
                'accuracy': 151.0,
                'timestamp': 0,
              };
            default:
              throw MissingPluginException('Unexpected method ${call.method}');
          }
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: HalamanValidasiLokasi())),
    );
    await tester.pump();
    await tester.pump();
    final continueButton = find.ancestor(
      of: find.text('Lanjutkan Pemindaian Wajah'),
      matching: find.byType(FilledButton),
    );
    expect(find.text('Anda berada dalam radius'), findsOneWidget);
    expect(find.text('Akurasi GPS'), findsNothing);
    expect(tester.widget<FilledButton>(continueButton).onPressed, isNotNull);
    await tester.tap(continueButton);
    await tester.pumpAndSettle();
    expect(find.text('Pemindaian Wajah'), findsOneWidget);
  });

  testWidgets('face camera reports denied permission and allows retry', (
    WidgetTester tester,
  ) async {
    final original = CameraPlatform.instance;
    final camera = _UnavailableCameraPlatform();
    CameraPlatform.instance = camera;
    addTearDown(() => CameraPlatform.instance = original);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: HalamanPemindaianWajah())),
    );

    await tester.tap(find.byIcon(Icons.face_retouching_natural).at(1));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('Izin kamera ditolak'), findsOneWidget);
    await tester.tap(find.text('Coba buka kamera lagi'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Kamera tidak ditemukan pada perangkat.'), findsOneWidget);
    expect(camera.calls, 2);
  });

  testWidgets('face camera opens front camera without audio and releases it', (
    tester,
  ) async {
    final original = CameraPlatform.instance;
    final camera = _AvailableCameraPlatform();
    CameraPlatform.instance = camera;
    addTearDown(() => CameraPlatform.instance = original);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: HalamanPemindaianWajah())),
    );
    await tester.tap(find.text('Mulai Pemindaian Wajah'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(camera.selected?.name, 'front');
    expect(camera.settings?.enableAudio, isFalse);
    expect(find.byType(CameraPreview), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(camera.disposed, 1);
    expect(find.byType(CameraPreview), findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(camera.opened, 2);
    expect(find.byType(CameraPreview), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(camera.disposed, 2);
  });

  testWidgets('beranda opens the shift schedule', (WidgetTester tester) async {
    await tester.pumpWidget(const AplikasiAbsensiKhaleed());

    await tester.scrollUntilVisible(
      find.text('Jadwal Kerja'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Jadwal Kerja'));
    await tester.pumpAndSettle();

    expect(find.text('2026-11-24 · Giliran 1'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Ubah Giliran Kerja'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Ubah Giliran Kerja'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('beranda opens persetujuan and izin request screens', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const AplikasiAbsensiKhaleed());

    expect(find.text('Akses cepat'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Persetujuan'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Persetujuan'));
    await tester.pumpAndSettle();
    expect(find.text('Persetujuan'), findsOneWidget);
    expect(find.text('Belum ada data.'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Izin Tidak Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Ajukan izin'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('peringatan screen opens without widget errors', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const AplikasiAbsensiKhaleed());

    await tester.scrollUntilVisible(
      find.text('Surat Peringatan'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Surat Peringatan').first);
    await tester.pumpAndSettle();

    expect(find.text('Belum ada data.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bottom navigasi opens absensi history and profil', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const AplikasiAbsensiKhaleed());

    await tester.tap(find.text('Riwayat').last);
    await tester.pumpAndSettle();
    expect(find.text('Belum ada data.'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Profil').last);
    await tester.pumpAndSettle();
    expect(find.text('Nomor pegawai'), findsOneWidget);
  });

  testWidgets('shift request uses available database schedules and shifts', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const AplikasiAbsensiKhaleed());

    await tester.scrollUntilVisible(
      find.text('Jadwal Kerja'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Jadwal Kerja'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Ubah Giliran Kerja'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Ubah Giliran Kerja'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Jadwal kerja'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2026-11-24 · Giliran 1').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Giliran pengganti'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Giliran 2 · 16:00 - 00:00').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).last,
      'Ada keperluan keluarga.',
    );
    await tester.scrollUntilVisible(
      find.text('Kirim Permintaan'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Kirim Permintaan'));
    await tester.pumpAndSettle();

    expect(
      find.text('Pengajuan perubahan jadwal berhasil dikirim.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
