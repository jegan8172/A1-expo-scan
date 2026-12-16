/// Set at build time:  flutter run --dart-define=API_URL=https://your-server.com/api
const String apiBaseUrl = String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:4000/api');

const List<String> industries = [
  'Agriculture', 'Automobile', 'Cement', 'Chemical', 'Construction', 'Dairy', 'Education',
  'Electrical', 'Engineering', 'Food Processing', 'Foundry', 'Hospital / Healthcare', 'Hotel',
  'Leather', 'Mining', 'Paper', 'Pharma', 'Plastic', 'Power Plant', 'Printing', 'Rice Mill',
  'Steel', 'Sugar', 'Textile', 'Water Treatment', 'Wastewater / ETP / STP', 'Other',
];
