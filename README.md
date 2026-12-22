# CineGo

Aplicación móvil de **boletería de cine con selección de asientos**. El usuario consulta la cartelera, elige una función, toca las sillas libres en un mapa de la sala, paga de forma simulada y recibe un código QR por cada entrada.

Proyecto integrador final de **Desarrollo de Aplicaciones Móviles Multiplataforma (2026-1)**. Se eligió la **Alternativa A: aplicación de temática propia**.

## Integrante

| Nombre | Rol |
|---|---|
| Oscar Julian Aranguren Gonzalez | Trabajo individual: backend, base de datos, app Flutter y documentación |

## Objetivo

Resolver la compra de entradas de cine evitando que dos personas reserven la misma silla, con una reserva temporal de 5 minutos para completar el pago, y entregando una entrada con QR único.

## Credenciales de prueba (ficticias)

| Dato | Valor |
|---|---|
| Correo | `demo@cinego.com` |
| Contraseña | `Demo1234` |
| Tarjeta que **aprueba** el pago | cualquier número de 13 a 19 dígitos, por ejemplo `4242424242424242` |
| Tarjeta que **rechaza** el pago | cualquier número que termine en `0000`, por ejemplo `4242424242420000` |

El usuario demo lo crea el seed (`npm run seed`). También se puede crear una cuenta nueva desde la pantalla de registro. El pago es una simulación: no se cobra nada real.

## Tecnologías

| Capa | Tecnologías |
|---|---|
| App móvil | Flutter 3.47 (Dart), Provider, http, shared_preferences, qr_flutter |
| Backend | Node.js + NestJS, Prisma 6, JWT, bcryptjs, class-validator, Swagger |
| Base de datos | PostgreSQL 17 |
| Infraestructura | Docker y Docker Compose |

## Requisitos

- Git
- Docker y Docker Compose
- Node.js 22 o superior (incluye npm)
- Flutter SDK (canal stable) con una plataforma de ejecución: escritorio Linux, emulador de Android o Chrome

## Instalación y ejecución

Todos los comandos se ejecutan desde la carpeta indicada.

### 1. Clonar el repositorio

```bash
git clone https://github.com/dessu11/cinego-integrador.git
cd cinego-integrador
```

### 2. Variables de entorno

Hay dos archivos `.env`. Ninguno está en el repositorio; cada uno tiene su plantilla `.env.example`.

**`.env` en la raíz** (lo lee Docker Compose):

```
DB_PASSWORD=pon_una_clave
JWT_SECRET=pon_un_secreto_largo
```

**`backend/.env`** (lo leen Prisma y NestJS cuando corren en tu PC):

```
DATABASE_URL="postgresql://cinego:pon_una_clave@localhost:5433/cinego?schema=public"
PORT=3000
JWT_SECRET=pon_un_secreto_largo
```

La clave de `DATABASE_URL` debe ser **la misma** que `DB_PASSWORD`. Se recomienda una clave solo con letras y números, porque los símbolos como `@` o `:` rompen la URL. Para generar un secreto del JWT:

```bash
openssl rand -hex 32
```

### 3. Base de datos (Docker)

Desde la raíz:

```bash
docker compose up -d db
docker compose ps
```

Esperar a que `cinego-db` aparezca como `healthy`. PostgreSQL queda expuesto en `localhost:5433`.

### 4. Backend

```bash
cd backend
npm install
npx prisma generate
npx prisma migrate deploy
npm run seed
npm run start:dev
```

- `migrate deploy` crea las tablas a partir de `backend/prisma/migrations`.
- `seed` carga géneros, 4 películas, 2 salas con 104 sillas, 8 funciones, 6 productos y el usuario demo.
- La API queda en `http://localhost:3000` y la documentación Swagger en `http://localhost:3000/api/docs`.

> **Importante:** las funciones del seed se crean con fechas relativas a *hoy* (de 1 a 3 días hacia adelante) y las funciones pasadas no se pueden reservar. Si la cartelera aparece vacía o dice que una función ya comenzó, basta con volver a ejecutar `npm run seed`. Es seguro repetirlo: no duplica datos.

### 5. App Flutter

En otra terminal, con el backend corriendo:

```bash
cd mobile
flutter pub get
flutter run -d linux
```

Otras plataformas:

- **Chrome:** `flutter run -d chrome`.
- **Emulador de Android:** `flutter run`. La app usa `http://10.0.2.2:3000` automáticamente, que es como el emulador ve el `localhost` del PC. Como el backend usa HTTP sin cifrar durante el desarrollo, el `AndroidManifest.xml` debe tener `android:usesCleartextTraffic="true"` en la etiqueta `<application>`.

Entrar con las credenciales de prueba de la sección anterior.

### Alternativa: todo en Docker

