# Agua App

<p align="center">
	<img src="assets/app_icon.png" alt="Logo" height="96" />
</p>

<p align="center">
	<strong>Seguimiento de hidratación + recordatorios exactos + social progress.</strong><br/>
	Estilo minimal inspirado en iOS, construido con Flutter y Firebase.
</p>

<p align="center">
	<a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.x-blue?logo=flutter" /></a>
	<a href="https://firebase.google.com"><img src="https://img.shields.io/badge/Firebase-Auth/Firestore-orange?logo=firebase" /></a>
	<img src="https://img.shields.io/badge/Platform-Android%20|%20iOS%20|%20Web%20|%20Desktop-lightgrey" />
	<img src="https://img.shields.io/badge/License-MIT-green" />
	<img src="https://img.shields.io/badge/Status-Active-success" />
</p>

Aplicación Flutter profesional para seguimiento de hidratación (objetivo diario 2L), recordatorios exactos en Android y funciones sociales (perfil, amigos, progreso compartido). Pensada para mostrar buenas prácticas en tu portafolio.

## ✨ Características

- Registro de vasos y cálculo automático ajustando el último vaso para cerrar exactamente en 2L.
- Notificaciones exactas (AlarmManager + BroadcastReceiver nativo) y apertura de la app al tocar.
- Perfil con nombre y username único; edición de datos.
- Sistema de amigos: enviar solicitud por username, aceptar/declinar, ver consumo diario de amigos.
- Autenticación: Email/Contraseña y Google Sign-In.
- Tema Apple-like centralizado en `AppTheme`.
- Botón oficial "Continuar con Google" (paquete `sign_in_button`).

## 📦 Requisitos

- Flutter 3.x
- Dart >= 3.1.x
- Proyecto Firebase con Authentication (Email & Google) y Firestore.

## 🗂 Estructura principal

```
lib/
	main.dart                  # Bootstrap y AuthWrapper
	services/                  # AuthService, FirestoreService, NotificationService, SettingsService
	screens/                   # Login, Register, Home, Friends, Profile, Settings, Info, Navigation
	theme/                     # AppTheme (estilos y colores)
	utils/                     # Mapeo de errores amigables
android/                     # Configuración de firma, google-services.json
```

## 🔥 Configuración Firebase (Android)

1. Registrar app con el packageId (`applicationId` en `android/app/build.gradle`).
2. Descargar `google-services.json` y colocar en `android/app/`.
3. Habilitar proveedores: Email/Password y Google.
4. Agregar huellas SHA-1 y SHA-256 (debug y release). Re-descargar `google-services.json` tras cambios.

## 🔐 Firma (release)

Generar keystore (una vez):

```bash
keytool -genkey -v -keystore android/keystore.jks -alias agua_key -keyalg RSA -keysize 2048 -validity 10000
```

Archivo `android/key.properties` (NO subir):

```
storePassword=***
keyPassword=***
keyAlias=agua_key
storeFile=../keystore.jks
```

`build.gradle` ya referencia `signingConfigs.release`.

## 🛠 Comandos básicos

Instalar dependencias:

```bash
flutter pub get
```

Ejecutar en desarrollo:

```bash
flutter run
```

## 🚀 Build Release

APK:

```bash
flutter build apk --release
```

Salida: `build/app/outputs/flutter-apk/app-release.apk`

App Bundle (Play Store):

```bash
flutter build appbundle --release
```

Salida: `build/app/outputs/bundle/release/app-release.aab`

Instalar APK en dispositivo (si ADB en PATH):

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Alternativa (sin ADB en PATH):

```bash
flutter install --use-application-binary="build/app/outputs/flutter-apk/app-release.apk"
```

## 🔑 Google Sign-In

- Requiere huellas SHA agregadas en Firebase (debug y release).
- Tras cambios, reemplaza `google-services.json`.
- iOS: añadir `GoogleService-Info.plist` y URL Scheme (REVERSED_CLIENT_ID).

## 🛡 Reglas Firestore (resumen conceptual)

- `users/{uid}`: lectura/escritura por el dueño; username único.
- `friend_requests`: crear emisor, actualizar destinatario (aceptar/declinar), status.
- `users/{uid}/friends/{friendUid}`: creados en ambos usuarios al aceptar solicitud.
- `consumption/{uid_YYYY-MM-DD}`: consumo diario. Lectura propia y de amigos (para progreso compartido).

## 🔒 Seguridad

- `.gitignore` excluye keystores (`*.jks`, `*.keystore`), `key.properties`, `android/local.properties`, `jdk17/`.
- No subir el keystore ni contraseñas.

## 📚 Paquetes clave

- `firebase_core`, `firebase_auth`, `cloud_firestore`
- `provider` (gestión de estado)
- `flutter_local_notifications` + código nativo AlarmManager para exactitud
- `google_sign_in`, `sign_in_button`

## 🧭 Próximos pasos sugeridos

- Cambiar `applicationId` a dominio propio (ej: `com.tuempresa.agua`).
- Agregar pruebas unitarias/widget para servicios críticos.
- Activar `minifyEnabled` y `shrinkResources` con reglas de ofuscación al preparar publicación.

## 🧱 Arquitectura (alto nivel)

```
main.dart
	└─ AuthWrapper (decide: autenticado vs login)
			└─ HomeShell (BottomNavigation)
					├─ HomeScreen (consumo diario, añadir vaso)
					├─ FriendsScreen (solicitudes y progreso amigos)
					├─ ProfileScreen (datos usuario, username)
					└─ Settings / Info

services/
	├─ AuthService (email + Google, creación doc usuario)
	├─ FirestoreService (consumo, amigos, solicitudes)
	├─ NotificationService (canal nativo AlarmManager)
	└─ SettingsService (preferencias locales)

theme/ AppTheme (colores, tipografía)
utils/ error_messages.dart (mapeo seguro)
```

Principios aplicados:

- Separación de responsabilidades por capa.
- Acceso a Firestore encapsulado (evita lógica repetida en UI).
- Manejo de errores traducidos para UX consistente.
- Uso de Provider para reactvidad ligera.

## 🖼 Screenshots (placeholders)

Agrega tus capturas en `./screenshots/` y luego actualiza aquí:

| Login                      | Home                      | Amigos                       | Perfil                       |
| -------------------------- | ------------------------- | ---------------------------- | ---------------------------- |
| ![](screenshots/login.png) | ![](screenshots/home.png) | ![](screenshots/friends.png) | ![](screenshots/profile.png) |

## 🧪 Calidad y Buenas Prácticas

- Lints activadas (`flutter_lints`).
- Dependencias moderadas y justificadas.
- Errores de autenticación no exponen detalles internos.
- `.gitignore` robusto evita secretos y binarios pesados.

## 👐 Cómo Contribuir

1. Haz fork del repositorio.
2. Crea una rama: `git checkout -b feature/nombre`.
3. Commit descriptivo: `feat: agrega X` / `fix: corrige Y`.
4. Pull Request con descripción clara (incluye captura si UI cambia).

## 🏷 Licencia

Distribuido bajo licencia MIT. Ver `LICENSE` para más detalles.

## ⭐ Apoya el proyecto

Si te resulta útil, dale una estrella y menciona en tu portafolio que dominaste integración Firebase + scheduling nativo en Flutter.

---

> “La simpleza y consistencia visual mejoran la adherencia del usuario a hábitos saludables.”
