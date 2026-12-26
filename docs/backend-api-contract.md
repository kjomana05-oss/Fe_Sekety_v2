# FE SEKTY backend API contract for the mobile app

| | |
|---|---|
| API version | `v1` |
| Backend commit | `30309d6` (`main` of `ahmedshaddad00/FeSekty`) |
| Checked | 2026-12-22. Every endpoint below was called on a running backend, and the examples are real answers with sample names and ids. |
| Audience | Flutter developers. You can build the integration from this document alone. |

**Using the existing code instead.** The `develop` branch already has a working client for these APIs, merged in pull request #4. Section 9 lists the files. It is off by default. Turn it on with `--dart-define=USE_MOCK_API=false`.

## Contents

1. [Connection](#1-connection)
2. [Rules for every request](#2-rules-for-every-request)
3. [Errors](#3-errors)
4. [Sign-in and tokens](#4-sign-in-and-tokens)
5. [Endpoints](#5-endpoints)
6. [Status values](#6-status-values)
7. [App flows](#7-app-flows)
8. [Dart client example](#8-dart-client-example)
9. [Screens and existing code](#9-screens-and-existing-code)
10. [Not available yet](#10-not-available-yet)
11. [Test checklist](#11-test-checklist)

## 1. Connection

| Where the app runs | Server address |
|---|---|
| Android emulator | `http://10.0.2.2:5000` |
| iOS simulator | `http://localhost:5000` |
| Real phone | `http://<IP of the backend PC on the same Wi-Fi>:5000`. The PC firewall must allow port 5000. |
| Production | Not decided yet. It will use HTTPS. |

- API base URL: `<server>/api/mobile/v1`
- Sign-in URL: `<server>/connect/token`. It is **not** under `/api/mobile/v1`.
- Swagger, for browsing the models: `<server>/swagger`

Plain HTTP is for local development only:

- Android: `android:usesCleartextTraffic="true"` in `android/app/src/debug/AndroidManifest.xml` (already in `develop`).
- iOS: an App Transport Security exception for the development host in `Info.plist`.

Start the backend in PowerShell, from the backend repository:

```powershell
cd src\FeSekty.Web; $env:ASPNETCORE_ENVIRONMENT='Development'; dotnet run --no-launch-profile --urls http://0.0.0.0:5000
```

## 2. Rules for every request

| Header | Value | When |
|---|---|---|
| `Authorization` | `Bearer <access_token>` | Every endpoint marked "Sign-in: yes" |
| `Content-Type` | `application/json` | Requests with a JSON body |
| `Accept` | `application/json` | Every request **except** a file download, see 5.17 |
| `Accept-Language` | `en` or `ar` | Always. Without it the server may answer in Arabic. |

- **Key names are not the same everywhere.** Most models use camelCase. The driver models use snake_case: `POST /rides` (request and answer) and `/driver/car`. Copy the names exactly as written here.
- Ids are GUID strings, such as `e599bd53-6f56-5930-3793-3a25b090f167`. Do not parse them as numbers.
- Money is a JSON number and can arrive as `200` or `200.0`. Read it as `num`.
- Fields marked "nullable" are present with the value `null`.
- Lists are not paged. `GET /rides` returns at most 50 rides.
- `creationTime` is the server's local time (Egypt). It has an offset (`+03:00`) in the answer of `join`, and no offset in the other answers.
- Successful calls return `200`.

## 3. Errors

Check the HTTP status first. The body can be empty.

| Status | Meaning | Body | What the app does |
|---|---|---|---|
| `400` | A field is missing or has a wrong format | API error with `validationErrors` | Show the message next to the field |
| `401` | Token missing, expired or invalid | **Empty** | Refresh the token once, repeat the call once, otherwise open Sign in |
| `403` | A business rule refused the request | API error with a `message` | Show `error.message` as it is |
| `403` | The account is restricted by an admin | API error with `code` `FeSekty:AccountRestricted` | Show the message, clear the session and open Sign in |
| `403` | The user is not allowed, for example not the driver of the ride | **Empty** | Show a general "not allowed" message |
| `404` | The item does not exist | API error, or empty when the id is not a GUID | Show "not found" and refresh the list |
| `5xx` | Server problem | Any | Show a general message |

A business rule error is `403`, **not** `400`. Do not treat every `403` as "signed out".

Business rule error:

```json
{
  "error": {
    "code": null,
    "message": "Use the e-mail of a supported university.",
    "details": null,
    "data": {},
    "validationErrors": null
  }
}
```

Validation error:

```json
{
  "error": {
    "code": null,
    "message": "Your request is not valid!",
    "details": "The following errors were detected during validation. ...",
    "data": null,
    "validationErrors": [
      { "message": "Phone must be 10 digits.", "members": ["phone"] }
    ]
  }
}
```

`members` holds the field name in camelCase, also for snake_case models: `car_model` is reported as `carModel`.

`/connect/token` uses a different shape:

```json
{ "error": "invalid_grant", "error_description": "Invalid username or password!", "error_uri": "..." }
```

So `error` is an object in the API and a string in `/connect/token`.

Do not write app logic that compares message texts. Most business errors have no `code`, and the texts can change. The business messages in this document are in English in both languages. Validation messages are translated.

## 4. Sign-in and tokens

Both calls are `POST <server>/connect/token` with `Content-Type: application/x-www-form-urlencoded`, **not JSON**.

### 4.1 Sign in

| Field | Value |
|---|---|
| `grant_type` | `password` |
| `client_id` | `FeSekty_Mobile` |
| `scope` | `offline_access FeSekty` |
| `username` | The e-mail used at sign-up |
| `password` | The password |

There is no client secret. Never put one in the app. Without `offline_access` there is no refresh token.

`200`:

```json
{ "access_token": "eyJ...", "token_type": "Bearer", "expires_in": 3600, "refresh_token": "eyJ..." }
```

`400`:

| `error` | Case |
|---|---|
| `invalid_grant` | Wrong e-mail or password, or the account is restricted (section 6). Show `error_description`, for example `Your account is banned.` |
| `account_locked` | Too many wrong passwords. The fifth wrong password in a row locks the account for a while, and then the right password is refused too. |

### 4.2 Refresh

| Field | Value |
|---|---|
| `grant_type` | `refresh_token` |
| `client_id` | `FeSekty_Mobile` |
| `refresh_token` | The stored refresh token |

The answer has a new `access_token` **and a new `refresh_token`**. Always store both. A refused refresh token gives `400` with `invalid_grant`: clear the session and open Sign in.

### 4.3 Lifetimes

| Token | Lifetime |
|---|---|
| Access token | 1 hour (`expires_in`, in seconds) |
| Refresh token | 14 days, and every refresh returns a new one |

- Store the tokens in `flutter_secure_storage`, not in `SharedPreferences`.
- When several calls get `401` together, refresh only once and let the others wait for the result.
- Sign out: delete the stored tokens. There is no sign-out endpoint for the app.

## 5. Endpoints

All paths start with `/api/mobile/v1`.

| # | Method and path | Sign-in | Purpose |
|---|---|---|---|
| 5.1 | `GET /system/ping` | no | Check the connection |
| 5.2 | `GET /universities` | no | Supported universities |
| 5.3 | `POST /auth/register` | no | Create a student account |
| 5.4 | `POST /auth/password/forgot` | no | Send a reset code |
| 5.5 | `POST /auth/password/verify-code` | no | Check the reset code |
| 5.6 | `POST /auth/password/reset` | no | Set a new password |
| 5.7 | `GET /profile/me` | yes | Current user |
| 5.8 | `GET /rides` | yes | Rides the student can join |
| 5.9 | `POST /rides/{rideId}/join` | yes | Ask to join a ride |
| 5.10 | `POST /rides` | yes, approved driver | Publish a ride |
| 5.11 | `GET /rides/mine` | yes | Rides the user published |
| 5.12 | `GET /rides/{rideId}/join-requests` | yes, driver of the ride | Requests for a ride |
| 5.13 | `POST /join-requests/{requestId}/accept` | yes, driver of the ride | Accept a request |
| 5.14 | `POST /join-requests/{requestId}/reject` | yes, driver of the ride | Reject a request |
| 5.15 | `GET /driver/car`, `POST /driver/car` | yes | Read or send the car details |
| 5.16 | `POST /files` | yes | Upload a license or car photo |
| 5.17 | `GET /files/{id}` | yes, owner | Download a file |

### 5.1 `GET /system/ping`

```json
{ "status": "ok", "serverTimeUtc": "2026-12-22T15:34:43.4332582Z" }
```

### 5.2 `GET /universities`

```json
{
  "status": "ok",
  "universities": [
    { "id": "0d15c1e3-ea98-1de9-b4e4-3a25b090a8fe", "name": "Cairo University", "code": "CU" }
  ]
}
```

Sorted by name. The ids differ between databases, so never hard-code them.

E-mail domains accepted at sign-up today. Subdomains such as `std.cu.edu.eg` are accepted too. The list can change on the server, and this endpoint does not return the domains.

| University | Code | Domain |
|---|---|---|
| Ain Shams University | `ASU` | `asu.edu.eg` |
| Al-Azhar University | `AZU` | `azhar.edu.eg` |
| American University in Cairo | `AUC` | `aucegypt.edu` |
| British University in Egypt | `BUE` | `bue.edu.eg` |
| Cairo University | `CU` | `cu.edu.eg` |
| El Shorouk Academy | `SHA` | `sha.edu.eg` |
| German University in Cairo | `GUC` | `guc.edu.eg` |
| Helwan University | `HU` | `helwan.edu.eg` |

### 5.3 `POST /auth/register`

| Field | Type | Required | Rule |
|---|---|---|---|
| `firstName` | string | yes | Up to 64 characters |
| `lastName` | string | yes | Up to 64 characters |
| `phone` | string | yes | Exactly 10 digits, without `+20` and without the leading 0: `1012345678` |
| `email` | string | yes | University e-mail, up to 256 characters. Saved in lower case. |
| `password` | string | yes | 8 to 64 characters, with at least one digit and one capital letter |

```json
{ "firstName": "Sara", "lastName": "Ali", "phone": "1012345678", "email": "sara@std.cu.edu.eg", "password": "Secret123" }
```

`200` returns a **User** (see 5.7). It has **no tokens**: call sign-in (4.1) next with the same e-mail and password. The account is active at once, with no e-mailed code.

| Status | Message |
|---|---|
| `403` | `Use the e-mail of a supported university.` |
| `403` | `An account with this e-mail already exists. Sign in instead.` |
| `403` | `Passwords must have at least one digit ('0'-'9'). Passwords must have at least one uppercase ('A'-'Z').` (only the rules that failed) |
| `400` | Missing or badly formatted field, including a password shorter than 8 |

### 5.4 `POST /auth/password/forgot`

```json
{ "email": "sara@std.cu.edu.eg" }
```

`200` is always `{ "status": "ok" }`, also when the e-mail has no account. Do not tell the user that the e-mail was found. The server sends a **5-digit** code that is valid for 10 minutes. A new code replaces the old one.

In local development no e-mail is sent. The code is in the backend log, on a line that contains `DEV ONLY - password reset code for`.

### 5.5 `POST /auth/password/verify-code`

```json
{ "email": "sara@std.cu.edu.eg", "code": "04821" }
```

`200`: `{ "status": "ok" }`. The code stays valid for the reset call. Send it as a string, because it can start with 0.

| Status | Message |
|---|---|
| `403` | `The code is wrong or has expired. Request a new code.` |
| `400` | The code is not 5 characters |

After 5 wrong tries the code is cancelled and the user must request a new one. Wrong tries in 5.5 and 5.6 count together.

### 5.6 `POST /auth/password/reset`

```json
{ "email": "sara@std.cu.edu.eg", "code": "04821", "newPassword": "Changed123" }
```

`200`: `{ "status": "ok" }`. Then open Sign in. The code works for one successful reset only. A refused new password does not use up the code. The errors are those of 5.5 plus the password rules of 5.3.

### 5.7 `GET /profile/me`

**User**

```json
{
  "id": "9e7cf287-0d32-2ca1-f481-3a25b090dd6c",
  "userName": "omar@cu.edu.eg",
  "name": "Omar",
  "surname": "Hassan",
  "email": "omar@cu.edu.eg",
  "phone": "+201012345678",
  "universityId": "0d15c1e3-ea98-1de9-b4e4-3a25b090a8fe",
  "universityName": "Cairo University",
  "isDriver": true,
  "driverStatus": "approved",
  "roles": ["AppUser", "Driver"]
}
```

| Field | Type | Note |
|---|---|---|
| `id` | string | |
| `userName` | string | Same as the e-mail |
| `name`, `surname`, `email`, `phone` | string, nullable | `phone` includes `+20` here |
| `universityId`, `universityName` | string, nullable | |
| `isDriver` | bool | `true` after an admin approves the car |
| `driverStatus` | string | See section 6 |
| `roles` | string list | Read from the access token, so a new role appears after a refresh. Use `isDriver` for app logic. |

### 5.8 `GET /rides`

| Query | Required | Rule |
|---|---|---|
| `origin` | no | Text that the pickup point must contain |
| `destination` | no | University name or code, for example `Cairo University` or `CU`. When it is missing or unknown, the server uses the user's own university. |

The server returns rides that match all of these: going to that university, `active`, with a free seat, with at least one day today or later, and not published by the caller. An empty result is `200` with `"rides": []`.

```json
{
  "status": "ok",
  "originArea": null,
  "destinationUniversity": "Cairo University",
  "rides": [
    {
      "id": "e599bd53-6f56-5930-3793-3a25b090f167",
      "driverName": "Omar H.",
      "driverInitials": "OH",
      "rating": null,
      "ridesCount": 1,
      "carModel": "Hyundai Elantra",
      "carColor": null,
      "plateNumber": null,
      "pickupPoint": "Nasr City, Abbas El Akkad",
      "pickupTime": "8:00 AM",
      "timeRange": "Thu 24 Dec, 8:00 AM",
      "dropoffPoint": "Cairo University",
      "days": ["Thu", "Fri"],
      "seatsLeft": 1,
      "currency": "EGP",
      "yourShare": 100,
      "totalTripCost": 200.0,
      "participantsCount": 2,
      "sharedByText": "Shared by driver + 1 rider",
      "costNote": "Not a taxi fare. The driver pays a share too, so more riders means a lower share for everyone.",
      "myRequestStatus": null
    }
  ]
}
```

| Field | Type | Note |
|---|---|---|
| `id` | string | Use it in 5.9 |
| `driverName`, `driverInitials` | string | Ready to show |
| `rating` | number, nullable | `null` when the driver has no rating |
| `ridesCount` | int | Rides published by this driver |
| `carModel`, `plateNumber` | string, nullable | |
| `carColor` | string, nullable | Always `null` today |
| `pickupPoint`, `dropoffPoint` | string | |
| `pickupTime`, `timeRange` | string | Ready to show, always in English. They describe the **next** day of the ride. |
| `days` | string list | Short English names of the upcoming days |
| `seatsLeft` | int | |
| `currency` | string | `EGP` |
| `totalTripCost` | number | A fixed 200 for now, see section 10 |
| `participantsCount` | int | The driver, the accepted riders and the caller |
| `yourShare` | number | `totalTripCost / participantsCount`, rounded up |
| `sharedByText`, `costNote` | string | Ready to show, in English |
| `myRequestStatus` | string, nullable | The caller's latest request for this ride, see section 6. `null` when there is none. Use it to disable "Join this ride". |

A ride with no free seats leaves this list, also for a rider who was accepted in it.

### 5.9 `POST /rides/{rideId}/join`

No body. `200` returns a **JoinRequest**:

```json
{
  "id": "ce544b64-2a15-cdaf-a041-3a25b090f4fd",
  "rideId": "e599bd53-6f56-5930-3793-3a25b090f167",
  "riderUserId": "0a3650ea-081d-b3c6-6ade-3a25b090dac8",
  "riderName": "Sara Ali",
  "riderEmail": "sara@std.cu.edu.eg",
  "status": "pending",
  "creationTime": "2026-12-22T18:34:50.8963217+03:00"
}
```

`riderName` and `riderEmail` are nullable. A pending request does not take a seat. A rejected rider can ask again.

| Status | Message |
|---|---|
| `403` | `You cannot join your own ride.` |
| `403` | `This ride is no longer available.` |
| `403` | `This ride has no free seats.` |
| `403` | `You already asked to join this ride.` |
| `404` | The ride does not exist |

### 5.10 `POST /rides`

snake_case. Only a user with `driverStatus` = `approved` can publish.

| Field | Type | Required | Rule |
|---|---|---|---|
| `pickup_point` | string | yes | 3 to 200 characters |
| `destination` | string | yes | 3 to 200 characters |
| `seats` | int | yes | 1 to 8 |
| `days` | list | yes | 1 to 31 items, each date once |
| `days[].date` | string | yes | `yyyy-MM-dd`, today or later |
| `days[].pickup_time` | string | yes | `HH:mm`, 24 hours |
| `pickup_location` | object | no | Leave the key out when there is no map pin |
| `destination_location` | object | no | Same |
| `*_location.address` | string | no | Up to 200 characters. It is accepted but not saved. |
| `*_location.latitude` | number | yes, inside the object | -90 to 90, not `null` |
| `*_location.longitude` | number | yes, inside the object | -180 to 180, not `null` |

```json
{
  "pickup_point": "Nasr City, Abbas El Akkad",
  "destination": "Cairo University",
  "seats": 3,
  "days": [
    { "date": "2026-12-24", "pickup_time": "08:00" },
    { "date": "2026-12-25", "pickup_time": "09:30" }
  ],
  "pickup_location": { "address": "Nasr City", "latitude": 30.06, "longitude": 31.33 }
}
```

`200`: `{ "status": "ok", "id": "e599bd53-6f56-5930-3793-3a25b090f167" }`

The ride is shown to students of the **driver's own university**, whatever the `destination` text says.

| Status | Message |
|---|---|
| `403` | `Add your car details before publishing a ride.` |
| `403` | `Your car details are under review. You can publish rides after approval.` |
| `403` | `Your car details were not approved. Update them and submit again.` |
| `403` | `Your driver account is suspended.` |
| `403` | `Your account is not linked to a university.` |
| `403` | `The day 2020-01-01 is in the past.` |
| `403` | `Invalid day '1/1/2027 8 AM'. Use yyyy-MM-dd and HH:mm.` |
| `403` | `The day 2026-12-24 is listed twice.` (`code`: `FeSekty:DuplicateRideDay`) |
| `400` | Missing field, wrong type, or number out of range |

### 5.11 `GET /rides/mine`

A plain JSON list, newest first, or `[]`.

```json
[
  {
    "id": "e599bd53-6f56-5930-3793-3a25b090f167",
    "pickupPoint": "Nasr City, Abbas El Akkad",
    "destination": "Cairo University",
    "seats": 3,
    "seatsLeft": 2,
    "status": "active",
    "days": ["2026-12-24 08:00", "2026-12-25 09:30"],
    "pendingRequests": 1
  }
]
```

`days` here is `yyyy-MM-dd HH:mm`, not the short names of 5.8. Unlike 5.8, past days and rides of every status are included.

### 5.12 `GET /rides/{rideId}/join-requests`

A plain JSON list of **JoinRequest** (5.9), oldest first, with every status. `403` with an empty body when the caller is not the driver. `404` when the ride does not exist.

### 5.13 `POST /join-requests/{requestId}/accept`

No body. `{requestId}` is the `id` of the JoinRequest, not of the ride. `200` returns the JoinRequest with `"status": "accepted"`, and one seat is taken.

| Status | Case |
|---|---|
| `403` | `This request was already answered.` (`code`: `FeSekty:JoinRequestAlreadyDecided`) |
| `403` | The ride is full (`code`: `FeSekty:RideFull`) or not active (`code`: `FeSekty:RideNotActive`) |
| `403`, empty body | The caller is not the driver of the ride |
| `404` | The request does not exist |

### 5.14 `POST /join-requests/{requestId}/reject`

Same as 5.13, with `"status": "rejected"`. No seat changes, and the two "ride" errors do not apply.

### 5.15 `GET /driver/car` and `POST /driver/car`

snake_case. `GET` always returns `200`, also when nothing was sent yet:

```json
{
  "car_model": "Hyundai Elantra",
  "license_file": "9e7cf2870d322ca1f4813a25b090dd6c_bf0b2528fe9ff430f4083a25b090e9cd.png",
  "car_photo_file": "9e7cf2870d322ca1f4813a25b090dd6c_07cb7b05d3f9aca7f9513a25b091403f.jpg",
  "status": "rejected",
  "reject_reason": "License photo is not clear",
  "is_complete": false
}
```

| Field | Type | Note |
|---|---|---|
| `car_model`, `license_file`, `car_photo_file` | string, nullable | `null` when `status` is `none` |
| `status` | string | See section 6 |
| `reject_reason` | string, nullable | Written by the admin. Show it when `status` is `rejected`. |
| `is_complete` | bool | `true` for `pending` and `approved`. It does **not** mean that the driver can publish. Check `status` = `approved`. |

`POST` body:

| Field | Type | Required | Rule |
|---|---|---|---|
| `car_model` | string | yes | 2 to 40 characters |
| `license_file` | string | yes | `id` from 5.16, uploaded by the same user |
| `car_photo_file` | string | yes | `id` from 5.16, uploaded by the same user |

`200` returns the same object as `GET`, with `"status": "pending"`. An admin then reviews it. Sending again while it is `pending` updates it. Sending after `rejected` creates a new request.

| Status | Message |
|---|---|
| `403` | `Upload the license and the car photo again.` (unknown file id, or a file of another user) |
| `403` | `Your car is already approved. Contact support to change it.` |
| `403` | `Your account is suspended.` |
| `400` | Missing field or wrong length |

### 5.16 `POST /files`

`multipart/form-data` with one part named **`file`**. JPG, PNG, WEBP, HEIC or PDF, up to 5 MB. Send a file name with an extension: the server uses it when the content type is not one of these.

```json
{
  "id": "9e7cf2870d322ca1f4813a25b090dd6c_bf0b2528fe9ff430f4083a25b090e9cd.png",
  "url": "/api/mobile/v1/files/9e7cf2870d322ca1f4813a25b090dd6c_bf0b2528fe9ff430f4083a25b090e9cd.png"
}
```

Send the **`id`**, not the `url`, in `license_file` and `car_photo_file`.

| Status | Message |
|---|---|
| `403` | `Only JPG, PNG, WEBP, HEIC images or PDF files are allowed.` |
| `403` | `The file is larger than 5 MB.` |
| `400` | The `file` part is missing |

For a file well over 5 MB the server can close the connection with no answer. Check the size in the app and compress photos before the upload.

### 5.17 `GET /files/{id}`

Returns the file bytes with its own content type. Send the bearer token.

**Do not send `Accept: application/json` here.** With that header the server returns a small JSON description (`fileName`, `contentType`, `contentLength`) in place of the file. Use `Accept: */*` or leave the header out. `ApiClient` in `develop` always sends `application/json`, so a download needs its own request.

| Status | Case |
|---|---|
| `403`, empty body | The file belongs to another user |
| `404` | `File not found.` |

## 6. Status values

All values are lower case strings. Treat an unknown value as "not available", because new ones can be added.

| Field | Values |
|---|---|
| `driverStatus` (5.7), car `status` (5.15) | `none`: nothing sent. `pending`: waiting for the admin. `approved`: can publish. `rejected`: must send again. |
| JoinRequest `status`, `myRequestStatus` | `pending`, `accepted`, `rejected`, `cancelled` |
| Ride `status` (5.11) | `active`, `inprogress` (one word), `completed`, `cancelled` |

**Restricted accounts.** An admin can ban, block or suspend an account.

- Student account banned, blocked or suspended, or driver banned: no sign-in and no refresh (4.1, 4.2), and every signed-in endpoint returns `403` with `code` `FeSekty:AccountRestricted`, also with a token issued earlier. Show the message, clear the session and open Sign in.
- Driver only blocked or suspended: the user can still use the app as a rider, but cannot publish (5.10) or accept requests (5.13).
- Rides of a restricted driver are not listed, and joining one returns `This ride is no longer available.`
- Accepting a request of a restricted student returns `403` with `This student can no longer join rides.`

When the admin activates the account again, everything works as before.

## 7. App flows

**Sign up**

1. `POST /auth/register`
2. `POST /connect/token` with the same e-mail and password
3. Store both tokens
4. `GET /profile/me`

**Start of the app**

1. No stored refresh token: open Sign in.
2. Access token expired: refresh. If that is refused, clear the session and open Sign in.
3. `GET /profile/me`, then open Home.

**Forgot password**

1. `POST /auth/password/forgot`
2. `POST /auth/password/verify-code`
3. `POST /auth/password/reset` with the same code
4. Open Sign in

**Become a driver**

1. `GET /driver/car`. For `none` or `rejected`, open "Your car". For `pending`, show "under review". For `approved`, open "Create a ride".
2. `POST /files` twice: license, then car photo
3. `POST /driver/car` with the two ids
4. Wait for the admin. There is no push notification yet, so read `GET /driver/car` again when the screen opens.

**Ride**

1. Driver: `POST /rides`
2. Student: `GET /rides`, then `POST /rides/{rideId}/join`
3. Driver: `GET /rides/mine`, then `GET /rides/{rideId}/join-requests`
4. Driver: `POST /join-requests/{requestId}/accept` or `/reject`
5. Student: `GET /rides` again and read `myRequestStatus`

## 8. Dart client example

A complete client with token refresh. It needs only the `http` package. Add your own secure storage in `onTokens`.

```dart
import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message, {this.code});

  final int statusCode;
  final String message;
  final String? code;

  @override
  String toString() => message;
}

class FeSektyApi {
  FeSektyApi(this.server, {this.accessToken, this.refreshToken, this.onTokens});

  /// For example http://10.0.2.2:5000
  final String server;
  String? accessToken;
  String? refreshToken;

  /// Save the tokens here. Both are null after the session ends.
  final Future<void> Function(String? access, String? refresh)? onTokens;

  Future<bool>? _refreshing;

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$server/api/mobile/v1$path').replace(queryParameters: query);

  Map<String, String> _headers({bool json = false}) => {
    'Accept': 'application/json',
    'Accept-Language': 'en',
    if (json) 'Content-Type': 'application/json',
    if (accessToken != null) 'Authorization': 'Bearer $accessToken',
  };

  Future<void> signIn(String email, String password) => _token({
    'grant_type': 'password',
    'client_id': 'FeSekty_Mobile',
    'scope': 'offline_access FeSekty',
    'username': email.trim(),
    'password': password,
  });

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send(() => http.get(_uri(path, query), headers: _headers()));

  Future<dynamic> post(String path, [Map<String, dynamic>? body]) => _send(
    () => http.post(
      _uri(path),
      headers: _headers(json: body != null),
      body: body == null ? null : jsonEncode(body),
    ),
  );

  /// Returns the file id for license_file and car_photo_file.
  Future<String> upload(List<int> bytes, String fileName) async {
    final dynamic result = await _send(() async {
      final request = http.MultipartRequest('POST', _uri('/files'))
        ..headers.addAll(_headers())
        ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));
      return http.Response.fromStream(await request.send());
    });
    return result['id'] as String;
  }

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    var response = await request().timeout(const Duration(seconds: 20));
    if (response.statusCode == 401 && refreshToken != null && await _refresh()) {
      response = await request().timeout(const Duration(seconds: 20));
    }
    return _read(response);
  }

  // Calls that fail together share one refresh.
  Future<bool> _refresh() =>
      _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);

  Future<bool> _doRefresh() async {
    try {
      await _token({
        'grant_type': 'refresh_token',
        'client_id': 'FeSekty_Mobile',
        'refresh_token': refreshToken!,
      });
      return true;
    } on ApiException {
      accessToken = null;
      refreshToken = null;
      await onTokens?.call(null, null);
      return false;
    }
  }

  Future<void> _token(Map<String, String> form) async {
    // A map body is sent as application/x-www-form-urlencoded.
    final response = await http
        .post(Uri.parse('$server/connect/token'), body: form)
        .timeout(const Duration(seconds: 20));
    final dynamic json = _read(response);
    accessToken = json['access_token'] as String;
    refreshToken = json['refresh_token'] as String?;
    await onTokens?.call(accessToken, refreshToken);
  }

  dynamic _read(http.Response response) {
    dynamic body;
    try {
      body = response.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      body = null;
    }
    if (response.statusCode >= 200 && response.statusCode < 300) return body;

    var message = switch (response.statusCode) {
      401 => 'Your session has ended. Please sign in again.',
      403 => 'You are not allowed to do this.',
      404 => 'Not found.',
      _ => 'Something went wrong. Please try again.',
    };
    String? code;
    final dynamic error = body is Map ? body['error'] : null;
    if (error is Map) {
      final dynamic fields = error['validationErrors'];
      message = fields is List && fields.isNotEmpty
          ? fields.first['message'] as String
          : error['message'] as String? ?? message;
      code = error['code'] as String?;
    } else if (error is String) {
      message = body['error_description'] as String? ?? message;
      code = error;
    }
    throw ApiException(response.statusCode, message, code: code);
  }
}
```

Usage:

```dart
final api = FeSektyApi('http://10.0.2.2:5000');
await api.signIn('sara@std.cu.edu.eg', 'Secret123');
final rides = await api.get('/rides', query: {'origin': 'Nasr City'});
await api.post('/rides/${rides['rides'][0]['id']}/join');
```

## 9. Screens and existing code

| Screen | Endpoints | Existing code in `develop` |
|---|---|---|
| Create account, Sign in | 5.3, 4.1, 5.7 | `lib/data/services/auth_repository.dart` |
| Password recovery, Enter the code, Change password | 5.4, 5.5, 5.6 | `lib/data/services/auth_repository.dart` |
| Where to | 5.2 | `lib/api/api_manager.dart` |
| Rides near you | 5.8 | `lib/api/api_manager.dart`, `lib/api/model/ride.dart` |
| Trip details | 5.9 | `lib/api/api_manager.dart` |
| Your car | 5.15, 5.16 | `lib/data/services/car_setup_repository.dart` |
| Create a ride | 5.10 | `lib/data/services/ride_repository.dart` |
| My rides, join requests | 5.11 to 5.14 | None. The backend is ready, and the app has no screens yet. |

The shared parts are `lib/api/api_client.dart`, `lib/api/model/api_constants.dart` and `lib/data/services/user_session.dart`.

Still to do in the app code:

- Refresh the access token. Today a `401` ends the session, so the user is signed out after 1 hour. Section 8 shows how.
- Keep the tokens after the app closes.
- Read `myRequestStatus` in the `Ride` model.
- Use a real photo picker. Today a 1x1 image is uploaded when there is no real file.

Run the app against the backend:

```bash
flutter run --dart-define=USE_MOCK_API=false --dart-define=API_BASE_URL=http://10.0.2.2:5000/api/mobile/v1
```

## 10. Not available yet

Do not build screens that depend on these before the backend team confirms them.

- Code by e-mail at sign-up.
- Edit profile, change password while signed in, delete account.
- Edit, cancel, start or complete a ride from the app. Cancel a join request.
- Ratings, complaints, SOS, notifications and trip sharing.
- A list of the student's own requests. Only `myRequestStatus` in 5.8 is available.
- Plate number, seats, license number and car color in the car details.
- Real trip cost. `totalTripCost` is a fixed 200 EGP.
- Matching rides by distance. Coordinates are saved but not used in the search.
- The production address, and a mail server for the reset codes.

## 11. Test checklist

- [ ] `ping` answers from the emulator.
- [ ] Sign up with a university e-mail works. A Gmail address is refused with a clear message.
- [ ] The same e-mail twice is refused.
- [ ] Sign in works. A wrong password shows a message.
- [ ] An expired access token is refreshed without the user noticing.
- [ ] Forgot password works with the code from the backend log.
- [ ] Car details: upload two files, send, see `pending`. Publishing is refused until the approval.
- [ ] After an admin approves the driver in the portal, publishing works.
- [ ] A second student of the same university sees the ride and asks to join. A second request is refused.
- [ ] The driver accepts, and `seatsLeft` goes down by one.
- [ ] Every message from the server is shown, and an empty `403` or `401` body does not crash the app.
