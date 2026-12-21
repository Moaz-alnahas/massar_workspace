{{-- English text, last day and on/off. $offer is null when creating. --}}
@php($offer ??= null)
<div class="grid grid-cols-1 md:grid-cols-2 gap-4 mb-6">
    <div>
        <label for="title_en" class="block text-sm font-medium text-gray-700 mb-2">Title (English)</label>
        <input type="text" id="title_en" name="title_en" value="{{ old('title_en', $offer?->title_en) }}" maxlength="255" dir="ltr"
               class="w-full border rounded-lg px-3 py-2">
        @error('title_en')<span class="text-red-500 text-sm">{{ $message }}</span>@enderror
    </div>
    <div>
        <label for="description_en" class="block text-sm font-medium text-gray-700 mb-2">Description (English)</label>
        <input type="text" id="description_en" name="description_en" value="{{ old('description_en', $offer?->description_en) }}" dir="ltr"
               class="w-full border rounded-lg px-3 py-2">
        @error('description_en')<span class="text-red-500 text-sm">{{ $message }}</span>@enderror
    </div>
    <div>
        <label for="valid_until" class="block text-sm font-medium text-gray-700 mb-2">Last day (empty: no end)</label>
        <input type="date" id="valid_until" name="valid_until" value="{{ old('valid_until', $offer?->valid_until?->toDateString()) }}"
               class="w-full border rounded-lg px-3 py-2">
        @error('valid_until')<span class="text-red-500 text-sm">{{ $message }}</span>@enderror
    </div>
    <label class="flex items-center text-sm text-gray-700">
        <input type="hidden" name="is_active" value="0">
        <input type="checkbox" name="is_active" value="1" class="mr-2" @checked(old('is_active', $offer?->is_active ?? true))>
        Show this offer in the app
    </label>
</div>
