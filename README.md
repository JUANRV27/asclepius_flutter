# Recupera · Bariatric Care (Flutter App)

Aplicación móvil en Flutter conectada al backend **Asclepius_mvp** (Next.js + Payload + SQLite).

## Requisitos
1. Instalar [Flutter SDK](https://docs.flutter.dev/get-started/install) (`flutter >= 3.22`).
2. Tener el backend corriendo en `Asclepius_mvp`:
   ```bash
   cd ../Asclepius_mvp
   npm run dev
   ```

## Ejecutar la app Flutter

```bash
cd asclepius_flutter
flutter create . --platforms=android,ios
flutter pub get
```

* **En emulador Android** (usa `10.0.2.2` por defecto):
  ```bash
  flutter run
  ```
* **En dispositivo físico o servidor remoto:**
  ```bash
  flutter run --dart-define=API_BASE_URL=http://TU_IP_LOCAL:3000
  ```

## Cuentas de prueba (del seed)
* **Mariana Torres (Día 47 · Asistente bloqueado):** `mariana.torres@recupera.pe` / `RecuperaDemo2026!`
* **Lucía Paredes (Mes 6+ · Asistente activo):** `lucia.paredes@recupera.pe` / `RecuperaDemo2026!`
