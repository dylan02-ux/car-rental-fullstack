<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AuthTest extends TestCase
{
    use RefreshDatabase;

    public function test_register_returns_a_token_and_user(): void
    {
        $this->postJson('/api/register', [
            'name' => 'Sara Ali',
            'email' => 'Sara@Example.com',
            'password' => 'Secret123',
            'password_confirmation' => 'Secret123',
        ])
            ->assertCreated()
            ->assertJsonStructure(['token', 'user' => ['id', 'name', 'email', 'phone']])
            ->assertJsonPath('user.email', 'sara@example.com')
            ->assertJsonMissingPath('user.is_admin');

        $this->assertFalse(User::firstWhere('email', 'sara@example.com')->is_admin);
    }

    public function test_register_cannot_make_an_admin(): void
    {
        $this->postJson('/api/register', [
            'name' => 'Sneaky', 'email' => 'sneaky@example.com',
            'password' => 'Secret123', 'password_confirmation' => 'Secret123', 'is_admin' => true,
        ])->assertCreated();

        $this->assertFalse(User::firstWhere('email', 'sneaky@example.com')->is_admin);
    }

    public function test_register_validates_input(): void
    {
        User::factory()->create(['email' => 'taken@example.com']);

        $this->postJson('/api/register', [
            'name' => '', 'email' => 'taken@example.com', 'password' => 'short', 'password_confirmation' => 'nope',
        ])->assertUnprocessable()->assertJsonValidationErrors(['name', 'email', 'password']);
    }

    public function test_login_with_correct_and_wrong_password(): void
    {
        User::factory()->create(['email' => 'a@example.com', 'password' => 'Secret123']);

        $this->postJson('/api/login', ['email' => 'a@example.com', 'password' => 'wrong'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('email');

        $token = $this->postJson('/api/login', ['email' => 'A@example.com', 'password' => 'Secret123'])
            ->assertOk()
            ->json('token');

        $this->withToken($token)->getJson('/api/me')->assertOk()->assertJsonPath('data.email', 'a@example.com');
    }

    public function test_logout_revokes_the_token(): void
    {
        $user = User::factory()->create();
        $token = $user->createToken('test')->plainTextToken;

        $this->withToken($token)->postJson('/api/logout')->assertOk();

        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_guests_get_401_on_protected_routes_even_without_accept_header(): void
    {
        $this->get('/api/favorites')->assertUnauthorized();
        $this->getJson('/api/bookings')->assertUnauthorized();
    }

    public function test_profile_update(): void
    {
        $user = User::factory()->create(['password' => 'Secret123']);

        $this->actingAs($user, 'sanctum')
            ->patchJson('/api/me', ['name' => 'New Name', 'phone' => '+1 555 0101'])
            ->assertOk()
            ->assertJsonPath('data.name', 'New Name');

        $this->actingAs($user, 'sanctum')
            ->patchJson('/api/me', ['password' => 'Another123', 'password_confirmation' => 'Another123'])
            ->assertJsonValidationErrors('current_password');
    }
}
