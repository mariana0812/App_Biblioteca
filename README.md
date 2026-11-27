# Mi biblioteca — gestor de libros (Flutter)

App para llevar el registro de tus libros. Funciona en escritorio y el mismo
código sirve después para Android/iOS.

**Formas de agregar libros**
- **Por título o autor**: busca en Google Books y Open Library.
- **Por ISBN / código de barras**: en escritorio lo escribes o usas un lector
  USB (el lector "escribe" el número y Enter, y la app lo busca sola, así que
  puedes pasar varios seguidos). En el celular se usa la cámara.
- **Con la factura en PDF**: lee los ISBN de la factura (probado con
  Buscalibre), busca los datos de cada libro y guarda la tienda, el número de
  factura, la fecha y el precio que pagaste. Si ya tenías un libro, te ofrece
  sumarle una copia.
- **A mano.**

La pantalla de detalle sigue tus capturas: portada grande, fondo con el color
de la portada y tarjetas de Libro / Información / Compra / Descripción.

## Instalarla (sin programar nada)

Cada vez que se sube un cambio a este repositorio, GitHub compila la app sola
(ver `.github/workflows/compilar.yml`). En la página del repositorio entra a
**Releases** y descarga:

- **Windows:** `MiBiblioteca-instalador.exe`. Ábrelo y sigue el asistente; no
  pide permisos de administrador. Si aparece "Windows protegió su PC", pulsa
  *Más información → Ejecutar de todas formas* (pasa porque la app no está
  firmada). Para no instalar nada, usa `MiBiblioteca-portable.zip`.
- **Android:** `MiBiblioteca.apk`, desde el celular.

## Desarrollarla en tu PC (opcional)

1. Instala Flutter: https://docs.flutter.dev/get-started/install
   - **Windows:** instala también Visual Studio 2022 con la carga de trabajo
     "Desarrollo para el escritorio con C++", y activa el **Modo de
     desarrollador** (Configuración → Para programadores). Sin ese modo,
     los plugins no compilan en Windows.
2. Abre una terminal en esta carpeta y ejecuta:
   - Windows: `setup_windows.bat`
   - macOS / Linux: `sh setup.sh`

   El script genera las carpetas de cada plataforma (`flutter create .`, que
   no toca `lib/`), descarga los paquetes y abre la app.
3. Las siguientes veces basta con `flutter run -d windows` (o `macos` / `linux`).

Pruebas: `flutter test`.

## Para pasarla al celular (más adelante)

- **Android:** en `android/app/src/main/AndroidManifest.xml` agrega
  `<uses-permission android:name="android.permission.INTERNET"/>` dentro de
  `<manifest>` (sin eso, la versión instalada no podrá buscar libros).
  Luego: `flutter run -d android`.
- **iOS:** en `ios/Runner/Info.plist` agrega `NSCameraUsageDescription`
  ("Para leer el código de barras de tus libros").
- **macOS:** en `macos/Runner/*.entitlements` agrega
  `com.apple.security.network.client` y
  `com.apple.security.files.user-selected.read-write` (ambas en `true`).

## Dónde quedan los datos

En un archivo `biblioteca.json` en la carpeta de datos de la app (la ruta
exacta aparece en **Config**). Cada vez que guarda deja una copia
`biblioteca.json.bak`. Desde **Config** puedes exportar e importar respaldos.

## Estructura

```
lib/
├── domain/          modelos (Book, factura), ISBN, lector de facturas
├── data/
│   ├── services/    Google Books / Open Library, PDF, archivo JSON
│   └── repositories/biblioteca y búsqueda de datos
└── ui/
    ├── core/        tema, portada, diálogos
    └── features/    biblioteca, detalle, edición, agregar, factura, config
```

Nota: para leer los PDF se usa `syncfusion_flutter_pdf`, que es gratis para
uso personal con su licencia Community.
