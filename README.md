# Digital Khata

**Final Year Project · Android application for kirana shops in Nepal**

Digital Khata aims to help small retailers record sales, monitor stock and manage customer credit (_udhaar_). In a paper khata, a shopkeeper may have to search several pages to establish what a customer owes. The long-term goal is to make those records easier to find and maintain.

**Current implementation — account registration, authentication and role-based access.** Shopkeepers can register a shop, customers can create accounts, and a platform administrator can sign in. The amounts, customer names and reminders on the introductory screens are illustrative. The application does not yet record financial transactions.

## 1. Project objectives

- Provide a guided first launch for shopkeepers and customers.
- Link each registered shop to its owner in a single database operation.
- Authenticate all three roles through one phone-based login form.
- Enforce access permissions on the server and direct each user to the correct Android screen.
- Establish the account and shop records needed for future sales, inventory and credit features.

## 2. Implemented features

### Application startup

Android displays a native launch screen while Flutter starts. The Flutter splash then checks for a saved session. A valid session opens the user's home screen. Without a valid session, first-time users see three onboarding slides. Selecting **Skip** or **Get started** saves the onboarding preference locally. Subsequent signed-out visits open the welcome screen.

The slides introduce sales recording, stock monitoring and credit follow-up. Users can swipe, select **Next**, or use Android Back to return to an earlier slide. The welcome screen provides **Create account** and **Log in** actions.

### Accounts and permissions

| Role                    | Account creation                             | Current home screen                                             | Flutter route |
| ----------------------- | -------------------------------------------- | --------------------------------------------------------------- | ------------- |
| Shopkeeper (`OWNER`)    | Registers personal and shop details together | Name, phone, shop name and address                              | `/shopkeeper` |
| Customer (`CUSTOMER`)   | Registers personal details only              | Name, phone and a placeholder for connected shops               | `/customer`   |
| Administrator (`ADMIN`) | Created by the database seed script          | Administrator identity and a placeholder for account management | `/admin`      |

Registration signs the new user in immediately. Each home screen calls its protected API endpoint and displays **Server check: OK** on success. Confirming logout removes the saved token and clears the authenticated navigation history.

### Input validation

The Android form provides immediate feedback. The API independently validates incoming requests using [Zod schemas](backend/src/validators/auth.validator.ts).

| Field            | Rule                                                                                       |
| ---------------- | ------------------------------------------------------------------------------------------ |
| Full name        | 2–100 characters after trimming                                                            |
| Phone            | 10 digits beginning with 97 or 98. An optional `+977` prefix is removed before validation. |
| Password         | 8–64 characters with at least one English letter and one digit                             |
| Confirm password | Must match the password in the registration form                                           |
| Email            | Optional, valid, stored in lowercase and unique when provided                              |
| Shop name        | Required for owners, 2–100 characters                                                      |
| Shop address     | Required for owners, 2–200 characters                                                      |
| Shop phone       | Optional, follows the same phone format                                                    |

## 3. System architecture

```mermaid
flowchart LR
    UI[Flutter screens] --> Auth[Riverpod authentication state]
    Auth --> Repo[Authentication repository]
    Repo --> Storage[Secure token storage]
    Repo --> Dio[Dio HTTP client]
    Dio --> API[Express routes and middleware]
    API --> Controller[Controllers and Zod validation]
    Controller --> Service[Authentication service]
    Service --> Prisma[Prisma 7 with PostgreSQL adapter]
    Prisma --> DB[(PostgreSQL)]
```

