<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\CarResource;
use App\Models\Car;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class FavoriteController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $cars = $request->user()->favoriteCars()
            ->orderByPivot('created_at', 'desc')
            ->get()
            ->each(fn (Car $car) => $car->is_favorite = true);

        return CarResource::collection($cars);
    }

    public function store(Request $request, Car $car): JsonResponse
    {
        $request->user()->favoriteCars()->syncWithoutDetaching([$car->id]);

        return response()->json(['car_id' => $car->id, 'is_favorite' => true], 201);
    }

    public function destroy(Request $request, Car $car): JsonResponse
    {
        $request->user()->favoriteCars()->detach($car->id);

        return response()->json(['car_id' => $car->id, 'is_favorite' => false]);
    }
}
