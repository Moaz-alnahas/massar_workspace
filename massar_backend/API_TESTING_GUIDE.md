# API Testing Guide - Postman Collection

## 📋 **Import Collection**

1. **Download Postman** if not installed: https://www.postman.com/downloads/
2. **Open Postman** → Click "Import" → Select "File"
3. **Choose File:** `Massar_API_Postman_Collection.json`
4. **Import** → Collection will appear as "Massar Tourism API"

## 🔧 **Environment Setup**

### Create Environment Variables
1. **Open Environments** tab (top-left)
2. **Click "Add"** → Name it "Massar Local"
3. **Add Variables:**
   - `baseUrl`: `http://127.0.0.1:8000`
   - `authToken`: Leave empty initially

### Set Active Environment
- Select "Massar Local" from dropdown
- All `{{baseUrl}}` and `{{authToken}}` will be replaced automatically

## 🔐 **Authentication Flow**

### 1. User Login
```
Request: POST /auth/login
Body (JSON):
{
  "email": "admin@massar.com",
  "password": "admin123"
}

Expected Response (200):
{
  "status": true,
  "message": "Login successful",
  "data": {
    "user": {
      "id": 1,
      "name": "Admin User",
      "email": "admin@massar.com",
      "role": "admin",
      "created_at": "2026-03-23T00:00:00.000000Z"
    },
    "token": "1|abcdef123456789012345678901234567890",
    "token_type": "Bearer"
  }
}
```

### 2. Get Auth Token
- From login response, copy the `token` value
- **Set Environment Variable:** `authToken` = `1|abcdef123456789012345678901234567890`
- All future requests will automatically use this token

### 3. Test Auth
```
Request: GET /auth/profile
Headers:
  Authorization: Bearer {{authToken}}
  Content-Type: application/json

Expected Response (200):
{
  "status": true,
  "message": "Success",
  "data": {
    "id": 1,
    "name": "Admin User",
    "email": "admin@massar.com",
    "role": "admin"
  }
}
```

## 🌍 **Provinces Testing**

### Get All Provinces (Public)
```
Request: GET /provinces
Headers:
  Content-Type: application/json

Expected Response (200):
{
  "status": true,
  "message": "Success",
  "data": [
    {
      "id": 1,
      "name": "Casablanca",
      "image": "provinces/casablanca.jpg",
      "description": "Beautiful coastal city",
      "created_at": "2026-03-23T00:00:00.000000Z",
      "updated_at": "2026-03-23T00:00:00.000000Z"
    }
  ]
}
```

### Get Single Province
```
Request: GET /api/provinces/1
Headers:
  Authorization: Bearer {{authToken}}
  Content-Type: application/json

Expected Response (200):
{
  "status": true,
  "message": "Success",
  "data": {
    "id": 1,
    "name": "Casablanca",
    "image": "provinces/casablanca.jpg",
    "description": "Beautiful coastal city",
    "places_count": 5,
    "created_at": "2026-03-23T00:00:00.000000Z",
    "updated_at": "2026-03-23T00:00:00.000000Z"
  }
}
```

## 🏨 **Places Testing**

### Get All Places (Public)
```
Request: GET /places
Headers:
  Content-Type: application/json

Expected Response (200):
{
  "status": true,
  "message": "Success",
  "data": [
    {
      "id": 1,
      "name": "Restaurant ABC",
      "type": "restaurant",
      "description": "Amazing restaurant",
      "images": ["places/restaurant1.jpg", "places/restaurant2.jpg"],
      "min_price": "50.00",
      "max_price": "200.00",
      "opening_time": "09:00",
      "closing_time": "23:00",
      "rating": "4.50",
      "province": {
        "id": 1,
        "name": "Casablanca"
      },
      "created_at": "2026-03-23T00:00:00.000000Z"
    }
  ]
}
```

### Filter Places (Authenticated)
```
Request: GET /api/places?type=restaurant&province_id=1&search=pizza
Headers:
  Authorization: Bearer {{authToken}}
  Content-Type: application/json

Query Parameters:
- type: restaurant
- province_id: 1
- search: pizza

Expected Response (200):
{
  "status": true,
  "message": "Success",
  "data": [
    {
      "id": 2,
      "name": "Pizza Place",
      "type": "restaurant",
      "description": "Best pizza in town",
      "rating": "5.00"
    }
  ]
}
```

