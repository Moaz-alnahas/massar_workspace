@extends('admin.layout')

@section('title', 'Dashboard - Massar Admin')
@section('page-title', 'Dashboard')

@section('content')
    <!-- Stats Cards -->
    <div class="grid grid-cols-1 md:grid-cols-3 gap-6 mb-8">
        <div class="bg-white p-6 rounded-lg shadow">
            <h3 class="text-lg font-semibold text-gray-600">Total Users</h3>
            <p class="text-3xl font-bold text-blue-600">{{ $stats['users'] }}</p>
        </div>
        <div class="bg-white p-6 rounded-lg shadow">
            <h3 class="text-lg font-semibold text-gray-600">Total Offers</h3>
            <p class="text-3xl font-bold text-green-600">{{ $stats['offers'] }}</p>
        </div>
        <div class="bg-white p-6 rounded-lg shadow">
            <h3 class="text-lg font-semibold text-gray-600">Total Places</h3>
            <p class="text-3xl font-bold text-purple-600">{{ $stats['places'] }}</p>
        </div>
        <div class="bg-white p-6 rounded-lg shadow">
            <h3 class="text-lg font-semibold text-gray-600">Provinces</h3>
            <p class="text-3xl font-bold text-orange-600">{{ $stats['provinces'] }}</p>
        </div>
        <div class="bg-white p-6 rounded-lg shadow">
            <h3 class="text-lg font-semibold text-gray-600">Ratings</h3>
            <p class="text-3xl font-bold text-red-600">{{ $stats['ratings'] }}</p>
        </div>
        <div class="bg-white p-6 rounded-lg shadow">
            <h3 class="text-lg font-semibold text-gray-600">Favorites</h3>
            <p class="text-3xl font-bold text-pink-600">{{ $stats['favorites'] }}</p>
        </div>
    </div>

    <!-- Recent Activity -->
    <div class="grid grid-cols-1 md:grid-cols-2 gap-6">
        <div class="bg-white p-6 rounded-lg shadow">
            <h3 class="text-lg font-semibold mb-4">Recent Users</h3>
            <div class="space-y-2">
                @foreach($recentUsers as $user)
                    <div class="flex justify-between items-center p-2 hover:bg-gray-50">
                        <div>
                            <p class="font-medium">{{ $user->name }}</p>
                            <p class="text-sm text-gray-600">{{ $user->email }}</p>
                        </div>
                        <span class="text-sm text-gray-500">{{ $user->created_at->diffForHumans() }}</span>
                    </div>
                @endforeach
            </div>
        </div>

        <div class="bg-white p-6 rounded-lg shadow">
            <h3 class="text-lg font-semibold mb-4">Recent Offers</h3>
            <div class="space-y-2">
                @foreach($recentOffers as $offer)
                    <div class="flex justify-between items-center p-2 hover:bg-gray-50">
                        <div>
                            <p class="font-medium">{{ $offer->title }}</p>
                            <p class="text-sm text-gray-600">{{ $offer->discount }}% off - ${{ $offer->price }}</p>
                        </div>
                        <span class="text-sm text-gray-500">{{ $offer->created_at->diffForHumans() }}</span>
                    </div>
                @endforeach
            </div>
        </div>
    </div>
@endsection
