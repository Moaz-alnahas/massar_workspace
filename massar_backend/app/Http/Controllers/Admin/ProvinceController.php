<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Province;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class ProvinceController extends Controller
{
    public function __construct()
    {
        $this->middleware('auth');
        $this->middleware('admin');
    }

    public function index()
    {
        $provinces = Province::latest()->paginate(10);
        return view('admin.provinces.index', compact('provinces'));
    }

    public function create()
    {
        return view('admin.provinces.create');
    }

    public function store(Request $request)
    {
        $request->validate([
            'name' => 'required|string|max:255',
            'description' => 'nullable|string',
            'name_en' => 'nullable|string|max:255',
            'description_en' => 'nullable|string',
            'tagline' => 'nullable|string|max:255',
            'tagline_en' => 'nullable|string|max:255',
            'image' => 'nullable|image|mimes:jpeg,png,jpg,gif|max:2048',
            'image_link' => 'nullable|url:https|max:255',
        ]);

        $data = $request->only(['name', 'name_en', 'description', 'description_en', 'tagline', 'tagline_en']);

        if ($request->hasFile('image')) {
            $image = $request->file('image');
            $path = $image->store('provinces', 'public');
            $data['image'] = $path;
        } elseif ($request->filled('image_link')) {
            $data['image'] = $request->input('image_link');
        }

        Province::create($data);

        return redirect()->route('admin.provinces.index')
            ->with('success', 'Province created successfully.');
    }

    public function edit(Province $province)
    {
        return view('admin.provinces.edit', compact('province'));
    }

    public function update(Request $request, Province $province)
    {
        $request->validate([
            'name' => 'required|string|max:255',
            'description' => 'nullable|string',
            'name_en' => 'nullable|string|max:255',
            'description_en' => 'nullable|string',
            'tagline' => 'nullable|string|max:255',
            'tagline_en' => 'nullable|string|max:255',
            'image' => 'nullable|image|mimes:jpeg,png,jpg,gif|max:2048',
            'image_link' => 'nullable|url:https|max:255',
        ]);

        $data = $request->only(['name', 'name_en', 'description', 'description_en', 'tagline', 'tagline_en']);

        if ($request->hasFile('image')) {
            // Delete old image
            if ($province->image) {
                Storage::disk('public')->delete($province->image);
            }

            $image = $request->file('image');
            $path = $image->store('provinces', 'public');
            $data['image'] = $path;
        } elseif ($request->filled('image_link')) {
            $data['image'] = $request->input('image_link');
        }

        $province->update($data);

        return redirect()->route('admin.provinces.index')
            ->with('success', 'Province updated successfully.');
    }

    public function destroy(Province $province)
    {
        // Delete image if exists
        if ($province->image) {
            Storage::disk('public')->delete($province->image);
        }

        $province->delete();

        return redirect()->route('admin.provinces.index')
            ->with('success', 'Province deleted successfully.');
    }
}
