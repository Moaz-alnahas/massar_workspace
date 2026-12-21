@php
    $links = array_filter(isset($place) ? $place->images : [], [\App\Models\Place::class, 'isImageLink']);
@endphp
<div class="mb-6">
    <label for="image_links" class="block text-sm font-medium text-gray-700 mb-2">Online photos: one link per line (روابط صور، كل رابط بسطر)</label>
    <textarea id="image_links" name="image_links" rows="3" dir="ltr" placeholder="https://..."
              class="w-full border rounded-lg px-3 py-2 @error('image_links') border-red-500 @enderror">{{ old('image_links', implode("\n", $links)) }}</textarea>
    @error('image_links')
        <span class="text-red-500 text-sm">{{ $message }}</span>
    @enderror
    <p class="text-sm text-gray-500 mt-1">Direct links to the photos themselves (https://...). The app opens them from there.</p>
</div>
