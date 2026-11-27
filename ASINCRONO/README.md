# Clima Asíncrono

Actividad 2, Unidad 3: consumo asíncrono de APIs REST en Flutter.

La app consulta la API pública de **OpenWeatherMap** con el paquete `http` y `async/await`. Muestra:

- El clima actual de tu ubicación, que pide al navegador.
- La búsqueda de ciudades: mientras escribes aparece una lista desplegable con las coincidencias ("Monte" muestra Monterrey, Montevideo...).
- Una gráfica de temperatura de los próximos 5 días.

El fondo cambia de color según el clima: despejado, nubes, lluvia, tormenta, nieve, niebla o noche.

| Pantalla principal | Gráfica de 5 días |
|---|---|
| ![principal](docs/principal.jpg) | ![grafica](docs/grafica.jpg) |

| Error de API key (diálogo) | Error en búsqueda (SnackBar + Reintentar) |
|---|---|
| ![api key](docs/error_api_key.jpg) | ![busqueda](docs/error_busqueda.jpg) |

## Requisitos de la actividad y dónde se cumplen

| Requisito | Implementación |
|---|---|
| Peticiones asíncronas | `ClimaService` ([lib/services/clima_service.dart](lib/services/clima_service.dart)) usa `http` + `async/await`. El clima actual y el pronóstico se piden en paralelo con `Future.wait`. El JSON se parsea en segundo plano con `compute()`. |
| Modelo Dart | `ClimaActual`, `Pronostico`/`PuntoPronostico` y `Ciudad` en [lib/models/](lib/models/), cada uno con `fromJson`. |
| Renderizado reactivo | `FutureBuilder` en [home_screen.dart](lib/screens/home_screen.dart) y [buscar_screen.dart](lib/screens/buscar_screen.dart), con estados de carga (`Cargando`: sol animado + `CircularProgressIndicator`), éxito y error. El `Future` se crea fuera de `build()` para no repetir la petición. |
| Manejo de excepciones | Excepciones propias en [api_exceptions.dart](lib/services/api_exceptions.dart): sin internet, timeout de 10 s, 401 (API key), 404, 5xx, JSON inválido y ubicación denegada. Cada una muestra una SnackBar con "Reintentar", o un diálogo si es la API key, y una vista de error con botón. |
| Visualización de datos | Gráfica de línea con `fl_chart` ([grafica_pronostico.dart](lib/widgets/grafica_pronostico.dart)). Al tocarla muestra la temperatura y la hora. |

## Arquitectura

```
lib/
├── main.dart                  # MaterialApp
├── config.dart                # API key (por --dart-define), URL, timeout, ciudad por defecto
├── models/                    # Clases Dart con fromJson
│   ├── clima_actual.dart
│   ├── pronostico.dart
│   └── ciudad.dart
├── services/                  # Acceso a datos: la UI no conoce http
│   ├── clima_service.dart     # GET + timeout + códigos HTTP + compute()
│   ├── ubicacion_service.dart # geolocator (permiso del navegador)
│   └── api_exceptions.dart    # Errores con mensaje para el usuario
├── screens/
│   ├── home_screen.dart       # Clima actual, próximas horas y gráfica
│   └── buscar_screen.dart     # Búsqueda al escribir con lista desplegable
├── widgets/
│   ├── fondo_clima.dart       # Degradado animado según el clima
│   ├── cargando.dart          # Indicador de carga
│   ├── alertas.dart           # SnackBar, diálogo y vista de error
│   └── grafica_pronostico.dart
└── utils/formato.dart         # Días y horas en español
test/clima_service_test.dart   # Parsing y cada tipo de error con MockClient
test/buscar_screen_test.dart   # Widget test: escribir, ver sugerencias y elegir ciudad
```

APIs usadas:

OpenWeatherMap (plan gratuito, requiere API key):

- `GET /data/2.5/weather`: clima actual.
- `GET /data/2.5/forecast`: pronóstico de 5 días cada 3 horas.

Estas peticiones envían `units=metric` y `lang=es`.

Open-Meteo Geocoding (pública, sin API key):

- `GET https://geocoding-api.open-meteo.com/v1/search?name=...`: sugerencias de ciudades por texto parcial.

Se usa en lugar del geocoding de OpenWeatherMap porque ese solo encuentra nombres exactos y no sirve para autocompletar. La búsqueda espera 400 ms después de la última tecla, para no hacer una petición por cada letra. Si llega tarde la respuesta de una búsqueda anterior, se descarta.

Scroll en web: se habilitó arrastrar con mouse y trackpad (`scrollBehavior` en `main.dart`). La lista de próximas horas muestra su barra de desplazamiento horizontal.

## Cómo ejecutarlo

Requisitos:

- Flutter 3.x (comprueba con `flutter doctor`).
- Google Chrome.
- Una API key gratuita de [OpenWeatherMap](https://home.openweathermap.org/api_keys). Una key nueva puede tardar hasta 2 horas en activarse. Mientras tanto la app muestra el error 401.

```bash
git clone https://github.com/jacielrdgz/Unidad2Moviles.git
cd Unidad2Moviles/ASINCRONO
flutter pub get
```

1. Copia `api_keys.example.json` como `api_keys.json` y pega tu key:
   ```json
   { "OWM_API_KEY": "tu_api_key" }
   ```
   `api_keys.json` está en `.gitignore`: la key nunca se sube al repo.
2. Ejecuta la app de una de estas dos formas:
   - **VS Code:** abre la carpeta `ASINCRONO` y presiona **F5**. La configuración "Clima Asíncrono (Chrome)" de `.vscode/launch.json` ya lee `api_keys.json`.
   - **Terminal:** `flutter run -d chrome --dart-define-from-file=api_keys.json`

   Con la key directa también funciona: `flutter run -d chrome --dart-define=OWM_API_KEY=tu_key`.

Chrome pedirá permiso de ubicación. Si lo niegas, la app avisa y muestra Ciudad de México.

### Si aparece "Problema con la API key (error 401)"

- **La app se lanzó sin la key.** Pasa con F5 si VS Code tiene abierta otra carpeta que no es `ASINCRONO`, o con `flutter run` sin el `--dart-define-from-file`. También pasa si no existe `api_keys.json`.
- **El archivo tiene el texto de ejemplo.** Cambia `PEGA_AQUI_TU_API_KEY` por tu key real.
- **La key es nueva.** Espera hasta 2 horas a que OpenWeatherMap la active.

Para comprobar la key fuera de la app, abre en el navegador:
`https://api.openweathermap.org/data/2.5/weather?q=London&appid=TU_API_KEY`
Si responde con datos, la key funciona y el problema es cómo se lanzó la app.

Para correr las pruebas:

```bash
flutter test
flutter analyze
```

## Cómo probar los errores en la demo

| Error | Cómo provocarlo |
|---|---|
| Sin internet | DevTools (F12) > Network > "Offline" y luego Reintentar. |
| Timeout | DevTools > Network > throttling "Slow 3G" muy lento, o desconectar a mitad de una petición. |
| 401 API key | Ejecutar con `flutter run -d chrome` (sin la key) o con una key inválida. |
| Ciudad sin resultados | Buscar un texto sin sentido, por ejemplo `zzzzqq`. |
| Ubicación denegada | Bloquear la ubicación en el candado de la barra de Chrome y recargar. |

`OWM_BASE_URL` (opcional) cambia el servidor de la API, por ejemplo para usar un servidor local con respuestas de prueba:
`--dart-define=OWM_BASE_URL=http://localhost:8099`
