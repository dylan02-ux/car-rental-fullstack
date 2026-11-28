<?php

namespace Database\Factories;

use App\Enums\CarCategory;
use App\Models\Car;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<Car> */
class CarFactory extends Factory
{
    public function definition(): array
    {
        return [
            'brand' => fake()->randomElement(['Toyota', 'Honda', 'Mazda', 'BMW', 'Audi']),
            'model' => fake()->unique()->bothify('Model-??##'),
            'year' => fake()->numberBetween(2020, 2025),
            'color' => fake()->safeColorName(),
            'category' => fake()->randomElement(CarCategory::cases()),
            'daily_price' => 50,
            'seats' => 5,
            'transmission' => 'automatic',
            'fuel_type' => 'petrol',
            'description' => fake()->sentence(),
            'image_path' => null,
            'is_active' => true,
        ];
    }

    public function inactive(): static
    {
        return $this->state(['is_active' => false]);
    }
}
