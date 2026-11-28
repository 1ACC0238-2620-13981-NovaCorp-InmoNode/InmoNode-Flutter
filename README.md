# InmoNode-Flutter

## Implementación local del Sprint 3

La rama `feature/sprint-3` amplía la base del Sprint 2 con:

- US-16: filtros de área mínima, precio máximo y estado sobre los lotes descargados, con plano de los polígonos GeoJSON y selección de parcelas.
- US-18 y US-19: descarga autenticada del cronograma PDF y solicitud de separación con confirmación, usando la cotización vigente. Las referencias de separaciones recientes, con el código del lote, se guardan por cuenta en almacenamiento seguro y se consultan desde **Mis lotes**, que se recarga cuando el comprador separa un lote o actúa sobre él.
- US-20: selección de comprobante, carga directa al almacenamiento con URL firmada y registro de sus datos para verificación. El token de la sesión no se envía al almacenamiento.
- US-21 y US-22: consulta del contrato, lectura del PDF, conformidad explícita y enlaces de firma y constancia cuando el backend los entrega.
- US-23 a US-28: estado de cuenta, cuotas próximas o vencidas, historial paginado de comprobantes, certificado de no adeudo condicionado a `fullyPaid`, consolidación por moneda y designación de co-propietario con DNI.
- US-54 y US-46: bandeja paginada de verificación con aprobación y rechazo motivado. Cada comprobante abre su archivo y, en las separaciones de campo, el documento de identidad; como sus enlaces duran 10 minutos, uno vencido se vuelve a pedir a la bandeja antes de abrirlo.
- US-21 y US-45 (back-office): sección **Contratos** de `FINANCE_ADMIN` con la cola de separaciones verificadas sin contrato. Finanzas pide al backend el PDF del contrato, que responde 202 y lo genera en segundo plano; la app consulta la solicitud hasta que queda lista o falla, abre el PDF con un enlace nuevo y emite el contrato con `documentId` (el id de la solicitud) y `sizeBytes`, previa confirmación. Un PDF fallido o vencido se puede generar de nuevo. La cola se recarga cuando se aprueba un comprobante.
- US-55: formulario Stripe en Web y Payment Sheet en Android e iOS. El monto y las claves públicas provienen del backend; cada intento lleva `Idempotency-Key`. La acreditación depende del webhook del servidor, y la pantalla permite consultar su confirmación.
- US-57: carga de JPG/PNG hasta 5 MB desde el catálogo y galería en la ficha del proyecto, conservando la imagen de respaldo existente.
- US-42: suscripción pública a los eventos de disponibilidad del proyecto, heartbeat y reconexión.

### Validación y dependencias de entrega

Ejecutar `flutter analyze`, `flutter test`, `flutter build web --release`, `flutter build apk --release` y, en macOS, `flutter build ios --release --no-codesign` con el SDK que fija la integración continua (Flutter 3.47.9). Con esa versión, el análisis no reporta avisos.

Las integraciones deben validarse con cuentas BUYER, CATALOG_ADMIN y FINANCE_ADMIN en el backend que incluya los contratos del Sprint 3. Stripe requiere claves y webhook configurados en el servidor. La app nunca debe recibir la clave secreta de Stripe. Las pruebas automatizadas no acreditan cobros, firma real, correos de cuotas ni distribución por Firebase.

El contrato actual de separación solo admite `quotationId`. La captura de datos personales en la primera separación indicada por T67 requiere acordar y exponer ese contrato en el backend. Los filtros operan sobre el catálogo ya descargado; todavía no envían los rangos como parámetros al servidor. La galería permite agregar fotos, pero no ordenarlas ni eliminarlas. La designación de co-propietario de esta versión admite DNI y se cierra al emitirse el contrato; después requiere una adenda.

El `statusUrl` de una solicitud de PDF llega desde la raíz del servidor (`/api/v1/document-requests/{id}`), así que la app la consulta por su id bajo `API_BASE_URL`, que ya termina en `/api/v1`. La generación del PDF usa la cola de mensajes del backend (RabbitMQ o su worker interno); la emisión con un PDF subido a mano y el reenvío a firma no tienen pantalla en esta app.

### Almacenamiento de archivos (CORS)

