<?php

namespace App\Http\Controllers\Api;

use App\Enums\CarCategory;
use App\Http\Controllers\Controller;
use App\Http\Resources\CarResource;
use App\Models\Car;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use Symfony\Component\HttpFoundation\BinaryFileResponse;

class CarController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $filters = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            // Comma-separated ids, e.g. a guest's favorites saved in the browser: ids=3,17,30
            'ids' => ['nullable', 'string', 'regex:/^\d+(,\d+)*$/', 'max:1000'],
            'category' => ['nullable', Rule::enum(CarCategory::class)],
            'min_price' => ['nullable', 'numeric', 'min:0'],
            'max_price' => ['nullable', 'numeric', 'min:0'],
            'seats' => ['nullable', 'integer', 'min:1'],
            'transmission' => ['nullable', 'in:automatic,manual'],
            'available_only' => ['nullable', 'boolean'],
            'sort' => ['nullable', 'in:recommended,price_asc,price_desc,newest,name'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $cars = Car::query()
            ->when($filters['ids'] ?? null, fn (Builder $q, string $ids) => $q->whereIn('id', array_map('intval', explode(',', $ids))))
            ->when($filters['search'] ?? null, function (Builder $q, string $search) {
                foreach (preg_split('/\s+/', trim($search)) as $term) {
                    $q->where(function (Builder $q) use ($term) {
                        $like = '%'.addcslashes($term, '%_\\').'%';
                        $q->where('brand', 'like', $like)
                            ->orWhere('model', 'like', $like)
                            ->orWhere('color', 'like', $like)
                            ->orWhere('category', 'like', $like)
                            ->orWhere('year', 'like', $like);
                    });
                }
            })
            ->when($filters['category'] ?? null, fn (Builder $q, $c) => $q->where('category', $c))
            ->when(isset($filters['min_price']), fn (Builder $q) => $q->where('daily_price', '>=', $filters['min_price']))
            ->when(isset($filters['max_price']), fn (Builder $q) => $q->where('daily_price', '<=', $filters['max_price']))
            ->when($filters['seats'] ?? null, fn (Builder $q, $s) => $q->where('seats', '>=', $s))
            ->when($filters['transmission'] ?? null, fn (Builder $q, $t) => $q->where('transmission', $t))
            ->when($request->boolean('available_only'), fn (Builder $q) => $q->active());

        $this->withFavoriteFlag($cars, $request);

        match ($filters['sort'] ?? 'recommended') {
            'price_asc' => $cars->orderBy('daily_price'),
            'price_desc' => $cars->orderByDesc('daily_price'),
            'newest' => $cars->orderByDesc('year')->orderBy('brand'),
            'name' => $cars->orderBy('brand')->orderBy('model'),
            default => $cars->orderByDesc('is_active')->orderBy('id'),
        };

        return CarResource::collection(
            $cars->paginate($filters['per_page'] ?? 50)->withQueryString()
        );
    }

    public function show(Request $request, Car $car): CarResource
    {
        $query = Car::whereKey($car->id)->with([
            'blockingBookings' => fn ($q) => $q->whereDate('end_date', '>=', today())->orderBy('start_date'),
        ]);

        $this->withFavoriteFlag($query, $request);

        return new CarResource($query->firstOrFail());
    }

    public function categories(): array
    {
        $counts = Car::query()->selectRaw('category, count(*) as total')->groupBy('category')->pluck('total', 'category');

        return ['data' => collect(CarCategory::cases())->map(fn (CarCategory $c) => [
            'name' => $c->value,
            'count' => (int) ($counts[$c->value] ?? 0),
        ])];
    }

    public function image(Car $car): BinaryFileResponse
    {
        abort_unless($car->image_path && Storage::disk('public')->exists($car->image_path), 404);

        return response()->file(Storage::disk('public')->path($car->image_path), [
            'Cache-Control' => 'public, max-age=86400',
        ]);
    }

    /** Public routes still recognise a signed-in user (Bearer token) to mark their favorites. */
    private function withFavoriteFlag(Builder $query, Request $request): void
    {
        $user = $request->user('sanctum');

        if ($user) {
            $query->withExists(['favoritedBy as is_favorite' => fn ($q) => $q->whereKey($user->id)]);
        }
    }
}
