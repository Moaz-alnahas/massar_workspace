@extends('admin.layout')

@section('title', 'Create Offer - Massar Admin')
@section('page-title', 'Create New Offer')

@section('content')
    <div class="max-w-2xl">
        <div class="bg-white rounded-lg shadow p-6">

            <form action="{{ route('admin.offers.store') }}" method="POST" enctype="multipart/form-data">
                @csrf

                {{-- Title --}}
                <div class="mb-4">
                    <label for="title" class="block text-sm font-medium text-gray-700 mb-2">
                        Title *
                    </label>

                    <input
                        type="text"
                        id="title"
                        name="title"
                        value="{{ old('title') }}"
                        required
                        class="w-full border rounded-lg px-3 py-2 @error('title') border-red-500 @enderror"
                    >

                    @error('title')
                        <span class="text-red-500 text-sm">{{ $message }}</span>
                    @enderror
                </div>

                {{-- Description --}}
                <div class="mb-4">
                    <label for="description" class="block text-sm font-medium text-gray-700 mb-2">
                        Description *
                    </label>

                    <textarea
                        id="description"
                        name="description"
                        rows="4"
                        required
                        class="w-full border rounded-lg px-3 py-2 @error('description') border-red-500 @enderror"
                    >{{ old('description') }}</textarea>

                    @error('description')
                        <span class="text-red-500 text-sm">{{ $message }}</span>
                    @enderror
                </div>

                {{-- Discount + Price --}}
                <div class="grid grid-cols-1 md:grid-cols-2 gap-4 mb-4">

                    <div>
                        <label for="discount" class="block text-sm font-medium text-gray-700 mb-2">
                            Discount (%) *
                        </label>

                        <input
                            type="number"
                            id="discount"
                            name="discount"
                            value="{{ old('discount') }}"
                            required
                            min="0"
                            max="100"
                            step="0.01"
                            class="w-full border rounded-lg px-3 py-2 @error('discount') border-red-500 @enderror"
                        >

                        @error('discount')
                            <span class="text-red-500 text-sm">{{ $message }}</span>
                        @enderror
                    </div>

                    <div>
                        <label for="price" class="block text-sm font-medium text-gray-700 mb-2">
                            Price ($) *
                        </label>

                        <input
                            type="number"
                            id="price"
                            name="price"
                            value="{{ old('price') }}"
                            required
                            min="0"
                            step="0.01"
                            class="w-full border rounded-lg px-3 py-2 @error('price') border-red-500 @enderror"
                        >

                        @error('price')
                            <span class="text-red-500 text-sm">{{ $message }}</span>
                        @enderror
                    </div>

                </div>

                @include('admin.offers._app_fields')

                {{-- Image --}}
                <div class="mb-6">
                    <label for="image" class="block text-sm font-medium text-gray-700 mb-2">
                        Image
                    </label>

                    <input
                        type="file"
                        id="image"
                        name="image"
                        accept="image/*"
                        class="w-full border rounded-lg px-3 py-2 @error('image') border-red-500 @enderror"
                    >

                    <input type="url" name="image_link" value="{{ old('image_link', isset($offer) && $offer->image && \App\Models\Place::isImageLink($offer->image) ? $offer->image : '') }}"
                           placeholder="https://..." dir="ltr"
                           class="w-full border rounded-lg px-3 py-2 mt-2 @error('image_link') border-red-500 @enderror">
                    <p class="text-sm text-gray-500 mt-1">Or paste a direct link to an online photo (https://...). The app opens it from there. (أو الصق رابط صورة)</p>
                    @error('image_link')
                        <span class="text-red-500 text-sm">{{ $message }}</span>
                    @enderror
                    @error('image')
                        <span class="text-red-500 text-sm">{{ $message }}</span>
                    @enderror

                    <p class="text-sm text-gray-500 mt-1">
                        Allowed: jpeg, png, jpg, gif (Max: 2MB)
                    </p>
                </div>

                {{-- Location --}}
                <div class="mb-6">

                    <label class="block text-sm font-medium text-gray-700 mb-2">
                        Location *
                    </label>

                    <div class="space-y-4">

                        {{-- Province --}}
                        <div>
                            <label
                                for="province_id"
                                class="block text-sm text-gray-600 mb-1"
                            >
                                Province
                            </label>

                            <select
                                id="province_id"
                                name="province_id"
                                class="w-full border rounded-lg px-3 py-2 @error('province_id') border-red-500 @enderror"
                            >
                                <option value="">Select Province</option>

                                @foreach($provinces as $province)
                                    <option
                                        value="{{ $province->id }}"
                                        {{ old('province_id', optional($places->firstWhere('id', (int) request('place_id')))->province_id) == $province->id ? 'selected' : '' }}
                                    >
                                        {{ $province->name }}
                                    </option>
                                @endforeach
                            </select>

                            @error('province_id')
                                <span class="text-red-500 text-sm">
                                    {{ $message }}
                                </span>
                            @enderror
                        </div>

                        {{-- Place --}}
                        <div>
                            <label
                                for="place_id"
                                class="block text-sm text-gray-600 mb-1"
                            >
                                Place
                            </label>

                            <select
                                id="place_id"
                                name="place_id"
                                class="w-full border rounded-lg px-3 py-2 @error('place_id') border-red-500 @enderror"
                            >
                                <option value="">Select Place</option>

                                @foreach($places as $place)
                                    <option
                                        value="{{ $place->id }}"
                                        data-province="{{ $place->province_id }}"
                                        {{ old('place_id', request('place_id')) == $place->id ? 'selected' : '' }}
                                    >
                                        {{ $place->name }}
                                    </option>
                                @endforeach
                            </select>

                            @error('place_id')
                                <span class="text-red-500 text-sm">
                                    {{ $message }}
                                </span>
                            @enderror
                        </div>

                    </div>

                    @error('relation')
                        <span class="text-red-500 text-sm block mt-2">
                            {{ $message }}
                        </span>
                    @enderror

                    <p class="text-sm text-gray-500 mt-2">
                        Select a province for a general province offer,
                        or select a place for a specific restaurant/hotel offer.
                    </p>

                </div>

                {{-- Buttons --}}
                <div class="flex space-x-4">

                    <button
                        type="submit"
                        class="bg-blue-600 text-white px-6 py-2 rounded-lg hover:bg-blue-700"
                    >
                        Create Offer
                    </button>

                    <a
                        href="{{ route('admin.offers.index') }}"
                        class="bg-gray-300 text-gray-700 px-6 py-2 rounded-lg hover:bg-gray-400"
                    >
                        Cancel
                    </a>

                </div>

            </form>

        </div>
    </div>

    {{-- Province / Place Filtering --}}
    <script>
        document.addEventListener('DOMContentLoaded', function () {

            const provinceSelect = document.getElementById('province_id');
            const placeSelect = document.getElementById('place_id');

            function filterPlaces() {

                const provinceId = provinceSelect.value;

                Array.from(placeSelect.options).forEach(function (option) {

                    if (!option.value) {
                        option.hidden = false;
                        return;
                    }

                    const placeProvinceId = option.dataset.province;

                    if (!provinceId || placeProvinceId === provinceId) {
                        option.hidden = false;
                    } else {
                        option.hidden = true;
                    }
                });

                // If currently selected place does not belong
                // to the selected province, clear it.
                const selectedOption =
                    placeSelect.options[placeSelect.selectedIndex];

                if (
                    selectedOption &&
                    selectedOption.value &&
                    provinceId &&
                    selectedOption.dataset.province !== provinceId
                ) {
                    placeSelect.value = '';
                }
            }

            // Province changed
            provinceSelect.addEventListener('change', function () {

                filterPlaces();

                /*
                 * Province is selected.
                 * Place remains optional.
                 *
                 * This allows:
                 * Damascus + no Place = general Damascus offer
                 */

            });

            // Place changed
            placeSelect.addEventListener('change', function () {

                const selectedOption =
                    placeSelect.options[placeSelect.selectedIndex];

                if (
                    selectedOption &&
                    selectedOption.value &&
                    selectedOption.dataset.province
                ) {

                    /*
                     * Automatically select the province
                     * that owns this place.
                     */
                    provinceSelect.value =
                        selectedOption.dataset.province;

                    filterPlaces();

                    // Keep selected place
                    placeSelect.value = selectedOption.value;
                }
            });

            // Initial filtering
            filterPlaces();

        });
    </script>
@endsection