| Component              | Technology                                      | Responsibility                                                   |
| ---------------------- | ----------------------------------------------- | ---------------------------------------------------------------- |
| Android interface      | Flutter, Dart, Material 3, Inter                | Screens, forms, illustrations and responsive layouts             |
| State and navigation   | Riverpod, GoRouter                              | Session state, route guards and role-specific navigation         |
| Networking and storage | Dio, Flutter Secure Storage, Shared Preferences | API requests, protected token storage and onboarding preferences |
| Backend                | Node.js, Express 5, strict TypeScript           | HTTP routes, business rules and consistent error responses       |
| Persistence            | PostgreSQL, Prisma ORM 7, `@prisma/adapter-pg`  | Relational data, schema migrations and transactional writes      |
| Authentication         | bcryptjs, JSON Web Tokens, express-rate-limit   | Password verification, signed sessions and login throttling      |
| Automated testing      | Jest, Supertest, Flutter Test                   | API integration, authentication state and interface behaviour    |

### Source code guide

| Location                                                                                                                         | Responsibility                                                                       |
| -------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------ |
| [Mobile entry point](mobile/lib/main.dart) and [application widget](mobile/lib/app.dart)                                         | Initialise Riverpod, theme and navigation                                            |
| [Core mobile modules](mobile/lib/core/)                                                                                          | API client, errors, storage, router, colours and shared widgets                      |
| [Landing feature](mobile/lib/features/landing/)                                                                                  | Splash, onboarding, welcome and Flutter illustrations                                |
| [Authentication feature](mobile/lib/features/auth/)                                                                              | Account model, repository, session controller, forms and shared home layout          |
| [Shopkeeper](mobile/lib/features/shopkeeper/), [customer](mobile/lib/features/customer/) and [admin](mobile/lib/features/admin/) | Role-specific home screens                                                           |
| [Icon generator](mobile/tool/generate_app_icon.dart)                                                                             | Draws the open-book launcher artwork                                                 |
| [Server](backend/src/server.ts) and [Express application](backend/src/app.ts)                                                    | Start the HTTP listener and configure middleware and routes                          |
| [Routes](backend/src/routes/), [controllers](backend/src/controllers/) and [validators](backend/src/validators/)                 | Map endpoints, validate requests and return responses                                |
| [Authentication service](backend/src/services/auth.service.ts)                                                                   | Register users, verify credentials, retrieve profiles and maintain the administrator |
| [Middleware](backend/src/middleware/) and [utilities](backend/src/utils/)                                                        | Check permissions, handle errors, sign tokens and hash passwords                     |
| [Prisma configuration](backend/prisma.config.ts) and [database files](backend/prisma/)                                           | Define the schema, migration history and administrator scripts                       |

## 4. Database design

The [Prisma schema](backend/prisma/schema.prisma) defines two application tables. Each store belongs to exactly one user. A user can own at most one store.

```mermaid
erDiagram
    User ||--o| Store : owns
    User {
        uuid id PK
        string fullName
        string phone UK
        string email UK "optional"
        string passwordHash
        Role role
        UserStatus status
        datetime createdAt
        datetime updatedAt
    }
    Store {
        uuid id PK
        uuid ownerId FK,UK
        string name
        string address
        string phone "optional"
        datetime createdAt
        datetime updatedAt
    }
```

- **Atomic registration.** Prisma creates the owner and store in one nested write. If either insert fails, neither record is saved.
- **Account status.** New accounts default to `ACTIVE`. The server denies access to `SUSPENDED` accounts, including those with an existing token.
- **Single administrator.** The [initial migration](backend/prisma/migrations/20261212155721_init/migration.sql) includes a partial unique index for the administrator role. The seed script creates the first administrator and leaves an existing one unchanged.

## 5. API reference

The local API runs at `http://localhost:4000/api`. The Android emulator reaches the same server through `http://10.0.2.2:4000/api`. Paths below are relative to that base URL.

| Method | Path             | Access                         | Successful response          |
| ------ | ---------------- | ------------------------------ | ---------------------------- |
| GET    | `/health`        | Public                         | 200 · Server status          |
| POST   | `/auth/register` | Public, owner or customer only | 201 · Token and user profile |
| POST   | `/auth/login`    | Public, all three roles        | 200 · Token and user profile |
| GET    | `/auth/me`       | Authenticated                  | 200 · Current user profile   |
| GET    | `/owner/ping`    | Owner only                     | 200 · Confirmation and role  |
| GET    | `/customer/ping` | Customer only                  | 200 · Confirmation and role  |
| GET    | `/admin/ping`    | Administrator only             | 200 · Confirmation and role  |

