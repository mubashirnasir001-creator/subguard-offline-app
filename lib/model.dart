import 'package:flutter/material.dart';

const cycles = ['Weekly', 'Monthly', 'Yearly'];
const currencies = ['USD', 'EUR', 'GBP', 'PKR', 'INR', 'AED', 'CAD', 'AUD'];
const services = <String, (IconData, Color)>{
  'Netflix': (Icons.movie, Color(0xFFE50914)),
  'Spotify': (Icons.music_note, Color(0xFF1DB954)),
  'YouTube': (Icons.play_circle, Color(0xFFFF0000)),
  'Prime': (Icons.local_shipping, Color(0xFF00A8E1)),
  'iCloud': (Icons.cloud, Color(0xFF3693F3)),
  'Gym': (Icons.fitness_center, Color(0xFFFF9500)),
  'Custom': (Icons.receipt_long, Color(0xFF8E7CFF)),
};

class Sub {
  Sub(this.id, this.name, this.service, this.category, this.price,
      this.currency, this.cycle, this.date, this.trial);
  final String id, name, service, category, currency, cycle;
  final double price;
  final DateTime date;
  final bool trial;

  /// The n-th renewal after [date]; short months clamp to their last day.
  DateTime occurrence(int n) {
    if (cycle == 'Weekly') {
      return DateTime(date.year, date.month, date.day + 7 * n, date.hour, date.minute);
    }
    final m = date.month + n * (cycle == 'Yearly' ? 12 : 1);
    final last = DateTime(date.year, m + 1, 0).day;
    return DateTime(date.year, m, date.day > last ? last : date.day, date.hour, date.minute);
  }

  /// Upcoming dates. A free trial ends once and never rolls over.
  List<DateTime> upcoming(int count) {
    if (trial) return [date];
    var n = 0;
    while (occurrence(n).isBefore(DateTime.now())) {
      n++;
    }
    return List.generate(count, (i) => occurrence(n + i));
  }

  double get monthly => cycle == 'Weekly'
      ? price * 52 / 12
      : cycle == 'Yearly' ? price / 12 : price;

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'service': service, 'category': category,
        'price': price, 'currency': currency, 'cycle': cycle,
        'date': date.toIso8601String(), 'trial': trial,
      };

  factory Sub.fromJson(Map<String, dynamic> j) => Sub(
      j['id'], j['name'], j['service'], j['category'],
      (j['price'] as num).toDouble(), j['currency'], j['cycle'],
      DateTime.parse(j['date']), j['trial']);
}