En Web, el navegador sube los comprobantes y las fotografías de la galería directamente al almacenamiento con la URL firmada (`PUT`). También descarga con `fetch` (`GET`) las fotografías de la galería, porque CanvasKit dibuja las imágenes a partir de sus bytes, y el contrato que el comprador lee antes de dar su conformidad. Si el bucket no permite esos métodos desde el origen de la app, el navegador bloquea la petición antes de enviarla y la app indica que el archivo no llegó al almacenamiento. En producción, el bucket S3 necesita una regla CORS como esta:

```json
[
  {
    "AllowedOrigins": ["https://inmonode-swart.vercel.app", "http://localhost:5173"],
    "AllowedMethods": ["PUT", "GET"],
    "AllowedHeaders": ["*"],
    "ExposeHeaders": ["ETag"],
    "MaxAgeSeconds": 3000
  }
]
```

Con el Docker Compose de InmoNode-Backend, RustFS lee el origen de `RUSTFS_CORS_ALLOWED_ORIGINS`. Basta un `docker-compose.override.yml` junto al del backend:

```yaml
services:
  inmonode-storage:
    environment:
      RUSTFS_CORS_ALLOWED_ORIGINS: "http://localhost:5173"
```

Android e iOS no aplican CORS.

### Lectura del contrato

Antes de dar su conformidad (US-22), el comprador lee el contrato emitido dentro de la app, página por página, y la casilla se habilita al llegar al final. `pdfx` dibuja las páginas con el motor PDF de Android e iOS y, en Web, con pdf.js: `web/index.html` lo carga desde jsDelivr en la versión que `pdfx` espera (4.6.82), fijada con su hash de integridad. Si se actualiza `pdfx`, hay que revisar esa versión y su hash.

### Android

- El cronograma y el certificado de no adeudo se guardan con el diálogo **Guardar en** del sistema, que no requiere permisos de almacenamiento.
- Los contratos, comprobantes y constancias se abren en el navegador del dispositivo. La app solo abre enlaces `https`, salvo en `localhost`, `127.0.0.1` y `10.0.2.2`, donde el almacenamiento local responde por `http`.
- El emulador alcanza el backend local en `10.0.2.2`: `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080/api/v1`. Solo las compilaciones debug permiten `http` a esos hosts (`android/app/src/debug/res/xml/network_security_config.xml`); el APK de release exige `https`.

### iOS

- Se compila en macOS con Xcode. El bundle es `com.novacorp.inmonode`, como el `applicationId` de Android, y la versión mínima es iOS 15, la que exige el SDK de Stripe. Los plugins se integran con Swift Package Manager, así que no hace falta CocoaPods.
- En el simulador: `open -a Simulator` y luego `flutter run`. El simulador alcanza el backend local en `localhost`: `flutter run --dart-define=API_BASE_URL=http://localhost:8080/api/v1`. `Info.plist` permite `http` solo hacia la red local (`NSAllowsLocalNetworking`); el resto exige `https`.
- En un iPhone: conectarlo al Mac, abrir `ios/Runner.xcworkspace` en Xcode y elegir un equipo en **Signing & Capabilities** de `Runner` (sirve un Apple ID personal), y luego `flutter run`. Con un Apple ID personal, la instalación dura 7 días. En el iPhone se usa el backend de Render.
- El comprobante y las fotografías de la galería se eligen desde la app **Archivos**: el selector de iOS no muestra la fototeca, así que una foto se guarda antes en Archivos. Solo acepta JPG, PNG y, en el comprobante, PDF.
- El cronograma y el certificado de no adeudo se guardan con el diálogo **Guardar en Archivos**.
- El Payment Sheet de Stripe vuelve a la app por el esquema `inmonode://` cuando el banco abre su página en el navegador, y pide la cámara solo para escanear la tarjeta.

El flujo de campo, OCR y cifrado Room del Sprint 3 corresponde a **InmoNode-Mobile**. El despliegue Vercel y la distribución del APK no se ejecutan al modificar este repositorio.

Aplicación Flutter (Android, iOS y Web) de **inmoNode**, desarrollada por NovaCorp. Cubre el portal de autoservicio del **Comprador e Inversionista** y las funciones de **back-office** (catálogo, verificación de comprobantes y emisión de contratos) descritas en el informe del proyecto.

