/// Bangladesh's eight administrative divisions and their districts.
///
/// Used by the sign-up form so guides can say where they work, and by role
/// dashboards when showing a guide's coverage.
library;

const Map<String, List<String>> bdDivisions = {
  'Dhaka': [
    'Dhaka',
    'Faridpur',
    'Gazipur',
    'Gopalganj',
    'Kishoreganj',
    'Madaripur',
    'Manikganj',
    'Munshiganj',
    'Narayanganj',
    'Narsingdi',
    'Rajbari',
    'Shariatpur',
    'Tangail',
  ],
  'Chittagong': [
    'Bandarban',
    'Brahmanbaria',
    'Chandpur',
    'Chittagong',
    "Cox's Bazar",
    'Cumilla',
    'Feni',
    'Khagrachhari',
    'Lakshmipur',
    'Noakhali',
    'Rangamati',
  ],
  'Rajshahi': [
    'Bogura',
    'Chapainawabganj',
    'Joypurhat',
    'Naogaon',
    'Natore',
    'Pabna',
    'Rajshahi',
    'Sirajganj',
  ],
  'Khulna': [
    'Bagerhat',
    'Chuadanga',
    'Jashore',
    'Jhenaidah',
    'Khulna',
    'Kushtia',
    'Magura',
    'Meherpur',
    'Narail',
    'Satkhira',
  ],
  'Barisal': [
    'Barguna',
    'Barisal',
    'Bhola',
    'Jhalokati',
    'Patuakhali',
    'Pirojpur',
  ],
  'Sylhet': ['Habiganj', 'Moulvibazar', 'Sunamganj', 'Sylhet'],
  'Rangpur': [
    'Dinajpur',
    'Gaibandha',
    'Kurigram',
    'Lalmonirhat',
    'Nilphamari',
    'Panchagarh',
    'Rangpur',
    'Thakurgaon',
  ],
  'Mymensingh': ['Jamalpur', 'Mymensingh', 'Netrokona', 'Sherpur'],
};

/// All division names, alphabetical (as displayed in the picker).
List<String> get bdDivisionNames {
  final names = bdDivisions.keys.toList()..sort();
  return names;
}

/// Districts inside [division]; empty when nothing is selected.
List<String> districtsForDivision(String? division) {
  if (division == null) return const [];
  return bdDivisions[division] ?? const [];
}
