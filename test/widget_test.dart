import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tokokita/bloc/logout_bloc.dart';
import 'package:tokokita/helpers/api.dart';
import 'package:tokokita/helpers/api_url.dart';
import 'package:tokokita/helpers/app_exception.dart';
import 'package:tokokita/helpers/user_info.dart';
import 'package:tokokita/main.dart';
import 'package:tokokita/model/login.dart';
import 'package:tokokita/model/produk.dart';
import 'package:tokokita/model/registrasi.dart';
import 'package:tokokita/ui/login_page.dart';
import 'package:tokokita/ui/produk_detail.dart';
import 'package:tokokita/ui/produk_form.dart';
import 'package:tokokita/ui/produk_page.dart';
import 'package:tokokita/ui/registrasi_page.dart';
import 'package:tokokita/widget/success_dialog.dart';
import 'package:tokokita/widget/warning_dialog.dart';

void main() {
  group('AppException', () {
    test('subclasses format prefix and message correctly', () {
      expect(AppException('detail', 'Prefix: ').toString(), 'Prefix: detail');
      expect(
        FetchDataException('No Internet connection').toString(),
        'Error During Communication: No Internet connection',
      );
      expect(
        BadRequestException('Bad payload').toString(),
        'Invalid Request: Bad payload',
      );
      expect(
        UnauthorisedException('Token expired').toString(),
        'Unauthorised: Token expired',
      );
      expect(
        UnprocessableEntityException('Validation failed').toString(),
        'Unprocessable Entity: Validation failed',
      );
      expect(
        InvalidInputException('Invalid email').toString(),
        'Invalid Input: Invalid email',
      );
    });
  });

  group('ApiUrl', () {
    test('constructs all REST API endpoints correctly', () {
      expect(ApiUrl.baseUrl, 'http://10.0.2.2/toko-api/public');
      expect(ApiUrl.registrasi, 'http://10.0.2.2/toko-api/public/registrasi');
      expect(ApiUrl.login, 'http://10.0.2.2/toko-api/public/login');
      expect(ApiUrl.listProduk, 'http://10.0.2.2/toko-api/public/produk');
      expect(ApiUrl.createProduk, 'http://10.0.2.2/toko-api/public/produk');
      expect(
        ApiUrl.updateProduk(7),
        'http://10.0.2.2/toko-api/public/produk/7/update',
      );
      expect(ApiUrl.showProduk(7), 'http://10.0.2.2/toko-api/public/produk/7');
      expect(
        ApiUrl.deleteProduk(7),
        'http://10.0.2.2/toko-api/public/produk/7',
      );
    });
  });

  group('UserInfo & LogoutBloc', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('persists token and userID then clears on logout', () async {
      final userInfo = UserInfo();
      expect(await userInfo.getToken(), isNull);
      expect(await userInfo.getUserID(), isNull);

      await userInfo.setToken('abc123token');
      await userInfo.setUserID(42);

      expect(await userInfo.getToken(), 'abc123token');
      expect(await userInfo.getUserID(), 42);

      await userInfo.logout();
      expect(await userInfo.getToken(), isNull);
      expect(await userInfo.getUserID(), isNull);
    });

    test('LogoutBloc clears stored session', () async {
      await UserInfo().setToken('session_token');
      await UserInfo().setUserID(10);

      await LogoutBloc.logout();

      expect(await UserInfo().getToken(), isNull);
      expect(await UserInfo().getUserID(), isNull);
    });
  });

  group('Api helper', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({'token': 'secret-token'});
    });

    test('sends Bearer token for GET, POST, PUT, DELETE', () async {
      final recorded = <String, String?>{};
      final client = MockClient((request) async {
        recorded[request.method] =
            request.headers[HttpHeaders.authorizationHeader];
        return http.Response('{"code":200,"status":true,"data":[]}', 200);
      });

      final api = Api(client: client);
      await api.get(ApiUrl.listProduk);
      await api.post(ApiUrl.createProduk, {'kode_produk': 'A01'});
      await api.put(ApiUrl.showProduk(1), {'kode_produk': 'A01'});
      await api.delete(ApiUrl.deleteProduk(1));

      expect(recorded['GET'], 'Bearer secret-token');
      expect(recorded['POST'], 'Bearer secret-token');
      expect(recorded['PUT'], 'Bearer secret-token');
      expect(recorded['DELETE'], 'Bearer secret-token');
    });

    test('maps HTTP error status codes to AppException subclasses', () async {
      Future<void> expectStatus(int statusCode, Matcher matcher) async {
        final client = MockClient(
          (_) async => http.Response('error body', statusCode),
        );
        await expectLater(Api(client: client).get(ApiUrl.listProduk), matcher);
      }

      await expectStatus(400, throwsA(isA<BadRequestException>()));
      await expectStatus(401, throwsA(isA<UnauthorisedException>()));
      await expectStatus(403, throwsA(isA<UnauthorisedException>()));
      await expectStatus(422, throwsA(isA<InvalidInputException>()));
      await expectStatus(500, throwsA(isA<FetchDataException>()));
    });
  });

  group('Models fromJson', () {
    test('Registrasi.fromJson parses int and String codes', () {
      final r1 = Registrasi.fromJson({
        'code': 200,
        'status': true,
        'data': 'Registrasi Berhasil',
      });
      expect(r1.code, 200);
      expect(r1.status, isTrue);
      expect(r1.data, 'Registrasi Berhasil');

      final r2 = Registrasi.fromJson({
        'code': '200',
        'status': true,
        'data': 'OK',
      });
      expect(r2.code, 200);
      expect(r2.status, isTrue);
      expect(r2.data, 'OK');
    });

    test('Login.fromJson parses success and failure responses', () {
      final successInt = Login.fromJson({
        'code': 200,
        'status': true,
        'data': {
          'token': 'tok-123',
          'user': {'id': 5, 'email': 'admin@admin.com'},
        },
      });
      expect(successInt.code, 200);
      expect(successInt.status, isTrue);
      expect(successInt.token, 'tok-123');
      expect(successInt.userID, 5);
      expect(successInt.userEmail, 'admin@admin.com');

      final successString = Login.fromJson({
        'code': '200',
        'status': true,
        'data': {
          'token': 'tok-456',
          'user': {'id': '9', 'email': 'user@toko.id'},
        },
      });
      expect(successString.code, 200);
      expect(successString.userID, 9);
      expect(successString.userEmail, 'user@toko.id');

      final failed = Login.fromJson({
        'code': 400,
        'status': false,
        'data': 'Password tidak valid',
      });
      expect(failed.code, 400);
      expect(failed.status, isFalse);
      expect(failed.token, isNull);
      expect(failed.userID, isNull);
    });

    test('Produk.fromJson parses int and String id/harga values', () {
      final pInt = Produk.fromJson({
        'id': 1,
        'kode_produk': 'A001',
        'nama_produk': 'Kamera',
        'harga': 5000000,
      });
      expect(pInt.id, 1);
      expect(pInt.kodeProduk, 'A001');
      expect(pInt.namaProduk, 'Kamera');
      expect(pInt.hargaProduk, 5000000);

      final pStr = Produk.fromJson({
        'id': '12',
        'kode_produk': 'B002',
        'nama_produk': 'Kulkas',
        'harga': '2500000',
      });
      expect(pStr.id, 12);
      expect(pStr.kodeProduk, 'B002');
      expect(pStr.namaProduk, 'Kulkas');
      expect(pStr.hargaProduk, 2500000);
    });
  });

  group('Common Dialog Widgets', () {
    testWidgets('SuccessDialog renders and invokes okClick callback', (
      WidgetTester tester,
    ) async {
      bool clicked = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (_) => SuccessDialog(
                    description: 'Registrasi berhasil, silahkan login',
                    okClick: () => clicked = true,
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('SUKSES'), findsOneWidget);
      expect(find.text('Registrasi berhasil, silahkan login'), findsOneWidget);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(clicked, isTrue);
      expect(find.text('SUKSES'), findsNothing);
    });

    testWidgets('WarningDialog renders and handles optional okClick safely', (
      WidgetTester tester,
    ) async {
      bool clicked = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Column(
              children: [
                ElevatedButton(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) => WarningDialog(
                        description: 'Login gagal, silahkan coba lagi',
                        okClick: () => clicked = true,
                      ),
                    );
                  },
                  child: const Text('WithCallback'),
                ),
                ElevatedButton(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) => const WarningDialog(
                        description: 'Simpan gagal, silahkan coba lagi',
                      ),
                    );
                  },
                  child: const Text('WithoutCallback'),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('WithCallback'));
      await tester.pumpAndSettle();
      expect(find.text('GAGAL'), findsOneWidget);
      expect(find.text('Login gagal, silahkan coba lagi'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(clicked, isTrue);

      await tester.tap(find.text('WithoutCallback'));
      await tester.pumpAndSettle();
      expect(find.text('Simpan gagal, silahkan coba lagi'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('GAGAL'), findsNothing);
    });
  });

  group('UI Smoke & Interaction Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets('MyApp routes to LoginPage when unauthenticated', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.widgetWithText(AppBar, 'Login'), findsOneWidget);
    });

    testWidgets('LoginPage validates empty fields and opens RegistrasiPage', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: LoginPage()));

      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pump();

      expect(find.text('Email harus diisi'), findsOneWidget);
      expect(find.text('Password harus diisi'), findsOneWidget);

      await tester.tap(find.text('Registrasi'));
      await tester.pumpAndSettle();

      expect(find.byType(RegistrasiPage), findsOneWidget);
    });

    testWidgets('RegistrasiPage validates nama, email, password, konfirmasi', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: RegistrasiPage()));

      // Empty submit
      await tester.tap(find.widgetWithText(ElevatedButton, 'Registrasi'));
      await tester.pump();

      expect(find.text('Nama harus diisi minimal 3 karakter'), findsOneWidget);
      expect(find.text('Email harus diisi'), findsOneWidget);
      expect(
        find.text('Password harus diisi minimal 6 karakter'),
        findsOneWidget,
      );

      // Invalid email & mismatched confirmation password
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Hanif');
      await tester.enterText(fields.at(1), 'bukan-email');
      await tester.enterText(fields.at(2), '123456');
      await tester.enterText(fields.at(3), '654321');

      await tester.tap(find.widgetWithText(ElevatedButton, 'Registrasi'));
      await tester.pump();

      expect(find.text('Email tidak valid'), findsOneWidget);
      expect(find.text('Konfirmasi Password tidak sama'), findsOneWidget);
    });

    testWidgets('ProdukForm renders add mode and validates empty inputs', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: ProdukForm()));

      expect(find.text('TAMBAH PRODUK'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'SIMPAN'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, 'SIMPAN'));
      await tester.pump();

      expect(find.text('Kode Produk harus diisi'), findsOneWidget);
      expect(find.text('Nama Produk harus diisi'), findsOneWidget);
      expect(find.text('Harga harus diisi'), findsOneWidget);
    });

    testWidgets('ProdukForm renders edit mode with pre-populated values', (
      WidgetTester tester,
    ) async {
      final produk = Produk(
        id: 1,
        kodeProduk: 'A001',
        namaProduk: 'Kamera',
        hargaProduk: 5000000,
      );
      await tester.pumpWidget(MaterialApp(home: ProdukForm(produk: produk)));

      expect(find.text('UBAH PRODUK'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'UBAH'), findsOneWidget);
      expect(find.text('A001'), findsOneWidget);
      expect(find.text('Kamera'), findsOneWidget);
      expect(find.text('5000000'), findsOneWidget);
    });

    testWidgets('ProdukDetail renders details and delete confirmation dialog', (
      WidgetTester tester,
    ) async {
      final produk = Produk(
        id: 2,
        kodeProduk: 'A002',
        namaProduk: 'Kulkas',
        hargaProduk: 2500000,
      );
      await tester.pumpWidget(MaterialApp(home: ProdukDetail(produk: produk)));

      expect(find.text('Detail Produk'), findsOneWidget);
      expect(find.text('Kode : A002'), findsOneWidget);
      expect(find.text('Nama : Kulkas'), findsOneWidget);
      expect(find.text('Harga : Rp. 2500000'), findsOneWidget);
      expect(find.text('EDIT'), findsOneWidget);
      expect(find.text('DELETE'), findsOneWidget);

      // Open delete confirmation dialog and cancel
      await tester.tap(find.text('DELETE'));
      await tester.pumpAndSettle();

      expect(find.text('Yakin ingin menghapus data ini?'), findsOneWidget);
      expect(find.text('Ya'), findsOneWidget);
      expect(find.text('Batal'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.text('Yakin ingin menghapus data ini?'), findsNothing);

      // Tap EDIT to open ProdukForm in update mode
      await tester.tap(find.text('EDIT'));
      await tester.pumpAndSettle();
      expect(find.byType(ProdukForm), findsOneWidget);
      expect(find.text('UBAH PRODUK'), findsOneWidget);
    });

    testWidgets('ListProduk renders items and opens ProdukDetail on tap', (
      WidgetTester tester,
    ) async {
      final items = [
        Produk(
          id: 1,
          kodeProduk: 'A001',
          namaProduk: 'Kamera',
          hargaProduk: 5000000,
        ),
        Produk(
          id: 2,
          kodeProduk: 'A002',
          namaProduk: 'Kulkas',
          hargaProduk: 2500000,
        ),
      ];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ListProduk(list: items)),
        ),
      );

      expect(find.text('Kamera'), findsOneWidget);
      expect(find.text('5000000'), findsOneWidget);
      expect(find.text('Kulkas'), findsOneWidget);

      await tester.tap(find.text('Kamera'));
      await tester.pumpAndSettle();

      expect(find.byType(ProdukDetail), findsOneWidget);
      expect(find.text('Kode : A001'), findsOneWidget);
    });
  });
}