### Get Single Place
```
Request: GET /api/places/1
Headers:
  Authorization: Bearer {{authToken}}
  Content-Type: application/json

Expected Response (200):
{
  "status": true,
  "message": "Success",
  "data": {
    "id": 1,
    "name": "Restaurant ABC",
    "type": "restaurant",
    "description": "Amazing restaurant with great food",
    "images": ["places/restaurant1.jpg", "places/restaurant2.jpg"],
    "min_price": "50.00",
    "max_price": "200.00",
    "opening_time": "09:00",
    "closing_time": "23:00",
    "rating": "4.50",
    "province": {
      "id": 1,
      "name": "Casablanca"
    },
    "ratings": [
      {
        "id": 1,
        "user": {
          "name": "John Doe",
          "email": "john@example.com"
        },
        "rating": 5,
        "created_at": "2026-03-23T00:00:00.000000Z"
      }
    ],
    "created_at": "2026-03-23T00:00:00.000000Z"
  }
}
```

## 🎁 **Offers Testing**

### Get All Offers
```
Request: GET /api/offers
Headers:
  Authorization: Bearer {{authToken}}
  Content-Type: application/json

Expected Response (200):
{
  "status": true,
  "message": "Success",
  "data": [
    {
      "id": 1,
      "title": "Summer Special",
      "description": "Amazing summer discount",
      "image": "offers/summer1.jpg",
      "discount": "25.00",
      "price": "100.00",
      "province": {
        "id": 1,
        "name": "Casablanca"
      },
      "place": null,
      "created_at": "2026-03-23T00:00:00.000000Z"
    }
  ]
}
```

## ⭐ **Ratings Testing**

### Create Rating
```
Request: POST /api/ratings
Headers:
  Authorization: Bearer {{authToken}}
  Content-Type: application/json
Body (JSON):
{
  "place_id": 1,
  "rating": 5
}

Expected Response (200):
{
  "status": true,
  "message": "Rating submitted successfully",
  "data": {
    "id": 1,
    "user_id": 1,
    "place_id": 1,
    "rating": 5,
    "created_at": "2026-03-23T00:00:00.000000Z"
  }
}
```

### Update Rating
```
Request: PUT /api/ratings/1
Headers:
  Authorization: Bearer {{authToken}}
  Content-Type: application/json
Body (JSON):
{
  "rating": 4
}

Expected Response (200):
{
  "status": true,
  "message": "Rating updated successfully",
  "data": {
    "id": 1,
    "user_id": 1,
    "place_id": 1,
    "rating": 4,
    "updated_at": "2026-03-23T00:00:00.000000Z"
  }
}
```

### Delete Rating
```
Request: DELETE /api/ratings/1
Headers:
  Authorization: Bearer {{authToken}}
  Content-Type: application/json

Expected Response (200):
{
  "status": true,
  "message": "Rating deleted successfully"
}
```

## ❤️ **Favorites Testing**

### Get All Favorites
```
Request: GET /api/favorites
Headers:
  Authorization: Bearer {{authToken}}
  Content-Type: application/json

Expected Response (200):
{
  "status": true,
  "message": "Success",
  "data": [
    {
      "id": 1,
      "user_id": 1,
      "place_id": 1,
      "place": {
        "id": 1,
        "name": "Restaurant ABC",
        "type": "restaurant"
      },
      "created_at": "2026-03-23T00:00:00.000000Z"
    }
  ]
}
```

### Add to Favorites
```
Request: POST /api/favorites
Headers:
  Authorization: Bearer {{authToken}}
  Content-Type: application/json
Body (JSON):
{
  "place_id": 1
}

Expected Response (200):
{
  "status": true,
  "message": "Added to favorites successfully",
  "data": {
    "id": 1,
    "user_id": 1,
    "place_id": 1,
    "created_at": "2026-03-23T00:00:00.000000Z"
  }
}
```

### Remove from Favorites
```
Request: DELETE /api/favorites/1
Headers:
  Authorization: Bearer {{authToken}}
  Content-Type: application/json

Expected Response (200):
{
  "status": true,
  "message": "Removed from favorites successfully"
}
```

## 🔍 **Search Testing**

