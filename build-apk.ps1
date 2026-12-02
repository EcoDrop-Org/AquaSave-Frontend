# Compila el APK de Android con los dos client IDs (US03).
#
# El SHA-1 registrado en Google es el del keystore de DEBUG de esta maquina,
# asi que el login con Google solo funciona en un APK compilado aqui. Para un
# APK de release hay que registrar tambien el SHA-1 de ese keystore.

$WebClientId     = "462652371087-a6gv2n59qsequ9njb3upckr5i6jeg2va.apps.googleusercontent.com"
$AndroidClientId = "462652371087-18gbd482gshhufeqeonmenb7ee2k97km.apps.googleusercontent.com"
$ApiBaseUrl      = "https://aquasave-backend.onrender.com"

flutter build apk --debug `
  --dart-define=GOOGLE_CLIENT_ID=$WebClientId `
  --dart-define=GOOGLE_ANDROID_CLIENT_ID=$AndroidClientId `
  --dart-define=API_BASE_URL=$ApiBaseUrl

Write-Host ""
Write-Host "APK en: build\app\outputs\flutter-apk\app-debug.apk"
