@extends('admin.layout')

@section('title', 'Places - Massar Admin')
@section('page-title', 'Places Management')

@section('content')
    <div class="mb-6 flex justify-between items-center">
        <div>
            <a href="{{ route('admin.places.create') }}" class="bg-blue-600 text-white px-4 py-2 rounded hover:bg-blue-700">
                Add New Place
            </a>
        </div>
        <div class="flex space-x-2">
            <!-- Filter by Type -->
            <form action="{{ route('admin.places.index') }}" method="GET" class="flex space-x-2">
                <select name="type" class="border rounded px-3 py-2" onchange="this.form.submit()">
                    <option value="">All Types</option>
                    <option value="restaurant" {{ request('type') == 'restaurant' ? 'selected' : '' }}>Restaurants</option>
                    <option value="hotel" {{ request('type') == 'hotel' ? 'selected' : '' }}>Hotels</option>
                </select>
                
                <!-- Filter by Province -->
                <select name="province_id" class="border rounded px-3 py-2" onchange="this.form.submit()">
                    <option value="">All Provinces</option>
                    @foreach($provinces as $province)
                        <option value="{{ $province->id }}" {{ request('province_id') == $province->id ? 'selected' : '' }}>
                            {{ $province->name }}
                        </option>
                    @endforeach
                </select>
                
                <!-- Search -->
                <input type="text" name="search" value="{{ request('search') }}" placeholder="Search places..." class="border rounded px-3 py-2">
                <button type="submit" class="bg-gray-600 text-white px-4 py-2 rounded hover:bg-gray-700">Search</button>
            </form>
        </div>
    </div>

    @if(session('success'))
        <div class="bg-green-100 border border-green-400 text-green-700 px-4 py-3 rounded mb-4">
            {{ session('success') }}
        </div>
    @endif

    <div class="bg-white rounded-lg shadow">
        <div class="overflow-x-auto">
            <table class="min-w-full">
                <thead class="bg-gray-50">
                    <tr>
                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">ID</th>
                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Images</th>
                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Name</th>
                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Type</th>
                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Province</th>
                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Price Range</th>
                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Rating</th>
                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Actions</th>
                    </tr>
                </thead>
                <tbody class="bg-white divide-y divide-gray-200">
                    @foreach($places as $place)
                        <tr class="hover:bg-gray-50">
                            <td class="px-6 py-4 whitespace-nowrap">{{ $place->id }}</td>
                            <td class="px-6 py-4 whitespace-nowrap">
                                @php
                                    $images = json_decode($place->images, true) ?? [];
                                @endphp
                                @if(!empty($images))
                                    <img src="{{ asset('storage/' . $images[0]) }}" alt="{{ $place->name }}" class="h-10 w-10 rounded object-cover">
                                @else
                                    <div class="h-10 w-10 bg-gray-200 rounded flex items-center justify-center">
                                        <span class="text-gray-400 text-xs">No img</span>
                                    </div>
                                @endif
                            </td>
                            <td class="px-6 py-4 whitespace-nowrap font-medium">{{ $place->name }}</td>
                            <td class="px-6 py-4 whitespace-nowrap">
                                <span class="px-2 py-1 text-xs rounded-full {{ $place->type == 'restaurant' ? 'bg-orange-100 text-orange-800' : 'bg-blue-100 text-blue-800' }}">
                                    {{ ucfirst($place->type) }}
                                </span>
                            </td>
                            <td class="px-6 py-4 whitespace-nowrap">{{ $place->province->name }}</td>
                            <td class="px-6 py-4 whitespace-nowrap">${{ number_format($place->min_price, 0) }} - ${{ number_format($place->max_price, 0) }}</td>
                            <td class="px-6 py-4 whitespace-nowrap">
                                @php
                                    $avgRating = $place->ratings()->avg('rating');
                                @endphp
                                @if($avgRating)
                                    <span class="text-yellow-500">★</span> {{ number_format($avgRating, 1) }}
                                @else
                                    <span class="text-gray-400">No rating</span>
                                @endif
                            </td>
                            <td class="px-6 py-4 whitespace-nowrap text-sm font-medium">
                                <a href="{{ route('admin.places.edit', $place) }}" class="text-indigo-600 hover:text-indigo-900 mr-3">Edit</a>
                                <form action="{{ route('admin.places.destroy', $place) }}" method="POST" class="inline" onsubmit="return confirm('Are you sure?')">
                                    @csrf
                                    @method('DELETE')
                                    <button type="submit" class="text-red-600 hover:text-red-900">Delete</button>
                                </form>
                            </td>
                        </tr>
                    @endforeach
                </tbody>
            </table>
        </div>
        
        <div class="px-6 py-4 bg-gray-50 border-t">
            {{ $places->links() }}
        </div>
    </div>
@endsection