### Search Places
```
Request: GET /api/search?q=restaurant
Headers:
  Authorization: Bearer {{authToken}}
  Content-Type: application/json

Expected Response (200):
{
  "status": true,
  "message": "Success",
  "data": [
    {
      "id": 1,
      "name": "Restaurant ABC",
      "type": "restaurant",
      "description": "Great restaurant",
      "rating": "4.50"
    }
  ]
}
```

## 🚨 **Error Testing**

### Test Rate Limiting
```
1. Make 11 requests to /auth/login within 1 minute
2. Expected Response (429):
{
  "status": false,
  "message": "Too many attempts. Please try again later.",
  "data": {
    "retry_after": 45
  }
}
```

### Test Validation Errors
```
Request: POST /auth/register
Body (JSON):
{
  "email": "invalid-email",
  "password": "123"
}

Expected Response (422):
{
  "message": "The given data was invalid.",
  "errors": {
    "email": ["The email must be a valid email address."],
    "password": ["The password must be at least 6 characters."]
  }
}
```

### Test Unauthorized
```
Request: GET /api/profile
Headers:
  Authorization: Bearer invalid_token

Expected Response (401):
{
  "message": "Unauthenticated."
}
```

## 📝 **Testing Checklist**

### Authentication Tests
- [ ] User login with valid credentials
- [ ] User login with invalid credentials
- [ ] User registration with valid data
- [ ] User registration with invalid data
- [ ] Guest login
- [ ] Get profile with valid token
- [ ] Get profile with invalid token
- [ ] Update profile
- [ ] Change password
- [ ] Logout

### Province Tests
- [ ] Get all provinces (public)
- [ ] Get all provinces (authenticated)
- [ ] Get single province
- [ ] Test non-existent province

### Place Tests
- [ ] Get all places (public)
- [ ] Get all places (authenticated)
- [ ] Filter places by type
- [ ] Filter places by province
- [ ] Search places
- [ ] Get single place
- [ ] Test non-existent place

### Offer Tests
- [ ] Get all offers
- [ ] Test offers with valid token
- [ ] Test offers without token

### Rating Tests
- [ ] Create rating with valid data
- [ ] Create rating with invalid data
- [ ] Update rating
- [ ] Delete rating
- [ ] Test rating for non-existent place

### Favorite Tests
- [ ] Get all favorites
- [ ] Add to favorites
- [ ] Remove from favorites
- [ ] Test duplicate favorite

### Search Tests
- [ ] Search with valid query
- [ ] Search with empty query
- [ ] Search with special characters

## 🎯 **Quick Test Script**

### 1. Login and Get Token
```bash
# Use the login request to get token
# Copy the token from response to environment variable
```

### 2. Test All Endpoints
- Go through each folder in Postman collection
- Test success scenarios
- Test error scenarios
- Verify rate limiting works
- Check response formats match documentation

### 3. Admin Dashboard Testing
- Open: http://127.0.0.1:8000/login
- Login with admin credentials
- Test all CRUD operations
- Verify file uploads work
- Check data persistence

## 📊 **Expected Performance**

### Response Times
- **GET requests:** < 200ms
- **POST requests:** < 300ms
- **Search:** < 500ms (with indexing)
- **File uploads:** < 2000ms (depending on size)

### Rate Limits
- **Auth endpoints:** 10 requests/minute
- **General API:** 60 requests/minute
- **Ratings/Favorites:** 20 requests/minute

## 🔧 **Troubleshooting**

### Common Issues
1. **401 Unauthorized:** Check token is set correctly in environment
2. **422 Validation:** Check JSON syntax and required fields
3. **429 Rate Limited:** Wait for specified time or use different IP
4. **404 Not Found:** Verify endpoint URL and resource ID
5. **500 Server Error:** Check Laravel logs: `php artisan log:clear`

### Debug Tips
- Use Postman Console: View > Show Postman Console
- Check Network tab for actual HTTP requests
- Use environment variables for easy configuration changes
- Test with different user roles (admin vs regular user)

## 📱 **Flutter Integration Testing**

After API testing works:

1. **Update Flutter base URL** in your app:
   ```dart
   const String baseUrl = 'http://127.0.0.1:8000/api';
   ```

2. **Test authentication flow** in Flutter app
3. **Verify data displays** correctly in UI
4. **Test error handling** for network issues
5. **Test real-time updates** by making changes in admin panel

This comprehensive testing approach ensures your API works perfectly before integrating with Flutter!
