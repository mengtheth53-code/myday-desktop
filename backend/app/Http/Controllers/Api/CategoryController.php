<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Category;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class CategoryController extends Controller
{
    /**
     * List all categories
     */
    public function index(): JsonResponse
    {
        $categories = Category::orderBy('name', 'asc')->get();
        return ApiResponse::ok('Categories retrieved successfully', $categories);
    }

    /**
     * Create a new category
     */
    public function store(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'name' => 'required|string|max:50|unique:categories,name',
            'color' => 'nullable|string|max:100',
        ]);

        if ($validator->fails()) {
            return ApiResponse::error('Validation failed', $validator->errors(), 400);
        }

        $category = Category::create([
            'name' => $request->name,
            'color' => $request->color ?? 'bg-indigo-50 text-indigo-700 border-indigo-200',
        ]);

        return ApiResponse::ok('Category created successfully', $category, 201);
    }

    /**
     * Delete a category
     */
    public function destroy(int $id): JsonResponse
    {
        $category = Category::find($id);
        if (! $category) {
            return ApiResponse::error("Category not found with ID {$id}", null, 404);
        }

        $category->delete();
        return ApiResponse::ok('Category deleted successfully', null);
    }
}
