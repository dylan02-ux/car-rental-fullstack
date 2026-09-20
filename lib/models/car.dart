class Car {
  final int id;
  final String brand;
  final String model;
  final String category;
  final String color;
  final int year;
  final String price;
  final bool availability;
  final String image;

  const Car({
    required this.id,
    required this.brand,
    required this.model,
    required this.category,
    required this.color,
    required this.year,
    required this.price,
    required this.availability,
    required this.image,
  });

  factory Car.fromJson(Map<String, dynamic> json) {
    return Car(
      id: json['id'] ?? 0,
      brand: json['car'] ?? json['brand'] ?? 'Unknown Brand',
      model: json['car_model'] ?? json['model'] ?? 'Unknown Model',
      category: json['category'] ?? 'API',
      color: json['car_color'] ?? json['color'] ?? 'Unknown Color',
      year: json['car_model_year'] ?? json['year'] ?? 0,
      price: json['price'] ?? '\$0/day',
      availability: json['availability'] ?? true,
      image: json['image'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'brand': brand,
      'model': model,
      'category': category,
      'color': color,
      'year': year,
      'price': price,
      'availability': availability,
      'image': image,
    };
  }
}