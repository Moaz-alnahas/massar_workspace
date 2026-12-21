<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\PlaceResource;
use App\Http\Resources\ProvinceResource;
use App\Http\Resources\OfferResource;
use App\Models\Place;
use App\Models\Province;
use App\Models\Offer;
use App\Traits\ApiResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class SearchController extends Controller
{
    use ApiResponse;

    public function index(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'query' => 'sometimes|string|max:255',
            'category' => 'nullable|in:' . implode(',', array_keys(Place::CATEGORIES)),
            'type' => 'sometimes|in:restaurant,landmark,hotel',
            'province_id' => 'sometimes|integer|exists:provinces,id',
            'min_rating' => 'sometimes|numeric|min:0|max:5',
            'max_rating' => 'sometimes|numeric|min:0|max:5',
            'min_price' => 'sometimes|numeric|min:0',
            'max_price' => 'sometimes|numeric|min:0',
            'sort_by' => 'sometimes|in:rating,price,name,created_at',
            'sort_order' => 'sometimes|in:asc,desc',
            'page' => 'sometimes|integer|min:1',
            'per_page' => 'sometimes|integer|min:1|max:50',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        // Public route: the Bearer token (if any) only adds the user's hearts.
        $userId = $request->user('sanctum')?->id;
        $query = Place::visible()
            ->with('province')
            ->withExists(['favorites as is_favorite' => fn ($q) => $q->where('user_id', $userId ?? 0)]);

        if ($request->filled('query')) {
            $query->matching($request->input('query'));
        }

        if ($request->filled('category')) {
            $query->where('category', $request->input('category'));
        }

        if ($request->filled('type')) {
            $query->where('type', $request->type);
        }

        if ($request->filled('province_id')) {
            $query->where('province_id', $request->province_id);
        }

        if ($request->filled('min_rating')) {
            $query->where('rating', '>=', $request->min_rating);
        }

        if ($request->filled('max_rating')) {
            $query->where('rating', '<=', $request->max_rating);
        }

        if ($request->filled('min_price')) {
            $query->where('min_price', '>=', $request->min_price);
        }

        if ($request->filled('max_price')) {
            $query->where('max_price', '<=', $request->max_price);
        }

        $sortBy = $request->get('sort_by', 'rating');
        $sortOrder = $request->get('sort_order', 'desc');

        switch ($sortBy) {
            case 'price':
                $query->orderBy('min_price', $sortOrder);
                break;
            case 'name':
                $query->orderBy('name', $sortOrder);
                break;
            case 'created_at':
                $query->orderBy('created_at', $sortOrder);
                break;
            case 'rating':
            default:
                $query->orderBy('rating', $sortOrder)->orderBy('ratings_count', $sortOrder);
                break;
        }
        $query->orderBy('id'); // equal places keep their order between pages

        $perPage = $request->get('per_page', 15);
        $places = $query->paginate($perPage);

        return $this->successResponse([
            'data' => PlaceResource::collection($places->items()),
            'pagination' => [
                'current_page' => $places->currentPage(),
                'last_page' => $places->lastPage(),
                'per_page' => $places->perPage(),
                'total' => $places->total(),
            ],
            'filters' => [
                'query' => $request->get('query'),
                'type' => $request->get('type'),
                'province_id' => $request->get('province_id'),
                'min_rating' => $request->get('min_rating'),
                'max_rating' => $request->get('max_rating'),
                'min_price' => $request->get('min_price'),
                'max_price' => $request->get('max_price'),
                'sort_by' => $sortBy,
                'sort_order' => $sortOrder,
            ]
        ]);
    }

    public function searchProvinces(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'query' => 'required|string|max:255',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $provinces = Province::where('name', 'LIKE', "%{$request->query}%")
            ->orWhere('description', 'LIKE', "%{$request->query}%")
            ->withCount('places')
            ->limit(10)
            ->get();

        return $this->successResponse(ProvinceResource::collection($provinces));
    }

    public function searchOffers(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'query' => 'sometimes|string|max:255',
            'province_id' => 'sometimes|integer|exists:provinces,id',
            'place_id' => 'sometimes|integer|exists:places,id',
            'min_discount' => 'sometimes|numeric|min:0|max:100',
            'max_discount' => 'sometimes|numeric|min:0|max:100',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $query = Offer::with(['province', 'place']);

        if ($request->filled('query')) {
            $searchTerm = $request->query;
            $query->where(function ($q) use ($searchTerm) {
                $q->where('title', 'LIKE', "%{$searchTerm}%")
                  ->orWhere('description', 'LIKE', "%{$searchTerm}%");
            });
        }

        if ($request->filled('province_id')) {
            $query->where('province_id', $request->province_id);
        }

        if ($request->filled('place_id')) {
            $query->where('place_id', $request->place_id);
        }

        if ($request->filled('min_discount')) {
            $query->where('discount', '>=', $request->min_discount);
        }

        if ($request->filled('max_discount')) {
            $query->where('discount', '<=', $request->max_discount);
        }

        $offers = $query->latest()->paginate(15);

        return $this->successResponse(OfferResource::collection($offers));
    }

    public function topRatedPlaces(Request $request)
    {
        $limit = $request->get('limit', 10);
        $type = $request->get('type');

        $query = Place::with(['province', 'ratings'])
            ->where('rating', '>', 0)
            ->orderBy('rating', 'desc');

        if ($type && in_array($type, ['restaurant', 'hotel'])) {
            $query->where('type', $type);
        }

        $places = $query->limit($limit)->get();

        return $this->successResponse(PlaceResource::collection($places));
    }

    public function popularProvinces(Request $request)
    {
        $limit = $request->get('limit', 10);

        $provinces = Province::withCount('places')
            ->orderBy('places_count', 'desc')
            ->limit($limit)
            ->get();

        return $this->successResponse(ProvinceResource::collection($provinces));
    }
}