Para levantar base de datos y backend en contenedores (con las migraciones aplicadas al arrancar), primero se detiene cualquier `npm run start:dev` local, porque ambos usan el puerto 3000:

```bash
docker compose up -d --build
docker compose logs backend
```

El seed se ejecuta desde el PC contra `localhost:5433` (`cd backend && npm run seed`).

## Flujo de la aplicación

1. **Login / registro** con validación de formularios. El token JWT se guarda en el dispositivo y la sesión se restaura al abrir la app.
2. **Cartelera:** películas con funciones próximas (`GET /movies`).
3. **Detalle:** sinopsis, géneros, duración y funciones disponibles.
4. **Mapa de sillas** de la sala: verde libre, gris ocupada, amarillo seleccionada (máximo 8).
5. **Checkout:** resumen, cuenta regresiva de 5 minutos y pago simulado.
6. **Confirmación** con un QR único por entrada.
7. **Mis entradas:** historial de compras con sus QR.

## Endpoints principales

| Método | Ruta | Descripción | Auth |
|---|---|---|---|
| POST | `/auth/register` | Crear cuenta | No |
| POST | `/auth/login` | Iniciar sesión, devuelve el JWT | No |
| GET | `/auth/me` | Datos del usuario autenticado | Sí |
| GET | `/movies` | Cartelera (filtros `genreId`, `featured`) | No |
| GET | `/movies/:id` | Detalle de una película con sus funciones | No |
| GET | `/showtimes/:id/seats` | Mapa de sillas de una función (libre/ocupada) | No |
| POST | `/orders` | Reservar sillas (la orden vence en 5 minutos) | Sí |
| POST | `/orders/:id/pay` | Pago simulado, genera los QR | Sí |
| POST | `/orders/:id/cancel` | Cancelar una orden pendiente y liberar las sillas | Sí |
| GET | `/orders/me` | Historial de compras | Sí |
| GET | `/orders/:id` | Detalle de una orden propia | Sí |

## Modelo de datos

`User`, `Genre`, `Movie`, `Theater` (sala), `Seat`, `Showtime` (función), `Order`, `Ticket`, `Payment`, `Product`, `OrderProduct`, `DeviceToken` y `Notification`. El esquema está en `backend/prisma/schema.prisma` y las migraciones en `backend/prisma/migrations/`.

Cadena principal: **Película → Función ← Sala → Sillas**, y **Orden → Tickets** (un ticket es una silla en una función).

## Decisiones técnicas

- **Sin doble reserva:** `Ticket` tiene un índice único `(showtimeId, seatId)`. Si dos personas eligen la misma silla a la vez, la base de datos rechaza la segunda orden completa y la API responde `409`.
- **Reserva de 5 minutos:** la orden nace `PENDING` con `expiresAt`. Al consultar sillas o crear/pagar órdenes, el servidor borra los tickets de las órdenes vencidas y las marca `EXPIRED`, sin necesidad de un proceso programado.
- **Pago atómico:** al pagar, el registro del pago, el estado de la orden y los QR se guardan en una sola transacción.
- **Precios en el servidor:** el total se calcula en el backend; la app nunca lo envía.

## Seguridad

- Contraseñas almacenadas con **bcrypt** (hash con salt); nunca en texto plano.
- Autenticación con **JWT** y guard en las rutas protegidas.
- **Validación en cliente** (formularios de Flutter) y **en servidor** (DTOs con class-validator; se descartan campos no declarados).
- Mensaje de error genérico en el login para no revelar si el correo existe.
- Las órdenes solo se pueden consultar, pagar o cancelar por su dueño.
- Credenciales y secretos fuera del repositorio (`.env` ignorado; solo se suben los `.env.example`).

## Estructura del proyecto

```
cinego-integrador/
├── compose.yaml                  PostgreSQL y backend en Docker
├── .env.example
├── backend/
│   ├── prisma/                   schema.prisma, migrations/, seed.ts
│   ├── src/
│   │   ├── auth/                 registro, login, JWT, guard
│   │   ├── movies/               cartelera y detalle
│   │   ├── showtimes/            mapa de sillas y liberación de reservas vencidas
│   │   ├── orders/               reserva, pago simulado, cancelación, historial
│   │   ├── prisma.service.ts
│   │   └── main.ts               validación global, CORS y Swagger
│   ├── Dockerfile
│   └── .env.example
└── mobile/
    ├── pubspec.yaml
    └── lib/
        ├── models/               Movie, Seat, Order, AppUser
        ├── services/             ApiService (HTTP, errores y timeout)
        ├── providers/            Auth, Movies, Seats, Orders (Provider)
        ├── screens/              login, registro, cartelera, detalle, sillas, checkout, entradas
        ├── widgets/              campos de texto y botón reutilizables
        └── utils/                validadores y formatos
```
