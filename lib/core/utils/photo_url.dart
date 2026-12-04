import '../constants/app_constants.dart';

/// Convierte la URL de una foto en una absoluta que el navegador pueda usar.
///
/// El backend devuelve rutas relativas ("/api/photo?url=…") para las fotos
/// cuyo servidor de origen no manda cabecera CORS: Flutter web pinta las
/// imagenes en un canvas y sin esa cabecera quedan en blanco, aunque en
/// Android se vean bien. Se envia relativa porque el backend no conoce su
/// propia URL publica, asi que es el cliente quien la completa.
String? resolvePhotoUrl(String? url) {
  final value = url?.trim();
  if (value == null || value.isEmpty) return null;
  if (value.startsWith('http://') || value.startsWith('https://')) {
    return value;
  }

  final base = AppConstants.apiBaseUrl;
  if (value.startsWith('/')) return '$base$value';
  return '$base/$value';
}