La operación del Agente Comercial de Campo (EP-01 y EP-02) se desarrolla en la aplicación Android nativa [InmoNode-Mobile](https://github.com/1ACC0238-2620-13981-NovaCorp-InmoNode/InmoNode-Mobile).

- Informe del proyecto: [InmoNode-Project-Report](https://github.com/1ACC0238-2620-13981-NovaCorp-InmoNode/InmoNode-Project-Report)
- Web Services: [InmoNode-Backend](https://github.com/1ACC0238-2620-13981-NovaCorp-InmoNode/InmoNode-Backend) (`https://inmonode-backend.onrender.com/api/v1`)

## Requisitos

- Flutter 3.47 (Dart 3.13) o superior
- Android SDK, Xcode (iOS, solo en macOS) o Google Chrome

```bash
flutter pub get
flutter run -d chrome --web-port 5173   # Web
flutter run                             # Dispositivo o emulador Android, o simulador de iOS
flutter analyze
flutter test
```

En Web se usa el puerto 5173 porque, en desarrollo, los enlaces de los correos apuntan a esta app: el de verificación a `http://localhost:5173/verify-email` (`VERIFICATION_URL` del backend) y el de recuperación de contraseña a `http://localhost:5173/reset-password` (`PASSWORD_RESET_URL`).

La app consume los Web Services de Render. Para usar el backend local que levanta el Docker Compose de InmoNode-Backend, se indica su URL al compilar:

```bash
flutter run -d chrome --web-port 5173 --dart-define=API_BASE_URL=http://localhost:8080/api/v1
```

Con el backend local se usan las cuentas de personal de desarrollo (`CATALOG_ADMIN`, `FINANCE_ADMIN` y `FIELD_AGENT`) del seed de InmoNode-Backend, y los correos llegan a Mailpit (`http://localhost:8025`).

## Pruebas de aceptación (BDD)

Los criterios de aceptación de las historias del Sprint 2 (US-14, US-15, US-17, US-51, US-52 y US-53) y del autoservicio del comprador del Sprint 3 (US-19, US-20, US-21, US-22 y US-23) están escritos en Gherkin en `test/acceptance/*.feature`, con dos o tres escenarios por historia. A partir de cada feature, `bdd_widget_test` genera su runner (`*_test.dart`), que llama a los steps de `test/acceptance/step/`.

Cada escenario abre la app completa, cableada como en `main.dart`, contra los Web Services en memoria de `test/acceptance/support/`, sin llamar a Render. Estos reproducen las reglas del backend:

- el rechazo del correo duplicado;
- las cifras del catálogo, que excluyen los lotes en borrador;
- las reglas de publicación;
- la validación del polígono;
- la amortización francesa de las cotizaciones;
- la separación, que bloquea el lote por una hora y se rechaza si otra operación lo tomó antes;
- el comprobante, que solo se registra con su archivo ya en el repositorio de archivos;
- el contrato, en elaboración cuando se verifica el pago y legible cuando se emite;
- el estado de cuenta, que suma lo pagado y lo pendiente.

El selector de archivos del dispositivo y el motor de PDF también se reemplazan: el escenario elige el archivo que se adjunta, y cada contrato tiene seis páginas en blanco, más de las que caben en la ventana.

El administrador y el comprador comparten el mismo catálogo, así que lo que publica uno es lo que ve el otro.

```bash
dart run build_runner build              # Tras editar un .feature: regenera los runners y crea los steps nuevos
flutter test --tags acceptance           # Los escenarios de aceptación; --tags US-17 corre una sola historia
flutter test --exclude-tags acceptance   # Pruebas unitarias y de widgets
```

Los runners generados se versionan, y los steps existentes nunca se sobrescriben.

## Integración continua

`.github/workflows/flutter-ci.yml` se ejecuta en cada PR y en cada push a `develop` y `main`. Comprueba que los runners coincidan con sus `.feature` y luego corre `flutter analyze`, las pruebas unitarias y de widgets y los escenarios de aceptación. En paralelo, un job en macOS compila la app de iOS sin firmar (`flutter build ios --release --no-codesign`), para detectar lo que rompa esa plataforma sin necesitar un Mac. El resumen del job muestra el resultado de cada escenario, generado por `tool/acceptance_report.dart`. El artefacto `acceptance-results` guarda `results.json` y `report.md`.

## Despliegue

Las versiones de Web y Android consumen los Web Services de Render. Antes de cada entrega se incrementa `version` en `pubspec.yaml`: el número tras `+` es el `versionCode` de Android y debe crecer en cada APK distribuido.

### Web: Vercel

La versión web se publica en **https://inmonode-swart.vercel.app** (proyecto `inmonode` de Vercel) como sitio estático:

```bash
flutter build web --release
npx vercel deploy build/web --prod
```

La primera vez, `npx vercel login` inicia la sesión y el deploy pide vincular `build/web` al proyecto `inmonode`. `web/vercel.json` se copia a `build/web` al compilar y sirve `index.html` en cualquier ruta que no sea un archivo, para que los enlaces de los correos (`/verify-email` y `/reset-password`) abran la app.

En Render, el backend reconoce esta URL con tres variables:

| Variable | Valor |
|---|---|
| `CORS_ALLOWED_ORIGINS` | `http://localhost:5173,https://inmonode-swart.vercel.app` |
| `VERIFICATION_URL` | `https://inmonode-swart.vercel.app/verify-email` |
| `PASSWORD_RESET_URL` | `https://inmonode-swart.vercel.app/reset-password` |

### iOS

La app de iOS no se distribuye: se ejecuta desde un Mac en el simulador o en un iPhone conectado (ver [iOS](#ios)). TestFlight y la App Store requieren una cuenta del Apple Developer Program.

### Android: Firebase App Distribution

El APK se distribuye a los testers del grupo `novacorp` del proyecto de Firebase `inmonode`, donde la app Android `com.novacorp.inmonode` tiene el App ID `1:721087478769:android:b12b747c7f92cc97406250`. Los testers se agregan al grupo desde la consola de Firebase.

El APK de release se firma con el upload keystore del equipo. `android/key.properties` indica dónde está y sus contraseñas; ni ese archivo ni el keystore se suben al repositorio, y se comparten por un canal privado. Sin `key.properties`, el APK de release se firma con la clave debug de cada máquina y no puede actualizar uno ya distribuido.

```properties
storePassword=<contraseña>
keyPassword=<contraseña>
keyAlias=upload
storeFile=C:/ruta/al/upload-keystore.jks
```

```bash
flutter build apk --release
npx firebase-tools login
npx firebase-tools appdistribution:distribute build/app/outputs/flutter-apk/app-release.apk --project inmonode --app 1:721087478769:android:b12b747c7f92cc97406250 --groups novacorp --release-notes "<cambios de la versión>"
```

## Arquitectura

Cada bounded context presente en la aplicación se organiza como un feature dentro de `lib/features/`, con cuatro capas:

| Capa | Contenido |
|---|---|
| `domain` | Entidades, value objects e interfaces de repositorio. Dart puro, sin Flutter ni librerías de red. |
| `application` | Casos de uso (`*_use_case.dart`) que orquestan el dominio. Dart puro. |
| `infrastructure` | Implementaciones de repositorios, APIs remotas (`http`), DTOs y mappers. Los DTOs no salen de esta capa. |
| `presentation` | Páginas, widgets, ViewModels (`ChangeNotifier`) y estados de UI. |

Las dependencias se registran en `lib/core/di/dependency_injection.dart` con `get_it`. Cada feature agrega sus registros en `setupDependencies()`.

Los endpoints protegidos se consumen con `getIt<AuthorizedClient>()` (`lib/core/network/authorized_client.dart`). Este cliente envía el JWT de la sesión, pide los mensajes de error en español y, si recibe un 401, renueva la sesión y repite la solicitud. Los errores de los Web Services llegan como `ApiException`, con el `code` y el `message` del backend.

```
lib/
├── main.dart
├── core/
│   ├── theme.dart                      # Paleta y tema InmoNode
│   ├── di/dependency_injection.dart    # Registro de dependencias (get_it)
│   ├── network/                        # URL base, ApiException y AuthorizedClient
│   ├── formatting/                     # Montos en soles, tasas, áreas y fechas
│   └── widgets/                        # Componentes compartidos
└── features/
    ├── iam/                            # Cuenta, sesión y roles
    ├── catalog/                        # Exploración de proyectos y lotes
    ├── quotations/                     # Simulador y cotización PDF
    ├── separations/                    # Solicitud de separación web
    ├── vouchers/                       # Comprobantes y Mis Pagos
    ├── contracts/                      # Back-office: cola y emisión de contratos
    ├── account_statement/              # Estado de Cuenta, alertas y No Adeudo
    ├── dashboard/                      # Consolidación de activos
    ├── catalog_admin/                  # Back-office: alta y publicación de catálogo
    ├── verifications/                  # Back-office: verificación de comprobantes
    └── main/                           # Navegación principal por rol
```

Ejemplo de un feature completo:

```
features/catalog/
├── domain/            project.dart, lot.dart, project_repository.dart
├── application/       get_published_projects_use_case.dart, get_project_detail_use_case.dart
├── infrastructure/    project_repository_impl.dart, remote/project_api.dart, remote/project_dto.dart
└── presentation/      projects_page.dart, projects_view_model.dart, project_card.dart
```

## Planificación

El curso comprende tres Sprints. El Sprint 2 se desarrolla en esta aplicación. El Sprint 3 corresponde al flujo de campo de [InmoNode-Mobile](https://github.com/1ACC0238-2620-13981-NovaCorp-InmoNode/InmoNode-Mobile): las historias de US-03 a US-13, salvo US-04. Las historias que no caben en los tres Sprints se agrupan en el Release 2, posterior al curso.

### Sprint 2

El objetivo es que el comprador cree su cuenta, explore los proyectos publicados y simule el financiamiento de un lote, y que el administrador de catálogo registre y publique proyectos y lotes, en Android y en Chrome, contra los Web Services desplegados en Render. Los Web Services de US-51, US-52, US-53 y US-15 se entregaron en el Sprint 1; en este Sprint se construye su interfaz.

| User Story | Feature | Story Points | Rama |
|---|---|---|---|
| US-51 Alta de proyecto | `catalog_admin` | 3 | `feature/US-51-project-registration` |
| US-52 Alta de lote con ficha técnica y polígono catastral | `catalog_admin` | 5 | `feature/US-52-lot-registration` |
| US-53 Publicación de lote | `catalog_admin` | 2 | `feature/US-53-lot-publication` |
| US-15 Explorar proyectos | `catalog` | 3 | `feature/US-15-project-catalog` |
| US-17 Simular financiamiento | `quotations` | 5 | `feature/US-17-financing-simulation` |
| US-14 Crear cuenta | `iam` | 5 | `feature/US-14-buyer-account` |
| **Total** | | **23** | |

Las tareas del Sprint (T24 a T46), con su estimación y su responsable, están en el Sprint Backlog 2 del informe (Tabla 4.21) y en el tablero [NovaCorp-InmoNode Sprint 2](https://trello.com/b/ypAZHG4h/novacorp-inmonode-sprint-2) de Trello.

Dependencias entre historias:

- **El inicio de sesión de US-14 se integra primero.** La simulación (US-17) requiere el rol `BUYER`, y el back-office (US-51, US-52 y US-53), el rol `CATALOG_ADMIN`. El catálogo público (US-15) no requiere sesión.
- **US-51, US-52 y US-53 se integran en ese orden.** Un lote se registra dentro de un proyecto, y solo se publica un lote registrado.
- **Las cuentas `CATALOG_ADMIN` no se crean desde la aplicación.** Las provee el backend: en desarrollo con los usuarios semilla y en Render con las variables `STAFF_CATALOG_ADMIN_*`.

En **Catálogo**, `CATALOG_ADMIN` crea un proyecto con sus etapas y reglas de financiamiento, registra cada lote como borrador con un polígono WGS84 (un vértice `longitud,latitud` por línea), publica el proyecto y luego publica sus lotes. El backend no ofrece un listado de proyectos borrador: conserva el ID mostrado para cargar uno existente.

## Features

### Comprador e Inversionista (rol `BUYER`)

| Feature | Bounded Context | User Stories | Entrega | Endpoints principales |
|---|---|---|---|---|
| `iam` | Identidad y Acceso | US-14 Crear cuenta | Sprint 2 | `POST /auth/register`, `/auth/verify-email`, `/auth/login`, `/auth/refresh`, `/auth/logout`, `/auth/forgot-password`, `/auth/reset-password` |
| `catalog` | Catálogo Inmobiliario | US-15 Explorar proyectos, US-16 Filtrar lotes en mapa | Sprint 2 (US-15), Release 2 (US-16) | `GET /projects`, `/projects/{projectId}`, `/projects/{projectId}/lots` |
| `quotations` | Cotización y Separación Digital | US-17 Simular financiamiento, US-18 Descargar cotización | Sprint 2 (US-17), Release 2 (US-18) | `POST /lots/{lotId}/quotations`, `GET /quotations/{quotationId}`, `/quotations/{quotationId}/download` |
| `separations` | Cotización y Separación Digital | US-19 Solicitar separación web | Release 2 | `POST /lots/{lotId}/separation-requests` |
| `vouchers` | Gestión de Comprobantes | US-20 Adjuntar comprobante, US-25 Historial de recibos validados | Release 2 | `POST /vouchers/upload-url`, `POST /vouchers`, `GET /vouchers`, `GET /reservations/{id}/payment-evidences` |
| `contracts` | Control Financiero y Documental | US-21 Consultar contratos, US-22 Registrar conformidad, US-28 Co-propietario | Release 2 | `GET /reservations/{id}/contract`, `POST /contracts/{contractId}/acknowledgment`, `POST /reservations/{id}/co-owner` |
| `account_statement` | Control Financiero y Documental | US-23 Estado de cuenta, US-24 Alertas de cuotas, US-26 Certificado de no adeudo | Release 2 | `GET /account-statements`, `GET /reservations/{id}/account-statement`, `GET /account-statements/{id}/no-debt-certificate` |
| `dashboard` | Control Financiero y Documental | US-27 Consolidación de activos | Release 2 | `GET /account-statements` |

### Back-office

| Feature | Bounded Context | User Stories | Entrega | Endpoints principales |
|---|---|---|---|---|
| `catalog_admin` | Catálogo Inmobiliario (`CATALOG_ADMIN`) | US-51 Alta de proyecto, US-52 Alta de lote, US-53 Publicación de lote | Sprint 2 | `POST /catalog/projects`, `POST`/`GET /catalog/projects/{projectId}/lots`, `PUT /catalog/projects/{projectId}/publish`, `PUT /catalog/lots/{lotId}/publish` |
| `verifications` | Control Financiero y Documental (`FINANCE_ADMIN`) | US-54 Verificación de comprobantes | Release 2 | `GET /verifications/pending`, `POST /verifications/{evidenceId}/approve`, `POST /verifications/{evidenceId}/reject` |
| `contracts` | Control Financiero y Documental (`FINANCE_ADMIN`) | US-21 Emisión de contratos, US-45 Generación del PDF | Release 2 | `GET /contracts/to-issue`, `POST /reservations/{id}/contract/document-requests`, `GET /document-requests/{requestId}`, `POST /reservations/{id}/contract` |

### Navegación (`main`)

- **Comprador:** Proyectos, Simulador, Estado de Cuenta, Mis Pagos, Mis Contratos y Perfil.
- **Back-office:** Catálogo para `CATALOG_ADMIN`; Verificaciones y Contratos para `FINANCE_ADMIN`.

En el Sprint 2 se habilitan Proyectos, Simulador y Perfil para el comprador, y Catálogo para el back-office. Las demás secciones llegan con sus historias en el Release 2.

## Guía de estilo

| Color | Hex | Uso |
|---|---|---|
| Verde Inmobiliario | `#319A4B` | Color primario, acciones principales |
| Verde Claro | `#87C757` | Acento, estado Disponible |
| Negro Puro | `#020202` | Títulos y texto de alta prioridad |
| Blanco Claro | `#F7F8F5` | Fondo y superficies |
| Amarillo Alerta | `#F0F66E` | Advertencias, estados en espera |
| Naranja Terracota | `#E4572E` | Errores, estados Vendido/Rechazado/Vencido |

Tipografía: Josefin Sans en toda la jerarquía, como define la guía para la plataforma web (informe, 3.1.1.1); Montserrat es solo de la app Android de campo (InmoNode-Mobile). La fuente va incluida en `assets/fonts` con su licencia OFL, que se ve en Perfil > Licencias de software. Retícula base de 8 px.

### Logo e íconos

El isotipo oficial (informe, Figura 3.1: pin de ubicación sobre cuatro lotes y dos capas) se dibuja en código con `InmoNodeMark` y, junto al logotipo «InmoNode», con `InmoNodeLogo` (`lib/core/widgets/inmonode_logo.dart`). Su geometría es la de `ic_inmonode_logo` en InmoNode-Mobile, así que ambas apps muestran la misma marca. Aparece en el inicio de sesión, la carga inicial y el riel de navegación en Web.

Los íconos de Android (mipmaps), iOS (AppIcon sin canal alfa y LaunchImage) y Web (favicon, íconos del manifiesto y `apple-touch-icon`) se generan desde ese mismo dibujo:

```bash
flutter test tool/generate_brand_icons.dart
```

En Android 8+ el ícono adaptativo y la pantalla de arranque usan los vectores de `android/app/src/main/res/drawable` (`ic_launcher_foreground`, `ic_launcher_monochrome` para íconos temáticos e `ic_inmonode_logo`). Mientras descarga la app, `web/index.html` muestra el isotipo sobre el fondo de la marca.

## Estrategia de ramas

Se aplica GitFlow:

| Rama | Propósito | Origen | Integración | Nombre |
|---|---|---|---|---|
| `main` | Versiones preparadas para publicación | Inicialización | Recibe release y hotfix | `main` |
| `develop` | Integración del desarrollo | `main` | Recibe feature y correcciones | `develop` |
| feature | Una funcionalidad por rama | `develop` | `develop` | `feature/<story-id>-<short-description>` |
| release | Preparación de versión | `develop` | `main` y `develop` | `release/<MAJOR.MINOR.PATCH>` |
| hotfix | Corrección de versión publicada | `main` | `main` y `develop` | `hotfix/<MAJOR.MINOR.PATCH>` |

Ramas de feature disponibles:

| Rama | Feature | Entrega |
|---|---|---|
| `feature/US-14-buyer-account` | `iam` | Sprint 2 |
| `feature/US-15-project-catalog` | `catalog` | Sprint 2 |
| `feature/US-16-lot-filters` | `catalog` | Release 2 |
| `feature/US-17-financing-simulation` | `quotations` | Sprint 2 |
| `feature/US-18-quotation-download` | `quotations` | Release 2 |
| `feature/US-19-separation-request` | `separations` | Release 2 |
| `feature/US-20-voucher-upload` | `vouchers` | Release 2 |
| `feature/US-21-digital-contracts` | `contracts` | Release 2 |
| `feature/US-22-contract-acknowledgment` | `contracts` | Release 2 |
| `feature/US-23-account-statement` | `account_statement` | Release 2 |
| `feature/US-24-installment-alerts` | `account_statement` | Release 2 |
| `feature/US-25-validated-receipts` | `vouchers` | Release 2 |
| `feature/US-26-no-debt-certificate` | `account_statement` | Release 2 |
| `feature/US-27-assets-dashboard` | `dashboard` | Release 2 |
| `feature/US-28-co-owner` | `contracts` | Release 2 |
| `feature/US-51-project-registration` | `catalog_admin` | Sprint 2 |
| `feature/US-52-lot-registration` | `catalog_admin` | Sprint 2 |
| `feature/US-53-lot-publication` | `catalog_admin` | Sprint 2 |
| `feature/US-54-voucher-verification` | `verifications` | Release 2 |

Flujo de trabajo:

1. Actualizar la rama asignada con `develop` antes de empezar (`git pull origin develop`).
2. Trabajar solo dentro de la carpeta del feature correspondiente y registrar sus dependencias en `dependency_injection.dart`.
3. Abrir un Pull Request hacia `develop` y no hacer push directo a `main` ni a `develop`.

## Convenciones

- **Commits:** [Conventional Commits](https://www.conventionalcommits.org/) con el formato `<type>(<scope>): <description>`, usando el feature como scope. Ejemplos: `feat(catalog): show published projects`, `fix(vouchers): reject files over 2 MB`.
- **Versionado:** Semantic Versioning (`MAJOR.MINOR.PATCH`).
- **Código en inglés; textos de interfaz en español.**
- **Dart:** [Effective Dart](https://dart.dev/effective-dart/style). Clases en `UpperCamelCase`, variables y funciones en `lowerCamelCase`, archivos y carpetas en `snake_case`.
- Cada dependencia nueva se agrega con `flutter pub add` en la rama del feature que la necesita.
