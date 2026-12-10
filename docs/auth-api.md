# Authentication and Shop API

The authentication API is versioned under `/api/v1`. Swagger UI is available
at `/docs`, with the generated OpenAPI document at `/openapi.json`.

## Configuration

Set `JWT_SECRET_KEY` in the process environment or the ignored local `.env`
file. It must contain at least 32 characters. Generate a development value
locally with:

```powershell
python -c "import secrets; print(secrets.token_urlsafe(48))"
```

Set `JWT_ACCESS_TOKEN_EXPIRE_MINUTES` to a positive integer to override the
30-minute default. Never commit either value.

## Register a shop and owner

`POST /api/v1/auth/register` creates the shop and owner in one transaction.
Email addresses are normalized to lowercase and globally unique: one email
identifies one user account across the application.

Request:

```json
{
  "name": "Shop Owner",
  "email": "owner@example.com",
  "password": "secure-password-123",
  "shop_name": "Corner Shop"
}
```

Passwords must contain 8-128 characters. Successful response (`201 Created`):

```json
{
  "id": 1,
  "name": "Shop Owner",
  "email": "owner@example.com",
  "shop_id": 1,
  "role": "owner"
}
```

The response never includes the stored password hash. A duplicate email
returns `409 Conflict`; invalid input returns `422 Unprocessable Entity`.

## Log in

`POST /api/v1/auth/login`

Request:

```json
{
  "email": "owner@example.com",
  "password": "secure-password-123"
}
```

Successful response (`200 OK`):

```json
{
  "access_token": "<JWT>",
  "token_type": "bearer",
  "expires_in": 1800
}
```

Invalid email/password combinations return the same `401 Unauthorized`
response.

## Authenticated profile endpoints

Send the login token as `Authorization: Bearer <JWT>`.

- `GET /api/v1/auth/me` returns the authenticated user (`id`, `name`, `email`,
  `shop_id`, and `role`).
- `GET /api/v1/shops/me` returns that user's shop (`id`, `name`, and
  `created_at`).

Both endpoints return `401 Unauthorized` when the token is missing, invalid,
or expired. The shop endpoint derives the shop from the authenticated user;
it does not accept a client-supplied shop ID.

Database failures return a generic `500` response; internal exception details
are logged server-side and are not included in the response.
