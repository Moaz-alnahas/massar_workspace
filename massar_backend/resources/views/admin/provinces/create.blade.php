@extends('admin.layout')

@section('title', 'Create Province - Massar Admin')
@section('page-title', 'Create New Province')

@section('content')
    <div class="max-w-2xl">
        <div class="bg-white rounded-lg shadow p-6">
            <form action="{{ route('admin.provinces.store') }}" method="POST" enctype="multipart/form-data">
                @csrf
                
                <div class="mb-4">
                    <label for="name" class="block text-sm font-medium text-gray-700 mb-2">Name *</label>
                    <input type="text" id="name" name="name" value="{{ old('name') }}" required
                           class="w-full border rounded-lg px-3 py-2 @error('name') border-red-500 @enderror">
                    @error('name')
                        <span class="text-red-500 text-sm">{{ $message }}</span>
                    @enderror
                </div>

                <div class="mb-4">
                    <label for="name_en" class="block text-sm font-medium text-gray-700 mb-2">Name (English)</label>
                    <input type="text" id="name_en" name="name_en" value="{{ old('name_en') }}" dir="ltr"
                           class="w-full border rounded-lg px-3 py-2">
                </div>

                <div class="mb-4">
                    <label for="tagline" class="block text-sm font-medium text-gray-700 mb-2">Banner line in the app</label>
                    <input type="text" id="tagline" name="tagline" value="{{ old('tagline') }}" maxlength="255" dir="rtl"
                           class="w-full border rounded-lg px-3 py-2">
                    @error('tagline')<span class="text-red-500 text-sm">{{ $message }}</span>@enderror
                </div>

                <div class="mb-4">
                    <label for="tagline_en" class="block text-sm font-medium text-gray-700 mb-2">Banner line (English)</label>
                    <input type="text" id="tagline_en" name="tagline_en" value="{{ old('tagline_en') }}" maxlength="255" dir="ltr"
                           class="w-full border rounded-lg px-3 py-2">
                    @error('tagline_en')<span class="text-red-500 text-sm">{{ $message }}</span>@enderror
                </div>

                <div class="mb-4">
                    <label for="description" class="block text-sm font-medium text-gray-700 mb-2">Description</label>
                    <textarea id="description" name="description" rows="4"
                              class="w-full border rounded-lg px-3 py-2 @error('description') border-red-500 @enderror">{{ old('description') }}</textarea>
                    @error('description')
                        <span class="text-red-500 text-sm">{{ $message }}</span>
                    @enderror
                </div>

                <div class="mb-4">
                    <label for="description_en" class="block text-sm font-medium text-gray-700 mb-2">Description (English)</label>
                    <textarea id="description_en" name="description_en" rows="4" dir="ltr"
                              class="w-full border rounded-lg px-3 py-2">{{ old('description_en') }}</textarea>
                    <p class="text-sm text-gray-500 mt-1">Shown when the app is in English.</p>
                </div>

                <div class="mb-6">
                    <label for="image" class="block text-sm font-medium text-gray-700 mb-2">Image</label>
                    <input type="file" id="image" name="image" accept="image/*"
                           class="w-full border rounded-lg px-3 py-2 @error('image') border-red-500 @enderror">
                    <input type="url" name="image_link" value="{{ old('image_link', isset($province) && $province->image && \App\Models\Place::isImageLink($province->image) ? $province->image : '') }}"
                           placeholder="https://..." dir="ltr"
                           class="w-full border rounded-lg px-3 py-2 mt-2 @error('image_link') border-red-500 @enderror">
                    <p class="text-sm text-gray-500 mt-1">Or paste a direct link to an online photo (https://...). The app opens it from there. (أو الصق رابط صورة)</p>
                    @error('image_link')
                        <span class="text-red-500 text-sm">{{ $message }}</span>
                    @enderror
                    @error('image')
                        <span class="text-red-500 text-sm">{{ $message }}</span>
                    @enderror
                    <p class="text-sm text-gray-500 mt-1">Allowed: jpeg, png, jpg, gif (Max: 2MB)</p>
                </div>

                <div class="flex space-x-4">
                    <button type="submit" class="bg-blue-600 text-white px-6 py-2 rounded-lg hover:bg-blue-700">
                        Create Province
                    </button>
                    <a href="{{ route('admin.provinces.index') }}" class="bg-gray-300 text-gray-700 px-6 py-2 rounded-lg hover:bg-gray-400">
                        Cancel
                    </a>
                </div>
            </form>
        </div>
    </div>
@endsection
