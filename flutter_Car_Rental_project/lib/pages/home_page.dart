import 'dart:async';

import 'package:flutter/material.dart';

import '../models/car.dart';
import '../services/api_client.dart';
import '../services/car_service.dart';
import '../widgets/common.dart';
import '../widgets/favorite_button.dart';
import 'car_details_page.dart';
import 'category_cars_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  static const List<Map<String, dynamic>> _categories = [
    {'category': 'Economy', 'icon': Icons.directions_car},
    {'category': 'Family', 'icon': Icons.family_restroom},
    {'category': 'Luxury', 'icon': Icons.diamond_outlined},
    {'category': 'Sports', 'icon': Icons.speed},
    {'category': 'SUV', 'icon': Icons.airport_shuttle},
  ];

  List<Car> _allCars = [];
  bool _loading = true;
  String? _error;

  // Search / filter results come from the API.
  String _searchText = '';
  CarFilters _filters = CarFilters.none;
  List<Car>? _results;
  bool _searching = false;
  int _requestId = 0;

  bool get _isFiltering => _searchText.trim().isNotEmpty || _filters.isActive;

  @override
  void initState() {
    super.initState();
    _loadCars();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCars() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final cars = await CarService.fetchCars();
      if (!mounted) return;
      setState(() => _allCars = cars);
      if (_isFiltering) await _runSearch();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onSearchChanged(String value) {
    setState(() => _searchText = value);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _runSearch);
  }

  Future<void> _runSearch() async {
    if (!_isFiltering) {
      setState(() => _results = null);
      return;
    }

    final requestId = ++_requestId;
    setState(() => _searching = true);

    try {
      final cars = await CarService.fetchCars(search: _searchText, filters: _filters);
      if (!mounted || requestId != _requestId) return; // a newer search is running
      setState(() => _results = cars);
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message, error: true);
    } finally {
      if (mounted && requestId == _requestId) setState(() => _searching = false);
    }
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _searchText = '';
      _filters = CarFilters.none;
      _results = null;
    });
  }

  Future<void> _openFilters() async {
    final result = await showModalBottomSheet<CarFilters>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FilterSheet(initial: _filters),
    );

    if (result == null) return;
    setState(() => _filters = result);
    await _runSearch();
  }

  /// Home page: up to 3 available cars from every category, mixed
  /// (Economy #1, Family #1, Luxury #1 … then the second of each, then the third).
  List<Car> get _popularCars {
    final available = _allCars.where((car) => car.isAvailable).toList();
    final byCategory = {
      for (final category in CarService.categories)
        category: available.where((car) => car.category == category).take(3).toList(),
    };

    return [
      for (var position = 0; position < 3; position++)
        for (final category in CarService.categories)
          if (position < byCategory[category]!.length) byCategory[category]![position],
    ];
  }

  void _openCategory(String category) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CategoryCarsPage(categoryName: category)),
    );
  }

  void _openCarDetails(Car car) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CarDetailsPage(car: car)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final cars = _isFiltering ? (_results ?? const <Car>[]) : _popularCars;

    return Scaffold(
      backgroundColor: pageBackground(context),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadCars,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _header()),
              if (_loading)
                const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
              else if (_error != null)
                SliverFillRemaining(child: ErrorState(message: _error!, onRetry: _loadCars))
              else ...[
                if (!_isFiltering) ...[
                  SliverToBoxAdapter(child: _sectionTitle('Categories')),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 115,
                      child: ListView.builder(
                        padding: const EdgeInsets.only(left: 16, top: 12),
                        scrollDirection: Axis.horizontal,
                        itemCount: _categories.length,
                        itemBuilder: (context, index) => _categoryItem(_categories[index]),
                      ),
                    ),
                  ),
                ],
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Row(
                      children: [
                        Text(
                          _isFiltering ? 'Search Results' : 'Popular Cars',
                          style: TextStyle(
                            color: colorScheme.onSurface,
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        if (_searching)
                          const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          Text(
                            '${cars.length} cars',
                            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 12),
                          ),
                        if (_isFiltering)
                          TextButton(onPressed: _clearSearch, child: const Text('Clear')),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: cars.isEmpty && !_searching
                      ? Padding(
                          padding: const EdgeInsets.all(30),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(Icons.search_off, size: 44, color: colorScheme.onSurfaceVariant),
                                const SizedBox(height: 10),
                                Text(
                                  'No cars found',
                                  style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 16),
                                ),
                              ],
                            ),
                          ),
                        )
                      : SizedBox(
                          height: 315,
                          child: ListView.builder(
                            padding: const EdgeInsets.only(left: 16),
                            scrollDirection: Axis.horizontal,
                            itemCount: cars.length,
                            itemBuilder: (context, index) => _carCard(cars[index]),
                          ),
                        ),
                ),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 30)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final colorScheme = Theme.of(context).colorScheme;
    final dark = isDarkMode(context);
    final fieldColor = dark ? const Color(0xFF252738) : Colors.white;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
      decoration: BoxDecoration(color: Colors.indigo, borderRadius: BorderRadius.circular(28)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Car Rental', style: TextStyle(color: Colors.white70, fontSize: 14)),
                    SizedBox(height: 4),
                    Text(
                      'Find your perfect car',
                      style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.notifications_none, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(color: fieldColor, borderRadius: BorderRadius.circular(14)),
                  child: TextField(
                    controller: _searchController,
                    style: TextStyle(color: dark ? Colors.white : Colors.black87),
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      hintText: 'Search brand, model, color, year...',
                      hintStyle: TextStyle(color: dark ? Colors.white54 : Colors.grey.shade600),
                      prefixIcon: Icon(Icons.search, color: dark ? Colors.white70 : Colors.grey.shade700),
                      suffixIcon: _searchText.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close, size: 20),
                              onPressed: () {
                                _searchController.clear();
                                _onSearchChanged('');
                              },
                            ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Material(
                color: fieldColor,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _openFilters,
                  child: SizedBox(
                    height: 52,
                    width: 52,
                    child: Badge(
                      isLabelVisible: _filters.isActive,
                      label: Text('${_filters.activeCount}'),
                      offset: const Offset(6, -6),
                      child: Icon(Icons.tune, color: dark ? colorScheme.primary : Colors.indigo),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Text(
        title,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: 21,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _categoryItem(Map<String, dynamic> item) {
    final colorScheme = Theme.of(context).colorScheme;
    final dark = isDarkMode(context);

    return GestureDetector(
      onTap: () => _openCategory(item['category'] as String),
      child: Container(
        width: 82,
        margin: const EdgeInsets.only(right: 14),
        child: Column(
          children: [
            Container(
              height: 62,
              width: 62,
              decoration: BoxDecoration(
                color: dark ? colorScheme.surfaceContainerHighest : Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(item['icon'] as IconData, size: 30, color: accentColor(context)),
            ),
            const SizedBox(height: 8),
            Text(
              item['category'] as String,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: colorScheme.onSurface),
            ),
          ],
        ),
      ),
    );
  }

  Widget _carCard(Car car) {
    final colorScheme = Theme.of(context).colorScheme;
    final dark = isDarkMode(context);
    final accent = accentColor(context);

    return GestureDetector(
      onTap: () => _openCarDetails(car),
      child: Container(
        width: 285,
        margin: const EdgeInsets.only(right: 16, bottom: 6),
        decoration: cardDecoration(context),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  CarImage(url: car.imageUrl, height: 145, iconSize: 65),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: (dark ? colorScheme.surface : Colors.white).withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        car.category,
                        style: TextStyle(color: accent, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  Positioned(top: 10, right: 10, child: FavoriteButton(car: car)),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      car.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.calendar_today_outlined, size: 16, color: colorScheme.onSurfaceVariant),
                        const SizedBox(width: 5),
                        Text('${car.year}', style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13)),
                        const SizedBox(width: 18),
                        Icon(Icons.palette_outlined, size: 16, color: colorScheme.onSurfaceVariant),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            car.color,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          car.priceLabel,
                          style: TextStyle(color: accent, fontSize: 17, fontWeight: FontWeight.bold),
                        ),
                        const Spacer(),
                        AvailabilityBadge(available: car.isAvailable),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => _openCarDetails(car),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: accent,
                          side: BorderSide(color: accent.withValues(alpha: dark ? 0.65 : 0.55)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('View Details'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AvailabilityBadge extends StatelessWidget {
  final bool available;

  const AvailabilityBadge({super.key, required this.available});

  @override
  Widget build(BuildContext context) {
    final color = available ? Colors.green : Colors.red;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDarkMode(context) ? 0.20 : 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        available ? 'Available' : 'Not Available',
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Category, price range, sort order and "available only".
class _FilterSheet extends StatefulWidget {
  final CarFilters initial;

  const _FilterSheet({required this.initial});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  static const double _maxPrice = 2000;

  late String? _category = widget.initial.category;
  late RangeValues _price = RangeValues(
    widget.initial.minPrice ?? 0,
    widget.initial.maxPrice ?? _maxPrice,
  );
  late String _sort = widget.initial.sort;
  late bool _availableOnly = widget.initial.availableOnly;

  static const Map<String, String> _sortOptions = {
    'recommended': 'Recommended',
    'price_asc': 'Price: low to high',
    'price_desc': 'Price: high to low',
    'newest': 'Newest first',
    'name': 'Name (A–Z)',
  };

  void _apply() {
    Navigator.pop(
      context,
      CarFilters(
        category: _category,
        minPrice: _price.start > 0 ? _price.start : null,
        maxPrice: _price.end < _maxPrice ? _price.end : null,
        sort: _sort,
        availableOnly: _availableOnly,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final titleStyle = TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: colorScheme.onSurface);

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Filters', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: colorScheme.onSurface)),
                const Spacer(),
                TextButton(
                  onPressed: () => setState(() {
                    _category = null;
                    _price = const RangeValues(0, _maxPrice);
                    _sort = 'recommended';
                    _availableOnly = false;
                  }),
                  child: const Text('Reset'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Category', style: titleStyle),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _category == null,
                  onSelected: (_) => setState(() => _category = null),
                ),
                for (final category in CarService.categories)
                  ChoiceChip(
                    label: Text(category),
                    selected: _category == category,
                    onSelected: (_) => setState(() => _category = category),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Text('Price per day', style: titleStyle),
                const Spacer(),
                Text(
                  '\$${_price.start.round()} – ${_price.end >= _maxPrice ? 'any' : '\$${_price.end.round()}'}',
                  style: TextStyle(color: accentColor(context), fontWeight: FontWeight.w600),
                ),
              ],
            ),
            RangeSlider(
              values: _price,
              min: 0,
              max: _maxPrice,
              divisions: 40,
              onChanged: (value) => setState(() => _price = value),
            ),
            const SizedBox(height: 10),
            Text('Sort by', style: titleStyle),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _sort,
              decoration: InputDecoration(
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
              items: [
                for (final entry in _sortOptions.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: (value) => setState(() => _sort = value ?? 'recommended'),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Only show available cars'),
              value: _availableOnly,
              onChanged: (value) => setState(() => _availableOnly = value),
            ),
            const SizedBox(height: 12),
            PrimaryButton(label: 'Show cars', onPressed: _apply),
          ],
        ),
      ),
    );
  }
}
