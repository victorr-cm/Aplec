import '../services/api_service.dart';

/// Resolves event image URLs from the API for network image widgets.
///
/// Handles relative `/media/...` paths and rewrites localhost hosts to match
/// [ApiService.baseUrl] (e.g. emulator `10.0.2.2`).
String resolveMediaUrl(String? url) {
  if (url == null) return '';

  final trimmed = url.trim();
  if (trimmed.isEmpty) return '';
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return _rewriteHostIfNeeded(trimmed);
  }

  final origin = ApiService.baseUrl.replaceFirst(RegExp(r'/api/?$'), '');
  final path = trimmed.startsWith('/') ? trimmed : '/$trimmed';
  return '$origin$path';
}

String _rewriteHostIfNeeded(String absolute) {
  try {
    final apiUri = Uri.parse(ApiService.baseUrl);
    final imgUri = Uri.parse(absolute);
    if (imgUri.host == '127.0.0.1' || imgUri.host == 'localhost') {
      return imgUri.replace(host: apiUri.host, port: apiUri.port).toString();
    }
  } catch (_) {
    return absolute;
  }
  return absolute;
}
