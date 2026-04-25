/// EU / EEA + CH (common analytics consent scope). UK included for simplicity.
bool isEuOrEeaCountryCode(String? code) {
  if (code == null || code.isEmpty) return false;
  const countries = <String>{
    'AT', 'BE', 'BG', 'HR', 'CY', 'CZ', 'DK', 'EE', 'FI', 'FR', 'DE', 'GR',
    'HU', 'IE', 'IT', 'LV', 'LT', 'LU', 'MT', 'NL', 'PL', 'PT', 'RO', 'SK',
    'SI', 'ES', 'SE', 'IS', 'LI', 'NO', 'CH', 'GB',
  };
  return countries.contains(code.toUpperCase());
}
