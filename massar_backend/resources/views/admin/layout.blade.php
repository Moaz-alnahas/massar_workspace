<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>@yield('title', 'Admin Dashboard - Massar')</title>
    <script src="https://cdn.tailwindcss.com"></script>
    <style>
        .sidebar-active {
            background-color: rgb(30 58 138);
        }
    </style>
</head>
<body class="bg-gray-100">
    <div class="flex h-screen">
        <!-- Sidebar -->
        <div class="w-64 bg-blue-800 text-white">
            <div class="p-4">
                <h1 class="text-2xl font-bold">Massar Admin</h1>
            </div>
            <nav class="mt-8">
                <a href="{{ route('admin.dashboard') }}" class="block py-2 px-4 hover:bg-blue-700 {{ request()->routeIs('admin.dashboard') ? 'sidebar-active' : '' }}">
                    Dashboard
                </a>
                <a href="{{ route('admin.provinces.index') }}" class="block py-2 px-4 hover:bg-blue-700 {{ request()->routeIs('admin.provinces.*') ? 'sidebar-active' : '' }}">
                    Provinces
                </a>
                <a href="{{ route('admin.places.index') }}" class="block py-2 px-4 hover:bg-blue-700 {{ request()->routeIs('admin.places.*') ? 'sidebar-active' : '' }}">
                    Places
                </a>
                <a href="{{ route('admin.offers.index') }}" class="block py-2 px-4 hover:bg-blue-700 {{ request()->routeIs('admin.offers.*') ? 'sidebar-active' : '' }}">
                    Offers
                </a>
                <a href="{{ route('admin.users.index') }}" class="block py-2 px-4 hover:bg-blue-700 {{ request()->routeIs('admin.users.*') ? 'sidebar-active' : '' }}">
                    Users
                </a>
                <a href="{{ route('admin.ratings.index') }}" class="block py-2 px-4 hover:bg-blue-700 {{ request()->routeIs('admin.ratings.*') ? 'sidebar-active' : '' }}">
                    Ratings
                </a>
            </nav>
        </div>

        <!-- Main Content -->
        <div class="flex-1 overflow-auto">
            <!-- Top Bar -->
            <div class="bg-white shadow-sm border-b">
                <div class="px-8 py-4 flex justify-between items-center">
                    <h2 class="text-xl font-semibold">@yield('page-title', 'Dashboard')</h2>
                    <div class="flex items-center space-x-4">
                        <span class="text-gray-600">{{ Auth::user()->name }}</span>
                        <span class="px-2 py-1 text-xs rounded-full bg-blue-100 text-blue-800">
                            {{ Auth::user()->role }}
                        </span>
                        <form action="{{ route('logout') }}" method="POST">
                            @csrf
                            <button type="submit" class="text-gray-500 hover:text-gray-700">Logout</button>
                        </form>
                    </div>
                </div>
            </div>

            <!-- Page Content -->
            <div class="p-8">
                @yield('content')
            </div>
        </div>
    </div>
</body>
</html>
