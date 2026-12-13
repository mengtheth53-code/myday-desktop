<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Task;
use App\Models\TaskReminder;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class TaskController extends Controller
{
    /**
     * List tasks with optional status, category, and search filters
     */
    public function index(Request $request): JsonResponse
    {
        $query = Task::with('goal');

        if ($request->filled('status')) {
            $query->where('status', strtoupper($request->status));
        }

        if ($request->filled('category')) {
            $query->where('category', $request->category);
        }

        if ($request->filled('search')) {
            $search = $request->search;
            $query->where(function ($q) use ($search) {
                $q->where('title', 'ilike', "%{$search}%")
                  ->orWhere('description', 'ilike', "%{$search}%");
            });
        }

        $tasks = $query->orderBy('due_date', 'asc')->orderBy('id', 'desc')->get();
        $data = $tasks->map(fn (Task $t) => $t->toResponseArray());

        return ApiResponse::ok('Tasks retrieved successfully', $data);
    }

    /**
     * Paginated task retrieval
     */
    public function paged(Request $request): JsonResponse
    {
        $query = Task::with('goal');

        if ($request->filled('status')) {
            $query->where('status', strtoupper($request->status));
        }

        if ($request->filled('category')) {
            $query->where('category', $request->category);
        }

        if ($request->filled('search')) {
            $search = $request->search;
            $query->where(function ($q) use ($search) {
                $q->where('title', 'ilike', "%{$search}%")
                  ->orWhere('description', 'ilike', "%{$search}%");
            });
        }

        $page = (int) $request->input('page', 0);
        $size = (int) $request->input('size', 10);

        $paginator = $query->orderBy('due_date', 'asc')->paginate($size, ['*'], 'page', $page + 1);

        $content = collect($paginator->items())->map(fn (Task $t) => $t->toResponseArray());

        $pageResponse = [
            'content' => $content,
            'pageNumber' => $page,
            'pageSize' => $size,
            'totalElements' => $paginator->total(),
            'totalPages' => $paginator->lastPage(),
            'isLast' => $paginator->currentPage() >= $paginator->lastPage(),
        ];

        return ApiResponse::ok('Paginated tasks retrieved successfully', $pageResponse);
    }

    /**
     * Get a single task by ID
     */
    public function show(int $id): JsonResponse
    {
        $task = Task::with('goal')->find($id);
        if (! $task) {
            return ApiResponse::error("Task not found with ID {$id}", null, 404);
        }

        return ApiResponse::ok('Task retrieved successfully', $task->toResponseArray());
    }

    /**
     * Resolve the target reminder timestamp based on preset and task schedule
     */
    protected function resolveReminderTime(?string $dueDate, ?string $dueTime, string $preset, ?string $customTime = null): ?Carbon
    {
        if ($preset === 'CUSTOM' && !empty($customTime)) {
            try {
                return Carbon::parse($customTime);
            } catch (\Exception) {
                return null;
            }
        }

        if (empty($dueDate)) {
            return null;
        }

        $timeStr = !empty($dueTime) ? $dueTime : '09:00:00';
        try {
            $deadline = Carbon::parse("{$dueDate} {$timeStr}");
        } catch (\Exception) {
            $deadline = Carbon::parse($dueDate)->setTime(9, 0, 0);
        }

        return match ($preset) {
            '15_MIN_BEFORE' => $deadline->copy()->subMinutes(15),
            '30_MIN_BEFORE' => $deadline->copy()->subMinutes(30),
            '60_MIN_BEFORE' => $deadline->copy()->subMinutes(60),
            default => $deadline, // AT_DEADLINE
        };
    }

    /**
     * Create a new task
     */
    public function store(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'title' => 'required|string|max:200',
            'description' => 'nullable|string',
            'status' => 'nullable|string',
            'priority' => 'nullable|string',
            'dueDate' => 'nullable|date_format:Y-m-d',
            'due_date' => 'nullable|date_format:Y-m-d',
            'dueTime' => 'nullable|string',
            'due_time' => 'nullable|string',
            'category' => 'nullable|string|max:50',
            'goalId' => 'nullable|integer|exists:goals,id',
            'goal_id' => 'nullable|integer|exists:goals,id',
            'estimatedMinutes' => 'nullable|integer|min:0',
            'reminderEnabled' => 'nullable|boolean',
            'reminder_enabled' => 'nullable|boolean',
            'reminderPreset' => 'nullable|string',
            'reminder_preset' => 'nullable|string',
            'reminderTime' => 'nullable|string',
            'reminder_time' => 'nullable|string',
        ]);

        if ($validator->fails()) {
            return ApiResponse::error('Validation failed', $validator->errors(), 400);
        }

        $dueDate = $request->dueDate ?? $request->due_date;
        $dueTime = $request->dueTime ?? $request->due_time;
        $goalId = $request->goalId ?? $request->goal_id;

        $reminderEnabled = filter_var($request->reminderEnabled ?? $request->reminder_enabled ?? false, FILTER_VALIDATE_BOOLEAN);
        $reminderPreset = $request->reminderPreset ?? $request->reminder_preset ?? 'AT_DEADLINE';
        $customTime = $request->reminderTime ?? $request->reminder_time;
        $remindAt = $reminderEnabled ? $this->resolveReminderTime($dueDate, $dueTime, $reminderPreset, $customTime) : null;

        $userId = $request->user()?->id ?? 1;

        $task = Task::create([
            'title' => $request->title,
            'description' => $request->description,
            'status' => strtoupper($request->status ?? 'TODO'),
            'priority' => strtoupper($request->priority ?? 'MEDIUM'),
            'due_date' => $dueDate,
            'due_time' => $dueTime,
            'category' => $request->category ?? 'General',
            'goal_id' => $goalId,
            'estimated_minutes' => $request->estimatedMinutes ?? $request->estimated_minutes,
            'completed_at' => ($request->status === 'COMPLETED') ? now() : null,
            'reminder_enabled' => $reminderEnabled,
            'reminder_time' => $remindAt,
            'reminder_preset' => $reminderPreset,
            'user_id' => $userId,
        ]);

        // Create pending TaskReminder record if enabled and not already completed
        if ($reminderEnabled && $remindAt && !in_array($task->status, ['COMPLETED', 'CANCELLED'])) {
            TaskReminder::create([
                'user_id' => $userId,
                'task_id' => $task->id,
                'remind_at' => $remindAt,
                'status' => 'PENDING',
            ]);
        }

        $task->load(['goal', 'latestReminder']);

        return ApiResponse::ok('Task created successfully', $task->toResponseArray(), 201);
    }

    /**
     * Update an existing task
     */
    public function update(Request $request, int $id): JsonResponse
    {
        $task = Task::find($id);
        if (! $task) {
            return ApiResponse::error("Task not found with ID {$id}", null, 404);
        }

        $validator = Validator::make($request->all(), [
            'title' => 'required|string|max:200',
            'description' => 'nullable|string',
            'status' => 'nullable|string',
            'priority' => 'nullable|string',
            'dueDate' => 'nullable|date_format:Y-m-d',
            'due_date' => 'nullable|date_format:Y-m-d',
            'dueTime' => 'nullable|string',
            'due_time' => 'nullable|string',
            'category' => 'nullable|string|max:50',
            'goalId' => 'nullable|integer|exists:goals,id',
            'goal_id' => 'nullable|integer|exists:goals,id',
            'estimatedMinutes' => 'nullable|integer|min:0',
            'reminderEnabled' => 'nullable|boolean',
            'reminder_enabled' => 'nullable|boolean',
            'reminderPreset' => 'nullable|string',
            'reminder_preset' => 'nullable|string',
            'reminderTime' => 'nullable|string',
            'reminder_time' => 'nullable|string',
        ]);

        if ($validator->fails()) {
            return ApiResponse::error('Validation failed', $validator->errors(), 400);
        }

        $newStatus = strtoupper($request->status ?? $task->status);
        $completedAt = $task->completed_at;
        if ($newStatus === 'COMPLETED' && $task->status !== 'COMPLETED') {
            $completedAt = now();
        } elseif ($newStatus !== 'COMPLETED') {
            $completedAt = null;
        }

        $dueDate = $request->dueDate ?? $request->due_date ?? $task->due_date?->format('Y-m-d');
        $dueTime = $request->dueTime ?? $request->due_time ?? $task->due_time;

        $reminderEnabled = $request->has('reminderEnabled') || $request->has('reminder_enabled')
            ? filter_var($request->reminderEnabled ?? $request->reminder_enabled, FILTER_VALIDATE_BOOLEAN)
            : $task->reminder_enabled;

        $reminderPreset = $request->reminderPreset ?? $request->reminder_preset ?? $task->reminder_preset ?? 'AT_DEADLINE';
        $customTime = $request->reminderTime ?? $request->reminder_time;
        $remindAt = $reminderEnabled ? $this->resolveReminderTime($dueDate, $dueTime, $reminderPreset, $customTime) : null;

        $task->update([
            'title' => $request->title,
            'description' => $request->description,
            'status' => $newStatus,
            'priority' => strtoupper($request->priority ?? $task->priority),
            'due_date' => $dueDate,
            'due_time' => $dueTime,
            'category' => $request->category ?? $task->category ?? 'General',
            'goal_id' => $request->goalId ?? $request->goal_id,
            'estimated_minutes' => $request->estimatedMinutes ?? $request->estimated_minutes,
            'completed_at' => $completedAt,
            'reminder_enabled' => $reminderEnabled,
            'reminder_time' => $remindAt,
            'reminder_preset' => $reminderPreset,
        ]);

        // Manage task reminder records: cancel previous pending ones
        TaskReminder::where('task_id', $task->id)->where('status', 'PENDING')->update([
            'status' => 'CANCELLED',
            'error_message' => 'Superseded by updated task schedule',
        ]);

        if ($reminderEnabled && $remindAt && !in_array($newStatus, ['COMPLETED', 'CANCELLED'])) {
            TaskReminder::create([
                'user_id' => $task->user_id ?? $request->user()?->id ?? 1,
                'task_id' => $task->id,
                'remind_at' => $remindAt,
                'status' => 'PENDING',
            ]);
        }

        $task->load(['goal', 'latestReminder']);

        return ApiResponse::ok('Task updated successfully', $task->toResponseArray());
    }

    /**
     * Update only the status of a task
     */
    public function updateStatus(Request $request, int $id): JsonResponse
    {
        $task = Task::find($id);
        if (! $task) {
            return ApiResponse::error("Task not found with ID {$id}", null, 404);
        }

        $validator = Validator::make($request->all(), [
            'status' => 'required|string',
        ]);

        if ($validator->fails()) {
            return ApiResponse::error('Validation failed', $validator->errors(), 400);
        }

        $newStatus = strtoupper($request->status);
        $completedAt = $task->completed_at;
        if ($newStatus === 'COMPLETED' && $task->status !== 'COMPLETED') {
            $completedAt = now();
        } elseif ($newStatus !== 'COMPLETED') {
            $completedAt = null;
        }

        $task->update([
            'status' => $newStatus,
            'completed_at' => $completedAt,
        ]);

        // If completed or cancelled, cancel any pending reminders
        if (in_array($newStatus, ['COMPLETED', 'CANCELLED'])) {
            TaskReminder::where('task_id', $task->id)->where('status', 'PENDING')->update([
                'status' => 'CANCELLED',
                'error_message' => "Task marked {$newStatus}",
            ]);
        } elseif ($task->reminder_enabled && $task->reminder_time && $task->reminder_time > now()) {
            // Reopened task: re-schedule reminder if in future
            $hasPending = TaskReminder::where('task_id', $task->id)->where('status', 'PENDING')->exists();
            if (!$hasPending) {
                TaskReminder::create([
                    'user_id' => $task->user_id ?? $request->user()?->id ?? 1,
                    'task_id' => $task->id,
                    'remind_at' => $task->reminder_time,
                    'status' => 'PENDING',
                ]);
            }
        }

        $task->load(['goal', 'latestReminder']);

        return ApiResponse::ok('Task status updated successfully', $task->toResponseArray());
    }

    /**
     * Delete a task by ID
     */
    public function destroy(int $id): JsonResponse
    {
        $task = Task::find($id);
        if (! $task) {
            return ApiResponse::error("Task not found with ID {$id}", null, 404);
        }

        $task->delete();

        return ApiResponse::ok('Task deleted successfully', null);
    }
}
