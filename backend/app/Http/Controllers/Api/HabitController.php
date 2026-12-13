<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Habit;
use App\Models\HabitCompletion;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class HabitController extends Controller
{
    /**
     * List habits with dynamic streak calculations
     */
    public function index(Request $request): JsonResponse
    {
        $query = Habit::query();

        if ($request->boolean('activeOnly', false) || $request->query('activeOnly') === 'true') {
            $query->where('is_active', true);
        }

        $habits = $query->orderBy('id', 'asc')->get();
        $data = $habits->map(fn (Habit $h) => $h->toResponseArray());

        return ApiResponse::ok('Habits retrieved successfully', $data);
    }

    /**
     * Get a single habit by ID
     */
    public function show(int $id): JsonResponse
    {
        $habit = Habit::find($id);
        if (! $habit) {
            return ApiResponse::error("Habit not found with ID {$id}", null, 404);
        }

        return ApiResponse::ok('Habit retrieved successfully', $habit->toResponseArray());
    }

    /**
     * Create a new habit
     */
    public function store(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'name' => 'required|string|max:100',
            'description' => 'nullable|string',
            'category' => 'nullable|string|max:50',
            'frequency' => 'nullable|string',
            'target' => 'nullable|string|max:100',
            'active' => 'nullable|boolean',
        ]);

        if ($validator->fails()) {
            return ApiResponse::error('Validation failed', $validator->errors(), 400);
        }

        $habit = Habit::create([
            'name' => $request->name,
            'description' => $request->description,
            'category' => $request->category ?? 'General',
            'frequency' => strtoupper($request->frequency ?? 'DAILY'),
            'target' => $request->target ?? '1 time',
            'is_active' => $request->has('active') ? $request->boolean('active') : true,
        ]);

        return ApiResponse::ok('Habit created successfully', $habit->toResponseArray(), 201);
    }

    /**
     * Update an existing habit
     */
    public function update(Request $request, int $id): JsonResponse
    {
        $habit = Habit::find($id);
        if (! $habit) {
            return ApiResponse::error("Habit not found with ID {$id}", null, 404);
        }

        $validator = Validator::make($request->all(), [
            'name' => 'required|string|max:100',
            'description' => 'nullable|string',
            'category' => 'nullable|string|max:50',
            'frequency' => 'nullable|string',
            'target' => 'nullable|string|max:100',
            'active' => 'nullable|boolean',
        ]);

        if ($validator->fails()) {
            return ApiResponse::error('Validation failed', $validator->errors(), 400);
        }

        $habit->update([
            'name' => $request->name,
            'description' => $request->description,
            'category' => $request->category ?? $habit->category,
            'frequency' => strtoupper($request->frequency ?? $habit->frequency),
            'target' => $request->target ?? $habit->target,
            'is_active' => $request->has('active') ? $request->boolean('active') : $habit->is_active,
        ]);

        return ApiResponse::ok('Habit updated successfully', $habit->toResponseArray());
    }

    /**
     * Delete a habit and all associated completion logs
     */
    public function destroy(int $id): JsonResponse
    {
        $habit = Habit::find($id);
        if (! $habit) {
            return ApiResponse::error("Habit not found with ID {$id}", null, 404);
        }

        HabitCompletion::where('habit_id', $id)->delete();
        $habit->delete();

        return ApiResponse::ok('Habit deleted successfully', null);
    }

    /**
     * Record habit completion for a specific date (defaults to today)
     */
    public function complete(Request $request, int $id): JsonResponse
    {
        $habit = Habit::find($id);
        if (! $habit) {
            return ApiResponse::error("Habit not found with ID {$id}", null, 404);
        }

        $dateStr = $request->input('completionDate') ?? $request->input('completion_date') ?? $request->input('date') ?? Carbon::today()->format('Y-m-d');

        // Check if completion already exists (idempotent)
        $existing = HabitCompletion::where('habit_id', $id)
            ->where('completion_date', $dateStr)
            ->first();

        if (! $existing) {
            HabitCompletion::create([
                'habit_id' => $id,
                'completion_date' => $dateStr,
                'note' => $request->input('note'),
            ]);
        }

        $habit->refresh();

        return ApiResponse::ok('Habit marked as completed', $habit->toResponseArray());
    }

    /**
     * Undo completion for a habit on a specific date
     */
    public function undo(int $id, string $date): JsonResponse
    {
        $habit = Habit::find($id);
        if (! $habit) {
            return ApiResponse::error("Habit not found with ID {$id}", null, 404);
        }

        HabitCompletion::where('habit_id', $id)
            ->where('completion_date', $date)
            ->delete();

        $habit->refresh();

        return ApiResponse::ok('Habit completion undone', $habit->toResponseArray());
    }
}