Send JSON request bodies with `Content-Type: application/json`. Login accepts `phone` and `password`. Registration also accepts `role`, `fullName`, optional `email` and the applicable shop fields. Protected requests require `Authorization: Bearer <token>`.

A successful profile contains `id`, `fullName`, `phone`, `email`, `role` and `status`. An owner profile also includes the store ID, name and address. Password hashes are excluded.

| HTTP status | Meaning                                                                |
| ----------- | ---------------------------------------------------------------------- |
| 400         | Invalid input. The response can include field-specific messages.       |
| 401         | Incorrect credentials or missing, expired or invalid token             |
| 403         | Suspended account, prohibited registration or insufficient permissions |
| 409         | Phone number or email already registered                               |
| 429         | Login attempt limit reached                                            |
| 500         | Unexpected server error. Internal stack traces stay on the server.     |

## 6. Authentication and session handling

1. The server checks the submitted credentials. Passwords are processed with SHA-256 before bcrypt so long multibyte inputs fit within bcrypt's input limit.
2. After successful authentication, the server issues a signed JWT containing the user ID and role, with a configured expiry of seven days by default.
3. Flutter stores the token in secure storage. Dio attaches it to subsequent requests.
4. On startup, the app calls `/auth/me` when a token exists. The server verifies the signature and expiry, then loads the current account and checks its status and role.
5. A 401 or 403 during restoration signs the user out. A temporary connection failure preserves the token for a later launch.

The login endpoint allows ten attempts per IP address every fifteen minutes. An incorrect phone number and an incorrect password produce the same credential error. Logout removes the device's token. The current implementation does not revoke copies of an issued token on the server.

## 7. Local development setup

The following PowerShell commands assume a Windows checkout at `G:\FYP`. The development environment used Node.js 26, PostgreSQL 18, Flutter 3.50.3, Dart 3.14.3 and an Android 17 Pixel 6a emulator. These are the versions used for verification.

### First-time backend setup

Start PostgreSQL and create the two databases if they do not already exist. Use a PostgreSQL account with permission to create databases.

```powershell
Set-Location G:\FYP\backend
npm.cmd ci
createdb -h localhost -U postgres digital_khata
createdb -h localhost -U postgres digital_khata_test

if (!(Test-Path .env)) { Copy-Item .env.example .env }
if (!(Test-Path .env.test)) { Copy-Item .env.example .env.test }
```

Configure both files using [the environment template](backend/.env.example). Keep the files private and use separate test credentials and signing secrets.

| Variable         | Configuration                                                                                                                 |
| ---------------- | ----------------------------------------------------------------------------------------------------------------------------- |
| `PORT`           | Local API port, normally `4000`                                                                                               |
| `DATABASE_URL`   | PostgreSQL connection URL with a URL-encoded password. Use `digital_khata` in `.env` and `digital_khata_test` in `.env.test`. |
| `JWT_SECRET`     | Random signing secret of at least 32 characters                                                                               |
| `JWT_EXPIRES_IN` | Token lifetime, normally `7d`                                                                                                 |
| `ADMIN_NAME`     | Platform administrator's full name                                                                                            |
| `ADMIN_PHONE`    | Unique ten-digit administrator phone number                                                                                   |
| `ADMIN_PASSWORD` | Strong administrator password that meets the validation rules                                                                 |

Generate the local Prisma client, apply the existing migration and initialise the administrator.

```powershell
npx.cmd prisma generate
npx.cmd prisma migrate deploy
npm.cmd run seed
```

Running the seed again prints `Admin already exists`. To update the existing account, edit the administrator settings in `backend/.env`, run `npm.cmd run admin:update` from the backend directory and restart the API. The update script changes the existing account without creating a second administrator.

### Running the project

**Terminal 1 — backend**

```powershell
Set-Location G:\FYP\backend
npm.cmd run dev
```

