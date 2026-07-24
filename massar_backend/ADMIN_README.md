# Syrian Tourism & Food Discovery - Admin Dashboard

## Overview
A complete Filament admin panel for managing the Syrian tourism and food discovery application.

## 🚀 Setup Instructions

### 1. Database Configuration
The admin panel requires a working database connection. Update your `.env` file:

```env
# For MySQL (recommended)
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=syria_tourism
DB_USERNAME=root
DB_PASSWORD=your_password

# For SQLite (alternative)
DB_CONNECTION=sqlite
DB_DATABASE=database/database.sqlite
```

### 2. Install Dependencies
```bash
composer install --ignore-platform-req=ext-intl
```

### 3. Run Migrations
```bash
php artisan migrate
```

### 4. Create Admin User
```bash
php artisan tinker
```
Then run:
```php
User::create([
    'name' => 'Admin User',
    'email' => 'admin@syria-tourism.com',
    'password' => Hash::make('admin123'),
    'role' => 'admin',
    'provider' => null,
    'provider_id' => null,
]);
```

### 5. Link Storage
```bash
php artisan storage:link
```

### 6. Access Admin Panel
Visit: `http://localhost:8000/admin`

**Login Credentials:**
- Email: `admin@syria-tourism.com`
- Password: `admin123`

## 📊 Admin Features

### 🔐 Security & Authentication
- **Role-based Access**: Only users with `role = 'admin'` can access the dashboard
- **Secure Authentication**: Protected by middleware and Laravel's built-in security
- **Session Management**: Secure session handling with CSRF protection

### 📈 Dashboard Overview
- **Statistics Cards**: Real-time counts for users, provinces, places, offers
- **Charts**: Visual representation of growth trends
- **Recent Activities**: Latest places, users, and ratings
- **Quick Stats**: Average ratings, total ratings, places with ratings

### 🏛️ Provinces Management
- **CRUD Operations**: Create, Read, Update, Delete provinces
- **Image Upload**: Province images with preview
- **Rich Text Editor**: Descriptions with formatting
- **Search & Filters**: Advanced filtering capabilities
- **Relations**: View associated places and offers

### 🏢 Places Management (Restaurants & Hotels)
- **Complete CRUD**: Full management of restaurants and hotels
- **Multiple Images**: Upload and manage multiple place images
- **Price Management**: Min/max price ranges with validation
- **Operating Hours**: Opening and closing times
- **Type Classification**: Restaurant vs Hotel categorization
- **Province Relations**: Link to Syrian provinces
- **Rating Display**: Show average ratings (read-only)

### 🏷️ Offers Management
- **Flexible Association**: Link offers to provinces OR places (exclusive)
- **Discount Management**: Percentage-based discounts
- **Pricing**: Set offer prices
- **Image Upload**: Offer images with preview
- **Validation**: Ensures exclusive province/place association

### 👥 Users Management
- **View All Users**: Complete user directory
- **Role Management**: Assign user/admin roles
- **Profile Management**: Edit user names and roles
- **Provider Display**: Show auth method (Google, Facebook, Guest, Email)
- **Secure**: Password editing disabled for security

### ⭐ Ratings Management (Read-Only)
- **View Ratings**: Complete rating history
- **User Relations**: See which users rated which places
- **Place Relations**: View ratings by place
- **Star Display**: Visual star ratings
- **Filters**: Filter by user, place, rating value
- **Security**: No editing or deletion allowed

### 📁 File Management
- **Organized Storage**: 
  - `provinces/` - Province images
  - `places/` - Place images  
  - `offers/` - Offer images
  - `profiles/` - User avatars
- **Image Preview**: In-dashboard image viewing
- **Validation**: File type and size validation
- **Public Access**: Proper URL generation

## 🎨 UI/UX Features

### Modern Interface
- **Clean Design**: Modern, responsive Filament UI
- **Dark Mode**: Built-in theme switching
- **Responsive**: Works on all device sizes
- **Intuitive Navigation**: Logical menu structure

### Advanced Features
- **Search**: Global search across all resources
- **Filters**: Advanced filtering options
- **Bulk Actions**: Mass operations support
- **Export**: Data export capabilities
- **Pagination**: Efficient data loading

## 🔧 Technical Implementation

### Filament Resources
- **ProvinceResource**: Province management
- **PlaceResource**: Restaurant/Hotel management
- **OfferResource**: Offer management
- **UserResource**: User management
- **RatingResource**: Read-only rating viewing

### Security Features
- **AdminMiddleware**: Custom middleware for role protection
- **Input Validation**: Comprehensive form validation
- **CSRF Protection**: Built-in Laravel security
- **XSS Prevention**: Input sanitization
- **SQL Injection Protection**: Eloquent ORM usage

### Performance Optimizations
- **Eager Loading**: Efficient database queries
- **Image Optimization**: Proper file handling
- **Caching**: Where applicable
- **Lazy Loading**: Large datasets

## 📋 Resource Structure

```
app/Filament/
├── Resources/
│   ├── ProvinceResource.php
│   ├── PlaceResource.php
│   ├── OfferResource.php
│   ├── UserResource.php
│   └── RatingResource.php
├── Pages/
│   └── Dashboard.php
├── Widgets/
│   └── StatsOverviewWidget.php
└── Resources/[Resource]/Pages/
    └── [Create|Edit|List|View].php
```

## 🚀 Production Deployment

### Environment Setup
1. Set production `.env` variables
2. Configure database connection
3. Set `APP_ENV=production`
4. Set `APP_DEBUG=false`

### Security Checklist
- [ ] Change default admin password
- [ ] Configure HTTPS
- [ ] Set up proper file permissions
- [ ] Configure backup strategy
- [ ] Set up monitoring

### Performance
- [ ] Configure caching
- [ ] Optimize images
- [ ] Set up CDN for images
- [ ] Configure queue system

## 🆘 Troubleshooting

### Common Issues

**Database Connection Error**
```bash
# Check .env database settings
php artisan config:cache
php artisan migrate
```

**Storage Link Issues**
```bash
php artisan storage:link
chmod -R 755 storage/
```

**Permission Issues**
```bash
chmod -R 755 storage/
chmod -R 755 bootstrap/cache/
```

**Composer Issues**
```bash
composer install --ignore-platform-req=ext-intl
composer dump-autoload
```

## 📞 Support

For issues with the admin panel:
1. Check Laravel logs: `storage/logs/laravel.log`
2. Verify database connection
3. Ensure all migrations are run
4. Check file permissions
5. Clear caches: `php artisan optimize:clear`

---

**Admin Panel Access**: `/admin`  
**Default Admin**: `admin@syria-tourism.com` / `admin123`  
**Documentation**: Complete API docs available in `API_DOCUMENTATION.md`
