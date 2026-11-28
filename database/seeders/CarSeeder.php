<?php

namespace Database\Seeders;

use App\Models\Car;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Storage;

class CarSeeder extends Seeder
{
    /** [brand, model, year, color, category, $/day, seats, transmission, fuel, image, active, description] */
    private const CARS = [
        // Economy
        ['Honda', 'Civic', 2024, 'Sonic Gray', 'Economy', 42, 5, 'automatic', 'petrol', 'honda-civic.jpeg', true, 'A refined, efficient compact sedan with Honda Sensing safety, Apple CarPlay and around 36 mpg on the highway.'],
        ['Honda', 'Fit', 2020, 'Platinum White', 'Economy', 36, 5, 'automatic', 'petrol', 'honda-fit.jpeg', true, 'Small outside, surprisingly roomy inside. The Magic Seats fold flat for luggage, and it sips fuel in the city.'],
        ['Hyundai', 'Elantra', 2024, 'Intense Blue', 'Economy', 39, 5, 'automatic', 'petrol', 'hyundai-elantra.jpeg', true, 'Sharp styling, a 10.25" touchscreen and excellent fuel economy make this a great value city car.'],
        ['Mazda', '3', 2023, 'Polymetal Gray', 'Economy', 44, 5, 'automatic', 'petrol', 'mazda-3.jpeg', false, 'A premium-feeling compact with a quiet cabin, sharp handling and an upscale interior.'],
        ['Nissan', 'Versa', 2023, 'Brilliant Silver', 'Economy', 35, 5, 'automatic', 'petrol', 'nissan-versa.jpeg', true, 'The budget-friendly choice: easy to park, comfortable for four and very light on fuel.'],
        ['Subaru', 'Impreza', 2024, 'Crystal White', 'Economy', 45, 5, 'automatic', 'petrol', 'subaru-impreza.jpeg', true, 'The only car in its class with standard all-wheel drive, ideal for rainy or snowy trips.'],
        ['Toyota', 'Corolla', 2024, 'Ice Cap White', 'Economy', 40, 5, 'automatic', 'petrol', 'toyota-corolla.jpeg', true, 'Famously reliable and economical, with Toyota Safety Sense and a comfortable ride.'],
        ['Toyota', 'Prius', 2024, 'Supersonic Yellow', 'Economy', 49, 5, 'automatic', 'hybrid', 'toyota-prius.jpeg', false, 'The all-new Prius looks sleek and returns up to 57 mpg. The smartest choice for long drives.'],
        ['Volkswagen', 'Jetta', 2023, 'Pyrite Blue', 'Economy', 41, 5, 'automatic', 'petrol', 'volkswagen-jetta.jpeg', true, 'German engineering on a budget: a big trunk, a smooth turbo engine and a digital cockpit.'],

        // Family
        ['Honda', 'Accord', 2024, 'Modern Steel', 'Family', 62, 5, 'automatic', 'hybrid', 'honda-accord.jpg', true, 'A spacious hybrid sedan with a big rear seat, a large trunk and around 48 mpg in town.'],
        ['Honda', 'CR-V', 2024, 'Meteorite Gray', 'Family', 68, 5, 'automatic', 'hybrid', 'honda-cr-v.jpg', true, 'A practical compact SUV with a huge cargo area, AWD and hybrid efficiency.'],
        ['Honda', 'Odyssey', 2023, 'Obsidian Blue', 'Family', 89, 8, 'automatic', 'petrol', 'honda-odyssey.jpg', true, 'Seats eight with sliding doors, rear entertainment and plenty of space for strollers and bags.'],
        ['Kia', 'Telluride', 2024, 'Snow White Pearl', 'Family', 95, 8, 'automatic', 'petrol', 'kia-telluride.jpg', false, 'An award-winning three-row SUV with a premium cabin, captain-chair options and smooth V6 power.'],
        ['Mazda', 'CX-50', 2024, 'Polymetal Gray', 'Family', 72, 5, 'automatic', 'petrol', 'mazda-cx-50.jpg', true, 'A rugged, stylish SUV with standard AWD and a roof ready for adventure gear.'],
        ['Subaru', 'Outback', 2023, 'Magnetite Gray', 'Family', 70, 5, 'automatic', 'petrol', 'subaru-outback.jpg', true, 'Wagon practicality with 8.7" of ground clearance and symmetrical AWD for road trips.'],
        ['Toyota', 'Grand Highlander', 2024, 'Blueprint', 'Family', 105, 7, 'automatic', 'hybrid', 'toyota-grand-highlander.jpg', true, 'A genuinely roomy third row for adults, lots of USB-C ports and hybrid fuel economy.'],
        ['Toyota', 'RAV4', 2024, 'Ice Cap White', 'Family', 66, 5, 'automatic', 'hybrid', 'toyota-rav4.jpg', true, "America's favorite SUV: dependable, efficient AWD hybrid with room for the whole family."],
        ['Toyota', 'Sienna', 2023, 'Magnetic Gray', 'Family', 92, 8, 'automatic', 'hybrid', 'toyota-sienna.jpg', false, 'A hybrid-only minivan that seats eight and still gets around 36 mpg.'],

        // Luxury
        ['Aston Martin', 'DB12', 2024, 'Lunar White', 'Luxury', 1150, 4, 'automatic', 'petrol', 'aston-martin-db12.jpg', true, 'The "super tourer": a 671 hp twin-turbo V8 wrapped in hand-finished leather and British elegance.'],
        ['Audi', 'A8', 2023, 'Florett Silver', 'Luxury', 260, 5, 'automatic', 'petrol', 'audi-a8.jpg', true, "Audi's flagship sedan with quattro AWD, massaging seats and a whisper-quiet cabin."],
        ['BMW', '7 Series', 2024, 'Mineral White', 'Luxury', 320, 5, 'automatic', 'petrol', 'bmw-7-series.jpg', true, 'Rear-seat luxury with a 31" theatre screen, executive lounge seating and a smooth inline-six.'],
        ['Genesis', 'G90', 2024, 'Savile Silver', 'Luxury', 240, 5, 'automatic', 'petrol', 'genesis-g90.jpg', false, 'Flagship comfort with air suspension, reclining rear seats and remarkable attention to detail.'],
        ['Lexus', 'LS', 2023, 'Eminent White Pearl', 'Luxury', 230, 5, 'automatic', 'hybrid', 'lexus-ls.jpg', true, 'Serene and beautifully crafted, with Mark Levinson audio and legendary Lexus reliability.'],
        ['Maserati', 'Quattroporte', 2022, 'Grigio Metallo', 'Luxury', 340, 5, 'automatic', 'petrol', 'maserati-quattroporte.jpg', true, 'An Italian luxury sedan with a Ferrari-derived soundtrack and a sumptuous leather interior.'],
        ['Mercedes-Benz', 'S-Class', 2024, 'Obsidian Black', 'Luxury', 380, 5, 'automatic', 'petrol', 'mercedes-benz-s-class.jpg', true, 'The benchmark of luxury: MBUX Hyperscreen, rear-axle steering and a magic-carpet ride.'],
        ['Porsche', 'Panamera', 2024, 'Jet Black', 'Luxury', 420, 4, 'automatic', 'petrol', 'porsche-panamera.jpg', false, 'Four-door comfort with true Porsche performance and adaptive air suspension.'],
        ['Rolls-Royce', 'Phantom Drophead', 2016, 'Sage Silver', 'Luxury', 1900, 4, 'automatic', 'petrol', 'rolls-royce-phantom-drophead.jpg', true, 'Open-top grandeur with a 6.75L V12, teak decking and the iconic coach doors. For unforgettable occasions.'],

        // Sports
        ['Porsche', '911 Carrera', 2024, 'Lava Orange', 'Sports', 520, 4, 'automatic', 'petrol', 'porsche-911.jpg', true, 'The iconic rear-engine sports car: precise, fast and usable every day.'],
        ['Audi', 'R8 V10', 2023, 'Florett Silver', 'Sports', 890, 2, 'automatic', 'petrol', 'audi-r8.jpg', true, 'A naturally aspirated 562 hp V10 supercar with quattro grip. The final generation of a legend.'],
        ['BMW', 'M4 Competition', 2024, 'Portimao Blue', 'Sports', 330, 4, 'automatic', 'petrol', 'bmw-m4.jpg', true, '503 hp twin-turbo inline-six with M xDrive. Track-ready, yet comfortable on the highway.'],
        ['Chevrolet', 'Corvette C8 Stingray', 2024, 'Torch Red', 'Sports', 420, 2, 'automatic', 'petrol', 'chevrolet-corvette-c8.jpg', false, 'A mid-engine V8 that runs 0–60 mph in 2.9 s, with a removable roof panel for open-air drives.'],
        ['Ferrari', 'F8 Tributo', 2022, 'Bianco Avus', 'Sports', 1350, 2, 'automatic', 'petrol', 'ferrari-f8-tributo.jpg', true, 'A 710 hp twin-turbo V8 masterpiece: pure Maranello drama in classic red.'],
        ['Ford', 'Mustang GT', 2024, 'Race Red', 'Sports', 165, 4, 'automatic', 'petrol', 'ford-mustang.jpg', true, 'The all-American 5.0L V8 muscle car, made for coastal highways and weekend fun.'],
        ['Lamborghini', 'Huracán EVO', 2023, 'Bianco Monocerus', 'Sports', 1400, 2, 'automatic', 'petrol', 'lamborghini-huracan.jpg', true, 'A 631 hp V10 with all-wheel drive and head-turning design. Pure theatre on wheels.'],
        ['Mazda', 'MX-5 Miata', 2024, 'Jet Black', 'Sports', 95, 2, 'manual', 'petrol', 'mazda-mx-5-miata.jpg', true, 'A lightweight roadster with a slick six-speed manual. Top down, maximum smiles.'],
        ['Nissan', 'GT-R', 2023, 'Pearl White', 'Sports', 450, 4, 'automatic', 'petrol', 'nissan-gt-r.jpg', false, 'Godzilla: a hand-built twin-turbo V6 with brutal all-wheel-drive launches.'],
        ['Toyota', 'GR Supra', 2024, 'Absolute Zero White', 'Sports', 210, 2, 'automatic', 'petrol', 'toyota-supra.jpg', true, 'A 382 hp turbo inline-six with balanced rear-drive handling. A modern legend.'],

        // SUV
        ['Jeep', 'Grand Cherokee', 2024, 'Bright White', 'SUV', 98, 5, 'automatic', 'petrol', 'jeep-grand-cherokee.jpg', true, 'Capable 4x4 hardware with a refined, premium interior. Equally happy on trails or highways.'],
        ['Ford', 'Explorer', 2024, 'Oxford White', 'SUV', 92, 7, 'automatic', 'petrol', 'ford-explorer.jpg', true, 'Three rows, a strong EcoBoost engine and the SYNC infotainment system. Built for road trips.'],
        ['Honda', 'Pilot', 2024, 'Platinum White', 'SUV', 94, 8, 'automatic', 'petrol', 'honda-pilot.jpg', true, 'Seats eight, with a removable middle seat, TrailSport-tuned AWD and generous cargo room.'],
        ['Hyundai', 'Santa Fe', 2024, 'Shimmering Silver', 'SUV', 85, 7, 'automatic', 'hybrid', 'hyundai-santa-fe.jpg', false, 'A boxy new design with a huge tailgate, a third row and efficient hybrid power.'],
        ['Kia', 'Sorento', 2024, 'Snow White Pearl', 'SUV', 84, 7, 'automatic', 'hybrid', 'kia-sorento.jpg', true, 'A versatile three-row hybrid SUV loaded with tech and an excellent warranty.'],
        ['Mazda', 'CX-90', 2024, 'Machine Gray', 'SUV', 99, 7, 'automatic', 'petrol', 'mazda-cx-90.jpg', true, "Mazda's flagship three-row SUV with an inline-six, standard AWD and an upscale cabin."],
        ['Nissan', 'Rogue', 2024, 'Champagne Beige', 'SUV', 72, 5, 'automatic', 'petrol', 'nissan-rogue.jpg', true, 'A comfortable compact SUV with ProPILOT Assist and a flexible cargo system.'],
        ['Subaru', 'Forester', 2024, 'Ice Silver', 'SUV', 74, 5, 'automatic', 'petrol', 'subaru-forester.jpg', false, 'Great visibility, standard AWD and EyeSight safety. A favorite for mountain getaways.'],
        ['Toyota', 'Highlander', 2024, 'Wind Chill Pearl', 'SUV', 96, 8, 'automatic', 'hybrid', 'toyota-highlander.jpg', true, 'A refined three-row hybrid SUV with plenty of space and outstanding reliability.'],
    ];

    public function run(): void
    {
        $disk = Storage::disk('public');
        $source = database_path('seeders/images/cars');

        foreach (self::CARS as [$brand, $model, $year, $color, $category, $price, $seats, $transmission, $fuel, $image, $active, $description]) {
            $imagePath = "cars/{$image}";

            if (! $disk->exists($imagePath) && File::exists("{$source}/{$image}")) {
                $disk->put($imagePath, File::get("{$source}/{$image}"));
            }

            Car::updateOrCreate(
                ['brand' => $brand, 'model' => $model],
                [
                    'year' => $year,
                    'color' => $color,
                    'category' => $category,
                    'daily_price' => $price,
                    'seats' => $seats,
                    'transmission' => $transmission,
                    'fuel_type' => $fuel,
                    'description' => $description,
                    'image_path' => $imagePath,
                    'is_active' => $active,
                ],
            );
        }
    }
}
