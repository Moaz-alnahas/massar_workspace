@extends('admin.layout')

@section('title', 'Edit Place - Massar Admin')
@section('page-title', 'Edit Place')

@section('content')
    <div class="max-w-2xl">
        <div class="bg-white rounded-lg shadow p-6">
            <form action="{{ route('admin.places.update', $place) }}" method="POST" enctype="multipart/form-data">
                @csrf
                @method('PUT')
                
                <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                    <div class="mb-4">
                        <label for="name" class="block text-sm font-medium text-gray-700 mb-2">Name *</label>
                        <input type="text" id="name" name="name" value="{{ old('name', $place->name) }}" required
                               class="w-full border rounded-lg px-3 py-2 @error('name') border-red-500 @enderror">
                        @error('name')
                            <span class="text-red-500 text-sm">{{ $message }}</span>
                        @enderror
                    </div>

                    <div class="mb-4">
                        <label for="name_en" class="block text-sm font-medium text-gray-700 mb-2">Name (English)</label>
                        <input type="text" id="name_en" name="name_en" value="{{ old('name_en', $place->name_en) }}" dir="ltr"
                               class="w-full border rounded-lg px-3 py-2 @error('name_en') border-red-500 @enderror">
                        @error('name_en')
                            <span class="text-red-500 text-sm">{{ $message }}</span>
                        @enderror
                    </div>

                    <div class="mb-4">
                        <label for="category" class="block text-sm font-medium text-gray-700 mb-2">Category *</label>
                        <select id="category" name="category" required
                                class="w-full border rounded-lg px-3 py-2 @error('category') border-red-500 @enderror">
                            <option value="">Select Category</option>
                            @foreach(\App\Models\Place::CATEGORIES as $id => $title)
                                <option value="{{ $id }}" @selected(old('category', $place->category) === $id)>{{ $title }}</option>
                            @endforeach
                        </select>
                        @error('category')
                            <span class="text-red-500 text-sm">{{ $message }}</span>
                        @enderror
                    </div>

                    <div class="mb-4">
                        <label for="province_id" class="block text-sm font-medium text-gray-700 mb-2">Province *</label>
                        <select id="province_id" name="province_id" required
                                class="w-full border rounded-lg px-3 py-2 @error('province_id') border-red-500 @enderror">
                            <option value="">Select Province</option>
                            @foreach($provinces as $province)
                                <option value="{{ $province->id }}" {{ old('province_id', $place->province_id) == $province->id ? 'selected' : '' }}>
                                    {{ $province->name }}
                                </option>
                            @endforeach
                        </select>
                        @error('province_id')
                            <span class="text-red-500 text-sm">{{ $message }}</span>
                        @enderror
                    </div>

                    <div class="mb-4">
                        <label for="min_price" class="block text-sm font-medium text-gray-700 mb-2">Min Price ($)</label>
                        <input type="number" id="min_price" name="min_price" value="{{ old('min_price', $place->min_price) }}" min="0" step="0.01"
                               class="w-full border rounded-lg px-3 py-2 @error('min_price') border-red-500 @enderror">
                        @error('min_price')
                            <span class="text-red-500 text-sm">{{ $message }}</span>
                        @enderror
                    </div>

                    <div class="mb-4">
                        <label for="phone" class="block text-sm font-medium text-gray-700 mb-2">Phone number (shown in the app with a Call button)</label>
                        <input type="tel" id="phone" name="phone" value="{{ old('phone', $place->phone) }}" placeholder="e.g., +963 11 123 4567" maxlength="30"
                               class="w-full border rounded-lg px-3 py-2 @error('phone') border-red-500 @enderror">
                        @error('phone')
                            <span class="text-red-500 text-sm">{{ $message }}</span>
                        @enderror
                    </div>

                    <div class="mb-4">
                        <label for="address" class="block text-sm font-medium text-gray-700 mb-2">Address</label>
                        <input type="text" id="address" name="address" value="{{ old('address', $place->address) }}" maxlength="255"
                               class="w-full border rounded-lg px-3 py-2 @error('address') border-red-500 @enderror">
                        @error('address')
                            <span class="text-red-500 text-sm">{{ $message }}</span>
                        @enderror
                    </div>

                    <div class="mb-4">
                        <label for="address_en" class="block text-sm font-medium text-gray-700 mb-2">Address (English)</label>
                        <input type="text" id="address_en" name="address_en" dir="ltr" value="{{ old('address_en', $place->address_en) }}" maxlength="255"
                               class="w-full border rounded-lg px-3 py-2 @error('address_en') border-red-500 @enderror">
                        @error('address_en')
                            <span class="text-red-500 text-sm">{{ $message }}</span>
                        @enderror
                    </div>

                    <div class="mb-4">
                        <label for="latitude" class="block text-sm font-medium text-gray-700 mb-2">Latitude</label>
                        <input type="number" id="latitude" name="latitude" value="{{ old('latitude', $place->latitude) }}" placeholder="e.g., 33.5138" min="-90" max="90" step="any"
                               class="w-full border rounded-lg px-3 py-2 @error('latitude') border-red-500 @enderror">
                        <p class="text-gray-500 text-xs mt-1">For the app's map and route. In Google Maps, long-press the place and copy the two numbers.</p>
                        @error('latitude')
                            <span class="text-red-500 text-sm">{{ $message }}</span>
                        @enderror
                    </div>

                    <div class="mb-4">
                        <label for="longitude" class="block text-sm font-medium text-gray-700 mb-2">Longitude</label>
                        <input type="number" id="longitude" name="longitude" value="{{ old('longitude', $place->longitude) }}" placeholder="e.g., 36.2765" min="-180" max="180" step="any"
                               class="w-full border rounded-lg px-3 py-2 @error('longitude') border-red-500 @enderror">
                        <p class="text-gray-500 text-xs mt-1">For the app's map and route. In Google Maps, long-press the place and copy the two numbers.</p>
                        @error('longitude')
                            <span class="text-red-500 text-sm">{{ $message }}</span>
                        @enderror
                    </div>

                    <div class="mb-4">
                        <label for="max_price" class="block text-sm font-medium text-gray-700 mb-2">Max Price ($)</label>
                        <input type="number" id="max_price" name="max_price" value="{{ old('max_price', $place->max_price) }}" min="0" step="0.01"
                               class="w-full border rounded-lg px-3 py-2 @error('max_price') border-red-500 @enderror">
                        @error('max_price')
                            <span class="text-red-500 text-sm">{{ $message }}</span>
                        @enderror
                    </div>

                    <div class="mb-4">
                        <label for="opening_time" class="block text-sm font-medium text-gray-700 mb-2">Opening Time</label>
                        <input type="text" id="opening_time" name="opening_time" value="{{ old('opening_time', $place->opening_time) }}" placeholder="e.g., 9:00 AM"
                               class="w-full border rounded-lg px-3 py-2 @error('opening_time') border-red-500 @enderror">
                        @error('opening_time')
                            <span class="text-red-500 text-sm">{{ $message }}</span>
                        @enderror
                    </div>

                    <div class="mb-4">
                        <label for="closing_time" class="block text-sm font-medium text-gray-700 mb-2">Closing Time</label>
                        <input type="text" id="closing_time" name="closing_time" value="{{ old('closing_time', $place->closing_time) }}" placeholder="e.g., 10:00 PM"
                               class="w-full border rounded-lg px-3 py-2 @error('closing_time') border-red-500 @enderror">
                        @error('closing_time')
                            <span class="text-red-500 text-sm">{{ $message }}</span>
                        @enderror
                    </div>
                </div>

                <div class="mb-6">
                    <label for="description" class="block text-sm font-medium text-gray-700 mb-2">Description *</label>
                    <textarea id="description" name="description" rows="4" required
                              class="w-full border rounded-lg px-3 py-2 @error('description') border-red-500 @enderror">{{ old('description', $place->description) }}</textarea>
                    @error('description')
                        <span class="text-red-500 text-sm">{{ $message }}</span>
                    @enderror
                </div>

                <div class="mb-6">
                    <label for="description_en" class="block text-sm font-medium text-gray-700 mb-2">Description (English)</label>
                    <textarea id="description_en" name="description_en" rows="3" dir="ltr"
                              class="w-full border rounded-lg px-3 py-2 @error('description_en') border-red-500 @enderror">{{ old('description_en', $place->description_en) }}</textarea>
                    <p class="text-sm text-gray-500 mt-1">Shown when the app is in English.</p>
                    @error('description_en')
                        <span class="text-red-500 text-sm">{{ $message }}</span>
                    @enderror
                </div>

                @include('admin.places._heritage')

                @include('admin.places._image_links')

                <div class="mb-6">
                    <label for="images" class="block text-sm font-medium text-gray-700 mb-2">Current Images</label>
                    <div class="grid grid-cols-3 gap-2 mb-4">
                        @if(!empty($place->images))
                            @foreach($place->images as $image)
                                <img src="{{ asset(\App\Models\Place::imageUrl($image)) }}" alt="Place image" class="h-20 w-20 rounded object-cover">
                            @endforeach
                        @else
                            <div class="col-span-3 text-gray-500">No images uploaded</div>
                        @endif
                    </div>
                    
                    <label class="block text-sm font-medium text-gray-700 mb-2">Upload new images (replace the uploaded ones)</label>
                    <input type="file" id="images" name="images[]" accept="image/*" multiple
                           class="w-full border rounded-lg px-3 py-2 @error('images') border-red-500 @enderror">
                    @error('images')
                        <span class="text-red-500 text-sm">{{ $message }}</span>
                    @enderror
                    <p class="text-sm text-gray-500 mt-1">Allowed: jpeg, png, jpg, gif (Max: 2MB each). You can select multiple images.</p>
                </div>

                <div class="flex space-x-4">
                    <button type="submit" class="bg-blue-600 text-white px-6 py-2 rounded-lg hover:bg-blue-700">
                        Update Place
                    </button>
                    <a href="{{ route('admin.places.index') }}" class="bg-gray-300 text-gray-700 px-6 py-2 rounded-lg hover:bg-gray-400">
                        Cancel
                    </a>
                </div>
            </form>
        </div>
    </div>
@endsection
