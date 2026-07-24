@extends('admin.layout')

@section('title', 'Edit User - Massar Admin')
@section('page-title', 'Edit User')

@section('content')
    <div class="max-w-2xl">
        <div class="bg-white rounded-lg shadow p-6">
            <form action="{{ route('admin.users.update', $user) }}" method="POST">
                @csrf
                @method('PUT')
                
                <div class="grid grid-cols-1 md:grid-cols-2 gap-4 mb-4">
                    <div>
                        <label for="name" class="block text-sm font-medium text-gray-700 mb-2">Name *</label>
                        <input type="text" id="name" name="name" value="{{ old('name', $user->name) }}" required
                               class="w-full border rounded-lg px-3 py-2 @error('name') border-red-500 @enderror">
                        @error('name')
                            <span class="text-red-500 text-sm">{{ $message }}</span>
                        @enderror
                    </div>

                    <div>
                        <label for="email" class="block text-sm font-medium text-gray-700 mb-2">Email</label>
                        <input type="email" id="email" name="email" value="{{ $user->email }}" readonly
                               class="w-full border rounded-lg px-3 py-2 bg-gray-100 text-gray-500">
                        <p class="text-sm text-gray-500 mt-1">Email cannot be changed</p>
                    </div>
                </div>

                <div class="grid grid-cols-1 md:grid-cols-2 gap-4 mb-4">
                    <div>
                        <label for="role" class="block text-sm font-medium text-gray-700 mb-2">Role *</label>
                        <select id="role" name="role" required
                                class="w-full border rounded-lg px-3 py-2 @error('role') border-red-500 @enderror">
                            <option value="">Select Role</option>
                            <option value="user" {{ old('role', $user->role) == 'user' ? 'selected' : '' }}>User</option>
                            <option value="admin" {{ old('role', $user->role) == 'admin' ? 'selected' : '' }}>Admin</option>
                        </select>
                        @error('role')
                            <span class="text-red-500 text-sm">{{ $message }}</span>
                        @enderror
                    </div>

                    <div>
                        <label class="block text-sm font-medium text-gray-700 mb-2">Provider</label>
                        <input type="text" value="{{ $user->provider ? ucfirst($user->provider) : 'Email' }}" readonly
                               class="w-full border rounded-lg px-3 py-2 bg-gray-100 text-gray-500">
                    </div>
                </div>

                <div class="grid grid-cols-1 md:grid-cols-2 gap-4 mb-6">
                    <div>
                        <label class="block text-sm font-medium text-gray-700 mb-2">Phone</label>
                        <input type="text" value="{{ $user->phone ?? 'N/A' }}" readonly
                               class="w-full border rounded-lg px-3 py-2 bg-gray-100 text-gray-500">
                    </div>

                    <div>
                        <label class="block text-sm font-medium text-gray-700 mb-2">Member Since</label>
                        <input type="text" value="{{ $user->created_at->format('M d, Y H:i') }}" readonly
                               class="w-full border rounded-lg px-3 py-2 bg-gray-100 text-gray-500">
                    </div>
                </div>

                <div class="bg-blue-50 border border-blue-200 rounded-lg p-4 mb-6">
                    <h4 class="text-sm font-medium text-blue-800 mb-2">Security Information</h4>
                    <p class="text-sm text-blue-600">
                        - Password cannot be changed through admin panel for security reasons<br>
                        - Users must change their own password through the app<br>
                        - Email addresses are permanent and cannot be changed
                    </p>
                </div>

                <div class="flex space-x-4">
                    <button type="submit" class="bg-blue-600 text-white px-6 py-2 rounded-lg hover:bg-blue-700">
                        Update User
                    </button>
                    <a href="{{ route('admin.users.index') }}" class="bg-gray-300 text-gray-700 px-6 py-2 rounded-lg hover:bg-gray-400">
                        Cancel
                    </a>
                </div>
            </form>
        </div>
    </div>
@endsection