**Terminal 2 — Android application**

```powershell
Set-Location G:\FYP\mobile
Invoke-RestMethod http://localhost:4000/api/health
flutter pub get
flutter emulators
flutter emulators --launch Pixel_6a
flutter devices
```

Skip the launch command when the Pixel 6a is already running. Use the device ID assigned to that emulator. During verification the Pixel 6a used `emulator-5556` while a second emulator was connected.

```powershell
flutter run -d emulator-5556
```

For a physical Android phone, connect the phone and development computer to the same trusted network. Replace the placeholders below with the connected device ID and the computer's local IPv4 address.

```powershell
flutter run -d <device-id> --dart-define=API_BASE_URL=http://<computer-ip>:4000/api
```

Plain HTTP is enabled only for Android debug builds. A release build requires an HTTPS API URL. The local API listens on all network interfaces, so restrict development access to trusted devices.

## 8. Testing and verification

### Automated checks

**The backend suite clears records in the dedicated test database before running.** Verify that `backend/.env.test` points to `digital_khata_test`. The suite checks the database name before deleting test records.

```powershell
Set-Location G:\FYP\backend
npm.cmd test
npx.cmd prisma migrate status

Set-Location G:\FYP\mobile
flutter analyze
flutter test
```

| Check                                                                                              | Verified result                              |
| -------------------------------------------------------------------------------------------------- | -------------------------------------------- |
| TypeScript compilation                                                                             | Passed as part of the backend test command   |
| [Jest and Supertest](backend/tests/auth.test.mjs)                                                  | 17 tests passed                              |
| PostgreSQL migration status                                                                        | Initial migration applied, schema up to date |
| Flutter static analysis                                                                            | No issues reported                           |
| [Session tests](mobile/test/auth_test.dart) and [opening flow tests](mobile/test/widget_test.dart) | 5 tests passed                               |
| Pixel 6a, Android 17                                                                               | Debug APK built, installed and launched      |

The backend suite covers registration, duplicate records, validation, login, administrator seeding, missing or invalid tokens, suspended users, role checks and rate limiting. Flutter tests cover onboarding, form behaviour, pasting a phone number with `+977`, session recovery, protected navigation and logout. Layout checks include a 360 × 640 viewport and 200% text scaling.

### Role access verification

Live API calls made through PowerShell produced the following HTTP status codes. Each row represents a signed-in user calling all three protected endpoints.

| Signed-in role | `/owner/ping` | `/customer/ping` | `/admin/ping` |
| -------------- | ------------: | ---------------: | ------------: |
| Owner          |           200 |              403 |           403 |
| Customer       |           403 |              200 |           403 |
| Administrator  |           403 |              403 |           200 |

### Demonstration checklist

1. Open the app with a fresh installation and complete onboarding.
2. Register a shopkeeper. Confirm the home screen displays the correct shop name, address and successful server check.
3. Restart the app. Confirm the saved session opens the same home screen.
4. Log out and press Back. Confirm the protected screen remains inaccessible.
5. Select customer registration. Confirm shop fields disappear and a duplicate phone number produces a field error.
6. Register a customer with an unused phone number and verify the customer home screen.
7. Log out and sign in with the seeded administrator. Confirm the administrator home opens and public registration offers only two roles.

## 9. Current limitations and planned development

The current release establishes identity, shop ownership and access control. It has no product catalogue, transaction ledger, customer-to-shop links or account-management interface. The protected home screens demonstrate access to the API.

| Planned module                | Intended functionality                                      |
| ----------------------------- | ----------------------------------------------------------- |
| Customer and shop connections | Associate customers with the shops they use                 |
| Inventory                     | Maintain products, stock quantities and reorder information |
| Sales                         | Record cash, digital and credit transactions                |
| Udhaar ledger                 | Track credit purchases, repayments and outstanding balances |
| Follow-up                     | Identify overdue balances and support customer reminders    |
| Administration                | Provide an interface for reviewing and managing accounts    |
