{{-- What the app shows besides the name and description. $place is null when creating. --}}
@php
    $place ??= null;
    $input = 'w-full border rounded-lg px-3 py-2';
    $label = 'block text-sm font-medium text-gray-700 mb-2';
    $fields = [
        ['short_description', 'Short text for lists', 'e.g., أشهر أسواق دمشق المسقوفة'],
        ['era', 'Period', 'e.g., العصر الأموي (705 - 715 م)'],
        ['best_time_to_visit', 'Best time to visit', 'e.g., الصباح الباكر'],
    ];
@endphp

<div class="mb-6 border-t pt-6">
    <h3 class="font-semibold text-gray-800 mb-4">Details in the app</h3>

    <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
        @foreach($fields as [$name, $title, $example])
            @foreach([$name => "$title (Arabic)", "{$name}_en" => "$title (English)"] as $field => $text)
                <div>
                    <label for="{{ $field }}" class="{{ $label }}">{{ $text }}</label>
                    <input type="text" id="{{ $field }}" name="{{ $field }}" value="{{ old($field, $place?->$field) }}"
                           maxlength="255" dir="{{ str_ends_with($field, '_en') ? 'ltr' : 'rtl' }}"
                           placeholder="{{ str_ends_with($field, '_en') ? '' : $example }}" class="{{ $input }}">
                    @error($field)<span class="text-red-500 text-sm">{{ $message }}</span>@enderror
                </div>
            @endforeach
        @endforeach

        @foreach(['highlights' => 'Highlights (Arabic)', 'highlights_en' => 'Highlights (English)'] as $field => $text)
            <div>
                <label for="{{ $field }}" class="{{ $label }}">{{ $text }}, one per line</label>
                <textarea id="{{ $field }}" name="{{ $field }}" rows="4" dir="{{ $field === 'highlights' ? 'rtl' : 'ltr' }}"
                          class="{{ $input }}">{{ old($field, implode("\n", $place?->$field ?? [])) }}</textarea>
                @error($field)<span class="text-red-500 text-sm">{{ $message }}</span>@enderror
            </div>
        @endforeach

        <div>
            <label for="price_label" class="{{ $label }}">Price in words</label>
            <select id="price_label" name="price_label" class="{{ $input }}">
                <option value="">Use the min and max price</option>
                @foreach(\App\Models\Place::PRICE_LABELS as $option)
                    <option value="{{ $option }}" @selected(old('price_label', $place?->price_label) === $option)>{{ $option }}</option>
                @endforeach
            </select>
            @error('price_label')<span class="text-red-500 text-sm">{{ $message }}</span>@enderror
        </div>

        <div>
            <label for="hours_label" class="{{ $label }}">Hours in words</label>
            <select id="hours_label" name="hours_label" class="{{ $input }}">
                <option value="">Use the opening and closing time</option>
                @foreach(\App\Models\Place::HOURS_LABELS as $option)
                    <option value="{{ $option }}" @selected(old('hours_label', $place?->hours_label) === $option)>{{ $option }}</option>
                @endforeach
            </select>
            @error('hours_label')<span class="text-red-500 text-sm">{{ $message }}</span>@enderror
        </div>
    </div>

    <label class="flex items-center mt-4 text-sm text-gray-700">
        <input type="hidden" name="is_visible" value="0">
        <input type="checkbox" name="is_visible" value="1" class="mr-2" @checked(old('is_visible', $place?->is_visible ?? true))>
        Show this place in the app
    </label>
</div>
