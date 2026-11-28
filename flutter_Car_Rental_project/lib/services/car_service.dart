import '../models/car.dart';
import 'api_client.dart';

class CarFilters {
  final String? category;
  final double? minPrice;
  final double? maxPrice;
  final String sort;
  final bool availableOnly;

  const CarFilters({
    this.category,
    this.minPrice,
    this.maxPrice,
    this.sort = 'recommended',
    this.availableOnly = false,
  });

  static const CarFilters none = CarFilters();

  bool get isActive =>
      category != null || minPrice != null || maxPrice != null || sort != 'recommended' || availableOnly;

  int get activeCount => [
        category != null,
        minPrice != null || maxPrice != null,
        sort != 'recommended',
        availableOnly,
      ].where((active) => active).length;
}

class CarService {
  CarService._();

  static const List<String> categories = ['Economy', 'Family', 'Luxury', 'Sports', 'SUV'];

  static Future<List<Car>> fetchCars({
    String? search,
    CarFilters filters = CarFilters.none,
    Iterable<int>? ids,
  }) async {
    final data = await ApiClient.get('/cars', query: {
      'ids': ids?.join(','),
      'search': search?.trim(),
      'category': filters.category,
      'min_price': filters.minPrice?.round(),
      'max_price': filters.maxPrice?.round(),
      'sort': filters.sort == 'recommended' ? null : filters.sort,
      'available_only': filters.availableOnly ? 1 : null,
      'per_page': 100,
    });

    return [
      for (final json in data['data'] as List) Car.fromJson(json as Map<String, dynamic>),
    ];
  }

  /// Full details, including the dates already booked.
  static Future<Car> fetchCar(int id) async {
    final data = await ApiClient.get('/cars/$id');
    return Car.fromJson(data['data'] as Map<String, dynamic>);
  }
}
