<?php

namespace Tests\Feature;

use App\Models\Booking;
use App\Models\Car;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class CarApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(now()->parse('2026-12-01 10:00'));
    }

    public function test_guests_can_list_search_and_filter_cars(): void
    {
        Car::factory()->create(['brand' => 'Toyota', 'model' => 'Corolla', 'category' => 'Economy', 'daily_price' => 40]);
        Car::factory()->create(['brand' => 'Toyota', 'model' => 'Supra', 'category' => 'Sports', 'daily_price' => 210]);
        Car::factory()->create(['brand' => 'Ferrari', 'model' => 'F8', 'category' => 'Sports', 'daily_price' => 1350]);

        $this->getJson('/api/cars')->assertOk()->assertJsonCount(3, 'data');

        $this->getJson('/api/cars?search=toyota supra')
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Toyota Supra');

        $this->getJson('/api/cars?category=Sports&sort=price_desc')
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.model', 'F8');

        $this->getJson('/api/cars?max_price=250&sort=price_asc')
            ->assertJsonPath('data.0.model', 'Corolla')
            ->assertJsonCount(2, 'data');

        $this->getJson('/api/cars?category=Boats')->assertUnprocessable();
    }

    public function test_cars_can_be_loaded_by_ids_for_guest_favorites(): void
    {
        [$a, $b, $c] = Car::factory()->count(3)->create();

        $this->getJson("/api/cars?ids={$a->id},{$c->id}")
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonMissing(['id' => $b->id]);

        $this->getJson('/api/cars?ids=1;DROP')->assertUnprocessable();
    }

    public function test_car_details_include_upcoming_booked_ranges_but_not_old_or_expired_ones(): void
    {
        $car = Car::factory()->create();
        Booking::factory()->for($car)->dates('2026-12-10', '2026-12-12')->create();
        Booking::factory()->for($car)->dates('2026-11-01', '2026-11-03')->create(); // past
        Booking::factory()->for($car)->dates('2026-12-20', '2026-12-21')->pending(now()->subMinute())->create(); // expired hold

        $this->getJson("/api/cars/{$car->id}")
            ->assertOk()
            ->assertJsonPath('data.booked_ranges', [['start_date' => '2026-12-10', 'end_date' => '2026-12-12']])
            ->assertJsonMissingPath('data.is_favorite');
    }

    public function test_signed_in_users_see_their_favorite_flag_on_public_routes(): void
    {
        $user = User::factory()->create();
        $car = Car::factory()->create();
        $user->favoriteCars()->attach($car);

        $this->withToken($user->createToken('t')->plainTextToken)
            ->getJson("/api/cars/{$car->id}")
            ->assertJsonPath('data.is_favorite', true);
    }

    public function test_car_image_is_served_through_the_api_with_cors(): void
    {
        Storage::fake('public');
        $path = UploadedFile::fake()->image('car.jpg')->store('cars', 'public');
        $car = Car::factory()->create(['image_path' => $path]);

        $url = $this->getJson("/api/cars/{$car->id}")->json('data.image_url');
        $this->assertStringContainsString("/api/cars/{$car->id}/image", $url);

        $this->get("/api/cars/{$car->id}/image", ['Origin' => 'http://localhost:5050'])
            ->assertOk()
            ->assertHeader('Access-Control-Allow-Origin', 'http://localhost:5050');
    }
}
