<?php

namespace App\Enums;

use Filament\Support\Contracts\HasColor;
use Filament\Support\Contracts\HasLabel;

enum CarCategory: string implements HasColor, HasLabel
{
    case Economy = 'Economy';
    case Family = 'Family';
    case Luxury = 'Luxury';
    case Sports = 'Sports';
    case Suv = 'SUV';

    public function getLabel(): string
    {
        return $this->value;
    }

    public function getColor(): string
    {
        return match ($this) {
            self::Economy => 'success',
            self::Family => 'info',
            self::Luxury => 'warning',
            self::Sports => 'danger',
            self::Suv => 'gray',
        };
    }
}
