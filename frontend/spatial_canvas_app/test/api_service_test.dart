import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:spatial_canvas_app/services/api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => dotenv.load(fileName: '.env'));

  /// Runs the health check against [codes]; the last one repeats.
  Future<(bool, int)> check(List<int> codes) async {
    var calls = 0;
    final client = MockClient((_) async {
      final code = codes[calls < codes.length ? calls : codes.length - 1];
      calls++;
      return http.Response('', code);
    });
    final healthy = await http.runWithClient(
      () => ApiService.checkHealth(maxAttempts: 3, retryDelay: Duration.zero),
      () => client,
    );
    return (healthy, calls);
  }

  test('keeps trying while the server wakes up', () async {
    expect(await check([503, 503, 200]), (true, 3));
  });

  test('gives up after the last attempt', () async {
    expect(await check([503]), (false, 3));
  });

  test('does not retry other errors', () async {
    expect(await check([500]), (false, 1));
  });
}
