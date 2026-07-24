@extends('admin.layout')

@section('title', 'Ratings - Massar Admin')
@section('page-title', 'Ratings Management')

@section('content')
    <div class="mb-6">
        <div class="bg-blue-50 border border-blue-200 rounded-lg p-4">
            <h4 class="text-sm font-medium text-blue-800 mb-2">Read-Only Access</h4>
            <p class="text-sm text-blue-600">
                Ratings are displayed in read-only mode for transparency. Users can only modify their own ratings through the mobile app.
            </p>
        </div>
    </div>

    <div class="bg-white rounded-lg shadow">
        <div class="overflow-x-auto">
            <table class="min-w-full">
                <thead class="bg-gray-50">
                    <tr>
                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">ID</th>
                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">User</th>
                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Place</th>
                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Rating</th>
                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Comment</th>
                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Date</th>
                    </tr>
                </thead>
                <tbody class="bg-white divide-y divide-gray-200">
                    @foreach($ratings as $rating)
                        <tr class="hover:bg-gray-50">
                            <td class="px-6 py-4 whitespace-nowrap">{{ $rating->id }}</td>
                            <td class="px-6 py-4 whitespace-nowrap">
                                <div>
                                    <p class="font-medium">{{ $rating->user->name }}</p>
                                    <p class="text-sm text-gray-600">{{ $rating->user->email }}</p>
                                </div>
                            </td>
                            <td class="px-6 py-4 whitespace-nowrap">
                                <div>
                                    <p class="font-medium">{{ $rating->place->name }}</p>
                                    <p class="text-sm text-gray-600">{{ $rating->place->type }}</p>
                                </div>
                            </td>
                            <td class="px-6 py-4 whitespace-nowrap">
                                <div class="flex items-center">
                                    <span class="text-yellow-500 mr-1">★</span>
                                    <span class="font-semibold">{{ $rating->rating }}</span>
                                    <span class="text-gray-400">/5</span>
                                </div>
                            </td>
                            <td class="px-6 py-4">
                                <p class="text-sm text-gray-600 max-w-xs">{{ Str::limit($rating->comment, 100) }}</p>
                                @if(strlen($rating->comment) > 100)
                                    <button class="text-blue-600 text-xs hover:text-blue-800" onclick="alert('{{ $rating->comment }}')">Show more</button>
                                @endif
                            </td>
                            <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-600">
                                {{ $rating->created_at->format('M d, Y H:i') }}
                            </td>
                        </tr>
                    @endforeach
                </tbody>
            </table>
        </div>
        
        <div class="px-6 py-4 bg-gray-50 border-t">
            {{ $ratings->links() }}
        </div>
    </div>

    @if($ratings->isEmpty())
        <div class="bg-white rounded-lg shadow p-8 text-center">
            <div class="text-gray-400 text-6xl mb-4">★</div>
            <h3 class="text-lg font-medium text-gray-900 mb-2">No Ratings Yet</h3>
            <p class="text-gray-600">Users haven't rated any places yet. Ratings will appear here once users start rating places through the app.</p>
        </div>
    @endif
@endsection
