<?php

namespace Tests\Feature;

use App\Models\Car;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class FavoritesTest extends TestCase
{
    use RefreshDatabase;

    public function test_favorites_are_saved_per_user(): void
    {
        [$alice, $bob] = User::factory()->count(2)->create();
        $car = Car::factory()->create();

        $this->postJson("/api/favorites/{$car->id}")->assertUnauthorized();

        $this->actingAs($alice, 'sanctum')->postJson("/api/favorites/{$car->id}")->assertCreated();
        $this->actingAs($alice, 'sanctum')->postJson("/api/favorites/{$car->id}")->assertCreated(); // idempotent

        $this->actingAs($alice, 'sanctum')->getJson('/api/favorites')
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.is_favorite', true);
        $this->actingAs($bob, 'sanctum')->getJson('/api/favorites')->assertJsonCount(0, 'data');

        $this->actingAs($alice, 'sanctum')->deleteJson("/api/favorites/{$car->id}")->assertOk();
        $this->assertDatabaseCount('favorites', 0);
    }
}
