import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Restore levels.dart from VM Service', () async {
    final client = HttpClient();
    final uri = Uri.parse('http://127.0.0.1:51637/1weyj_O7p5E=/');

    Future<Map<String, dynamic>?> postRpc(String method, [Map<String, dynamic>? params]) async {
      try {
        final request = await client.postUrl(uri);
        request.headers.contentType = ContentType.json;
        final body = {
          'jsonrpc': '2.0',
          'method': method,
          'params': params ?? {},
          'id': '1',
        };
        request.write(jsonEncode(body));
        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();
        final json = jsonDecode(responseBody) as Map<String, dynamic>;
        return json['result'] as Map<String, dynamic>?;
      } catch (e) {
        print('Error in RPC $method: $e');
        return null;
      }
    }

    print('Fetching VM...');
    final vm = await postRpc('getVM');
    if (vm == null) return;

    final isolates = vm['isolates'] as List<dynamic>;
    final isolateId = isolates[0]['id'] as String;
    print('Found Isolate ID: $isolateId');

    final isolate = await postRpc('getIsolate', {'isolateId': isolateId});
    if (isolate == null) return;

    final libraries = isolate['libraries'] as List<dynamic>;
    String? libId;
    for (final lib in libraries) {
      final libUri = lib['uri'] as String;
      if (libUri.contains('levels.dart')) {
        libId = lib['id'] as String;
        print('Found library ID: $libId for $libUri');
        break;
      }
    }

    if (libId == null) {
      print('Library levels.dart not found.');
      return;
    }

    final library = await postRpc('getObject', {'isolateId': isolateId, 'objectId': libId});
    if (library == null) return;

    final scripts = library['scripts'] as List<dynamic>;
    final scriptId = scripts[0]['id'] as String;
    print('Found script ID: $scriptId');

    final script = await postRpc('getObject', {'isolateId': isolateId, 'objectId': scriptId});
    if (script == null) return;

    final source = script['source'] as String?;
    if (source != null) {
      print('Retrieved source code successfully!');
      final file = File('lib/data/levels.dart');
      await file.writeAsString(source);
      print('Wrote levels.dart successfully!');
    } else {
      print('Source code is null in script.');
    }
  });
}
