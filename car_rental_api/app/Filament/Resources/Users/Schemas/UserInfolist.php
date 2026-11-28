<?php

namespace App\Filament\Resources\Users\Schemas;

use App\Models\User;
use Filament\Infolists\Components\IconEntry;
use Filament\Infolists\Components\TextEntry;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;

class UserInfolist
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                Section::make()
                    ->columns(4)
                    ->columnSpanFull()
                    ->schema([
                        TextEntry::make('name')->weight('semibold'),
                        TextEntry::make('email')->copyable(),
                        TextEntry::make('phone')->placeholder('—'),
                        IconEntry::make('is_admin')->label('Admin')->boolean(),
                        TextEntry::make('created_at')->label('Joined')->date('M j, Y'),
                        TextEntry::make('paid_bookings')
                            ->label('Paid bookings')
                            ->state(fn (User $record) => $record->bookings()->where('status', 'confirmed')->count()),
                        TextEntry::make('lifetime_value')
                            ->label('Total spent')
                            ->money('usd')
                            ->state(fn (User $record) => $record->bookings()->where('status', 'confirmed')->sum('total_price')),
                        TextEntry::make('favorites')
                            ->label('Favorites')
                            ->state(fn (User $record) => $record->favoriteCars()->count()),
                    ]),
            ]);
    }
}
