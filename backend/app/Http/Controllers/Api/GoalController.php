<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Goal;
use App\Models\Task;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class GoalController extends Controller
{
    /**
     * List all goals with empirical progress percentage
     */
    public function index(Request $request): JsonResponse
    {
        $query = Goal::query();

        if ($request->filled('status')) {
            $query->where('status', strtoupper($request->status));
        }

        if ($request->filled('category')) {
            $query->where('category', $request->category);
        }

        $goals = $query->orderBy('target_date', 'asc')->get();
        $data = $goals->map(fn (Goal $g) => $g->toResponseArray());

        return ApiResponse::ok('Goals retrieved successfully', $data);
    }

    /**
     * Get a single goal by ID
     */
    public function show(int $id): JsonResponse
    {
        $goal = Goal::find($id);
        if (! $goal) {
            return ApiResponse::error("Goal not found with ID {$id}", null, 404);
        }

        return ApiResponse::ok('Goal retrieved successfully', $goal->toResponseArray());
    }

    /**
     * Create a new goal
     */
    public function store(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'title' => 'required|string|max:200',
            'description' => 'nullable|string',
            'category' => 'nullable|string|max:50',
            'startDate' => 'nullable|date_format:Y-m-d',
            'start_date' => 'nullable|date_format:Y-m-d',
            'targetDate' => 'nullable|date_format:Y-m-d',
            'target_date' => 'nullable|date_format:Y-m-d',
            'status' => 'nullable|string',
            'targetMetric' => 'nullable|string|max:100',
            'target_metric' => 'nullable|string|max:100',
        ]);

        if ($validator->fails()) {
            return ApiResponse::error('Validation failed', $validator->errors(), 400);
        }

        $targetDate = $request->targetDate ?? $request->target_date;
        if (empty($targetDate)) {
            $targetDate = now()->addMonths(3)->toDateString();
        }

        $goal = Goal::create([
            'title' => $request->title,
            'description' => $request->description,
            'category' => $request->category ?? 'Personal',
            'start_date' => $request->startDate ?? $request->start_date ?? now()->toDateString(),
            'target_date' => $targetDate,
            'status' => strtoupper($request->status ?? 'NOT_STARTED'),
            'target_metric' => $request->targetMetric ?? $request->target_metric,
        ]);

        return ApiResponse::ok('Goal created successfully', $goal->toResponseArray(), 201);
    }

    /**
     * Update an existing goal
     */
    public function update(Request $request, int $id): JsonResponse
    {
        $goal = Goal::find($id);
        if (! $goal) {
            return ApiResponse::error("Goal not found with ID {$id}", null, 404);
        }

        $validator = Validator::make($request->all(), [
            'title' => 'required|string|max:200',
            'description' => 'nullable|string',
            'category' => 'nullable|string|max:50',
            'startDate' => 'nullable|date_format:Y-m-d',
            'start_date' => 'nullable|date_format:Y-m-d',
            'targetDate' => 'nullable|date_format:Y-m-d',
            'target_date' => 'nullable|date_format:Y-m-d',
            'status' => 'nullable|string',
            'targetMetric' => 'nullable|string|max:100',
            'target_metric' => 'nullable|string|max:100',
        ]);

        if ($validator->fails()) {
            return ApiResponse::error('Validation failed', $validator->errors(), 400);
        }

        $goal->update([
            'title' => $request->title,
            'description' => $request->description,
            'category' => $request->category,
            'start_date' => $request->startDate ?? $request->start_date ?? $goal->start_date,
            'target_date' => $request->targetDate ?? $request->target_date ?? $goal->target_date,
            'status' => strtoupper($request->status ?? $goal->status),
            'target_metric' => $request->targetMetric ?? $request->target_metric ?? $goal->target_metric,
        ]);

        return ApiResponse::ok('Goal updated successfully', $goal->toResponseArray());
    }

    /**
     * Update the status of a goal
     */
    public function updateStatus(Request $request, int $id): JsonResponse
    {
        $goal = Goal::find($id);
        if (! $goal) {
            return ApiResponse::error("Goal not found with ID {$id}", null, 404);
        }

        $status = $request->query('status') ?? $request->input('status');
        if (! $status) {
            return ApiResponse::error('Status parameter is required', null, 400);
        }

        $goal->update(['status' => strtoupper($status)]);

        return ApiResponse::ok('Goal status updated successfully', $goal->toResponseArray());
    }

    /**
     * Get all tasks associated with a goal
     */
    public function getTasks(int $id): JsonResponse
    {
        $goal = Goal::find($id);
        if (! $goal) {
            return ApiResponse::error("Goal not found with ID {$id}", null, 404);
        }

        $tasks = $goal->tasks()->with('goal')->orderBy('due_date', 'asc')->get();
        $data = $tasks->map(fn (Task $t) => $t->toResponseArray());

        return ApiResponse::ok('Goal tasks retrieved successfully', $data);
    }

    /**
     * Delete a goal (foreign key nullifies on tasks)
     */
    public function destroy(int $id): JsonResponse
    {
        $goal = Goal::find($id);
        if (! $goal) {
            return ApiResponse::error("Goal not found with ID {$id}", null, 404);
        }

        // Set linked tasks goal_id to null before deleting
        Task::where('goal_id', $id)->update(['goal_id' => null]);
        $goal->delete();

        return ApiResponse::ok('Goal deleted successfully', null);
    }
}
