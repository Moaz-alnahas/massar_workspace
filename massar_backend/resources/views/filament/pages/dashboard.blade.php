<x-filament-panels::page>
    <div class="space-y-6">
        <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 xl:grid-cols-5 gap-6">
            {{ $this->getWidgets() }}
        </div>
        
        <div class="grid grid-cols-1 lg:grid-cols-2 gap-6 mt-6">
            <!-- Recent Activities -->
            <div class="bg-white rounded-lg shadow p-6">
                <h3 class="text-lg font-semibold mb-4">Recent Activities</h3>
                <div class="space-y-3">
                    @php
                        $recentPlaces = \App\Models\Place::latest()->take(5)->get();
                        $recentUsers = \App\Models\User::latest()->take(5)->get();
                        $recentRatings = \App\Models\Rating::latest()->take(5)->get();
                    @endphp
                    
                    <div class="space-y-4">
                        <div>
                            <h4 class="text-sm font-medium text-gray-700 mb-2">New Places</h4>
                            <ul class="space-y-1">
                                @foreach($recentPlaces as $place)
                                    <li class="text-sm text-gray-600">
                                        <span class="font-medium">{{ $place->name }}</span>
                                        <span class="text-gray-400"> - {{ $place->created_at->diffForHumans() }}</span>
                                    </li>
                                @endforeach
                            </ul>
                        </div>
                        
                        <div>
                            <h4 class="text-sm font-medium text-gray-700 mb-2">New Users</h4>
                            <ul class="space-y-1">
                                @foreach($recentUsers as $user)
                                    <li class="text-sm text-gray-600">
                                        <span class="font-medium">{{ $user->name }}</span>
                                        <span class="text-gray-400"> - {{ $user->created_at->diffForHumans() }}</span>
                                    </li>
                                @endforeach
                            </ul>
                        </div>
                    </div>
                </div>
            </div>
            
            <!-- Quick Stats -->
            <div class="bg-white rounded-lg shadow p-6">
                <h3 class="text-lg font-semibold mb-4">Quick Stats</h3>
                <div class="space-y-4">
                    @php
                        $avgRating = \App\Models\Rating::avg('rating');
                        $totalRatings = \App\Models\Rating::count();
                        $placesWithRatings = \App\Models\Place::where('rating', '>', 0)->count();
                    @endphp
                    
                    <div class="flex justify-between items-center py-2 border-b">
                        <span class="text-sm text-gray-600">Average Rating</span>
                        <span class="font-semibold">{{ number_format($avgRating ?? 0, 1) }} ⭐</span>
                    </div>
                    
                    <div class="flex justify-between items-center py-2 border-b">
                        <span class="text-sm text-gray-600">Total Ratings</span>
                        <span class="font-semibold">{{ $totalRatings }}</span>
                    </div>
                    
                    <div class="flex justify-between items-center py-2 border-b">
                        <span class="text-sm text-gray-600">Places with Ratings</span>
                        <span class="font-semibold">{{ $placesWithRatings }}</span>
                    </div>
                    
                    <div class="flex justify-between items-center py-2">
                        <span class="text-sm text-gray-600">Avg Rating per Place</span>
                        <span class="font-semibold">{{ $placesWithRatings > 0 ? number_format($totalRatings / $placesWithRatings, 1) : 0 }}</span>
                    </div>
                </div>
            </div>
        </div>
    </div>
</x-filament-panels::page>
