# Syrian Tourism & Food Discovery API Documentation

## Base URL
```
http://localhost:8000/api
```

## Response Format
All API responses follow this consistent format:

### Success Response
```json
{
    "status": true,
    "message": "Success message",
    "data": {}
}
```

### Error Response
```json
{
    "status": false,
    "message": "Error message",
    "data": {}
}
```

### Validation Error Response
```json
{
    "status": false,
    "message": "Validation failed",
    "data": {
        "field_name": ["Error message"]
    }
}
```

---

## Authentication

### Register
**POST** `/auth/register`

**Request Body:**
```json
{
    "name": "John Doe",
    "email": "john@example.com",
    "password": "password123",
    "password_confirmation": "password123"
}
```

**Response:**
```json
{
    "status": true,
    "message": "Registration successful",
    "data": {
        "user": {
            "id": 1,
            "name": "John Doe",
            "email": "john@example.com",
            "provider": null,
            "profile_image": null,
            "created_at": "2024-01-01T00:00:00.000000Z",
            "updated_at": "2024-01-01T00:00:00.000000Z"
        },
        "token": "1|abc123...",
        "token_type": "Bearer"
    }
}
```

### Login
**POST** `/auth/login`

**Request Body:**
```json
{
    "email": "john@example.com",
    "password": "password123"
}
```

**Response:** Same as register

### Guest Login
**POST** `/auth/guest`

**Request Body:**
```json
{
    "name": "Guest User"
}
```

**Response:** Same as register (with provider: "guest")

### Social Login
**GET** `/auth/google` - Redirect to Google OAuth
**GET** `/auth/google/callback` - Handle Google callback

**GET** `/auth/facebook` - Redirect to Facebook OAuth
**GET** `/auth/facebook/callback` - Handle Facebook callback

### Get Profile
**GET** `/auth/profile`
**Headers:** `Authorization: Bearer {token}`

**Response:**
```json
{
    "status": true,
    "message": "Success",
    "data": {
        "id": 1,
        "name": "John Doe",
        "email": "john@example.com",
        "provider": null,
        "profile_image": null,
        "created_at": "2024-01-01T00:00:00.000000Z",
        "updated_at": "2024-01-01T00:00:00.000000Z"
    }
}
```

### Update Profile
**PUT** `/auth/profile`
**Headers:** `Authorization: Bearer {token}`

**Request Body:**
```json
{
    "name": "John Smith",
    "email": "johnsmith@example.com"
}
```

### Change Password
**POST** `/auth/change-password`
**Headers:** `Authorization: Bearer {token}`

**Request Body:**
```json
{
    "old_password": "password123",
    "new_password": "newpassword123",
    "new_password_confirmation": "newpassword123"
}
```

### Logout
**POST** `/auth/logout`
**Headers:** `Authorization: Bearer {token}`

---

## Provinces

### Get All Provinces
**GET** `/provinces`

**Response:**
```json
{
    "status": true,
    "message": "Success",
    "data": [
        {
            "id": 1,
            "name": "Damascus",
            "image": "http://localhost:8000/storage/provinces/damascus.jpg",
            "description": "Capital city of Syria...",
            "places_count": 25,
            "created_at": "2024-01-01T00:00:00.000000Z",
            "updated_at": "2024-01-01T00:00:00.000000Z"
        }
    ]
}
```

### Get Province Details
**GET** `/provinces/{id}`

**Response:**
```json
{
    "status": true,
    "message": "Success",
    "data": {
        "province": {
            "id": 1,
            "name": "Damascus",
            "image": "http://localhost:8000/storage/provinces/damascus.jpg",
            "description": "Capital city of Syria...",
            "places_count": 25
        },
        "places": [
            {
                "id": 1,
                "name": "Al-Hamra Restaurant",
                "type": "restaurant",
                "description": "Traditional Syrian cuisine...",
                "images": ["http://localhost:8000/storage/places/image1.jpg"],
                "min_price": 15.00,
                "max_price": 50.00,
                "opening_time": "10:00",
                "closing_time": "23:00",
                "rating": 4.5,
                "province": {...}
            }
        ],
        "offers": [...]
    }
}
```

### Create Province
**POST** `/provinces`
**Headers:** `Authorization: Bearer {token}`

**Request Body (multipart/form-data):**
```
name: "Aleppo"
description: "Historic city in northern Syria"
image: [file]
```

