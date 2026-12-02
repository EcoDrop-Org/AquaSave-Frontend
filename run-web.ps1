# Levanta la app en modo desarrollo CON el client ID de Google (US03).
#
# Sin estos --dart-define el boton de Google no aparece: GoogleAuthService
# .isConfigured queda en false y la seccion se oculta a proposito, porque
# tocarla sin client ID solo daria un error.
#
# El puerto 8080 debe coincidir con los "Origenes autorizados de JavaScript"
# del cliente OAuth web, o Google rechaza el login.

$WebClientId = "462652371087-a6gv2n59qsequ9njb3upckr5i6jeg2va.apps.googleusercontent.com"
$ApiBaseUrl  = "https://aquasave-backend.onrender.com"

flutter run -d chrome --web-port=8080 `
  --dart-define=GOOGLE_CLIENT_ID=$WebClientId `
  --dart-define=API_BASE_URL=$ApiBaseUrl
