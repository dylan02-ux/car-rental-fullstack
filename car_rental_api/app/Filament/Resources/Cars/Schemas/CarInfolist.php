<?php

namespace App\Filament\Resources\Cars\Schemas;

use Filament\Infolists\Components\IconEntry;
use Filament\Infolists\Components\ImageEntry;
use Filament\Infolists\Components\TextEntry;
use Filament\Schemas\Components\Group;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;

class CarInfolist
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->columns(3)
            ->components([
                Group::make([
                    Section::make('Car details')
                        ->columns(3)
                        ->schema([
                            TextEntry::make('brand'),
                            TextEntry::make('model'),
                            TextEntry::make('year'),
                            TextEntry::make('category')->badge(),
                            TextEntry::make('color'),
                            TextEntry::make('seats'),
                            TextEntry::make('transmission')->formatStateUsing(fn ($state) => CarForm::TRANSMISSIONS[$state] ?? $state),
                            TextEntry::make('fuel_type')->label('Fuel')->formatStateUsing(fn ($state) => CarForm::FUEL_TYPES[$state] ?? $state),
                            TextEntry::make('bookings_count')
                                ->label('Paid bookings')
                                ->state(fn ($record) => $record->bookings()->where('status', 'confirmed')->count()),
                            TextEntry::make('description')
                                ->placeholder('No description')
                                ->columnSpanFull(),
                        ]),
                ])->columnSpan(['lg' => 2]),

                Group::make([
                    Section::make()
                        ->schema([
                            ImageEntry::make('image_path')
                                ->hiddenLabel()
                                ->disk('public')
                                ->imageWidth('100%')
                                ->imageHeight('auto')
                                ->placeholder('No photo'),
                            TextEntry::make('daily_price')
                                ->label('Price per day')
                                ->money('usd')
                                ->size('lg')
                                ->weight('bold'),
                            IconEntry::make('is_active')
                                ->label('Available for rent')
                                ->boolean(),
                            TextEntry::make('updated_at')
                                ->label('Last updated')
                                ->since(),
                        ]),
                ])->columnSpan(['lg' => 1]),
            ]);
    }
}
