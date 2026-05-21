import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aplec/utils/media_url.dart';

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://10.0.2.2:8001/api');
  });

  test('resolveMediaUrl prefixes relative /media paths with API origin', () {
    expect(
      resolveMediaUrl('/media/eventos/photo.jpg'),
      'http://10.0.2.2:8001/media/eventos/photo.jpg',
    );
  });

  test('resolveMediaUrl rewrites localhost host to API host', () {
    expect(
      resolveMediaUrl('http://127.0.0.1:8001/media/eventos/x.jpg'),
      'http://10.0.2.2:8001/media/eventos/x.jpg',
    );
  });

  test('resolveMediaUrl returns empty for null or blank', () {
    expect(resolveMediaUrl(null), '');
    expect(resolveMediaUrl(''), '');
    expect(resolveMediaUrl('   '), '');
  });
}
