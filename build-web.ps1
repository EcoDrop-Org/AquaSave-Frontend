# Compila la app web con el client ID de Google (US03).
# El ID de cliente OAuth no es secreto: viaja al navegador en cada login.
# El client SECRET nunca va aqui ni en el repo.

$WebClientId = "462652371087-a6gv2n59qsequ9njb3upckr5i6jeg2va.apps.googleusercontent.com"
$ApiBaseUrl  = "https://aquasave-backend.onrender.com"

flutter build web --release `
  --dart-define=GOOGLE_CLIENT_ID=$WebClientId `
  --dart-define=API_BASE_URL=$ApiBaseUrl

Write-Host ""
Write-Host "Listo. Para publicar:  firebase deploy --only hosting"
