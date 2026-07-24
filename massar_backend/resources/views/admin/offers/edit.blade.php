@extends('admin.layout')

@section('title', 'Edit Offer - Massar Admin')
@section('page-title', 'Edit Offer')

@section('content')
    <div class="max-w-2xl">
        <div class="bg-white rounded-lg shadow p-6">
            <form action="{{ route('admin.offers.update', $offer) }}" method="POST" enctype="multipart/form-data">
                @csrf
                @method('PUT')
                
                <div class="mb-4">
                    <label for="title" class="block text-sm font-medium text-gray-700 mb-2">Title *</label>
                    <input type="text" id="title" name="title" value="{{ old('title', $offer->title) }}" required
                           class="w-full border rounded-lg px-3 py-2 @error('title') border-red-500 @enderror">
                    @error('title')
                        <span class="text-red-500 text-sm">{{ $message }}</span>
                    @enderror
                </div>

                <div class="mb-4">
                    <label for="description" class="block text-sm font-medium text-gray-700 mb-2">Description *</label>
                    <textarea id="description" name="description" rows="4" required
                              class="w-full border rounded-lg px-3 py-2 @error('description') border-red-500 @enderror">{{ old('description', $offer->description) }}</textarea>
                    @error('description')
                        <span class="text-red-500 text-sm">{{ $message }}</span>
                    @enderror
                </div>

                <div class="grid grid-cols-1 md:grid-cols-2 gap-4 mb-4">
                    <div>
                        <label for="discount" class="block text-sm font-medium text-gray-700 mb-2">Discount (%) *</label>
                        <input type="number" id="discount" name="discount" value="{{ old('discount', $offer->discount) }}" required min="0" max="100"
                               class="w-full border rounded-lg px-3 py-2 @error('discount') border-red-500 @enderror">
                        @error('discount')
                            <span class="text-red-500 text-sm">{{ $message }}</span>
                        @enderror
                    </div>

                    <div>
                        <label for="price" class="block text-sm font-medium text-gray-700 mb-2">Price ($) *</label>
                        <input type="number" id="price" name="price" value="{{ old('price', $offer->price) }}" required min="0" step="0.01"
                               class="w-full border rounded-lg px-3 py-2 @error('price') border-red-500 @enderror">
                        @error('price')
                            <span class="text-red-500 text-sm">{{ $message }}</span>
                        @enderror
                    </div>
                </div>

                <div class="mb-4">
                    <label for="image" class="block text-sm font-medium text-gray-700 mb-2">Current Image</label>
                    @if($offer->image)
                        <img src="{{ asset('storage/' . $offer->image) }}" alt="{{ $offer->title }}" class="h-20 w-20 rounded object-cover mb-2">
                    @else
                        <div class="h-20 w-20 bg-gray-200 rounded flex items-center justify-center mb-2">
                            <span class="text-gray-400 text-xs">No image</span>
                        </div>
                    @endif
                </div>

                <div class="mb-4">
                    <label for="image" class="block text-sm font-medium text-gray-700 mb-2">New Image</label>
                    <input type="file" id="image" name="image" accept="image/*"
                           class="w-full border rounded-lg px-3 py-2 @error('image') border-red-500 @enderror">
                    @error('image')
                        <span class="text-red-500 text-sm">{{ $message }}</span>
                    @enderror
                    <p class="text-sm text-gray-500 mt-1">Allowed: jpeg, png, jpg, gif (Max: 2MB). Leave empty to keep current image.</p>
                </div>

                <div class="mb-6">
                    <label class="block text-sm font-medium text-gray-700 mb-2">Location *</label>
                    <div class="space-y-2">
                        <div>
                            <label for="province_id" class="block text-sm text-gray-600 mb-1">Province</label>
                            <select id="province_id" name="province_id" class="w-full border rounded-lg px-3 py-2">
                                <option value="">Select Province</option>
                                @foreach($provinces as $province)
                                    <option value="{{ $province->id }}" {{ old('province_id', $offer->province_id) == $province->id ? 'selected' : '' }}>
                                        {{ $province->name }}
                                    </option>
                                @endforeach
                            </select>
                        </div>
                        
                        <div class="text-center text-gray-500">OR</div>
                        
                        <div>
                            <label for="place_id" class="block text-sm text-gray-600 mb-1">Place</label>
                            <select id="place_id" name="place_id" class="w-full border rounded-lg px-3 py-2">
                                <option value="">Select Place</option>
                                @foreach($places as $place)
                                    <option value="{{ $place->id }}" {{ old('place_id', $offer->place_id) == $place->id ? 'selected' : '' }}>
                                        {{ $place->name }} ({{ $place->type }})
                                    </option>
                                @endforeach
                            </select>
                        </div>
                    </div>
                    @error('relation')
                        <span class="text-red-500 text-sm">{{ $message }}</span>
                    @enderror
                    <p class="text-sm text-gray-500 mt-1">Please select either a province OR a place, not both.</p>
                </div>

                <div class="flex space-x-4">
                    <button type="submit" class="bg-blue-600 text-white px-6 py-2 rounded-lg hover:bg-blue-700">
                        Update Offer
                    </button>
                    <a href="{{ route('admin.offers.index') }}" class="bg-gray-300 text-gray-700 px-6 py-2 rounded-lg hover:bg-gray-400">
                        Cancel
                    </a>
                </div>
            </form>
        </div>
    </div>
@endsection