---

## Places

### Get All Places
**GET** `/places`

**Query Parameters:**
- `province_id` (optional) - Filter by province
- `type` (optional) - Filter by type (restaurant/hotel)
- `min_rating` (optional) - Minimum rating filter

**Response:**
```json
{
    "status": true,
    "message": "Success",
    "data": {
        "current_page": 1,
        "data": [...],
        "last_page": 5,
        "per_page": 15,
        "total": 75
    }
}
```

### Get Place Details
**GET** `/places/{id}`

**Response:**
```json
{
    "status": true,
    "message": "Success",
    "data": {
        "id": 1,
        "name": "Al-Hamra Restaurant",
        "type": "restaurant",
        "description": "Traditional Syrian cuisine...",
        "images": ["http://localhost:8000/storage/places/image1.jpg"],
        "min_price": 15.00,
        "max_price": 50.00,
        "opening_time": "10:00",
        "closing_time": "23:00",
        "rating": 4.5,
        "province": {...}
    }
}
```

---

## Ratings

### Create/Update Rating
**POST** `/ratings`
**Headers:** `Authorization: Bearer {token}`

**Request Body:**
```json
{
    "place_id": 1,
    "rating": 4
}
```

**Response:**
```json
{
    "status": true,
    "message": "Rating created successfully",
    "data": {
        "id": 1,
        "user_id": 1,
        "place_id": 1,
        "rating": 4,
        "created_at": "2024-01-01T00:00:00.000000Z",
        "updated_at": "2024-01-01T00:00:00.000000Z"
    }
}
```

---

## Favorites

### Get User Favorites
**GET** `/favorites`
**Headers:** `Authorization: Bearer {token}`

**Response:**
```json
{
    "status": true,
    "message": "Success",
    "data": {
        "data": [...],
        "pagination": {
            "current_page": 1,
            "last_page": 3,
            "per_page": 15,
            "total": 45
        }
    }
}
```

### Add to Favorites
**POST** `/favorites`
**Headers:** `Authorization: Bearer {token}`

**Request Body:**
```json
{
    "place_id": 1
}
```

### Remove from Favorites
**DELETE** `/favorites/{place_id}`
**Headers:** `Authorization: Bearer {token}`

---

## Search

### Smart Search
**GET** `/search`
**Headers:** `Authorization: Bearer {token}`

**Query Parameters:**
- `query` (optional) - Search term
- `type` (optional) - Filter by type (restaurant/hotel)
- `province_id` (optional) - Filter by province
- `min_rating` (optional) - Minimum rating
- `max_rating` (optional) - Maximum rating
- `min_price` (optional) - Minimum price
- `max_price` (optional) - Maximum price
- `sort_by` (optional) - Sort by (rating/price/name/created_at)
- `sort_order` (optional) - Sort order (asc/desc)
- `page` (optional) - Page number
- `per_page` (optional) - Items per page (max 50)

**Response:**
```json
{
    "status": true,
    "message": "Success",
    "data": {
        "data": [...],
        "pagination": {...},
        "filters": {
            "query": "restaurant",
            "type": "restaurant",
            "province_id": 1,
            "min_rating": 3,
            "max_rating": 5,
            "sort_by": "rating",
            "sort_order": "desc"
        }
    }
}
```

---

## Error Codes

- `200` - Success
- `201` - Created
- `400` - Bad Request
- `401` - Unauthorized
- `403` - Forbidden
- `404` - Not Found
- `409` - Conflict
- `422` - Validation Error
- `429` - Too Many Requests (Rate Limited)

---

## Rate Limiting

- Authentication endpoints: 10 requests per minute
- Profile updates: 20 requests per minute
- Password changes: 5 requests per minute
- CRUD operations: 30 requests per minute
- Search/Read operations: 60 requests per minute

Rate limit headers are included in responses:
- `X-RateLimit-Limit` - Maximum requests allowed
- `X-RateLimit-Remaining` - Remaining requests

---

## Security Features

- **Input Sanitization**: All inputs are automatically sanitized
- **SQL Injection Protection**: Using Eloquent ORM
- **XSS Protection**: Input encoding and output escaping
- **CSRF Protection**: Built-in Laravel CSRF protection
- **Rate Limiting**: Per-endpoint rate limiting
- **Token-based Authentication**: Laravel Sanctum tokens
