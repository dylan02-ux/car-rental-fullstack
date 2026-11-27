<?php

namespace App\Models;

use App\Enums\CarCategory;
use Database\Factories\CarFactory;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Car extends Model
{
    /** @use HasFactory<CarFactory> */
    use HasFactory;

    protected $fillable = [
        'brand',
        'model',
        'year',
        'color',
        'category',
        'daily_price',
        'seats',
        'transmission',
        'fuel_type',
        'description',
        'image_path',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'category' => CarCategory::class,
            'daily_price' => 'decimal:2',
            'year' => 'integer',
            'seats' => 'integer',
            'is_active' => 'boolean',
        ];
    }

    public function getNameAttribute(): string
    {
        return "{$this->brand} {$this->model}";
    }

    public function bookings(): HasMany
    {
        return $this->hasMany(Booking::class);
    }

    public function favoritedBy(): BelongsToMany
    {
        return $this->belongsToMany(User::class, 'favorites')->withTimestamps();
    }

    /** Bookings that block the calendar: paid ones, plus unpaid ones still inside their hold window. */
    public function blockingBookings(): HasMany
    {
        return $this->bookings()->blocking();
    }

    public function scopeActive(Builder $query): Builder
    {
        return $query->where('is_active', true);
    }

    public function isBookedBetween(string $startDate, string $endDate, ?int $ignoreBookingId = null): bool
    {
        return $this->bookings()
            ->blocking()
            ->overlapping($startDate, $endDate)
            ->when($ignoreBookingId, fn (Builder $q) => $q->whereKeyNot($ignoreBookingId))
            ->exists();
    }
}
