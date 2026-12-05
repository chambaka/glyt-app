import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:golyt/api.dart';
import 'package:golyt/main.dart';
import 'package:golyt/session.dart';

class _GpsOff extends GeolocatorPlatform {
  @override
  Future<bool> isLocationServiceEnabled() async => false;
}

class _DeliveryApi extends Api {
  _DeliveryApi() : super(baseUrl: 'http://example.test');
  String status = 'ASSIGNED';
  Object? failure;

  @override
  Future<dynamic> get(String path) async {
    expect(path, '/api/v1/deliveries/mine');
    return [
      {
        'id': 42,
        'bagId': 7,
        'bagCode': 'BG-7',
        'hotel': 'Hotel Z',
        'status': status,
      },
    ];
  }

  @override
  Future<dynamic> post(String path, [Object? body]) async {
    expect(path, '/api/v1/deliveries/42/fail');
    failure = body;
    status = 'FAILED';
    return {};
  }
}

void main() {
  testWidgets('driver sees own assignment and can report failure without GPS', (
    tester,
  ) async {
    final platform = GeolocatorPlatform.instance;
    GeolocatorPlatform.instance = _GpsOff();
    addTearDown(() => GeolocatorPlatform.instance = platform);
    final api = _DeliveryApi();
    final session = Session()
      ..token = 'test'
      ..user = {'role': 'DRIVER'}
      ..api = api;
    await tester.pumpWidget(
      AppScope(
        session: session,
        child: const MaterialApp(home: Gate()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('BG-7 · Hotel Z'), findsOneWidget);
    expect(find.text('Start transit'), findsOneWidget);
    await tester.tap(find.text('Report failed delivery'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Hotel closed');
    await tester.tap(find.text('Report'));
    await tester.pumpAndSettle();
    expect(api.failure, {'reason': 'Hotel closed'});
    expect(find.text('FAILED'), findsOneWidget);
    expect(find.text('Start transit'), findsNothing);
  });
}
