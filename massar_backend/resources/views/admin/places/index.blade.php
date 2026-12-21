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
            <!-- Filter by category -->
            <form action="{{ route('admin.places.index') }}" method="GET" class="flex space-x-2">
                <select name="category" class="border rounded px-3 py-2" onchange="this.form.submit()">
                    <option value="">All Categories</option>
                    @foreach(\App\Models\Place::CATEGORIES as $id => $title)
                        <option value="{{ $id }}" @selected(request('category') === $id)>{{ $title }}</option>
                    @endforeach
                </select>

                <!-- In the app or hidden -->
                <select name="visible" class="border rounded px-3 py-2" onchange="this.form.submit()">
                    <option value="">Shown and hidden</option>
                    <option value="1" @selected(request('visible') === '1')>Shown in the app</option>
                    <option value="0" @selected(request('visible') === '0')>Hidden</option>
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
                
                <!-- Filter by phone -->
                <select name="phone" class="border rounded px-3 py-2" onchange="this.form.submit()">
                    <option value="">Any phone</option>
                    <option value="missing" {{ request('phone') == 'missing' ? 'selected' : '' }}>Without phone ({{ $missingPhones }})</option>
                    <option value="has" {{ request('phone') == 'has' ? 'selected' : '' }}>With phone</option>
                </select>

                <!-- Search -->
                <input type="text" name="search" value="{{ request('search') }}" placeholder="Name, phone or address" class="border rounded px-3 py-2">
                <button type="submit" class="bg-gray-600 text-white px-4 py-2 rounded hover:bg-gray-700">Search</button>
            </form>
        </div>
    </div>

    @if($errors->any())
        <div class="bg-red-100 border border-red-400 text-red-700 px-4 py-3 rounded mb-4">
            {{ $errors->first() }}
        </div>
    @endif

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
                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Category</th>
                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Phone</th>
                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Location</th>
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
    $images = $place->images ?? [];
@endphp
                                @if(!empty($images))
                                    <img src="{{ asset(\App\Models\Place::imageUrl($images[0])) }}" alt="{{ $place->name }}" class="h-10 w-10 rounded object-cover">
                                @else
                                    <div class="h-10 w-10 bg-gray-200 rounded flex items-center justify-center">
                                        <span class="text-gray-400 text-xs">No img</span>
                                    </div>
                                @endif
                            </td>
                            <td class="px-6 py-4 whitespace-nowrap font-medium">
                                {{ $place->name }}
                                @if($place->name_en && $place->name_en !== $place->name)
                                    <div class="text-xs text-gray-500" dir="ltr">{{ $place->name_en }}</div>
                                @endif
                            </td>
                            <td class="px-6 py-4 whitespace-nowrap">
                                <span class="px-2 py-1 text-xs rounded-full {{ $place->type == 'restaurant' ? 'bg-orange-100 text-orange-800' : 'bg-blue-100 text-blue-800' }}">
                                    {{ \App\Models\Place::CATEGORIES[$place->category] ?? ucfirst($place->type) }}
                                </span>
                                @unless($place->is_visible)
                                    <span class="px-2 py-1 text-xs rounded-full bg-gray-200 text-gray-700">Hidden</span>
                                @endunless
                            </td>
                            <td class="px-6 py-4 whitespace-nowrap">
                                {{-- Quick edit: type the number and press Enter or Save. --}}
                                <form action="{{ route('admin.places.phone', $place) }}" method="POST" class="flex items-center space-x-1">
                                    @csrf
                                    @method('PATCH')
                                    <input type="tel" name="phone" value="{{ $place->phone }}" placeholder="Add phone" maxlength="30" dir="ltr"
                                           aria-label="Phone of {{ $place->name }}"
                                           class="w-36 border rounded px-2 py-1 text-sm {{ $place->phone ? '' : 'border-amber-400 bg-amber-50' }}">
                                    <button type="submit" class="text-sm text-indigo-600 hover:text-indigo-900">Save</button>
                                </form>
                            </td>
                            <td class="px-6 py-4 whitespace-nowrap">
                                @if($place->latitude !== null && $place->longitude !== null)
                                    <a href="https://www.google.com/maps/search/?api=1&query={{ $place->latitude }},{{ $place->longitude }}" target="_blank" rel="noopener" class="text-indigo-600 hover:text-indigo-900">Map</a>
                                @else
                                    <span class="text-gray-400">Not set</span>
                                @endif
                            </td>
                            <td class="px-6 py-4 whitespace-nowrap">{{ $place->province?->name ?? 'No Province' }}</td>
                            <td class="px-6 py-4 whitespace-nowrap">
                                @if($place->price_label)
                                    {{ $place->price_label }}
                                @elseif($place->min_price !== null && $place->max_price !== null)
                                    ${{ number_format($place->min_price, 0) }} - ${{ number_format($place->max_price, 0) }}
                                @else
                                    <span class="text-gray-400">Not set</span>
                                @endif
                            </td>
                            <td class="px-6 py-4 whitespace-nowrap">
                                @if($place->ratings_count > 0)
                                    <span class="text-yellow-500">★</span> {{ number_format($place->rating, 1) }}
                                    <span class="text-xs text-gray-500">({{ $place->ratings_count }})</span>
                                @else
                                    <span class="text-gray-400">No rating</span>
                                @endif
                            </td>
                            <td class="px-6 py-4 whitespace-nowrap text-sm font-medium">
                                <a href="{{ route('admin.places.edit', $place) }}" class="text-indigo-600 hover:text-indigo-900 mr-3">Edit</a>
                                <a href="{{ route('admin.offers.create', ['place_id' => $place->id]) }}" class="text-green-600 hover:text-green-900 mr-3">Add offer</a>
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
