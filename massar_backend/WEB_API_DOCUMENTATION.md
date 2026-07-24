# Massar Project - Web API Documentation

## Base URL
```
http://127.0.0.1:8000
```

## Authentication
Most endpoints require authentication using Laravel Sanctum. Include the token in the Authorization header:
```
Authorization: Bearer {your_token}
```

## API Endpoints

### Authentication Endpoints

#### Guest Login
```
POST /api/auth/guest
```
**Description:** Login as a guest user
**Response:** User token and guest user data

#### User Login
```
POST /api/auth/login
```
**Body:**
```json
{
    "email": "user@example.com",
    "password": "password"
}
```

#### User Registration
```
POST /api/auth/register
```
**Body:**
```json
{
    "name": "John Doe",
    "email": "john@example.com",
    "password": "password",
    "password_confirmation": "password"
}
```

#### Google OAuth
```
GET /api/auth/google
GET /api/auth/google/callback
```

#### Facebook OAuth
```
GET /api/auth/facebook
GET /api/auth/facebook/callback
```

#### User Profile (Authenticated)
```
GET /api/auth/profile
PUT /api/auth/profile
POST /api/auth/change-password
POST /api/auth/logout
```

### Province Endpoints

#### Get All Provinces (Public)
```
GET /api/provinces
```
**Rate Limit:** 60 requests per minute

#### Get Province Details (Public)
```
GET /api/provinces/{id}
```

#### Province Management (Admin)
```
GET /api/provinces (Authenticated - Admin)
POST /api/provinces
PUT /api/provinces/{id}
DELETE /api/provinces/{id}
```

### Place Endpoints

#### Get All Places (Public)
```
GET /api/places
```
**Rate Limit:** 60 requests per minute

#### Get Place Details (Authenticated)
```
GET /api/places/{id}
```

### Offer Endpoints

#### Get All Offers (Authenticated)
```
GET /api/offers
```
**Rate Limit:** 60 requests per minute
**Query Parameters:**
- `province_id`: Filter by province
- `place_id`: Filter by place
- `search`: Search in title/description

### Rating Endpoints (Authenticated)

#### Create Rating
```
POST /api/ratings
```
**Body:**
```json
{
    "place_id": 1,
    "rating": 4,
    "comment": "Great place!"
}
```
**Rate Limit:** 10 requests per minute

#### Update Rating
```
PUT /api/ratings/{id}
```

#### Delete Rating
```
DELETE /api/ratings/{id}
```

### Favorite Endpoints (Authenticated)

#### Get User Favorites
```
GET /api/favorites
```
**Rate Limit:** 30 requests per minute

#### Add to Favorites
```
POST /api/favorites
```
**Body:**
```json
{
    "place_id": 1
}
```
**Rate Limit:** 20 requests per minute

#### Remove from Favorites
```
DELETE /api/favorites/{id}
```

### Search Endpoints (Authenticated)

#### Search
```
GET /api/search
```
**Rate Limit:** 60 requests per minute
**Query Parameters:**
- `q`: Search query
- `type`: Search type (places, offers, all)

## Web Routes

### Main Page
```
GET /
```
**Description:** Welcome page

## Admin Dashboard Access

Since Filament had compatibility issues, you can access the database and manage data through:

### 1. Direct Database Access
Use phpMyAdmin or MySQL Workbench to connect to your database.

### 2. Custom Admin Routes
You can create custom admin routes in `routes/web.php` for management.

### 3. API Testing
Use Postman or similar tools to test the API endpoints.

## Rate Limiting

All endpoints have rate limiting applied:
- Standard endpoints: 60 requests/minute
- Auth endpoints: 10-20 requests/minute
- Sensitive operations: 5-10 requests/minute

## Error Responses

All endpoints return consistent error responses:
```json
{
    "error": "Error message",
    "status": 400
}
```

## Success Responses

Standard success response format:
```json
{
    "data": {...},
    "message": "Success message",
    "status": 200
}
```

## Testing the Application

1. **Start the server:** `php artisan serve`
2. **Access the app:** Open `http://127.0.0.1:8000` in your browser
3. **Test APIs:** Use Postman or curl to test the endpoints
4. **Database:** Your MySQL database should be running with the name 'massar'

## Sample API Usage

### Register a new user:
```bash
curl -X POST http://127.0.0.1:8000/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Test User",
    "email": "test@example.com",
    "password": "password",
    "password_confirmation": "password"
  }'
```

### Login:
```bash
curl -X POST http://127.0.0.1:8000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@example.com",
    "password": "password"
  }'
```

### Get provinces:
```bash
curl -X GET http://127.0.0.1:8000/api/provinces
```

### Get offers (with token):
```bash
curl -X GET http://127.0.0.1:8000/api/offers \
  -H "Authorization: Bearer YOUR_TOKEN_HERE"
```
