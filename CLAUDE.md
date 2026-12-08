# Lista Familiar — reglas de sesión

App iOS de listas de la compra compartidas en familia. Se desarrolla en un **Mac con Xcode**: compila, prueba y ejecuta
en local. Lee `README.md` (visión general) y `docs/ARCHITECTURE.md` (stores y backend) antes de tocar código.

## Proyecto
- iOS 18+, solo **SwiftUI**, Swift 6 con concurrencia estricta. Proyecto Xcode nativo `ios/ListaFamiliar.xcodeproj`
  (carpetas sincronizadas: los archivos nuevos entran solos, no hay que tocar el `.pbxproj`). Esquema y target: `ListaFamiliar`.
  Bundle ID `com.santidev.listafamiliar`. Dependencia SPM solo en tests: swift-snapshot-testing.
- Backend: **Supabase** (Auth, Postgres+RLS, Realtime). Sin servidor propio.
- **Textos de la interfaz en español, en tono de «tú»** («tus compras», «añade», «invita a tu familia»; nunca «vosotros»).
  Código y nombres en inglés.
- Tema verde de supermercado: marca #256A42, acento #D97706, Plus Jakarta Sans (titulares) e Inter (cuerpo), en
  `Resources/Fonts` y registradas por `FontRegistry`. Colores del catálogo de assets (`Color.brand`, `.highlight`,
  `.surface`…, con modo oscuro) y medidas de `Theme`.
- Categorías: FRUTAS_VERDURAS, LACTEOS_HUEVOS, CARNES_PESCADO, PANADERIA, LIMPIEZA, BEBIDAS, DESPENSA, OTROS.

## Arquitectura
- Sin ViewModels por pantalla: el estado compartido vive en los stores `@Observable @MainActor` (`SessionStore`,
  `GroupStore`, `ListsStore`), inyectados por `@Environment`. El estado local de un formulario vive en la vista con `@State`.
- Las vistas nunca llaman al backend; los stores sí, a través del protocolo `Backend` (solo lanza `AppError`).
- Sin UIKit en la app (solo en los tests de snapshots).
- Datos nuevos: método en `Backend` + `SupabaseBackend` + `InMemoryBackend` + caso de uso en el store, con su test en
  `StoreTests`. Cambios de esquema: migración nueva `supabase/migrations/00N_*.sql`, nunca editar las anteriores.
- Nunca poner la clave `service_role` ni secretos (`.p8`) en el repo. La clave `anon` es pública y está en `AppConfig.swift`.

## Compilar, probar y ejecutar
Simulador por defecto: **iPhone 17** (`xcrun simctl list devices available` para ver otros).
```bash
# Compilar
xcodebuild build -project ios/ListaFamiliar.xcodeproj -scheme ListaFamiliar \
  -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath build/DerivedData -quiet
# Tests (Swift Testing + snapshots)
xcodebuild test -project ios/ListaFamiliar.xcodeproj -scheme ListaFamiliar \
  -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath build/DerivedData
# Ejecutar en el simulador
xcrun simctl boot "iPhone 17"; open -a Simulator
xcrun simctl install booted build/DerivedData/Build/Products/Debug-iphonesimulator/ListaFamiliar.app
xcrun simctl launch booted com.santidev.listafamiliar [-DEMO | -PREVIEW_SCREEN <pantalla>]
```
- Modos de arranque (`App/LaunchMode.swift`): sin argumentos usa Supabase real; `-DEMO` es la app completa con datos
  en memoria (`lucia@example.com` / `contraseña123`); `-PREVIEW_SCREEN <pantalla>` muestra una pantalla suelta.
- Ver la app: `xcrun simctl io booted screenshot <ruta>.png` y leer el PNG. Si sale en blanco, espera unos segundos y repite
  (el arranque en modo real consulta la sesión por red).
- La salida local va en `build/` (ignorado por git). No crear DerivedData dentro de `ios/`.

## Flujo para cambios de UI
1. Editar el Swift; mantener o añadir el `#Preview` con `.previewEnvironment()`.
2. Compilar y capturar las pantallas afectadas: `scripts/screenshots.sh lists detail` → `build/screenshots/<pantalla>-<light|dark>.png`.
   Revisar los PNG claro y oscuro.
3. Pasar los tests. Si el cambio visual es intencionado, regrabar los snapshots (ver `docs/TESTS.md`).
4. Reportar en 3-5 líneas: compiló o no, tests, qué cambió visualmente.
- Pantallas: welcome login register family-setup lists detail settings create-list item-form. Al añadir una, registrarla en
  `Preview/PreviewScreen.swift`, en `ScreenSnapshotTests` y en `scripts/screenshots.sh`.
- Las capturas y los snapshots usan `InMemoryBackend` con `SampleData`: no prueban la conexión real a Supabase.

## Snapshots
Las referencias de `ios/Snapshots/` las graba el workflow `snapshots` (GitHub Actions, `macos-26`). Con otra versión de
Xcode o del simulador en local pueden fallar por diferencias de render que no son bugs: compara las imágenes antes de
regrabar, y no subas referencias grabadas en local sin decidirlo con el usuario.

## Otras partes del repo
- `supabase/`: migraciones y `tests/backend.test.sql` (workflow `backend-tests`, Supabase local en CI).
- `site/`: páginas públicas de soporte, privacidad y recuperar contraseña (workflow `pages`). Las URLs están en `AppConfig`.
- `tools/icon/make-icon.swift`: genera el icono. `tools/store/`: textos de la ficha y carrusel de la App Store (Node).
- App Store: `docs/APPSTORE.md`. TestFlight: `docs/TESTFLIGHT.md` (desde Xcode con Archive o con el workflow `testflight`).

## Git
- Commits y textos de commit en español. Ramas `feat/…`, `fix/…`, `chore/…`; nada directo a `main` sin pedirlo.
- `Package.resolved` se versiona: si Xcode lo cambia al resolver paquetes, incluirlo en el commit.
