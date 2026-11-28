<?php

namespace App\Filament\Resources\Cars\Schemas;

use App\Enums\CarCategory;
use Filament\Forms\Components\FileUpload;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\Toggle;
use Filament\Schemas\Components\Group;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;

class CarForm
{
    public const TRANSMISSIONS = ['automatic' => 'Automatic', 'manual' => 'Manual'];

    public const FUEL_TYPES = ['petrol' => 'Petrol', 'hybrid' => 'Hybrid', 'electric' => 'Electric', 'diesel' => 'Diesel'];

    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->columns(3)
            ->components([
                Group::make([
                    Section::make('Car details')
                        ->icon('heroicon-o-truck')
                        ->columns(2)
                        ->schema([
                            TextInput::make('brand')
                                ->required()
                                ->maxLength(60)
                                ->placeholder('Toyota'),
                            TextInput::make('model')
                                ->required()
                                ->maxLength(80)
                                ->placeholder('Corolla'),
                            TextInput::make('year')
                                ->required()
                                ->integer()
                                ->minValue(1990)
                                ->maxValue((int) date('Y') + 1)
                                ->default((int) date('Y')),
                            TextInput::make('color')
                                ->required()
                                ->maxLength(40)
                                ->placeholder('Pearl White'),
                            Select::make('category')
                                ->options(CarCategory::class)
                                ->required()
                                ->native(false),
                            TextInput::make('seats')
                                ->required()
                                ->integer()
                                ->minValue(1)
                                ->maxValue(9)
                                ->default(5),
                            Select::make('transmission')
                                ->options(self::TRANSMISSIONS)
                                ->required()
                                ->native(false)
                                ->default('automatic'),
                            Select::make('fuel_type')
                                ->label('Fuel')
                                ->options(self::FUEL_TYPES)
                                ->required()
                                ->native(false)
                                ->default('petrol'),
                            Textarea::make('description')
                                ->rows(4)
                                ->maxLength(1000)
                                ->helperText('Shown on the car details screen in the app.')
                                ->columnSpanFull(),
                        ]),
                ])->columnSpan(['lg' => 2]),

                Group::make([
                    Section::make('Pricing & availability')
                        ->icon('heroicon-o-banknotes')
                        ->schema([
                            TextInput::make('daily_price')
                                ->label('Price per day')
                                ->required()
                                ->numeric()
                                ->minValue(1)
                                ->maxValue(99999)
                                ->step('0.01')
                                ->prefix('$'),
                            Toggle::make('is_active')
                                ->label('Available for rent')
                                ->helperText('Turn off to hide the "Rent" button, e.g. while the car is in service.')
                                ->default(true),
                        ]),
                    Section::make('Photo')
                        ->icon('heroicon-o-photo')
                        ->schema([
                            FileUpload::make('image_path')
                                ->hiddenLabel()
                                ->image()
                                ->disk('public')
                                ->directory('cars')
                                ->imageEditor()
                                ->imageEditorAspectRatioOptions(['16:9', '4:3'])
                                ->maxSize(4096)
                                ->helperText('JPG or PNG, up to 4 MB. A side view on a plain background looks best.'),
                        ]),
                ])->columnSpan(['lg' => 1]),
            ]);
    }
}
