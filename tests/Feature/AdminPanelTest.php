<?php

namespace Tests\Feature;

use App\Enums\BookingStatus;
use App\Filament\Resources\Bookings\Pages\ListBookings;
use App\Filament\Resources\Bookings\Pages\ViewBooking;
use App\Filament\Resources\Cars\Pages\CreateCar;
use App\Filament\Resources\Cars\Pages\EditCar;
use App\Filament\Resources\Cars\Pages\ListCars;
use App\Filament\Resources\Users\Pages\EditUser;
use App\Filament\Resources\Users\Pages\ListUsers;
use App\Mail\BookingCancelled;
use App\Models\Booking;
use App\Models\Car;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Mail;
use Livewire\Livewire;
use Tests\TestCase;

class AdminPanelTest extends TestCase
{
    use RefreshDatabase;

    private User $admin;

    protected function setUp(): void
    {
        parent::setUp();
        $this->admin = User::factory()->admin()->create();
    }

    public function test_login_page_is_prefilled_with_the_demo_employee_only_in_demo_mode(): void
    {
        $this->get('/admin/login')->assertOk()->assertSee('Demo employee account filled in');

        config(['app.demo_logins' => false]);
        $this->get('/admin/login')->assertOk()->assertDontSee('Demo employee account filled in');
    }

    public function test_customers_cannot_open_the_admin_panel(): void
    {
        $this->get('/admin')->assertRedirect('/admin/login');
        $this->actingAs(User::factory()->create())->get('/admin')->assertForbidden();
    }

    public function test_admin_pages_render(): void
    {
        $booking = Booking::factory()->create();
        $this->actingAs($this->admin);

        foreach (['/admin', '/admin/cars', '/admin/cars/create', "/admin/cars/{$booking->car_id}",
            "/admin/cars/{$booking->car_id}/edit", '/admin/bookings', "/admin/bookings/{$booking->id}",
            '/admin/users', "/admin/users/{$booking->user_id}", "/admin/users/{$booking->user_id}/edit"] as $url) {
            $this->get($url)->assertOk();
        }

        $this->get('/admin/bookings/create')->assertNotFound();
    }

    public function test_admin_can_create_and_edit_a_car(): void
    {
        $this->actingAs($this->admin);

        Livewire::test(CreateCar::class)
            ->fillForm([
                'brand' => 'Tesla', 'model' => 'Model 3', 'year' => 2024, 'color' => 'Red', 'category' => 'Economy',
                'seats' => 5, 'transmission' => 'automatic', 'fuel_type' => 'electric', 'daily_price' => 79.5, 'is_active' => true,
            ])
            ->call('create')
            ->assertHasNoFormErrors();

        $car = Car::firstWhere('model', 'Model 3');
        $this->assertEquals(79.5, (float) $car->daily_price);

        Livewire::test(EditCar::class, ['record' => $car->id])
            ->fillForm(['daily_price' => 85, 'is_active' => false])
            ->call('save')
            ->assertHasNoFormErrors();

        $this->assertFalse($car->refresh()->is_active);

        Livewire::test(ListCars::class)->assertCanSeeTableRecords([$car]);
    }

    public function test_admin_can_cancel_and_refund_a_booking(): void
    {
        Mail::fake();
        $this->actingAs($this->admin);
        $booking = Booking::factory()->create();

        Livewire::test(ListBookings::class)
            ->assertCanSeeTableRecords([$booking])
            ->callTableAction('cancelBooking', $booking);

        $booking->refresh();
        $this->assertSame(BookingStatus::Cancelled, $booking->status);
        $this->assertNotNull($booking->stripe_refund_id);
        Mail::assertSent(BookingCancelled::class);

        Livewire::test(ViewBooking::class, ['record' => $booking->id])->assertActionHidden('cancelBooking');
    }

    public function test_admin_can_promote_users_but_not_demote_themselves(): void
    {
        $this->actingAs($this->admin);
        $customer = User::factory()->create();

        Livewire::test(EditUser::class, ['record' => $customer->id])
            ->fillForm(['is_admin' => true])
            ->call('save')
            ->assertHasNoFormErrors();
        $this->assertTrue($customer->refresh()->is_admin);

        Livewire::test(EditUser::class, ['record' => $this->admin->id])
            ->fillForm(['is_admin' => false])
            ->call('save');
        $this->assertTrue($this->admin->refresh()->is_admin);

        Livewire::test(ListUsers::class)->assertCanSeeTableRecords([$customer, $this->admin]);
    }
}
